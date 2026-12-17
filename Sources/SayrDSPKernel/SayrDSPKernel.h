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
    SAYR_TIMBRE_QANUN = 2
} SayrTimbreID;

typedef enum {
    SAYR_DRUM_REST = 0,
    SAYR_DRUM_DUM = 1,
    SAYR_DRUM_TAK = 2,
    SAYR_DRUM_KA = 3,
    SAYR_DRUM_RIQQ = 4
} SayrDrumKind;

typedef struct {
    int32_t activeVoices;
    float peakLevel;
    float cpuLoadEstimate;
    int32_t irLengthTaps;
} SayrDSPTelemetry;

SayrDSPKernel* sayr_dsp_create(double sampleRate);
void sayr_dsp_destroy(SayrDSPKernel* kernel);

/* Lock-free SPSC event producers (safe to call from main/UI/MIDI thread) */
void sayr_dsp_enqueue_pluck(SayrDSPKernel* kernel, double frequencyHz, double velocity);
void sayr_dsp_enqueue_drum(SayrDSPKernel* kernel, int32_t drumKind, double velocity);
void sayr_dsp_set_acoustic_model(SayrDSPKernel* kernel, int32_t timbreId, double rishaPosition, double roomAmbience, double irMix);
void sayr_dsp_set_drone(SayrDSPKernel* kernel, int32_t enabled, double rootHz, double volume);
void sayr_dsp_panic(SayrDSPKernel* kernel);

/* Real-time zero-allocation audio thread render callback */
void sayr_dsp_render(SayrDSPKernel* kernel, float* outLeft, float* outRight, int32_t frameCount);
SayrDSPTelemetry sayr_dsp_get_telemetry(SayrDSPKernel* kernel);

#ifdef __cplusplus
}
#endif

#endif /* SAYR_DSP_KERNEL_H */
