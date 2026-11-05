#!/usr/bin/env bash
# 3/3 - Chat en terminal con Ternary-Bonsai-8B usando llama-cli.
# Usa la plantilla de chat que lleva el propio GGUF (base Qwen3).
# Solo pasa a llama-cli los flags que tu build declara en su --help.
#
# Variables opcionales:
#   VARIANT=g64|q2_0|pq2_0   qué fichero usar (por defecto g64)
#   THREADS=4                hilos (el i5-8350U tiene 4 núcleos físicos; prueba también 8)
#   CTX=8192                 contexto en tokens
#   TEMP=0.5                 temperatura
#   THINK=1                  activa el modo "thinking" de Qwen3 (más lento; apagado por defecto)
#   SYSTEM_PROMPT="..."      prompt de sistema opcional
# Cualquier argumento extra se pasa tal cual a llama-cli.
set -euo pipefail

INSTALL_DIR="${INSTALL_DIR:-$HOME/bonsai}"
BIN="$INSTALL_DIR/llama.cpp/build/bin/llama-cli"
VARIANT="${VARIANT:-g64}"
THINK=1
THREADS="${THREADS:-8}"
CTX="${CTX:-8192}"
TEMP="${TEMP:-0.5}"

case "$VARIANT" in
  g64)   FILE="Ternary-Bonsai-8B-Q2_0_g64.gguf" ;;
  q2_0)  FILE="Ternary-Bonsai-8B-Q2_0.gguf" ;;
  pq2_0) FILE="Ternary-Bonsai-8B-PQ2_0.gguf" ;;
  *) echo "VARIANT debe ser g64, q2_0 o pq2_0" >&2; exit 1 ;;
esac
MODEL="$INSTALL_DIR/models/$FILE"

[[ -x "$BIN" ]]   || { echo "No encuentro $BIN (ejecuta 1_install_bonsai_engine.sh)" >&2; exit 1; }
[[ -s "$MODEL" ]] || { echo "No encuentro $MODEL (ejecuta 2_download_bonsai_8b.sh)" >&2; exit 1; }

HELP="$("$BIN" --help 2>&1 || true)"
has_flag() { grep -qF -- "$1" <<<"$HELP"; }

ARGS=(-m "$MODEL" -t "$THREADS" -c "$CTX" --temp "$TEMP" --top-p 0.85 --top-k 20 --min-p 0)

# Modo conversación: en builds antiguos hay que pedirlo; en los nuevos es automático
has_flag "-cnv" && ARGS+=(-cnv)

# Qwen3 razona por defecto ("thinking"); en una CPU lenta conviene apagarlo
if [[ -z "${THINK:-}" ]]; then
  has_flag "--reasoning-budget"      && ARGS+=(--reasoning-budget 0)
  has_flag "--reasoning-format"      && ARGS+=(--reasoning-format none)
  has_flag "--chat-template-kwargs"  && ARGS+=(--chat-template-kwargs '{"enable_thinking": false}')
fi

if [[ -n "${SYSTEM_PROMPT:-}" ]]; then
  if has_flag "--system-prompt"; then ARGS+=(--system-prompt "$SYSTEM_PROMPT")
  elif has_flag "-sys";          then ARGS+=(-sys "$SYSTEM_PROMPT")
  else echo "(aviso: este llama-cli no admite prompt de sistema por flag; se ignora)" >&2
  fi
fi

exec "$BIN" "${ARGS[@]}" "$@"

