#!/usr/bin/env bash
# 2/3 - Descarga Ternary-Bonsai-8B (GGUF) desde Hugging Face con curl (reanudable).
#
# Variantes (VARIANT):
#   g64   (por defecto)  Ternary-Bonsai-8B-Q2_0_g64.gguf  ~2,3 GB -> llama.cpp oficial
#   q2_0                 Ternary-Bonsai-8B-Q2_0.gguf      ~2,2 GB -> solo fork de PrismML (ENGINE=prism)
#   pq2_0                Ternary-Bonsai-8B-PQ2_0.gguf     ~2,2 GB -> fork; el README de PrismML dice "no usar todavía"
set -euo pipefail

INSTALL_DIR="${INSTALL_DIR:-$HOME/bonsai}"
MODEL_DIR="$INSTALL_DIR/models"
REPO="prism-ml/Ternary-Bonsai-8B-gguf"
VARIANT="${VARIANT:-g64}"

case "$VARIANT" in
  g64)   FILE="Ternary-Bonsai-8B-Q2_0_g64.gguf" ;;
  q2_0)  FILE="Ternary-Bonsai-8B-Q2_0.gguf" ;;
  pq2_0) FILE="Ternary-Bonsai-8B-PQ2_0.gguf" ;;
  *) echo "VARIANT debe ser g64, q2_0 o pq2_0" >&2; exit 1 ;;
esac

mkdir -p "$MODEL_DIR"
DEST="$MODEL_DIR/$FILE"
URL="https://huggingface.co/$REPO/resolve/main/$FILE"

echo "==> Descargando $FILE (reanudable si se corta)..."
curl -L --fail -C - --progress-bar -o "$DEST" "$URL" || {
  echo >&2
  echo "Falló la descarga. Comprueba en https://huggingface.co/$REPO/tree/main" >&2
  echo "si el fichero sigue llamándose '$FILE' (PrismML puede renombrarlo)." >&2
  exit 1
}

SIZE=$(stat -c %s "$DEST")
if (( SIZE < 1500000000 )); then
  echo "El fichero pesa solo $SIZE bytes: parece incompleto o no es un GGUF. Bórralo y reintenta." >&2
  exit 1
fi

# Un GGUF válido empieza por la cadena "GGUF"
[[ "$(head -c 4 "$DEST")" == "GGUF" ]] || { echo "No tiene cabecera GGUF: descarga corrupta." >&2; exit 1; }

echo "==> Listo: $DEST ($(du -h "$DEST" | cut -f1))"
echo "Siguiente paso: ./3_chat_bonsai_8b.sh"
