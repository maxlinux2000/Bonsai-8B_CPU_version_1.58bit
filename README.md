# Bonsai-8B en CPU (ternario, 1,58 bits)

Este repositorio ha sido archivado porque ha sido reemplazado por el proyecto KASAII.


[🇬🇧 English](README_EN.md) · 🇪🇸 Español

Ejecuta **Ternary Bonsai 8B** (un modelo ternario de ~1,58 bits de [PrismML](https://prismml.com), basado en Qwen3-8B) en una CPU normal, con [llama.cpp](https://github.com/ggml-org/llama.cpp). No hace falta GPU. El fichero del modelo ocupa solo ~2,3 GB.

Este repositorio contiene scripts de shell para **instalar el motor, descargar el modelo, chatear en la terminal y servir una API compatible con OpenAI** (por ejemplo, para la extensión de navegador [Page Assist](https://github.com/n4ze3m/page-assist) y herramientas MCP).

> **No oficial.** Son scripts de la comunidad, sin relación ni respaldo de PrismML, del proyecto llama.cpp ni de Page Assist.

## Qué se ha probado

| | |
|---|---|
| Sistema | Debian 12 |
| CPU | Intel Core i5-8350U (4 núcleos / 8 hilos, AVX2, portátil de 2018) |
| RAM | 32 GB |
| Fichero del modelo | `Ternary-Bonsai-8B-Q2_0_g64.gguf` (~2,3 GB) |
| Ajustes | 4 hilos, contexto de 8192, razonamiento («thinking») desactivado |
| Lectura del prompt | ~7–9 tokens/s |
| Generación | ~5–7 tokens/s |

Estas cifras salen de los logs de llama.cpp en esa única máquina; las tuyas serán distintas. En x86 el modelo se ejecuta por la ruta genérica de CPU de llama.cpp, sin kernels optimizados específicamente para él.

## Requisitos

- Linux con `apt` (escrito y probado en Debian 12; otras versiones de Debian/Ubuntu probablemente funcionen, pero no están probadas).
- Se recomienda encarecidamente una CPU con AVX2.
- ~4 GB de disco libre para el modelo y ~2 GB para la compilación; 8 GB de RAM o más.
- Permisos de `sudo` (solo los usa `apt` en el script 1). **No** ejecutes los scripts como root.

## Inicio rápido

```bash
git clone https://github.com/maxlinux2000/Bonsai-8B_CPU_version_1.58bit.git
cd Bonsai-8B_CPU_version_1.58bit
chmod +x *.sh

./1_install_bonsai_engine.sh   # instala herramientas y compila llama.cpp (5–15 min)
./2_download_bonsai_8b.sh      # descarga el modelo (~2,3 GB)
./3_chat_bonsai_8b.sh          # chat en la terminal
```

Todo se instala en `~/bonsai/` (se cambia con `INSTALL_DIR=...`).

## Scripts

| Script | Qué hace |
|---|---|
| `1_install_bonsai_engine.sh` | Instala dependencias con `apt`, clona y compila llama.cpp (solo CPU, `-DGGML_NATIVE=ON`). No necesita clang; basta gcc. |
| `2_download_bonsai_8b.sh` | Descarga el GGUF con `curl` (reanudable) y comprueba tamaño y cabecera GGUF. |
| `3_chat_bonsai_8b.sh` | Chat interactivo con `llama-cli`. Usa la plantilla de chat incluida en el GGUF. Solo pasa los flags que tu build admite (lo comprueba con `--help`). |
| `4_server_bonsai_8b.sh` | Lanza `llama-server` con API compatible con OpenAI en `http://127.0.0.1:8083/v1`, modelo `bonsai-8b`. Un solo slot, `--jinja` para llamadas a herramientas. |
| `5_proxy_stats.py` | Proxy opcional muy pequeño que añade `stream_options.include_usage` a las peticiones de chat con streaming. Ver [Problemas conocidos](#problemas-conocidos). |

### Opciones (variables de entorno)

| Variable | Scripts | Por defecto | Significado |
|---|---|---|---|
| `INSTALL_DIR` | todos | `~/bonsai` | Dónde se instala todo |
| `ENGINE` | 1 | `upstream` | `upstream` = llama.cpp oficial; `prism` = fork de PrismML (rama `prism`) |
| `VARIANT` | 2, 3, 4 | `g64` | Qué fichero de modelo: `g64`, `q2_0` o `pq2_0` (ver abajo) |
| `THREADS` | 3, 4 | `4` | Hilos de CPU. 4 = núcleos físicos de la CPU probada; prueba también 8 |
| `CTX` | 3, 4 | `8192` | Tamaño de contexto en tokens |
| `TEMP` | 3 | `0.5` | Temperatura de muestreo |
| `THINK` | 3, 4 | desactivado | `THINK=1` activa el modo de razonamiento de Qwen3 (mucho más lento en CPU) |
| `SYSTEM_PROMPT` | 3 | ninguno | Prompt de sistema opcional |
| `PORT` | 4 | `8083` | Puerto del servidor (el script no arranca si está ocupado) |
| `UPSTREAM_PORT`, `LISTEN_PORT` | 5 | `8083`, `8084` | Puertos del proxy |

Cualquier argumento adicional se pasa a `llama-cli` / `llama-server`.

### Variantes del modelo

| `VARIANT` | Fichero | Funciona con |
|---|---|---|
| `g64` (por defecto) | `Ternary-Bonsai-8B-Q2_0_g64.gguf` | llama.cpp oficial (`ENGINE=upstream`) |
| `q2_0` | `Ternary-Bonsai-8B-Q2_0.gguf` | Solo el fork de PrismML (`ENGINE=prism`) |
| `pq2_0` | `Ternary-Bonsai-8B-PQ2_0.gguf` | Fork; el README de PrismML dice que aún no se use |

La documentación de PrismML no era coherente en esto cuando se escribieron los scripts, así que estas combinaciones pueden cambiar. Si el modelo no carga y da un error de tipo de cuantización, actualiza el motor (vuelve a ejecutar el script 1) o prueba `ENGINE=prism` en otro `INSTALL_DIR`.

## Uso con Page Assist

1. Arranca el servidor: `./4_server_bonsai_8b.sh` (déjalo abierto en su propia terminal).
2. En Page Assist: *Ajustes → OpenAI Compatible API → Add Provider*, elige **LLaMA.cpp** (o Custom).
3. URL base: `http://127.0.0.1:8083/v1`. Sin API key.
4. Añade el modelo a mano con el nombre `bonsai-8b`.

### Herramientas MCP

En nuestras pruebas el modelo generó llamadas a herramientas correctas (eligió una herramienta de búsqueda de Kiwix y rellenó bien sus argumentos). Lo que aprendimos:

- **Mantén pocas herramientas activas por conversación.** Cada servidor MCP activo envía las descripciones de todas sus herramientas en cada petición, y el procesamiento del prompt en CPU es lento.
- **Una herramienta de búsqueda sola no basta.** El modelo no puede abrir enlaces. Si una herramienta devuelve solo títulos y URLs, no tiene nada que leer; hace falta una segunda herramienta que devuelva el texto del artículo, idealmente recortado a ~2.000 caracteres.
- **Resultados pequeños.** A ~8 tokens/s de lectura de prompt, 2.000 tokens de salida de una herramienta cuestan unos 4 minutos. Limita el número de resultados y evita fuentes duplicadas.
- Cuidado con las herramientas que ejecutan código (por ejemplo, un sandbox). Un modelo de 8B muy comprimido puede generar argumentos extraños.

## Qué esperar del modelo

- Texto fluido, también en español (el modelo base es multilingüe).
- **Los datos concretos no son fiables.** En nuestra prueba acertó las fechas de Dante, pero se inventó lugares, sucesos y cifras, siempre con tono seguro. Úsalo con recuperación de información (documentos, herramientas de búsqueda), no como enciclopedia.
- Bueno para reescribir, resumir, traducir, explicar conceptos y extraer información de textos que le pases.
- El modo de razonamiento (`THINK=1`) puede ayudar con problemas comprobables (aritmética, lógica), pero a 5–7 tokens/s los bloques largos de razonamiento tardan minutos. No lo hemos medido.

## Consejos de rendimiento

- El servidor usa un solo slot (`-np 1`) para reutilizar la caché del prompt entre turnos. Varios slots reparten los hilos de CPU y ralentizan todas las peticiones.
- Compara `THREADS=8` con `THREADS=4` en tu máquina.
- Reduce `CTX` si no necesitas conversaciones largas (la caché KV crece con él).
- Deja el servidor en marcha; reiniciarlo recarga el modelo y pierde la caché.

## Problemas conocidos

- **El soporte de este formato en llama.cpp es reciente** y la documentación de llama.cpp y la de PrismML no coincidían cuando se escribió esto. Los flags también cambian entre versiones (por ejemplo, `-cnv` ya no existe en `llama-cli` reciente, y `--chat-template-kwargs` para desactivar el razonamiento está obsoleto en favor de `--reasoning off`). Los scripts detectan los flags admitidos cuando pueden, pero pueden necesitar actualizaciones.
- **Page Assist no mostró estadísticas de generación** con este servidor en nuestras pruebas, aunque `llama-server` envía `usage` y `timings` en sus respuestas, y tampoco con el proxy del script 5. Creemos que es una limitación del cliente, pero no lo hemos verificado. Las velocidades siempre salen en la terminal del servidor y en su web integrada (`http://127.0.0.1:8083`).
- Al arrancar verás `control-looking token ... '</s>' was not control-type`. Es un aviso de los metadatos del modelo y es inofensivo.
- Probamos primero `microsoft/BitNet-b1.58-2B-4T` con bitnet.cpp (build `b9918`) y obtuvimos salida incoherente en nuestra máquina, incluso con arreglos de plantilla de chat. No se determinó si es un fallo de ese build, del GGUF o de nuestra configuración, por lo que no está cubierto por estos scripts.

## Solución de problemas

| Problema | Qué hacer |
|---|---|
| `invalid argument: ...` en el script 3 | Tu `llama-cli` ha eliminado un flag. Haz `git pull` y vuelve a ejecutar el script 1, y abre un issue con el mensaje exacto. |
| `couldn't bind HTTP server socket` | Puerto ocupado. El script 4 lo comprueba y muestra el proceso; elige otro: `PORT=8085 ./4_server_bonsai_8b.sh`. |
| Falla la descarga (404) | PrismML puede haber renombrado el fichero. Mira la lista de ficheros del repo del modelo en Hugging Face. |
| El modelo no carga (tipo desconocido) | Actualiza llama.cpp, o usa `ENGINE=prism` con `VARIANT=q2_0`. |
| Primera respuesta muy lenta con herramientas | Demasiadas herramientas o resultados muy largos. Desactiva los servidores MCP que no necesites. |

## Seguridad

El servidor escucha solo en `127.0.0.1`. `llama-server` avisa de que CORS admite cualquier origen y de que no hay API key. Si lo expones a tu red, añade `--api-key <secreto-largo>` (pásalo como argumento adicional al script 4) y restringe el acceso con un cortafuegos.

## Licencia y créditos

- Los scripts de este repositorio se publican bajo licencia GPL3 (ver `LICENSE`).
- El modelo es © PrismML; consulta su licencia en la [página del modelo](https://huggingface.co/prism-ml/Ternary-Bonsai-8B-gguf). El modelo **no** está incluido en este repositorio.
- Construido sobre [llama.cpp](https://github.com/ggml-org/llama.cpp) (MIT).

