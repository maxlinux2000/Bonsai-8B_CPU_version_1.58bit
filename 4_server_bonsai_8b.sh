#!/usr/bin/env bash
# Servidor OpenAI-compatible con Ternary-Bonsai-8B (para Page Assist u otros clientes).
# Endpoint:  http://127.0.0.1:8083/v1     Modelo: bonsai-8b
#
# Variables opcionales: PORT=8083 THREADS=4 CTX=8192 VARIANT=g64|q2_0|pq2_0 THINK=1
# Argumentos extra se pasan tal cual a llama-server.
set -euo pipefail

INSTALL_DIR="${INSTALL_DIR:-$HOME/bonsai}"
BIN="$INSTALL_DIR/llama.cpp/build/bin/llama-server"
PORT="${PORT:-8083}"          # puerto libre en esta máquina (8080-8082 ocupados por otros servicios)
THREADS="${THREADS:-4}"
CTX="${CTX:-8192}"
VARIANT="${VARIANT:-g64}"

case "$VARIANT" in
  g64)   FILE="Ternary-Bonsai-8B-Q2_0_g64.gguf" ;;
  q2_0)  FILE="Ternary-Bonsai-8B-Q2_0.gguf" ;;
  pq2_0) FILE="Ternary-Bonsai-8B-PQ2_0.gguf" ;;
  *) echo "VARIANT debe ser g64, q2_0 o pq2_0" >&2; exit 1 ;;
esac
MODEL="$INSTALL_DIR/models/$FILE"

[[ -x "$BIN" ]]   || { echo "No encuentro $BIN" >&2; exit 1; }
[[ -s "$MODEL" ]] || { echo "No encuentro $MODEL" >&2; exit 1; }

HELP="$("$BIN" --help 2>&1 || true)"
has_flag() { grep -qF -- "$1" <<<"$HELP"; }

ARGS=(-m "$MODEL" -t "$THREADS" -c "$CTX" --host 127.0.0.1 --port "$PORT"
      --alias bonsai-8b
      -np 1
      --temp 0.5 --top-p 0.85 --top-k 20 --min-p 0)

# Necesario para que el servidor aplique la plantilla de chat y admita tool calls (MCP)
has_flag "--jinja" && ARGS+=(--jinja)

# Apagar el "thinking" de Qwen3 (a 5-7 tok/s sería desesperante)
if [[ -z "${THINK:-}" ]]; then
  if grep -qE -- '--reasoning( |,|$|\[)' <<<"$HELP"; then
    ARGS+=(--reasoning off)                       # forma actual
  else
    has_flag "--reasoning-budget"     && ARGS+=(--reasoning-budget 0)
    has_flag "--chat-template-kwargs" && ARGS+=(--chat-template-kwargs '{"enable_thinking": false}')
  fi
fi

# Un solo slot: no hay varios usuarios y así se reutiliza la caché del prompt entre turnos
has_flag "--cache-reuse" && ARGS+=(--cache-reuse 256)

# Comprobar que el puerto está libre
if command -v ss >/dev/null && ss -ltnH "sport = :$PORT" | grep -q .; then
  echo "El puerto $PORT ya está en uso:" >&2
  ss -ltnp "sport = :$PORT" >&2 || true
  echo "Usa otro puerto:  PORT=8082 $0" >&2
  exit 1
fi

echo "Servidor en http://127.0.0.1:$PORT/v1  (modelo: bonsai-8b)"
echo "También tiene web propia en http://127.0.0.1:$PORT"
exec "$BIN" "${ARGS[@]}" "$@"







#############################################################
exit 
#!/usr/bin/env bash
# Servidor OpenAI-compatible con Ternary-Bonsai-8B (para Page Assist u otros clientes).
# Endpoint:  http://127.0.0.1:8083/v1     Modelo: bonsai-8b
#
# Variables opcionales: PORT=8083 THREADS=4 CTX=8192 VARIANT=g64|q2_0|pq2_0 THINK=1
# Argumentos extra se pasan tal cual a llama-server.
set -euo pipefail

INSTALL_DIR="${INSTALL_DIR:-$HOME/bonsai}"
BIN="$INSTALL_DIR/llama.cpp/build/bin/llama-server"
PORT="${PORT:-8083}"          # puerto libre en esta máquina (8080-8082 ocupados por otros servicios)
THREADS="${THREADS:-4}"
CTX="${CTX:-8192}"
VARIANT="${VARIANT:-g64}"

case "$VARIANT" in
  g64)   FILE="Ternary-Bonsai-8B-Q2_0_g64.gguf" ;;
  q2_0)  FILE="Ternary-Bonsai-8B-Q2_0.gguf" ;;
  pq2_0) FILE="Ternary-Bonsai-8B-PQ2_0.gguf" ;;
  *) echo "VARIANT debe ser g64, q2_0 o pq2_0" >&2; exit 1 ;;
esac
MODEL="$INSTALL_DIR/models/$FILE"

[[ -x "$BIN" ]]   || { echo "No encuentro $BIN" >&2; exit 1; }
[[ -s "$MODEL" ]] || { echo "No encuentro $MODEL" >&2; exit 1; }

HELP="$("$BIN" --help 2>&1 || true)"
has_flag() { grep -qF -- "$1" <<<"$HELP"; }

ARGS=(-m "$MODEL" -t "$THREADS" -c "$CTX" --host 127.0.0.1 --port "$PORT"
      --alias bonsai-8b
      --temp 0.5 --top-p 0.85 --top-k 20 --min-p 0)

# Necesario para que el servidor aplique la plantilla de chat y admita tool calls (MCP)
has_flag "--jinja" && ARGS+=(--jinja)

# Apagar el "thinking" de Qwen3 (a 5-7 tok/s sería desesperante)
if [[ -z "${THINK:-}" ]]; then
  if grep -qE -- '--reasoning( |,|$|\[)' <<<"$HELP"; then
    ARGS+=(--reasoning off)                       # forma actual
  else
    has_flag "--reasoning-budget"     && ARGS+=(--reasoning-budget 0)
    has_flag "--chat-template-kwargs" && ARGS+=(--chat-template-kwargs '{"enable_thinking": false}')
  fi
fi

# Reutiliza la caché del prompt entre turnos (ayuda mucho con contextos largos)
has_flag "--cache-reuse" && ARGS+=(--cache-reuse 256)

# Comprobar que el puerto está libre
if command -v ss >/dev/null && ss -ltnH "sport = :$PORT" | grep -q .; then
  echo "El puerto $PORT ya está en uso:" >&2
  ss -ltnp "sport = :$PORT" >&2 || true
  echo "Usa otro puerto:  PORT=8082 $0" >&2
  exit 1
fi

echo "Servidor en http://127.0.0.1:$PORT/v1  (modelo: bonsai-8b)"
echo "También tiene web propia en http://127.0.0.1:$PORT"
exec "$BIN" "${ARGS[@]}" "$@"

