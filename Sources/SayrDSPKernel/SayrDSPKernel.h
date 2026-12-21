#ifndef SAYR_DSP_KERNEL_H
#define SAYR_DSP_KERNEL_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct SayrDSPKernel SayrDSPKernel;

typedef enum {
    SAYR_TIMBRE_OUD = 0,
    SAYR_TIMBRE_GUITAR = 1,
    SAYR_TIMBRE_QANUN = 2,
    SAYR_TIMBRE_NEY = 3,
    SAYR_TIMBRE_BOWED = 4,
    SAYR_TIMBRE_BAGLAMA = 5,
    SAYR_TIMBRE_SANTUR = 6,
    SAYR_TIMBRE_KAMANCHEH = 7,
    SAYR_TIMBRE_TAR = 8,
    SAYR_TIMBRE_SETAR = 9,
    SAYR_TIMBRE_SAROD = 10,
    SAYR_TIMBRE_TANBUR = 11,
    SAYR_TIMBRE_DUDUK = 12,
    SAYR_TIMBRE_PERSIAN_NEY = 13,
    SAYR_TIMBRE_CONCERT_PIANO = 14,
    SAYR_TIMBRE_HARPSICHORD = 15,
    SAYR_TIMBRE_PIPE_ORGAN = 16,
    SAYR_TIMBRE_CLAVICHORD = 17,
    SAYR_TIMBRE_CELESTA = 18,
    SAYR_TIMBRE_HARMONIUM = 19,
    SAYR_TIMBRE_ACOUSTIC_BASS = 20,
    SAYR_TIMBRE_MODAL_VOICE = 21,
    SAYR_TIMBRE_ELECTRIC_BASS = 22,
    SAYR_TIMBRE_FRETLESS_BASS = 23,
    SAYR_TIMBRE_UPRIGHT_ARCO = 24,
    SAYR_TIMBRE_NYLON_GUITAR = 25,
    SAYR_TIMBRE_ELECTRIC_GUITAR = 26,
    SAYR_TIMBRE_ELECTRIC_PIANO = 27
} SayrTimbreID;

typedef enum {
    SAYR_DRONE_BOURDON = 0,
    SAYR_DRONE_TANPURA = 1,
    SAYR_DRONE_PAD = 2
} SayrDroneTimbreID;

typedef enum {
    SAYR_DRUM_REST = 0,
    SAYR_DRUM_DUM = 1,
    SAYR_DRUM_TAK = 2,
    SAYR_DRUM_KA = 3,
    SAYR_DRUM_RIQQ = 4,
    SAYR_DRUM_BENDIR = 5,
    SAYR_DRUM_DARBUKA_SLAP = 6,
    SAYR_DRUM_DAF = 7,
    SAYR_DRUM_DRUMLAB_KICK = 8,
    SAYR_DRUM_DRUMLAB_SNARE = 9,
    SAYR_DRUM_DRUMLAB_HAT = 10,
    SAYR_DRUM_OPEN_HAT = 11,
    SAYR_DRUM_RIDE = 12,
    SAYR_DRUM_CRASH = 13,
    SAYR_DRUM_TOM_LOW = 14,
    SAYR_DRUM_TOM_MID = 15,
    SAYR_DRUM_TOM_HIGH = 16,
    SAYR_DRUM_RIMSHOT = 17,
    SAYR_DRUM_CLAP = 18,
    SAYR_DRUM_CAJON_BASS = 19,
    SAYR_DRUM_CAJON_SNARE = 20,
    SAYR_DRUM_CONGA_OPEN = 21,
    SAYR_DRUM_CONGA_SLAP = 22,
    SAYR_DRUM_AGOGO_BELL = 23,
    SAYR_DRUM_SHAKER_CAXIXI = 24,
    SAYR_DRUM_SURDO_ZABUMBA = 25,
    SAYR_DRUM_TABLA_DAYAN = 26,
    SAYR_DRUM_808_SUB = 27,
    SAYR_DRUM_CLAVE_WOOD = 28
} SayrDrumKind;

typedef struct {
    int32_t activeVoices;
    float peakLevel;
    float rmsLevel;
    float cpuLoadEstimate;
    int32_t irLengthTaps;
    int32_t isCustomIR;
    float gainReductionDb;
    float lufsMomentary;
} SayrDSPTelemetry;

SayrDSPKernel* sayr_dsp_create(double sampleRate);
void sayr_dsp_destroy(SayrDSPKernel* kernel);

/* Lock-free SPSC event producers (safe to call from main/UI/MIDI thread) */
void sayr_dsp_enqueue_pluck(SayrDSPKernel* kernel, double frequencyHz, double velocity);
void sayr_dsp_enqueue_note_off(SayrDSPKernel* kernel, double frequencyHz);
void sayr_dsp_enqueue_drum(SayrDSPKernel* kernel, int32_t drumKind, double velocity);
void sayr_dsp_set_acoustic_model(SayrDSPKernel* kernel, int32_t timbreId, double rishaPosition, double roomAmbience, double irMix);
void sayr_dsp_set_drone(SayrDSPKernel* kernel, int32_t enabled, double rootHz, double volume);
void sayr_dsp_set_drone_timbre(SayrDSPKernel* kernel, int32_t droneTimbreId);
void sayr_dsp_set_sympathetic(SayrDSPKernel* kernel, double amount);
void sayr_dsp_set_sympathetic_scale(SayrDSPKernel* kernel, const double* freqsHz, int32_t count);
void sayr_dsp_set_mixer(SayrDSPKernel* kernel, double instrumentGain, double droneBusGain, double percussionGain);
void sayr_dsp_set_drum_mix(SayrDSPKernel* kernel, double dumGain, double takGain, double kaGain, double riqqGain);
void sayr_dsp_set_master_eq(SayrDSPKernel* kernel, double lowDb, double midDb, double highDb);
void sayr_dsp_set_compressor(SayrDSPKernel* kernel, double thresholdDb, double ratio, double makeupDb);
void sayr_dsp_set_fx_rack(SayrDSPKernel* kernel, double delayMix, double delayTimeMs, double delayFeedback, double chorusMix, double saturationDrive, double shimmerMix);
void sayr_dsp_set_vibrato(SayrDSPKernel* kernel, double rateHz, double depthCents);
void sayr_dsp_set_portamento(SayrDSPKernel* kernel, double glideMs);
void sayr_dsp_set_pitch_bend(SayrDSPKernel* kernel, double cents);
void sayr_dsp_set_expression(SayrDSPKernel* kernel, double pressure, double slide);
void sayr_dsp_set_articulation(SayrDSPKernel* kernel, double courseDetuneCents, int32_t exciterMode, double humanizeAmount);
void sayr_dsp_set_stereo_stage(SayrDSPKernel* kernel, double micPosition, double stereoWidth);
void sayr_dsp_set_hybrid_body(SayrDSPKernel* kernel, double pickAttackMix, double bodyModalResonance);
void sayr_dsp_set_sustain(SayrDSPKernel* kernel, int32_t enabled);
void sayr_dsp_panic(SayrDSPKernel* kernel);

/* Phase 3 & v2: External .wav Impulse Response convolution loader (up to 8192 taps via Accelerate vDSP) + 5 Curated IR Presets */
int32_t sayr_dsp_load_custom_ir(SayrDSPKernel* kernel, const float* samples, int32_t count);
int32_t sayr_dsp_load_ir_preset(SayrDSPKernel* kernel, int32_t presetId);
void sayr_dsp_reset_ir(SayrDSPKernel* kernel);

/* Phase 3 Hybrid Multi-Sample Layer (RT-safe cubic Hermite microtonal pitch-shift, transparent fallback to physics) */
int32_t sayr_dsp_load_sample_zone(SayrDSPKernel* kernel, int32_t timbreId, double rootFreqHz, double minFreqHz, double maxFreqHz, double minVel, double maxVel, double blendMix, const float* samples, int32_t sampleCount, double sampleRate);
void sayr_dsp_clear_sample_zones(SayrDSPKernel* kernel, int32_t timbreId);
int32_t sayr_dsp_get_sample_zone_count(SayrDSPKernel* kernel, int32_t timbreId);

/* Phase 6: True Per-Voice MPE, Spectral Freeze, Parametric Percussion Physics & Live Audio-Through Resonator (AUv3 aufx) */
void sayr_dsp_enqueue_mpe_note_on(SayrDSPKernel* kernel, int32_t voiceId, double frequencyHz, double velocity);
void sayr_dsp_enqueue_mpe_note_off(SayrDSPKernel* kernel, int32_t voiceId);
void sayr_dsp_set_voice_pitch_bend(SayrDSPKernel* kernel, int32_t voiceId, double cents);
void sayr_dsp_set_voice_expression(SayrDSPKernel* kernel, int32_t voiceId, double pressure, double slide);
void sayr_dsp_set_spectral_freeze(SayrDSPKernel* kernel, int32_t enabled, double mix);
void sayr_dsp_set_percussion_physics(SayrDSPKernel* kernel, double membraneTension, double strikePosition);
void sayr_dsp_process_effect(SayrDSPKernel* kernel, const float* inLeft, const float* inRight, float* outLeft, float* outRight, int32_t frameCount, double dryWetMix);

/* Phase 7B: Rack FX v2 (SVF Resonant Filter, 4-Stage Optical Phaser, Stereo Tremolo/Auto-Pan, Spring Reverb) & Modulation Engine */
void sayr_dsp_set_fx_rack_v2(SayrDSPKernel* kernel, int32_t svfMode, double svfCutoffHz, double svfResonance, double phaserMix, double tremoloDepth, double tremoloRateHz, double springMix);
void sayr_dsp_set_modulation(SayrDSPKernel* kernel, double lfoRateHz, double lfoToFilter, double envToFilter, double tremoloStereoSpread, double duckShimmer);

/* Phase 8B & 8D: Modal Harmonizer 24-TET, Granular Cloud, Magnetic Tape Echo, Mid/Side + Bass Mono, 6-Slot Mod Matrix & 2D Acoustic Stage */
void sayr_dsp_set_harmonizer(SayrDSPKernel* kernel, double mix, double voice1Cents, double voice2Cents);
void sayr_dsp_set_granular(SayrDSPKernel* kernel, double mix, double grainMs, double pitchCents, double spray);
void sayr_dsp_set_tape_echo(SayrDSPKernel* kernel, double mix, double timeMs, double feedback, double wowFlutter);
void sayr_dsp_set_mid_side(SayrDSPKernel* kernel, double width, double bassMonoHz);
void sayr_dsp_set_mod_slot(SayrDSPKernel* kernel, int32_t slotIndex, int32_t sourceId, int32_t destId, double amount);
void sayr_dsp_set_stage_2d(SayrDSPKernel* kernel, double azimuth, double distance);

/* Phase 9A & 9C: Organic Micro-Realism Transients, Mic/Preamp Modeling Stage & True Multi-Bus Render */
void sayr_dsp_set_micro_realism(SayrDSPKernel* kernel, double amount, double fretNoise, double keyRelease, double breathNoise);
void sayr_dsp_set_mic_preamp(SayrDSPKernel* kernel, int32_t profileId, double drive, double color);
void sayr_dsp_render_multibus(SayrDSPKernel* kernel, float* instLeft, float* instRight, float* percLeft, float* percRight, float* droneLeft, float* droneRight, int32_t frameCount);

/* Phase 11A: True Stereo 4-Channel Convolution (LL/LR/RL/RR via Accelerate vDSP) & Expressive Microtonal Articulation (Legato/Zahfa/Rash Tremolo) */
int32_t sayr_dsp_load_true_stereo_ir(SayrDSPKernel* kernel, const float* ll, const float* lr, const float* rl, const float* rr, int32_t count);
void sayr_dsp_set_expressive_articulation(SayrDSPKernel* kernel, int32_t legatoMode, double zahfaGlideMs, double rashTremoloRateHz, double rashTremoloDepth);
void sayr_dsp_enqueue_legato_note(SayrDSPKernel* kernel, double frequencyHz, double velocity);

/* Real-time zero-allocation audio thread render callback */
void sayr_dsp_render(SayrDSPKernel* kernel, float* outLeft, float* outRight, int32_t frameCount);
SayrDSPTelemetry sayr_dsp_get_telemetry(SayrDSPKernel* kernel);
int32_t sayr_dsp_copy_waveform(SayrDSPKernel* kernel, float* dst, int32_t maxSamples);
int32_t sayr_dsp_copy_spectrum(SayrDSPKernel* kernel, float* dst, int32_t bins);

/* Lock-free SPSC Microphone Capture Ring Buffer + Real-Time Onset Detector (zero locks on CoreAudio RT thread) */
typedef struct SayrMicRing SayrMicRing;

SayrMicRing* sayr_mic_ring_create(void);
void sayr_mic_ring_destroy(SayrMicRing* ring);
void sayr_mic_ring_reset(SayrMicRing* ring, double sampleRate, double hpfCutoffHz, int32_t hpfEnabled, int32_t channelMode);
void sayr_mic_ring_configure(SayrMicRing* ring, double sampleRate, double hpfCutoffHz, int32_t hpfEnabled, int32_t channelMode);
/* Safe to call directly on CoreAudio HAL real-time callback: zero locks, zero allocations. Returns 1 when a 512-frame hop is ready. */
int32_t sayr_mic_ring_push_rt(SayrMicRing* ring, const float* ch0, const float* ch1, int32_t frameCount);
/* Called from non-RT analysis thread to copy the latest 1536-sample window and query onset detection */
int32_t sayr_mic_ring_read_window(SayrMicRing* ring, float* outWindow, int32_t maxSamples, float* outOnsetStrength, int32_t* outIsOnset);

#ifdef __cplusplus
}
#endif

#endif /* SAYR_DSP_KERNEL_H */
