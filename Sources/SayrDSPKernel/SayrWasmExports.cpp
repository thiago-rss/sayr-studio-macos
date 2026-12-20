// SayrWasmExports.cpp — Emscripten WebAssembly C-ABI entrypoints for SayrDSPKernel (Phase 4 Web/macOS Parity).
// Compile via scripts/build-wasm.sh (emcc -O3 -std=c++20).

#include "SayrDSPKernel.h"

#ifdef __EMSCRIPTEN__
#include <emscripten/emscripten.h>
#define SAYR_WASM_KEEP EMSCRIPTEN_KEEPALIVE
#else
#define SAYR_WASM_KEEP
#endif

extern "C" {

SAYR_WASM_KEEP SayrDSPKernel* wasm_sayr_create(double sampleRate) {
    return sayr_dsp_create(sampleRate);
}

SAYR_WASM_KEEP void wasm_sayr_destroy(SayrDSPKernel* k) {
    sayr_dsp_destroy(k);
}

SAYR_WASM_KEEP void wasm_sayr_pluck(SayrDSPKernel* k, double freqHz, double velocity) {
    sayr_dsp_enqueue_pluck(k, freqHz, velocity);
}

SAYR_WASM_KEEP void wasm_sayr_note_off(SayrDSPKernel* k, double freqHz) {
    sayr_dsp_enqueue_note_off(k, freqHz);
}

SAYR_WASM_KEEP void wasm_sayr_set_model(SayrDSPKernel* k, int32_t timbreId, double rishaPos, double roomAmb, double irMix) {
    sayr_dsp_set_acoustic_model(k, timbreId, rishaPos, roomAmb, irMix);
}

SAYR_WASM_KEEP void wasm_sayr_set_sustain(SayrDSPKernel* k, int32_t enabled) {
    sayr_dsp_set_sustain(k, enabled);
}

SAYR_WASM_KEEP void wasm_sayr_set_expression(SayrDSPKernel* k, double pressure, double slide) {
    sayr_dsp_set_expression(k, pressure, slide);
}

SAYR_WASM_KEEP void wasm_sayr_panic(SayrDSPKernel* k) {
    sayr_dsp_panic(k);
}

SAYR_WASM_KEEP void wasm_sayr_mpe_note_on(SayrDSPKernel* k, int32_t voiceId, double freqHz, double velocity) {
    sayr_dsp_enqueue_mpe_note_on(k, voiceId, freqHz, velocity);
}

SAYR_WASM_KEEP void wasm_sayr_mpe_note_off(SayrDSPKernel* k, int32_t voiceId) {
    sayr_dsp_enqueue_mpe_note_off(k, voiceId);
}

SAYR_WASM_KEEP void wasm_sayr_voice_pitch_bend(SayrDSPKernel* k, int32_t voiceId, double cents) {
    sayr_dsp_set_voice_pitch_bend(k, voiceId, cents);
}

SAYR_WASM_KEEP void wasm_sayr_voice_expression(SayrDSPKernel* k, int32_t voiceId, double pressure, double slide) {
    sayr_dsp_set_voice_expression(k, voiceId, pressure, slide);
}

SAYR_WASM_KEEP void wasm_sayr_spectral_freeze(SayrDSPKernel* k, int32_t enabled, double mix) {
    sayr_dsp_set_spectral_freeze(k, enabled, mix);
}

SAYR_WASM_KEEP void wasm_sayr_percussion_physics(SayrDSPKernel* k, double tension, double strikePos) {
    sayr_dsp_set_percussion_physics(k, tension, strikePos);
}

SAYR_WASM_KEEP void wasm_sayr_set_fx_v2(SayrDSPKernel* k, int32_t svfMode, double svfCutoffHz, double svfResonance, double phaserMix, double tremoloDepth, double tremoloRateHz, double springMix) {
    sayr_dsp_set_fx_rack_v2(k, svfMode, svfCutoffHz, svfResonance, phaserMix, tremoloDepth, tremoloRateHz, springMix);
}

SAYR_WASM_KEEP void wasm_sayr_set_modulation(SayrDSPKernel* k, double lfoRateHz, double lfoToFilter, double envToFilter, double tremoloStereoSpread, double duckShimmer) {
    sayr_dsp_set_modulation(k, lfoRateHz, lfoToFilter, envToFilter, tremoloStereoSpread, duckShimmer);
}

SAYR_WASM_KEEP void wasm_sayr_process_effect(SayrDSPKernel* k, const float* inL, const float* inR, float* outL, float* outR, int32_t frames, double dryWetMix) {
    sayr_dsp_process_effect(k, inL, inR, outL, outR, frames, dryWetMix);
}

SAYR_WASM_KEEP void wasm_sayr_render(SayrDSPKernel* k, float* outL, float* outR, int32_t frames) {
    sayr_dsp_render(k, outL, outR, frames);
}

} // extern "C"
