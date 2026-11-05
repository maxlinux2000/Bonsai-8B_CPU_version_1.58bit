#!/usr/bin/env bash
# 1/3 - Instala dependencias y compila llama.cpp (solo CPU) para ejecutar Ternary Bonsai.
# Probado para: Debian 12, x86_64 con AVX2 (i5-8350U). No hace falta clang: basta gcc.
#
# Uso:   ./1_install_bonsai_engine.sh
# Opciones por variable de entorno:
#   INSTALL_DIR=~/bonsai   carpeta de instalación
#   ENGINE=upstream        llama.cpp oficial (por defecto, para ficheros *_Q2_0_g64.gguf)
#   ENGINE=prism           fork de PrismML, rama "prism" (para el Q2_0 antiguo, grupo 128)
set -euo pipefail

INSTALL_DIR="${INSTALL_DIR:-$HOME/bonsai}"
ENGINE="${ENGINE:-upstream}"
SRC_DIR="$INSTALL_DIR/llama.cpp"

if [[ $EUID -eq 0 ]]; then
  echo "No ejecutes este script como root (usa un usuario normal; sudo se pide solo para apt)." >&2
  exit 1
fi

grep -q avx2 /proc/cpuinfo && echo "CPU: AVX2 OK" || echo "AVISO: sin AVX2, irá lento"

echo "==> Instalando dependencias..."
sudo apt-get update
sudo apt-get install -y git cmake make build-essential ca-certificates curl

mkdir -p "$INSTALL_DIR"

case "$ENGINE" in
  upstream) REPO="https://github.com/ggml-org/llama.cpp.git";    BRANCH="" ;;
  prism)    REPO="https://github.com/PrismML-Eng/llama.cpp.git"; BRANCH="prism" ;;
  *) echo "ENGINE debe ser 'upstream' o 'prism'" >&2; exit 1 ;;
esac

if [[ -d "$SRC_DIR/.git" ]]; then
  CURRENT="$(git -C "$SRC_DIR" remote get-url origin)"
  if [[ "$CURRENT" != "$REPO" ]]; then
    echo "Ya existe $SRC_DIR con otro origen ($CURRENT)." >&2
    echo "Bórralo o usa otro INSTALL_DIR para cambiar de ENGINE." >&2
    exit 1
  fi
  echo "==> Actualizando código..."
  git -C "$SRC_DIR" pull --ff-only
else
  echo "==> Clonando $REPO ..."
  if [[ -n "$BRANCH" ]]; then
    git clone --depth 1 -b "$BRANCH" "$REPO" "$SRC_DIR"
  else
    git clone --depth 1 "$REPO" "$SRC_DIR"
  fi
fi

cd "$SRC_DIR"
echo "==> Configurando (Release, optimizado para esta CPU)..."
cmake -B build \
  -DCMAKE_BUILD_TYPE=Release \
  -DGGML_NATIVE=ON \
  -DLLAMA_CURL=OFF \
  -DLLAMA_BUILD_TESTS=OFF \
  -DLLAMA_BUILD_EXAMPLES=OFF

echo "==> Compilando (puede tardar 5-15 min)..."
cmake --build build --config Release -j"$(nproc)"

echo
echo "Motor listo: $SRC_DIR/build/bin/llama-cli"
"$SRC_DIR/build/bin/llama-cli" --version 2>&1 | head -n 3 || true
echo "Siguiente paso: ./2_download_bonsai_8b.sh"
