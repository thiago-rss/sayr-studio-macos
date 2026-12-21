// SayrDSPBridge.hpp — C ABI bridge (extern "C") for SayrDSPKernel.
#pragma once

namespace {
inline double finiteOr(double v, double fallback) {
    return std::isfinite(v) ? v : fallback;
}
}

extern "C" {

SayrDSPKernel* sayr_dsp_create(double sampleRate) {
    return new SayrDSPKernel(sampleRate);
}

void sayr_dsp_destroy(SayrDSPKernel* kernel) {
    delete kernel;
}

void sayr_dsp_enqueue_pluck(SayrDSPKernel* kernel, double frequencyHz, double velocity) {
    if (!kernel || !std::isfinite(frequencyHz) || frequencyHz < 20.0 || frequencyHz > 16000.0) return;
    DSPEvent ev;
    ev.type = EventType::Pluck;
    ev.d1 = frequencyHz;
    ev.d2 = finiteOr(velocity, 0.75);
    kernel->pushEvent(ev);
}

void sayr_dsp_enqueue_note_off(SayrDSPKernel* kernel, double frequencyHz) {
    if (!kernel || !std::isfinite(frequencyHz) || frequencyHz < 20.0 || frequencyHz > 16000.0) return;
    DSPEvent ev;
    ev.type = EventType::NoteOff;
    ev.d1 = frequencyHz;
    kernel->pushEvent(ev);
}

void sayr_dsp_enqueue_drum(SayrDSPKernel* kernel, int32_t drumKind, double velocity) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Drum;
    ev.iArg = drumKind;
    ev.d1 = finiteOr(velocity, 0.85);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_acoustic_model(SayrDSPKernel* kernel, int32_t timbreId, double rishaPosition, double roomAmbience, double irMix) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Model;
    ev.iArg = timbreId;
    ev.d1 = finiteOr(rishaPosition, 0.42);
    ev.d2 = finiteOr(roomAmbience, 0.24);
    ev.d3 = finiteOr(irMix, 0.55);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_drone(SayrDSPKernel* kernel, int32_t enabled, double rootHz, double volume) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Drone;
    ev.iArg = enabled;
    ev.d1 = finiteOr(rootHz, 130.81);
    ev.d2 = finiteOr(volume, 0.35);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_drone_timbre(SayrDSPKernel* kernel, int32_t droneTimbreId) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::DroneTimbre;
    ev.iArg = droneTimbreId;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_sympathetic(SayrDSPKernel* kernel, double amount) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Sympathetic;
    ev.d1 = finiteOr(amount, 0.32);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_sympathetic_scale(SayrDSPKernel* kernel, const double* freqsHz, int32_t count) {
    if (!kernel || !freqsHz || count <= 0) return;
    DSPEvent ev;
    ev.type = EventType::SympatheticScale;
    ev.d1 = finiteOr(freqsHz[0], 261.63);
    ev.d2 = finiteOr(freqsHz[std::min(1, count - 1)], 329.63);
    ev.d3 = finiteOr(freqsHz[std::min(2, count - 1)], 392.0);
    ev.d4 = finiteOr(freqsHz[std::min(3, count - 1)], 440.0);
    ev.d5 = finiteOr(freqsHz[std::min(4, count - 1)], 523.25);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_mixer(SayrDSPKernel* kernel, double instrumentGain, double droneBusGain, double percussionGain) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Mixer;
    ev.d1 = finiteOr(instrumentGain, 1.0);
    ev.d2 = finiteOr(droneBusGain, 1.0);
    ev.d3 = finiteOr(percussionGain, 1.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_drum_mix(SayrDSPKernel* kernel, double dumGain, double takGain, double kaGain, double riqqGain) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::DrumMix;
    ev.d1 = finiteOr(dumGain, 1.0);
    ev.d2 = finiteOr(takGain, 1.0);
    ev.d3 = finiteOr(kaGain, 0.9);
    ev.d4 = finiteOr(riqqGain, 0.85);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_master_eq(SayrDSPKernel* kernel, double lowDb, double midDb, double highDb) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::MasterEQ;
    ev.d1 = finiteOr(lowDb, 0.0);
    ev.d2 = finiteOr(midDb, 0.0);
    ev.d3 = finiteOr(highDb, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_compressor(SayrDSPKernel* kernel, double thresholdDb, double ratio, double makeupDb) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Compressor;
    ev.d1 = finiteOr(thresholdDb, -8.0);
    ev.d2 = finiteOr(ratio, 2.4);
    ev.d3 = finiteOr(makeupDb, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_vibrato(SayrDSPKernel* kernel, double rateHz, double depthCents) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Vibrato;
    ev.d1 = finiteOr(rateHz, 5.2);
    ev.d2 = finiteOr(depthCents, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_portamento(SayrDSPKernel* kernel, double glideMs) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Portamento;
    ev.d1 = finiteOr(glideMs, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_pitch_bend(SayrDSPKernel* kernel, double cents) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::PitchBend;
    ev.d1 = finiteOr(cents, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_expression(SayrDSPKernel* kernel, double pressure, double slide) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Expression;
    ev.d1 = finiteOr(pressure, 0.0);
    ev.d2 = finiteOr(slide, 0.5);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_articulation(SayrDSPKernel* kernel, double courseDetuneCents, int32_t exciterMode, double humanizeAmount) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Articulation;
    ev.d1 = finiteOr(courseDetuneCents, 2.2);
    ev.iArg = exciterMode;
    ev.d2 = finiteOr(humanizeAmount, 0.25);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_stereo_stage(SayrDSPKernel* kernel, double micPosition, double stereoWidth) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::StereoStage;
    ev.d1 = finiteOr(micPosition, 0.35);
    ev.d2 = finiteOr(stereoWidth, 1.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_hybrid_body(SayrDSPKernel* kernel, double pickAttackMix, double bodyModalResonance) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::HybridBody;
    ev.d1 = finiteOr(pickAttackMix, 0.32);
    ev.d2 = finiteOr(bodyModalResonance, 0.38);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_sustain(SayrDSPKernel* kernel, int32_t enabled) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Sustain;
    ev.iArg = enabled ? 1 : 0;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_fx_rack(SayrDSPKernel* kernel, double delayMix, double delayTimeMs, double delayFeedback, double chorusMix, double saturationDrive, double shimmerMix) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::FXRack;
    ev.d1 = finiteOr(delayMix, 0.0);
    ev.d2 = finiteOr(delayTimeMs, 340.0);
    ev.d3 = finiteOr(delayFeedback, 0.36);
    ev.d4 = finiteOr(chorusMix, 0.0);
    ev.d5 = finiteOr(saturationDrive, 0.0);
    ev.d6 = finiteOr(shimmerMix, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_panic(SayrDSPKernel* kernel) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Panic;
    kernel->pushEvent(ev);
}

int32_t sayr_dsp_load_custom_ir(SayrDSPKernel* kernel, const float* samples, int32_t count) {
    if (!kernel) return 0;
    return kernel->loadCustomIR(samples, count);
}

int32_t sayr_dsp_load_ir_preset(SayrDSPKernel* kernel, int32_t presetId) {
    if (!kernel) return 0;
    return kernel->loadIRPreset(presetId);
}

void sayr_dsp_reset_ir(SayrDSPKernel* kernel) {
    if (!kernel) return;
    kernel->resetIR();
}

int32_t sayr_dsp_load_sample_zone(SayrDSPKernel* kernel, int32_t timbreId, double rootFreqHz, double minFreqHz, double maxFreqHz, double minVel, double maxVel, double blendMix, const float* samples, int32_t sampleCount, double sampleRate) {
    if (!kernel) return -1;
    return kernel->hybridSampler.loadZone(timbreId, rootFreqHz, minFreqHz, maxFreqHz, minVel, maxVel, blendMix, samples, sampleCount, sampleRate);
}

void sayr_dsp_clear_sample_zones(SayrDSPKernel* kernel, int32_t timbreId) {
    if (!kernel) return;
    kernel->hybridSampler.clearZones(timbreId);
}

int32_t sayr_dsp_get_sample_zone_count(SayrDSPKernel* kernel, int32_t timbreId) {
    if (!kernel) return 0;
    return kernel->hybridSampler.zoneCountForTimbre(timbreId);
}

void sayr_dsp_enqueue_mpe_note_on(SayrDSPKernel* kernel, int32_t voiceId, double frequencyHz, double velocity) {
    if (!kernel || !std::isfinite(frequencyHz) || frequencyHz < 20.0 || frequencyHz > 16000.0) return;
    DSPEvent ev;
    ev.type = EventType::MPENoteOn;
    ev.iArg = voiceId;
    ev.d1 = frequencyHz;
    ev.d2 = finiteOr(velocity, 0.75);
    kernel->pushEvent(ev);
}

void sayr_dsp_enqueue_mpe_note_off(SayrDSPKernel* kernel, int32_t voiceId) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::MPENoteOff;
    ev.iArg = voiceId;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_voice_pitch_bend(SayrDSPKernel* kernel, int32_t voiceId, double cents) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::VoicePitchBend;
    ev.iArg = voiceId;
    ev.d1 = finiteOr(cents, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_voice_expression(SayrDSPKernel* kernel, int32_t voiceId, double pressure, double slide) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::VoiceExpression;
    ev.iArg = voiceId;
    ev.d1 = finiteOr(pressure, 0.0);
    ev.d2 = finiteOr(slide, 0.5);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_spectral_freeze(SayrDSPKernel* kernel, int32_t enabled, double mix) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::SpectralFreeze;
    ev.iArg = enabled ? 1 : 0;
    ev.d1 = finiteOr(mix, 0.45);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_percussion_physics(SayrDSPKernel* kernel, double membraneTension, double strikePosition) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::PercussionPhysics;
    ev.d1 = finiteOr(membraneTension, 1.0);
    ev.d2 = finiteOr(strikePosition, 0.35);
    kernel->pushEvent(ev);
}

void sayr_dsp_process_effect(SayrDSPKernel* kernel, const float* inLeft, const float* inRight, float* outLeft, float* outRight, int32_t frameCount, double dryWetMix) {
    if (!kernel) return;
    kernel->processEffect(inLeft, inRight, outLeft, outRight, frameCount, finiteOr(dryWetMix, 0.65));
}

void sayr_dsp_set_fx_rack_v2(SayrDSPKernel* kernel, int32_t svfMode, double svfCutoffHz, double svfResonance, double phaserMix, double tremoloDepth, double tremoloRateHz, double springMix) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::FXRackV2;
    ev.iArg = svfMode;
    ev.d1 = finiteOr(svfCutoffHz, 6200.0);
    ev.d2 = finiteOr(svfResonance, 1.1);
    ev.d3 = finiteOr(phaserMix, 0.0);
    ev.d4 = finiteOr(tremoloDepth, 0.0);
    ev.d5 = finiteOr(tremoloRateHz, 4.2);
    ev.d6 = finiteOr(springMix, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_modulation(SayrDSPKernel* kernel, double lfoRateHz, double lfoToFilter, double envToFilter, double tremoloStereoSpread, double duckShimmer) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Modulation;
    ev.d1 = finiteOr(lfoRateHz, 0.65);
    ev.d2 = finiteOr(lfoToFilter, 0.0);
    ev.d3 = finiteOr(envToFilter, 0.0);
    ev.d4 = finiteOr(tremoloStereoSpread, 0.65);
    ev.d5 = finiteOr(duckShimmer, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_harmonizer(SayrDSPKernel* kernel, double mix, double voice1Cents, double voice2Cents) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Harmonizer;
    ev.d1 = finiteOr(mix, 0.0);
    ev.d2 = finiteOr(voice1Cents, 350.0);
    ev.d3 = finiteOr(voice2Cents, 700.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_granular(SayrDSPKernel* kernel, double mix, double grainMs, double pitchCents, double spray) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Granular;
    ev.d1 = finiteOr(mix, 0.0);
    ev.d2 = finiteOr(grainMs, 140.0);
    ev.d3 = finiteOr(pitchCents, 700.0);
    ev.d4 = finiteOr(spray, 0.55);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_tape_echo(SayrDSPKernel* kernel, double mix, double timeMs, double feedback, double wowFlutter) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::TapeEcho;
    ev.d1 = finiteOr(mix, 0.0);
    ev.d2 = finiteOr(timeMs, 375.0);
    ev.d3 = finiteOr(feedback, 0.42);
    ev.d4 = finiteOr(wowFlutter, 0.28);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_mid_side(SayrDSPKernel* kernel, double width, double bassMonoHz) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::MidSide;
    ev.d1 = finiteOr(width, 1.0);
    ev.d2 = finiteOr(bassMonoHz, 120.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_mod_slot(SayrDSPKernel* kernel, int32_t slotIndex, int32_t sourceId, int32_t destId, double amount) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::ModSlot;
    ev.iArg = slotIndex;
    ev.d1 = static_cast<double>(sourceId);
    ev.d2 = static_cast<double>(destId);
    ev.d3 = finiteOr(amount, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_stage_2d(SayrDSPKernel* kernel, double azimuth, double distance) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Stage2D;
    ev.d1 = finiteOr(azimuth, 0.0);
    ev.d2 = finiteOr(distance, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_micro_realism(SayrDSPKernel* kernel, double amount, double fretNoise, double keyRelease, double breathNoise) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::MicroRealism;
    ev.d1 = finiteOr(amount, 0.0);
    ev.d2 = finiteOr(fretNoise, 0.45);
    ev.d3 = finiteOr(keyRelease, 0.40);
    ev.d4 = finiteOr(breathNoise, 0.45);
    kernel->pushEvent(ev);
}

void sayr_dsp_set_mic_preamp(SayrDSPKernel* kernel, int32_t profileId, double drive, double color) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::MicPreamp;
    ev.iArg = profileId;
    ev.d1 = finiteOr(drive, 0.0);
    ev.d2 = finiteOr(color, 0.5);
    kernel->pushEvent(ev);
}

void sayr_dsp_render_multibus(SayrDSPKernel* kernel, float* instLeft, float* instRight, float* percLeft, float* percRight, float* droneLeft, float* droneRight, int32_t frameCount) {
    if (!kernel) return;
    kernel->renderMultibus(instLeft, instRight, percLeft, percRight, droneLeft, droneRight, frameCount);
}

int32_t sayr_dsp_load_true_stereo_ir(SayrDSPKernel* kernel, const float* ll, const float* lr, const float* rl, const float* rr, int32_t count) {
    if (!kernel) return 0;
    return kernel->loadTrueStereoIR(ll, lr, rl, rr, count);
}

void sayr_dsp_set_expressive_articulation(SayrDSPKernel* kernel, int32_t legatoMode, double zahfaGlideMs, double rashTremoloRateHz, double rashTremoloDepth) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::ExpressiveArticulation;
    ev.iArg = legatoMode ? 1 : 0;
    ev.d1 = finiteOr(zahfaGlideMs, 45.0);
    ev.d2 = finiteOr(rashTremoloRateHz, 10.5);
    ev.d3 = finiteOr(rashTremoloDepth, 0.0);
    kernel->pushEvent(ev);
}

void sayr_dsp_enqueue_legato_note(SayrDSPKernel* kernel, double frequencyHz, double velocity) {
    if (!kernel || !std::isfinite(frequencyHz) || frequencyHz < 20.0 || frequencyHz > 16000.0) return;
    DSPEvent ev;
    ev.type = EventType::LegatoNote;
    ev.d1 = frequencyHz;
    ev.d2 = finiteOr(velocity, 0.72);
    kernel->pushEvent(ev);
}

void sayr_dsp_render(SayrDSPKernel* kernel, float* outLeft, float* outRight, int32_t frameCount) {
    if (!kernel) return;
    kernel->render(outLeft, outRight, frameCount);
}

SayrDSPTelemetry sayr_dsp_get_telemetry(SayrDSPKernel* kernel) {
    SayrDSPTelemetry t{};
    if (!kernel) return t;
    t.activeVoices = kernel->telemetryVoices.load(std::memory_order_relaxed);
    t.peakLevel = kernel->telemetryPeak.load(std::memory_order_relaxed);
    t.rmsLevel = kernel->telemetryRms.load(std::memory_order_relaxed);
    t.cpuLoadEstimate = kernel->telemetryCpu.load(std::memory_order_relaxed);
    const bool custom = kernel->useCustomIR.load(std::memory_order_acquire);
    t.irLengthTaps = custom ? kernel->customIRLength.load(std::memory_order_acquire) : kBuiltInIRLength;
    t.isCustomIR = custom ? 1 : 0;
    t.gainReductionDb = kernel->telemetryGainReductionDb.load(std::memory_order_relaxed);
    t.lufsMomentary = kernel->telemetryLufs.load(std::memory_order_relaxed);
    return t;
}

int32_t sayr_dsp_copy_waveform(SayrDSPKernel* kernel, float* dst, int32_t maxSamples) {
    if (!kernel) return 0;
    return kernel->copyWaveform(dst, maxSamples);
}

int32_t sayr_dsp_copy_spectrum(SayrDSPKernel* kernel, float* dst, int32_t bins) {
    if (!kernel) return 0;
    return kernel->copySpectrum(dst, bins);
}

} // extern "C"

