#!/usr/bin/env python3
"""
Proxy mínimo delante de llama-server.

Qué hace: en las peticiones POST .../chat/completions con "stream": true añade
"stream_options": {"include_usage": true}, para que llama-server envíe el campo
`usage` (tokens de entrada/salida) en el último fragmento, además de `timings`.
Todo lo demás (resto de rutas, cabeceras, CORS, streaming) se reenvía tal cual.

Uso:
    python3 5_proxy_stats.py
    # En Page Assist usa:  http://127.0.0.1:8084/v1   (en vez de :8083)

Variables de entorno:  UPSTREAM_PORT=8083  LISTEN_PORT=8084  LISTEN_HOST=127.0.0.1
Solo usa la biblioteca estándar de Python.
"""
import http.client
import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

UP_HOST = os.environ.get("UPSTREAM_HOST", "127.0.0.1")
UP_PORT = int(os.environ.get("UPSTREAM_PORT", "8083"))
LISTEN_HOST = os.environ.get("LISTEN_HOST", "127.0.0.1")
LISTEN_PORT = int(os.environ.get("LISTEN_PORT", "8084"))

# Cabeceras que no se deben reenviar tal cual entre saltos
HOP = {"connection", "keep-alive", "proxy-authenticate", "proxy-authorization",
       "te", "trailers", "transfer-encoding", "upgrade", "content-length", "host"}


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"   # el cuerpo termina al cerrar: sirve para streaming SSE

    def _proxy(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else b""

        if (self.command == "POST" and body
                and self.path.split("?")[0].endswith("/chat/completions")):
            try:
                data = json.loads(body)
                if data.get("stream"):
                    opts = data.get("stream_options") or {}
                    opts["include_usage"] = True
                    data["stream_options"] = opts
                    body = json.dumps(data).encode("utf-8")
            except (ValueError, AttributeError):
                pass  # no era JSON: se reenvía sin tocar

        headers = {k: v for k, v in self.headers.items() if k.lower() not in HOP}
        if body:
            headers["Content-Length"] = str(len(body))

        try:
            conn = http.client.HTTPConnection(UP_HOST, UP_PORT, timeout=3600)
            conn.request(self.command, self.path, body=body or None, headers=headers)
            resp = conn.getresponse()
        except OSError as e:
            self.send_error(502, f"No se puede conectar con llama-server en {UP_HOST}:{UP_PORT}: {e}")
            return

        self.send_response(resp.status)
        for k, v in resp.getheaders():
            if k.lower() not in HOP:
                self.send_header(k, v)
        self.end_headers()

        try:
            while True:
                chunk = resp.read1(8192)
                if not chunk:
                    break
                self.wfile.write(chunk)
                self.wfile.flush()
        except (BrokenPipeError, ConnectionResetError):
            pass  # el cliente cerró (p. ej. botón "parar")
        finally:
            conn.close()

    do_GET = do_POST = do_PUT = do_DELETE = do_OPTIONS = do_HEAD = _proxy

    def log_message(self, fmt, *args):
        pass  # silencioso


if __name__ == "__main__":
    srv = ThreadingHTTPServer((LISTEN_HOST, LISTEN_PORT), Handler)
    print(f"Proxy en http://{LISTEN_HOST}:{LISTEN_PORT}  ->  http://{UP_HOST}:{UP_PORT}")
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        print("\nParado.")
