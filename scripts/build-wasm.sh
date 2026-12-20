#!/usr/bin/env bash
set -euo pipefail

# Phase 4: Build portable WebAssembly (.wasm + .js) bundle from SayrDSPKernel C++20
# Requires Emscripten SDK (emcc). Install via: brew install emscripten

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="$MACOS_DIR/build/wasm"
mkdir -p "$OUT_DIR"

if ! command -v emcc >/dev/null 2>&1; then
  echo "INFO [build-wasm]: emcc nao encontrado no PATH."
  echo "Para compilar o nucleo C++20 para WebAssembly, instale o Emscripten:"
  echo "  brew install emscripten"
  echo "  bash scripts/build-wasm.sh"
  exit 1
fi

echo "==> Compilando SayrDSPKernel C++20 para WebAssembly (O3, zero-malloc AudioWorklet)..."
emcc -O3 -std=c++20 \
  -fno-exceptions -fno-rtti \
  -s WASM=1 \
  -s MODULARIZE=1 \
  -s EXPORT_ES6=1 \
  -s ENVIRONMENT=web,worker \
  -s ALLOW_MEMORY_GROWTH=0 \
  -s INITIAL_MEMORY=16777216 \
  -s EXPORTED_FUNCTIONS='["_malloc","_free","_wasm_sayr_create","_wasm_sayr_destroy","_wasm_sayr_pluck","_wasm_sayr_note_off","_wasm_sayr_set_model","_wasm_sayr_set_sustain","_wasm_sayr_set_expression","_wasm_sayr_panic","_wasm_sayr_render"]' \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrWasmExports.cpp" \
  -o "$OUT_DIR/sayr_dsp_kernel.mjs"

echo "OK [build-wasm]: Bundle gerado em $OUT_DIR/sayr_dsp_kernel.mjs + sayr_dsp_kernel.wasm"
