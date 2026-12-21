// SayrDSPCommon.hpp — Shared constants, headers, and lock-free event types for SayrDSPKernel.
#pragma once

#include "SayrDSPKernel.h"

#ifdef __APPLE__
#include <Accelerate/Accelerate.h>
#endif
#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <vector>

namespace {

constexpr double kTwoPi = 6.28318530717958647692;
constexpr int kMaxVoices = 24;
constexpr int kMaxDrums = 32;
constexpr int kMaxDelaySamples = 2048;
constexpr int kBuiltInIRLength = 512;
constexpr int kBuiltInIRSlots = 8;
constexpr int kMaxIRLength = 8192;
constexpr int kMaxBlockFrames = 2048;
constexpr int kScopeSize = 256;
constexpr uint32_t kEventQueueSize = 256; // power of 2
constexpr double kTruePeakCeiling = 0.8912509381337456; // -1.0 dBTP linear ceiling

enum class EventType : uint8_t {
    Pluck = 1,
    Drum = 2,
    Model = 3,
    Drone = 4,
    Panic = 5,
    Mixer = 6,
    DrumMix = 7,
    MasterEQ = 8,
    DroneTimbre = 9,
    Sympathetic = 10,
    PitchBend = 11,
    Expression = 12,
    Articulation = 13,
    StereoStage = 14,
    Vibrato = 15,
    Portamento = 16,
    Compressor = 17,
    SympatheticScale = 18,
    HybridBody = 19,
    Sustain = 20,
    NoteOff = 21,
    FXRack = 22,
    MPENoteOn = 23,
    MPENoteOff = 24,
    VoicePitchBend = 25,
    VoiceExpression = 26,
    SpectralFreeze = 27,
    PercussionPhysics = 28,
    FXRackV2 = 29,
    Modulation = 30,
    Harmonizer = 31,
    Granular = 32,
    TapeEcho = 33,
    MidSide = 34,
    ModSlot = 35,
    Stage2D = 36,
    MicroRealism = 37,
    MicPreamp = 38,
    ExpressiveArticulation = 39,
    LegatoNote = 40
};

struct DSPEvent {
    EventType type = EventType::Panic;
    int32_t iArg = 0;
    double d1 = 0.0;
    double d2 = 0.0;
    double d3 = 0.0;
    double d4 = 0.0;
    double d5 = 0.0;
    double d6 = 0.0;
};

} // namespace
