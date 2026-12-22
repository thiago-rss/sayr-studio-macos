#ifndef SAYR_OUD_RIG_KERNEL_H
#define SAYR_OUD_RIG_KERNEL_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct SayrOudRigHandle SayrOudRigHandle;

typedef struct {
    uint8_t kind;       /* 0=NoteOn, 1=NoteOff, 2=PitchBend, 3=SlideCC74, 4=Pressure */
    uint8_t channel;    /* 0-based MPE member channel (1..14 => MIDI Ch 2..15) */
    uint8_t data1;      /* MIDI note or CC74/Pressure value */
    uint8_t data2;      /* Velocity */
    uint16_t bend14;    /* 14-bit Pitch Bend (0..16383, center=8192) */
    float freqHz;
    float centsError;
} SayrOudMpeEventC;

typedef struct {
    float detectedHz;
    float confidence;
    float centsDeviation;
    float rishaVelocity;
    float spectralCentroidNorm;
    float inputPeak;
    float outputPeak;
    float dePiezoReductionDb;
    int32_t nearestQuarterTone;
    int32_t beatingSuppressed;
    int32_t activeMpeNote;
} SayrOudRigTelemetryC;

SayrOudRigHandle* sayr_oud_rig_create(double sampleRate);
void sayr_oud_rig_destroy(SayrOudRigHandle* handle);
void sayr_oud_rig_reset(SayrOudRigHandle* handle);

void sayr_oud_rig_set_input(
    SayrOudRigHandle* handle,
    float hpfHz,
    float dePiezoAmount,
    float transientSoften,
    int32_t phaseInvert,
    float phaseDelayMs
);

void sayr_oud_rig_set_body(
    SayrOudRigHandle* handle,
    int32_t bodyPreset,
    float bodyMix,
    float airGain
);

int32_t sayr_oud_rig_load_ir(
    SayrOudRigHandle* handle,
    const float* monoSamples,
    int32_t count
);

void sayr_oud_rig_set_maqam(
    SayrOudRigHandle* handle,
    int32_t rootPitchClass,
    int32_t maqamIndex
);

void sayr_oud_rig_set_scala_128(
    SayrOudRigHandle* handle,
    const double* freqTable128
);

void sayr_oud_rig_clear_scala(SayrOudRigHandle* handle);

void sayr_oud_rig_set_input_profile(
    SayrOudRigHandle* handle,
    int32_t profileIndex
);

void sayr_oud_rig_set_effects(
    SayrOudRigHandle* handle,
    int32_t harmMode,
    float harmMix,
    float sympAmount,
    float wetMix
);

void sayr_oud_rig_set_v2_fx(
    SayrOudRigHandle* handle,
    float jawariAmount,
    float jawariToneHz,
    int32_t harmVoice2Mode,
    float delayTimeMs,
    float delayFeedback,
    float delayMix,
    float shimmerAmount
);

void sayr_oud_rig_set_mpe(
    SayrOudRigHandle* handle,
    int32_t enabled,
    int32_t quantizeMode,
    float gravityAmount,
    float bendRangeSemitones,
    float gateDb
);

void sayr_oud_rig_process(
    SayrOudRigHandle* handle,
    const float* inL,
    const float* inR,
    float* outL,
    float* outR,
    int32_t numFrames
);

int32_t sayr_oud_rig_poll_mpe_events(
    SayrOudRigHandle* handle,
    SayrOudMpeEventC* outEvents,
    int32_t maxEvents
);

SayrOudRigTelemetryC sayr_oud_rig_get_telemetry(SayrOudRigHandle* handle);

#ifdef __cplusplus
}
#endif

#endif /* SAYR_OUD_RIG_KERNEL_H */
