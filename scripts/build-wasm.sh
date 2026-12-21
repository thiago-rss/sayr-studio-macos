#!/usr/bin/env bash
set -euo pipefail

# Phase 4 + 6 + 7B: Build portable WebAssembly (.wasm + .mjs) bundle from SayrDSPKernel C++20
# Requires Emscripten SDK (em++). Install via: brew install emscripten

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="$MACOS_DIR/build/wasm"
mkdir -p "$OUT_DIR"

if ! command -v em++ >/dev/null 2>&1; then
  echo "INFO [build-wasm]: em++ nao encontrado no PATH."
  echo "Para compilar o nucleo C++20 para WebAssembly, instale o Emscripten:"
  echo "  brew install emscripten"
  echo "  bash scripts/build-wasm.sh"
  exit 1
fi

echo "==> Compilando SayrDSPKernel C++20 para WebAssembly (em++, O3, zero-malloc AudioWorklet)..."
em++ -O3 -std=c++20 \
  -fno-exceptions -fno-rtti \
  -s WASM=1 \
  -s MODULARIZE=1 \
  -s EXPORT_ES6=1 \
  -s ENVIRONMENT=web,worker \
  -s ALLOW_MEMORY_GROWTH=0 \
  -s INITIAL_MEMORY=33554432 \
  -s EXPORTED_FUNCTIONS='["_malloc","_free","_wasm_sayr_create","_wasm_sayr_destroy","_wasm_sayr_pluck","_wasm_sayr_note_off","_wasm_sayr_set_model","_wasm_sayr_set_sustain","_wasm_sayr_set_drone","_wasm_sayr_set_drone_timbre","_wasm_sayr_set_expression","_wasm_sayr_panic","_wasm_sayr_mpe_note_on","_wasm_sayr_mpe_note_off","_wasm_sayr_voice_pitch_bend","_wasm_sayr_voice_expression","_wasm_sayr_spectral_freeze","_wasm_sayr_percussion_physics","_wasm_sayr_set_fx_v2","_wasm_sayr_set_modulation","_wasm_sayr_set_harmonizer","_wasm_sayr_set_granular","_wasm_sayr_set_tape_echo","_wasm_sayr_set_mid_side","_wasm_sayr_set_mod_slot","_wasm_sayr_set_stage_2d","_wasm_sayr_set_micro_realism","_wasm_sayr_set_mic_preamp","_wasm_sayr_process_effect","_wasm_sayr_render"]' \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrWasmExports.cpp" \
  -o "$OUT_DIR/sayr_dsp_kernel.mjs"

echo "OK [build-wasm]: Bundle gerado em $OUT_DIR/sayr_dsp_kernel.mjs + sayr_dsp_kernel.wasm"
