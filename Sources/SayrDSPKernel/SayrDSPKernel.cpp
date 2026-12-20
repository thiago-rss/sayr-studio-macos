#include "SayrDSPKernel.h"

#include <Accelerate/Accelerate.h>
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
constexpr int kBuiltInIRLength = 192;
constexpr int kMaxIRLength = 8192;
constexpr int kMaxBlockFrames = 2048;
constexpr int kScopeSize = 256;
constexpr uint32_t kEventQueueSize = 256; // power of 2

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
    FXRack = 22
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

struct KSStringVoice {
    std::array<float, kMaxDelaySamples> buf{};
    int bufLen = 64;
    double delayLength = 64.0;
    int writeIdx = 0;
    double lpState = 0.0;
    double damping = 0.44;
    double decayFeedback = 0.9945;
    double gain = 0.42;
    int ageSamples = 0;
    int maxSamples = 96000;
    bool active = false;
    bool released = false;
    bool sustainLatched = false;
    double releaseGain = 1.0;

    // Expressive modal / bowed voice mode (Ney & Bowed) + v23.0 Portamento Glide
    int timbreMode = SAYR_TIMBRE_OUD;
    double freqHz = 220.0;
    double sampleRate = 48000.0;
    double velocity = 0.85;
    double phase = 0.0;
    double vibPhase = 0.0;
    double breathLP = 0.0;
    double rishaBrightness = 0.45;
    double glideRatio = 1.0;
    double glideCoeff = 1.0;
    float panL = 0.707f;
    float panR = 0.707f;

    void setPan(double pan) {
        const double p = std::clamp(pan, -0.75, 0.75);
        const double angle = (p + 1.0) * 0.25 * 3.14159265358979323846;
        panL = static_cast<float>(std::cos(angle));
        panR = static_cast<float>(std::sin(angle));
    }

    void trigger(double fHz, double sr, double vel, int timbreId, double rishaPos, double panOffset, uint64_t& rng, int exciterMode = 0, double prevFreqHz = 0.0, double glideMs = 0.0) {
        const double clamped = std::clamp(fHz, 28.0, 3600.0);
        freqHz = clamped;
        sampleRate = sr;
        velocity = vel;
        timbreMode = timbreId;
        rishaBrightness = std::clamp(rishaPos + (vel - 0.72) * 0.24, 0.05, 1.0);
        ageSamples = 0;
        phase = 0.0;
        vibPhase = 0.0;
        breathLP = 0.0;
        released = false;
        sustainLatched = false;
        releaseGain = 1.0;
        if (glideMs > 1.0 && prevFreqHz > 25.0 && std::abs(prevFreqHz - clamped) > 0.5) {
            glideRatio = std::clamp(prevFreqHz / clamped, 0.5, 2.0);
            const double tauSamples = std::max(16.0, (glideMs * 0.001) * sr * 0.35);
            glideCoeff = 1.0 - std::exp(-1.0 / tauSamples);
        } else {
            glideRatio = 1.0;
            glideCoeff = 1.0;
        }
        active = true;

        const double pitchNorm = std::clamp((std::log2(clamped / 220.0)) * 0.14, -0.28, 0.28);
        setPan(pitchNorm + panOffset);

        if (timbreId == SAYR_TIMBRE_NEY || timbreId == SAYR_TIMBRE_DUDUK || timbreId == SAYR_TIMBRE_PERSIAN_NEY) {
            gain = (timbreId == SAYR_TIMBRE_DUDUK) ? 0.48 : 0.46;
            maxSamples = static_cast<int>(sr * (timbreId == SAYR_TIMBRE_DUDUK ? 3.2 : 2.8));
            return;
        }
        if (timbreId == SAYR_TIMBRE_BOWED || timbreId == SAYR_TIMBRE_KAMANCHEH || timbreId == SAYR_TIMBRE_UPRIGHT_ARCO) {
            gain = (timbreId == SAYR_TIMBRE_UPRIGHT_ARCO) ? 0.50 : ((timbreId == SAYR_TIMBRE_KAMANCHEH) ? 0.45 : 0.44);
            maxSamples = static_cast<int>(sr * (timbreId == SAYR_TIMBRE_UPRIGHT_ARCO ? 3.4 : 2.9));
            return;
        }
        if (timbreId == SAYR_TIMBRE_CONCERT_PIANO || timbreId == SAYR_TIMBRE_HARPSICHORD || timbreId == SAYR_TIMBRE_CLAVICHORD || timbreId == SAYR_TIMBRE_ACOUSTIC_BASS || timbreId == SAYR_TIMBRE_ELECTRIC_BASS || timbreId == SAYR_TIMBRE_FRETLESS_BASS) {
            if (timbreId == SAYR_TIMBRE_CONCERT_PIANO) {
                gain = 0.50;
                maxSamples = static_cast<int>(sr * 4.5);
            } else if (timbreId == SAYR_TIMBRE_HARPSICHORD) {
                gain = 0.44;
                maxSamples = static_cast<int>(sr * 2.8);
            } else if (timbreId == SAYR_TIMBRE_CLAVICHORD) {
                gain = 0.46;
                maxSamples = static_cast<int>(sr * 2.4);
            } else if (timbreId == SAYR_TIMBRE_ELECTRIC_BASS) {
                gain = 0.56;
                maxSamples = static_cast<int>(sr * 3.8);
            } else if (timbreId == SAYR_TIMBRE_FRETLESS_BASS) {
                gain = 0.56;
                maxSamples = static_cast<int>(sr * 4.0);
            } else {
                gain = 0.58;
                maxSamples = static_cast<int>(sr * 3.6);
            }
            return;
        }
        if (timbreId == SAYR_TIMBRE_PIPE_ORGAN || timbreId == SAYR_TIMBRE_CELESTA || timbreId == SAYR_TIMBRE_HARMONIUM || timbreId == SAYR_TIMBRE_MODAL_VOICE) {
            gain = (timbreId == SAYR_TIMBRE_CELESTA) ? 0.48 : (timbreId == SAYR_TIMBRE_MODAL_VOICE ? 0.48 : (timbreId == SAYR_TIMBRE_HARMONIUM ? 0.45 : 0.44));
            maxSamples = static_cast<int>(sr * (timbreId == SAYR_TIMBRE_PIPE_ORGAN ? 3.8 : (timbreId == SAYR_TIMBRE_HARMONIUM ? 3.4 : (timbreId == SAYR_TIMBRE_MODAL_VOICE ? 3.3 : 3.2))));
            return;
        }

        const double exactDelay = std::clamp((sr / clamped) - 0.5, 8.0, static_cast<double>(kMaxDelaySamples - 4));
        bufLen = std::min(kMaxDelaySamples, static_cast<int>(std::ceil(exactDelay)) + 4);
        delayLength = exactDelay;
        writeIdx = 0;
        lpState = 0.0;

        const double pickFrac = 0.08 + (1.0 - rishaBrightness) * 0.40;
        const int combOffset = std::max(1, static_cast<int>(exactDelay * pickFrac));
        double excSmooth = 0.46;
        switch (timbreId) {
            case SAYR_TIMBRE_HARPSICHORD: excSmooth = 0.11; break;
            case SAYR_TIMBRE_QANUN:
            case SAYR_TIMBRE_SANTUR: excSmooth = 0.16; break;
            case SAYR_TIMBRE_TANBUR: excSmooth = 0.17; break;
            case SAYR_TIMBRE_CLAVICHORD: excSmooth = 0.18; break;
            case SAYR_TIMBRE_TAR: excSmooth = 0.19; break;
            case SAYR_TIMBRE_BAGLAMA: excSmooth = 0.22; break;
            case SAYR_TIMBRE_SETAR: excSmooth = 0.28; break;
            case SAYR_TIMBRE_SAROD: excSmooth = 0.32; break;
            case SAYR_TIMBRE_GUITAR: excSmooth = 0.35; break;
            case SAYR_TIMBRE_CONCERT_PIANO: excSmooth = 0.52; break;
            case SAYR_TIMBRE_ACOUSTIC_BASS: excSmooth = 0.68; break;
            default: excSmooth = 0.46; break;
        }
        if (exciterMode == 1) excSmooth = std::max(0.08, excSmooth - 0.14);
        else if (exciterMode == 2) excSmooth = std::min(0.82, excSmooth + 0.22);
        else if (exciterMode == 3) excSmooth = std::min(0.88, excSmooth + 0.28);
        excSmooth = std::clamp(excSmooth - (vel - 0.70) * 0.14, 0.06, 0.88);

        std::array<float, kMaxDelaySamples> raw{};
        double smooth = 0.0;
        for (int i = 0; i < bufLen; ++i) {
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            smooth = smooth * excSmooth + white * (1.0 - excSmooth);
            double sample = smooth;
            const double normPos = static_cast<double>(i) / std::max(8.0, exactDelay);
            if (timbreId == SAYR_TIMBRE_BAGLAMA || timbreId == SAYR_TIMBRE_TANBUR) {
                const double harm = (timbreId == SAYR_TIMBRE_TANBUR) ? 0.26 : 0.22;
                sample += harm * std::sin(kTwoPi * 3.0 * normPos);
            } else if (timbreId == SAYR_TIMBRE_TAR) {
                const double skin = std::exp(-static_cast<double>(i) / std::max(5.0, exactDelay * 0.22));
                sample = sample * 0.80 + 0.34 * skin * std::sin(kTwoPi * 2.5 * normPos);
            } else if (timbreId == SAYR_TIMBRE_SANTUR) {
                const double hammer = std::exp(-static_cast<double>(i) / std::max(6.0, exactDelay * 0.25));
                sample = sample * 0.72 + 0.45 * hammer * std::sin(kTwoPi * 2.0 * normPos);
            } else if (timbreId == SAYR_TIMBRE_SAROD) {
                sample = sample * 0.78 + 0.28 * std::sin(kTwoPi * 1.0 * normPos);
            } else if (timbreId == SAYR_TIMBRE_CONCERT_PIANO) {
                const double feltEnv = std::exp(-static_cast<double>(i) / std::max(10.0, exactDelay * 0.42));
                const double hammerCore = 0.50 * std::sin(kTwoPi * normPos)
                    + 0.24 * std::sin(kTwoPi * 2.0 * normPos)
                    + (0.10 + 0.10 * vel) * std::sin(kTwoPi * 3.0 * normPos);
                sample = sample * (0.48 + 0.24 * vel) + hammerCore * (0.62 + 0.28 * feltEnv);
            } else if (timbreId == SAYR_TIMBRE_HARPSICHORD) {
                const double quill = std::exp(-static_cast<double>(i) / std::max(4.0, exactDelay * 0.16));
                sample = sample * 0.74
                    + 0.24 * std::sin(kTwoPi * 2.0 * normPos)
                    + 0.18 * std::sin(kTwoPi * 3.0 * normPos)
                    + 0.14 * quill * std::sin(kTwoPi * 4.0 * normPos);
            } else if (timbreId == SAYR_TIMBRE_CLAVICHORD) {
                const double tangent = std::exp(-static_cast<double>(i) / std::max(5.0, exactDelay * 0.20));
                sample = sample * 0.68
                    + 0.26 * std::sin(kTwoPi * normPos)
                    + 0.22 * tangent * std::sin(kTwoPi * 2.0 * normPos)
                    + 0.12 * std::sin(kTwoPi * 3.0 * normPos);
            } else if (timbreId == SAYR_TIMBRE_ACOUSTIC_BASS) {
                const double thumb = std::exp(-static_cast<double>(i) / std::max(12.0, exactDelay * 0.48));
                sample = sample * 0.42 + (0.64 * std::sin(kTwoPi * normPos) + 0.20 * std::sin(kTwoPi * 2.0 * normPos)) * (0.68 + 0.32 * thumb);
            }
            raw[i] = static_cast<float>(sample);
        }

        for (int i = 0; i < bufLen; ++i) {
            const float delayed = (i >= combOffset) ? raw[i - combOffset] : 0.0f;
            const float combMix = (timbreId == SAYR_TIMBRE_CONCERT_PIANO) ? 0.34f : ((timbreId == SAYR_TIMBRE_HARPSICHORD) ? 0.78f : 0.68f);
            buf[i] = static_cast<float>((raw[i] - delayed * combMix) * vel);
        }

        switch (timbreId) {
            case SAYR_TIMBRE_CONCERT_PIANO:
                damping = 0.24; decayFeedback = 0.9982; gain = 0.42; maxSamples = static_cast<int>(sr * 4.4); break;
            case SAYR_TIMBRE_HARPSICHORD:
                damping = 0.15; decayFeedback = 0.9966; gain = 0.37; maxSamples = static_cast<int>(sr * 3.1); break;
            case SAYR_TIMBRE_CLAVICHORD:
                damping = 0.22; decayFeedback = 0.9958; gain = 0.39; maxSamples = static_cast<int>(sr * 2.5); break;
            case SAYR_TIMBRE_SANTUR:
                damping = 0.16; decayFeedback = 0.9974; gain = 0.36; maxSamples = static_cast<int>(sr * 3.6); break;
            case SAYR_TIMBRE_SAROD:
                damping = 0.20; decayFeedback = 0.9978; gain = 0.42; maxSamples = static_cast<int>(sr * 3.8); break;
            case SAYR_TIMBRE_TANBUR:
                damping = 0.19; decayFeedback = 0.9975; gain = 0.38; maxSamples = static_cast<int>(sr * 3.6); break;
            case SAYR_TIMBRE_TAR:
                damping = 0.25; decayFeedback = 0.9958; gain = 0.41; maxSamples = static_cast<int>(sr * 2.7); break;
            case SAYR_TIMBRE_SETAR:
                damping = 0.28; decayFeedback = 0.9964; gain = 0.39; maxSamples = static_cast<int>(sr * 3.0); break;
            case SAYR_TIMBRE_BAGLAMA:
                damping = 0.26; decayFeedback = 0.9962; gain = 0.40; maxSamples = static_cast<int>(sr * 2.9); break;
            case SAYR_TIMBRE_QANUN:
                damping = 0.24; decayFeedback = 0.9968; gain = 0.38; maxSamples = static_cast<int>(sr * 3.2); break;
            case SAYR_TIMBRE_ACOUSTIC_BASS:
                damping = 0.56; decayFeedback = 0.9974; gain = 0.50; maxSamples = static_cast<int>(sr * 3.6); break;
            case SAYR_TIMBRE_GUITAR:
                damping = 0.38; decayFeedback = 0.9960; gain = 0.44; maxSamples = static_cast<int>(sr * 2.6); break;
            default:
                damping = 0.46; decayFeedback = 0.9946; gain = 0.44; maxSamples = static_cast<int>(sr * 2.6); break;
        }
    }

    inline float nextSample(uint64_t& rng, double pitchRatio, double exprPressure, double exprSlide, bool sustainHeld = false) {
        if (!active) return 0.0f;
        if (released && !sustainHeld) {
            const double relSec = (timbreMode == SAYR_TIMBRE_PIPE_ORGAN || timbreMode == SAYR_TIMBRE_HARMONIUM) ? 0.14 : 0.22;
            const double relCoeff = std::exp(-1.0 / std::max(64.0, sampleRate * relSec));
            releaseGain *= relCoeff;
            if (releaseGain < 0.0005) {
                active = false;
                return 0.0f;
            }
        }
        const float raw = nextSampleCore(rng, pitchRatio, exprPressure, exprSlide, sustainHeld);
        return static_cast<float>(raw * releaseGain);
    }

    inline float nextSampleCore(uint64_t& rng, double pitchRatio, double exprPressure, double exprSlide, bool sustainHeld) {
        const double invSr = 1.0 / sampleRate;
        if (glideCoeff < 0.9999) {
            glideRatio += (1.0 - glideRatio) * glideCoeff;
        }
        const double clampedRatio = std::clamp(pitchRatio * glideRatio, 0.25, 4.0);
        const double effBright = std::clamp(rishaBrightness * (0.70 + 0.60 * exprSlide), 0.05, 1.0);
        const double exprGain = 1.0 + exprPressure * 0.35;
        const int effMaxSamples = sustainHeld ? static_cast<int>(maxSamples * 2.8) : maxSamples;
        const double susDecayMult = sustainHeld ? 0.34 : 1.0;

        if (timbreMode == SAYR_TIMBRE_NEY || timbreMode == SAYR_TIMBRE_DUDUK || timbreMode == SAYR_TIMBRE_PERSIAN_NEY) {
            const bool isDuduk = (timbreMode == SAYR_TIMBRE_DUDUK);
            const bool isPersian = (timbreMode == SAYR_TIMBRE_PERSIAN_NEY);
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / (isDuduk ? 0.14 : (isPersian ? 0.075 : 0.085)));
            const double pressureSustain = std::clamp(exprPressure, 0.0, 1.0);
            const double slideBloom = std::clamp(exprSlide, 0.0, 1.0);
            const double decayRate = ((isDuduk ? 1.15 : (isPersian ? 1.55 : 1.65)) - pressureSustain * 0.65) * susDecayMult;
            const double decay = std::exp(-std::max(0.0, t - 0.12) * std::max(0.10, decayRate));
            // Frente 1: Continuous MPE breath sustain while pressure is held
            const double effEnvDecay = released ? decay : std::max(decay, pressureSustain * 0.88);
            const double env = attack * effEnvDecay;

            // Organic vibrato modulated by aftertouch pressure
            const double vibRate = isDuduk ? 4.8 : (isPersian ? 5.7 : 5.2);
            const double vibBase = isDuduk ? 0.0072 : (isPersian ? 0.0105 : 0.0085);
            const double vibDepth = (std::clamp((t - 0.15) * 1.4, 0.0, 1.0) * vibBase) + pressureSustain * 0.007;
            vibPhase += kTwoPi * vibRate * invSr;
            const double instFreq = freqHz * clampedRatio * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            // Breath / reed excitation with continuous harmonic bloom
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * (isDuduk ? 0.84 : (isPersian ? 0.64 : 0.72)) + white * (isDuduk ? 0.16 : (isPersian ? 0.36 : 0.28));
            const double bloomH2 = pressureSustain * (0.14 + 0.12 * slideBloom);
            const double bloomH3 = pressureSustain * (0.08 + 0.09 * slideBloom);
            const double airTurb = breathLP * (pressureSustain * 0.10 + slideBloom * 0.06);

            double tone = 0.0;
            if (isDuduk) {
                // Apricot-wood double reed: warm fundamental + strong mellow 2nd/3rd/5th reed cluster
                const double reedBuzz = (0.045 + 0.04 * effBright) * breathLP + airTurb * 0.6;
                tone = 0.64 * std::sin(phase)
                    + (0.30 + 0.10 * effBright + bloomH2) * std::sin(phase * 2.0 + 0.15)
                    + (0.22 + 0.08 * effBright + bloomH3) * std::sin(phase * 3.0)
                    + 0.10 * std::sin(phase * 4.0)
                    + 0.07 * std::sin(phase * 5.0)
                    + reedBuzz;
            } else if (isPersian) {
                // Interdental Ney-e Haft-Band: richer airy chiff + overblow 2nd/3rd shimmer
                const double breathAmt = (0.20 + 0.22 * effBright) * (0.50 + 0.50 * std::exp(-t * 4.8));
                tone = 0.58 * std::sin(phase)
                    + (0.28 + 0.16 * effBright + bloomH2) * std::sin(phase * 2.0 + 0.4)
                    + (0.14 + 0.08 * effBright + bloomH3) * std::sin(phase * 3.0)
                    + breathLP * breathAmt + airTurb;
            } else {
                const double breathAmt = (0.14 + 0.18 * effBright) * (0.45 + 0.55 * std::exp(-t * 5.5));
                tone = 0.68 * std::sin(phase)
                    + (0.20 + 0.12 * effBright + bloomH2) * std::sin(phase * 2.0 + 0.3)
                    + (0.08 + bloomH3) * std::sin(phase * 3.0)
                    + breathLP * breathAmt + airTurb;
            }

            const double chiffTransient = breathLP * (0.14 + 0.16 * velocity) * std::exp(-t * 42.0);
            tone += chiffTransient;

            ++ageSamples;
            if ((ageSamples > effMaxSamples && (released || pressureSustain < 0.15)) || effEnvDecay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_BOWED || timbreMode == SAYR_TIMBRE_KAMANCHEH || timbreMode == SAYR_TIMBRE_UPRIGHT_ARCO) {
            const bool isKam = (timbreMode == SAYR_TIMBRE_KAMANCHEH);
            const bool isUprightArco = (timbreMode == SAYR_TIMBRE_UPRIGHT_ARCO);
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / (isUprightArco ? 0.16 : (isKam ? 0.075 : 0.13)));
            const double pressureSustain = std::clamp(exprPressure, 0.0, 1.0);
            const double slideBloom = std::clamp(exprSlide, 0.0, 1.0);
            const double baseDecay = isUprightArco ? 1.05 : (isKam ? 1.55 : 1.35);
            const double decay = std::exp(-std::max(0.0, t - 0.12) * std::max(0.10, (baseDecay - pressureSustain * 0.65) * susDecayMult));
            // Frente 1: Continuous MPE bow sustain & harmonic bloom while bow pressure is held
            const double effEnvDecay = released ? decay : std::max(decay, pressureSustain * 0.90);
            const double env = attack * effEnvDecay;

            const double vibRate = isUprightArco ? 4.2 : (isKam ? 6.1 : 5.0);
            const double vibDepth = (std::clamp((t - 0.18) * 1.4, 0.0, 1.0) * (isUprightArco ? 0.0048 : (isKam ? 0.0095 : 0.0068))) + pressureSustain * 0.006;
            vibPhase += kTwoPi * vibRate * invSr;
            const double instFreq = freqHz * clampedRatio * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double bright = std::clamp((isUprightArco ? 0.28 : 0.35) + (isUprightArco ? 0.48 : 0.65) * effBright + pressureSustain * 0.20, 0.10, 1.20);
            const double bowBloom = 1.0 + pressureSustain * (0.28 + 0.25 * slideBloom);
            const double s1 = std::sin(phase) * (isUprightArco ? 1.18 : (isKam ? 0.82 : 1.0));
            const double s2 = std::sin(phase * 2.0) * ((isUprightArco ? 0.46 : (isKam ? 0.56 : 0.48)) * bright);
            const double s3 = std::sin(phase * 3.0) * ((isUprightArco ? 0.24 : (isKam ? 0.46 : 0.28)) * bright * bowBloom);
            const double s4 = std::sin(phase * 4.0) * ((isUprightArco ? 0.12 : (isKam ? 0.30 : 0.16)) * bright * bowBloom);
            const double s5 = std::sin(phase * 5.0) * ((isUprightArco ? 0.06 : (isKam ? 0.15 : 0.09)) * bright * bowBloom);

            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * (isUprightArco ? 0.86 : (isKam ? 0.72 : 0.80)) + white * (isUprightArco ? 0.14 : (isKam ? 0.28 : 0.20));
            const double rosinBite = 1.0 + pressureSustain * 0.55 + slideBloom * 0.35;
            const double rosin = breathLP * ((isUprightArco ? 0.055 : (isKam ? 0.075 : 0.045)) + 0.045 * bright) * attack * rosinBite;

            const double tone = (s1 + s2 + s3 + s4 + s5) * 0.50 + rosin;

            ++ageSamples;
            if ((ageSamples > effMaxSamples && (released || pressureSustain < 0.15)) || effEnvDecay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_CONCERT_PIANO) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0045);
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);
            vibPhase = std::fmod(vibPhase + kTwoPi * (instFreq * 1.00085) * invSr, kTwoPi);

            const double nyq = sampleRate * 0.44;
            const double bright = 0.38 + 0.62 * effBright;
            const double stiffness = 0.00032 * std::pow(std::clamp(instFreq / 261.63, 0.4, 4.0), 1.15);
            double sum = 0.0;
            const double amps[7] = { 1.00, 0.56, 0.34 * bright, 0.20 * bright, 0.12 * bright, 0.075 * bright, 0.045 * bright };
            for (int k = 1; k <= 7; ++k) {
                const double fk = instFreq * static_cast<double>(k) * std::sqrt(1.0 + stiffness * k * k);
                if (fk >= nyq) break;
                const double dec = std::exp(-t * (0.58 + 0.46 * std::pow(static_cast<double>(k), 1.32)) * susDecayMult);
                const double ph = (k <= 3) ? (phase * k) : (vibPhase * k + 0.22 * k);
                const double unison = (k <= 2) ? (0.70 * std::sin(phase * k) + 0.30 * std::sin(vibPhase * k)) : std::sin(ph);
                sum += amps[k - 1] * dec * unison;
            }
            // Felt hammer thump (warm low-mid transient in first 12ms)
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.86 + white * 0.14;
            const double hammer = breathLP * 0.22 * std::exp(-t * 145.0);
            const double tone = sum * 0.52 + hammer;

            ++ageSamples;
            if (ageSamples > effMaxSamples || std::exp(-t * 0.58 * susDecayMult) < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_HARPSICHORD) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0022);
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);
            vibPhase = std::fmod(vibPhase + kTwoPi * (instFreq * 2.0011) * invSr, kTwoPi);

            const double nyq = sampleRate * 0.44;
            const double bright = 0.55 + 0.45 * effBright;
            double sum = 0.0;
            // 8' + coupled 4' choir with strong baroque upper harmonics & nasal comb weighting
            const double hWeights[10] = { 0.46, 0.68, 0.52, 0.48, 0.34, 0.28, 0.20, 0.16, 0.11, 0.08 };
            for (int k = 1; k <= 10; ++k) {
                if (instFreq * k >= nyq) break;
                const double dec = std::exp(-t * (1.25 + 0.38 * k) * susDecayMult);
                sum += hWeights[k - 1] * (k > 2 ? bright : 1.0) * dec * std::sin(phase * k + 0.18 * k);
            }
            // 4' octave shimmer + crisp quill transient
            const double choir4 = (instFreq * 2.0 < nyq) ? (0.28 * std::exp(-t * 2.0 * susDecayMult) * std::sin(vibPhase)) : 0.0;
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.35 + white * 0.65;
            const double quill = (white - breathLP) * 0.24 * std::exp(-t * 220.0);
            const double tone = (sum + choir4) * 0.40 + quill;

            ++ageSamples;
            if (ageSamples > effMaxSamples || std::exp(-t * 1.25 * susDecayMult) < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_CLAVICHORD) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0035);
            // Subtle brass-tangent Bebung pitch bloom on strike
            const double bebung = 1.0 + 0.0075 * std::exp(-t * 16.0);
            const double instFreq = freqHz * clampedRatio * bebung;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double nyq = sampleRate * 0.44;
            const double bright = 0.45 + 0.55 * effBright;
            double sum = 0.0;
            const double w[7] = { 0.62, 0.52, 0.38, 0.24, 0.19, 0.13, 0.08 };
            for (int k = 1; k <= 7; ++k) {
                if (instFreq * k >= nyq) break;
                const double dec = std::exp(-t * (1.75 + 0.55 * k) * susDecayMult);
                sum += w[k - 1] * (k > 2 ? bright : 1.0) * dec * std::sin(phase * k + 0.25 * k);
            }
            const double tangentPing = 0.16 * std::exp(-t * 85.0) * std::sin(phase * 3.17);
            const double tone = sum * 0.46 + tangentPing;

            ++ageSamples;
            if (ageSamples > effMaxSamples || std::exp(-t * 1.75 * susDecayMult) < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_ACOUSTIC_BASS) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.011);
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double e1 = std::exp(-t * 0.92 * susDecayMult);
            const double e2 = std::exp(-t * 2.15 * susDecayMult);
            const double e3 = std::exp(-t * 4.40 * susDecayMult);
            const double e4 = std::exp(-t * 8.20 * susDecayMult);
            const double bright = 0.25 + 0.50 * effBright;
            const double bodyThump = 0.26 * std::exp(-t * 36.0) * std::sin(phase * 1.04);
            const double tone = (0.86 * e1 * std::sin(phase)
                + 0.36 * e2 * std::sin(phase * 2.0)
                + 0.15 * bright * e3 * std::sin(phase * 3.0)
                + 0.06 * bright * e4 * std::sin(phase * 4.0)
                + bodyThump) * 0.68;

            ++ageSamples;
            if (ageSamples > effMaxSamples || e1 < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_ELECTRIC_BASS) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0055);
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double e1 = std::exp(-t * 0.68 * susDecayMult);
            const double e2 = std::exp(-t * 1.45 * susDecayMult);
            const double e3 = std::exp(-t * 2.95 * susDecayMult);
            const double e4 = std::exp(-t * 5.60 * susDecayMult);
            const double e5 = std::exp(-t * 9.80 * susDecayMult);
            const double bright = 0.30 + 0.75 * effBright;
            // Magnetic pickup comb coloration + finger/pick/slap transient
            const double slapTransient = (0.14 + 0.24 * effBright * velocity) * std::exp(-t * 52.0) * std::sin(phase * 3.0 + 0.4);
            const double tone = (0.84 * e1 * std::sin(phase)
                + 0.44 * e2 * std::sin(phase * 2.0)
                + 0.24 * bright * e3 * std::sin(phase * 3.0)
                + 0.13 * bright * e4 * std::sin(phase * 4.0)
                + 0.07 * bright * e5 * std::sin(phase * 5.0)
                + slapTransient) * 0.64;

            ++ageSamples;
            if (ageSamples > effMaxSamples || e1 < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_FRETLESS_BASS) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.014);
            // Subtle singing fretless pitch settle + slow warm vibrato
            const double settle = 1.0 - 0.0032 * std::exp(-t * 18.0);
            vibPhase += kTwoPi * 4.6 * invSr;
            const double vibDepth = std::clamp((t - 0.22) * 0.85, 0.0, 1.0) * 0.0038;
            const double instFreq = freqHz * clampedRatio * settle * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double e1 = std::exp(-t * 0.64 * susDecayMult);
            const double e2 = std::exp(-t * 1.22 * susDecayMult);
            const double e3 = std::exp(-t * 2.10 * susDecayMult);
            const double e4 = std::exp(-t * 4.40 * susDecayMult);
            // Characteristic fretless 'mwah' mid-bloom peaking around 60-220ms
            const double mwahBloom = 1.0 + 0.48 * (1.0 - std::exp(-t * 16.0)) * std::exp(-t * 2.8);
            const double bright = 0.28 + 0.62 * effBright;
            const double tone = (0.82 * e1 * std::sin(phase)
                + 0.46 * mwahBloom * e2 * std::sin(phase * 2.0)
                + 0.26 * bright * mwahBloom * e3 * std::sin(phase * 3.0)
                + 0.09 * bright * e4 * std::sin(phase * 4.0)) * 0.64;

            ++ageSamples;
            if (ageSamples > effMaxSamples || e1 < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_PIPE_ORGAN) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.028);
            // Flat sustained cathedral organ plateau before gentle release
            const double sustainDecay = std::exp(-std::max(0.0, t - 0.95) * std::max(0.10, (0.78 - exprPressure * 0.30) * susDecayMult));
            const double env = attack * sustainDecay;
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * (instFreq * 0.5) * invSr, kTwoPi); // phase tracks 16' sub-octave

            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.68 + white * 0.32;
            const double chiff = breathLP * (0.14 + 0.10 * effBright) * std::exp(-t * 32.0);

            const double bright = 0.40 + 0.60 * effBright;
            const double rank16 = 0.30 * std::sin(phase);                 // 16' Sub-Bourdon
            const double rank8  = 0.56 * std::sin(phase * 2.0);           // 8' Principal
            const double rank4  = (0.34 + 0.12 * bright) * std::sin(phase * 4.0); // 4' Octave
            const double rankNazard = (0.20 * bright) * std::sin(phase * 6.0);    // 2-2/3' Nazard
            const double rank2  = (0.18 * bright) * std::sin(phase * 8.0);        // 2' Superoctave
            const double rankTierce = (0.10 * bright) * std::sin(phase * 10.0);   // 1-3/5' Tierce
            const double tone = (rank16 + rank8 + rank4 + rankNazard + rank2 + rankTierce) * 0.58 + chiff;

            ++ageSamples;
            if (ageSamples > effMaxSamples || sustainDecay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_CELESTA) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.003);
            // Celesta sounds bright & crystalline (steel bars with prominent 2x octave & 2.756x/5.404x bell modes)
            const double instFreq = freqHz * clampedRatio * 2.0;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);
            vibPhase = std::fmod(vibPhase + kTwoPi * (instFreq * 2.756) * invSr, kTwoPi);

            const double e1 = std::exp(-t * 1.25 * susDecayMult);
            const double e2 = std::exp(-t * 3.20 * susDecayMult);
            const double e3 = std::exp(-t * 6.50 * susDecayMult);
            const double e4 = std::exp(-t * 13.5 * susDecayMult);
            const double bright = 0.50 + 0.50 * effBright;
            const double bellBar = 0.68 * e1 * std::sin(phase)
                + 0.30 * bright * e2 * std::sin(vibPhase)
                + 0.18 * bright * e3 * std::sin(phase * 2.0)
                + 0.10 * bright * e4 * std::sin(phase * 5.404);

            ++ageSamples;
            if (ageSamples > effMaxSamples || e1 < 0.0005) active = false;
            return static_cast<float>(bellBar * 0.78 * attack * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_HARMONIUM) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.082);
            const double decay = std::exp(-std::max(0.0, t - 0.50) * std::max(0.12, (0.95 - exprPressure * 0.40) * susDecayMult));
            const double env = attack * decay;
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);
            vibPhase = std::fmod(vibPhase + kTwoPi * (instFreq * 1.0038) * invSr, kTwoPi);

            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.88 + white * 0.12;
            const double bellowsAir = breathLP * 0.055;

            const double bright = 0.40 + 0.60 * effBright;
            const double reedA = 0.46 * std::sin(phase)
                + (0.34 * bright) * std::sin(phase * 2.0 + 0.15)
                + (0.30 * bright) * std::sin(phase * 3.0)
                + (0.20 * bright) * std::sin(phase * 4.0)
                + (0.15 * bright) * std::sin(phase * 5.0)
                + (0.10 * bright) * std::sin(phase * 6.0);
            const double reedB = 0.36 * std::sin(vibPhase)
                + (0.22 * bright) * std::sin(vibPhase * 2.0)
                + (0.16 * bright) * std::sin(vibPhase * 3.0);
            const double tone = (reedA + reedB) * 0.50 + bellowsAir;

            ++ageSamples;
            if (ageSamples > effMaxSamples || decay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_MODAL_VOICE) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.105);
            const double decay = std::exp(-std::max(0.0, t - 0.38) * std::max(0.12, (0.98 - exprPressure * 0.42) * susDecayMult));
            const double env = attack * decay;
            const double vibDepth = (std::clamp((t - 0.16) * 1.6, 0.0, 1.0) * 0.0095) + exprPressure * 0.007;
            vibPhase += kTwoPi * 5.5 * invSr;
            const double instFreq = freqHz * clampedRatio * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            // Glottal harmonics sculpted by 3 vocal-tract formants (warm open /a/-/o/ vowel)
            const double f1 = 620.0 + 110.0 * effBright;
            const double f2 = 1140.0 + 220.0 * effBright;
            const double f3 = 2620.0;
            const double nyq = sampleRate * 0.44;
            double sum = 0.0;
            for (int k = 1; k <= 12; ++k) {
                const double fk = instFreq * k;
                if (fk >= nyq) break;
                const double g1 = std::exp(-0.5 * std::pow((fk - f1) / 140.0, 2.0));
                const double g2 = 0.72 * std::exp(-0.5 * std::pow((fk - f2) / 210.0, 2.0));
                const double g3 = 0.38 * std::exp(-0.5 * std::pow((fk - f3) / 310.0, 2.0));
                const double glottal = (1.0 / std::pow(static_cast<double>(k), 0.75)) * (0.28 + g1 + g2 + g3);
                sum += glottal * std::sin(phase * k);
            }
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.80 + white * 0.20;
            const double tone = sum * 0.44 + 0.055 * breathLP;

            ++ageSamples;
            if (ageSamples > effMaxSamples || decay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        const double effDelay = std::clamp(delayLength / clampedRatio, 8.0, static_cast<double>(bufLen - 2));
        double readPos = static_cast<double>(writeIdx) - effDelay;
        while (readPos < 0.0) readPos += static_cast<double>(bufLen);
        const int idx0 = static_cast<int>(readPos) % bufLen;
        const int idx1 = (idx0 + 1) % bufLen;
        const float frac = static_cast<float>(readPos - std::floor(readPos));

        const float delayed = buf[idx0] * (1.0f - frac) + buf[idx1] * frac;
        const double baseDamp = damping * (1.15 - 0.30 * exprSlide);
        const double effDamp = std::clamp(sustainHeld ? (baseDamp * 0.62) : baseDamp, 0.05, 0.82);
        const double effFeedback = sustainHeld ? (decayFeedback + (0.99945 - decayFeedback) * 0.72) : decayFeedback;
        lpState = lpState * effDamp + static_cast<double>(delayed) * (1.0 - effDamp);
        buf[writeIdx] = static_cast<float>(lpState * effFeedback);

        ++writeIdx;
        if (writeIdx >= bufLen) writeIdx = 0;

        // Timbre-specific metallic/skin-head/overtone coloration so plucked traditions remain clearly distinct
        double outSample = static_cast<double>(delayed);
        if (timbreMode == SAYR_TIMBRE_QANUN || timbreMode == SAYR_TIMBRE_SANTUR) {
            const double t = static_cast<double>(ageSamples) * invSr;
            phase = std::fmod(phase + kTwoPi * (freqHz * clampedRatio) * invSr, kTwoPi);
            const double ring = (timbreMode == SAYR_TIMBRE_SANTUR) ? std::exp(-t * 1.8 * susDecayMult) : std::exp(-t * 2.6 * susDecayMult);
            outSample = outSample * 0.78 + (0.20 * std::sin(phase * 2.0) + 0.14 * std::sin(phase * 3.0) + 0.08 * std::sin(phase * 5.0)) * ring * velocity;
        } else if (timbreMode == SAYR_TIMBRE_BAGLAMA || timbreMode == SAYR_TIMBRE_TANBUR) {
            const double t = static_cast<double>(ageSamples) * invSr;
            phase = std::fmod(phase + kTwoPi * (freqHz * clampedRatio) * invSr, kTwoPi);
            const double buzz = std::exp(-t * 2.2 * susDecayMult) * (timbreMode == SAYR_TIMBRE_TANBUR ? 0.24 : 0.18);
            outSample = outSample * 0.82 + buzz * (std::sin(phase * 3.0) + 0.55 * std::sin(phase * 4.0)) * velocity;
        } else if (timbreMode == SAYR_TIMBRE_TAR || timbreMode == SAYR_TIMBRE_SAROD) {
            const double t = static_cast<double>(ageSamples) * invSr;
            phase = std::fmod(phase + kTwoPi * (freqHz * clampedRatio) * invSr, kTwoPi);
            const double skinPunch = std::exp(-t * 18.0) * 0.26 * std::sin(phase * 1.5) * velocity;
            outSample = outSample * 0.86 + skinPunch;
        } else if (timbreMode == SAYR_TIMBRE_SETAR) {
            const double t = static_cast<double>(ageSamples) * invSr;
            phase = std::fmod(phase + kTwoPi * (freqHz * clampedRatio) * invSr, kTwoPi);
            outSample = outSample * 0.82 + 0.16 * std::exp(-t * 3.2 * susDecayMult) * (std::sin(phase * 2.0) + 0.5 * std::sin(phase * 4.0)) * velocity;
        }

        if (ageSamples < static_cast<int>(sampleRate * 0.025) && (
            timbreMode == SAYR_TIMBRE_OUD || timbreMode == SAYR_TIMBRE_GUITAR ||
            timbreMode == SAYR_TIMBRE_TAR || timbreMode == SAYR_TIMBRE_SAROD ||
            timbreMode == SAYR_TIMBRE_SETAR || timbreMode == SAYR_TIMBRE_BAGLAMA ||
            timbreMode == SAYR_TIMBRE_TANBUR)) {
            const double tThump = static_cast<double>(ageSamples) * invSr;
            const double thumpFreq = (timbreMode == SAYR_TIMBRE_OUD || timbreMode == SAYR_TIMBRE_GUITAR) ? 122.0 : 152.0;
            outSample += std::sin(kTwoPi * thumpFreq * tThump) * std::exp(-tThump * 140.0) * 0.085 * velocity;
        }

        ++ageSamples;
        if (ageSamples > effMaxSamples) active = false;
        return static_cast<float>(outSample * gain);
    }
};

struct DrumSynthVoice {
    int32_t kind = SAYR_DRUM_REST;
    double age = 0.0;
    double phase = 0.0;
    double phase2 = 0.0;
    double phase3 = 0.0;
    double phase4 = 0.0;
    double pitchJitter = 1.0;
    double decayJitter = 1.0;
    double toneJitter = 1.0;
    double vel = 1.0;
    bool active = false;
};

struct BiquadFilter {
    double b0 = 1.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0;
    double z1 = 0.0, z2 = 0.0;

    void configureBandpass(double freq, double q, double sr) {
        const double f = std::clamp(freq, 30.0, sr * 0.42);
        const double w0 = kTwoPi * f / std::max(8000.0, sr);
        const double alpha = std::sin(w0) / (2.0 * std::max(0.3, q));
        const double a0 = 1.0 + alpha;
        b0 = alpha / a0;
        b1 = 0.0;
        b2 = -alpha / a0;
        a1 = (-2.0 * std::cos(w0)) / a0;
        a2 = (1.0 - alpha) / a0;
    }

    void configureLowShelf(double freq, double gainDb, double sr) {
        const double A = std::pow(10.0, std::clamp(gainDb, -12.0, 12.0) / 40.0);
        const double w0 = kTwoPi * std::clamp(freq, 40.0, sr * 0.4) / std::max(8000.0, sr);
        const double cosW = std::cos(w0);
        const double sinW = std::sin(w0);
        const double alpha = sinW * 0.5 * std::sqrt(2.0);
        const double twoSqrtA = 2.0 * std::sqrt(A) * alpha;
        const double a0 = (A + 1.0) + (A - 1.0) * cosW + twoSqrtA;
        b0 = (A * ((A + 1.0) - (A - 1.0) * cosW + twoSqrtA)) / a0;
        b1 = (2.0 * A * ((A - 1.0) - (A + 1.0) * cosW)) / a0;
        b2 = (A * ((A + 1.0) - (A - 1.0) * cosW - twoSqrtA)) / a0;
        a1 = (-2.0 * ((A - 1.0) + (A + 1.0) * cosW)) / a0;
        a2 = ((A + 1.0) + (A - 1.0) * cosW - twoSqrtA) / a0;
    }

    void configurePeaking(double freq, double q, double gainDb, double sr) {
        const double A = std::pow(10.0, std::clamp(gainDb, -12.0, 12.0) / 40.0);
        const double w0 = kTwoPi * std::clamp(freq, 60.0, sr * 0.4) / std::max(8000.0, sr);
        const double cosW = std::cos(w0);
        const double alpha = std::sin(w0) / (2.0 * std::max(0.3, q));
        const double a0 = 1.0 + alpha / A;
        b0 = (1.0 + alpha * A) / a0;
        b1 = (-2.0 * cosW) / a0;
        b2 = (1.0 - alpha * A) / a0;
        a1 = (-2.0 * cosW) / a0;
        a2 = (1.0 - alpha / A) / a0;
    }

    void configureHighShelf(double freq, double gainDb, double sr) {
        const double A = std::pow(10.0, std::clamp(gainDb, -12.0, 12.0) / 40.0);
        const double w0 = kTwoPi * std::clamp(freq, 400.0, sr * 0.42) / std::max(8000.0, sr);
        const double cosW = std::cos(w0);
        const double sinW = std::sin(w0);
        const double alpha = sinW * 0.5 * std::sqrt(2.0);
        const double twoSqrtA = 2.0 * std::sqrt(A) * alpha;
        const double a0 = (A + 1.0) - (A - 1.0) * cosW + twoSqrtA;
        b0 = (A * ((A + 1.0) + (A - 1.0) * cosW + twoSqrtA)) / a0;
        b1 = (-2.0 * A * ((A - 1.0) + (A + 1.0) * cosW)) / a0;
        b2 = (A * ((A + 1.0) + (A - 1.0) * cosW - twoSqrtA)) / a0;
        a1 = (2.0 * ((A - 1.0) - (A + 1.0) * cosW)) / a0;
        a2 = ((A + 1.0) - (A - 1.0) * cosW - twoSqrtA) / a0;
    }

    inline double process(double x) {
        const double y = b0 * x + z1;
        z1 = b1 * x - a1 * y + z2;
        z2 = b2 * x - a2 * y;
        return y;
    }
};

struct AllpassStage {
    std::vector<float> buf;
    size_t idx = 0;

    void configure(size_t len) {
        buf.assign(std::max<size_t>(16, len), 0.0f);
        idx = 0;
    }

    inline float process(float x, float g = 0.5f) {
        const float delayed = buf[idx];
        const float y = -x * g + delayed;
        buf[idx] = x + delayed * g;
        idx = (idx + 1) % buf.size();
        return y;
    }
};

struct ChamberReverb {
    std::vector<float> c1, c2, c3, c4;
    size_t i1 = 0, i2 = 0, i3 = 0, i4 = 0;
    float lp1 = 0, lp2 = 0, lp3 = 0, lp4 = 0;
    AllpassStage ap1L, ap2L, ap1R, ap2R;

    void configure(double sr) {
        const double s = sr / 48000.0;
        c1.assign(std::max<size_t>(64, static_cast<size_t>(1557.0 * s)), 0.0f);
        c2.assign(std::max<size_t>(64, static_cast<size_t>(1617.0 * s)), 0.0f);
        c3.assign(std::max<size_t>(64, static_cast<size_t>(1491.0 * s)), 0.0f);
        c4.assign(std::max<size_t>(64, static_cast<size_t>(1422.0 * s)), 0.0f);
        i1 = i2 = i3 = i4 = 0;
        lp1 = lp2 = lp3 = lp4 = 0.0f;
        ap1L.configure(static_cast<size_t>(556.0 * s));
        ap2L.configure(static_cast<size_t>(441.0 * s));
        ap1R.configure(static_cast<size_t>(583.0 * s));
        ap2R.configure(static_cast<size_t>(467.0 * s));
    }

    inline void process(float inL, float inR, float wet, float& outL, float& outR) {
        if (wet <= 0.002f) {
            outL = inL;
            outR = inR;
            return;
        }
        const float monoIn = 0.5f * (inL + inR);
        constexpr float fb = 0.78f;
        constexpr float damp = 0.36f;

        const float o1 = c1[i1];
        lp1 = o1 * (1.0f - damp) + lp1 * damp;
        c1[i1] = monoIn + lp1 * fb;
        i1 = (i1 + 1) % c1.size();

        const float o2 = c2[i2];
        lp2 = o2 * (1.0f - damp) + lp2 * damp;
        c2[i2] = monoIn + lp2 * fb;
        i2 = (i2 + 1) % c2.size();

        const float o3 = c3[i3];
        lp3 = o3 * (1.0f - damp) + lp3 * damp;
        c3[i3] = monoIn + lp3 * fb;
        i3 = (i3 + 1) % c3.size();

        const float o4 = c4[i4];
        lp4 = o4 * (1.0f - damp) + lp4 * damp;
        c4[i4] = monoIn + lp4 * fb;
        i4 = (i4 + 1) % c4.size();

        const float diffL = ap2L.process(ap1L.process((o1 + o3) * 0.32f, 0.52f), 0.48f);
        const float diffR = ap2R.process(ap1R.process((o2 + o4) * 0.32f, 0.52f), 0.48f);

        const float dry = 1.0f - wet * 0.32f;
        outL = inL * dry + diffL * wet;
        outR = inR * dry + diffR * wet;
    }
};

struct StereoTapeDelay {
    std::vector<float> bufL, bufR;
    size_t writeIdx = 0;
    double sampleRate = 48000.0;
    float lpL = 0.0f, lpR = 0.0f;
    double wowPhase = 0.0;

    void configure(double sr) {
        sampleRate = std::max(8000.0, sr);
        const size_t maxSamples = static_cast<size_t>(sampleRate * 1.25) + 16;
        bufL.assign(maxSamples, 0.0f);
        bufR.assign(maxSamples, 0.0f);
        writeIdx = 0;
        lpL = lpR = 0.0f;
        wowPhase = 0.0;
    }

    inline void process(float inL, float inR, float mix, double timeMs, double feedback, float& outL, float& outR) {
        if (mix <= 0.002f || bufL.empty()) {
            outL = inL;
            outR = inR;
            return;
        }
        const size_t len = bufL.size();
        wowPhase = std::fmod(wowPhase + kTwoPi * 0.65 / sampleRate, kTwoPi);
        const double wowSamples = std::sin(wowPhase) * (0.0008 * sampleRate);
        const double delaySamplesL = std::clamp((timeMs * 0.001) * sampleRate + wowSamples, 16.0, static_cast<double>(len - 4));
        const double delaySamplesR = std::clamp((timeMs * 0.001 * 0.75) * sampleRate - wowSamples, 16.0, static_cast<double>(len - 4));

        auto readInterp = [&](const std::vector<float>& b, double dSamp) -> float {
            double rPos = static_cast<double>(writeIdx) - dSamp;
            while (rPos < 0.0) rPos += static_cast<double>(len);
            const size_t i0 = static_cast<size_t>(rPos) % len;
            const size_t i1 = (i0 + 1) % len;
            const float frac = static_cast<float>(rPos - std::floor(rPos));
            return b[i0] * (1.0f - frac) + b[i1] * frac;
        };

        const float dL = readInterp(bufL, delaySamplesL);
        const float dR = readInterp(bufR, delaySamplesR);
        lpL = lpL * 0.42f + dL * 0.58f;
        lpR = lpR * 0.42f + dR * 0.58f;
        const float fb = static_cast<float>(std::clamp(feedback, 0.0, 0.88));
        bufL[writeIdx] = std::tanh(inL + lpR * fb);
        bufR[writeIdx] = std::tanh(inR + lpL * fb);
        writeIdx = (writeIdx + 1) % len;

        outL = inL + lpL * mix;
        outR = inR + lpR * mix;
    }
};

struct BBDChorus {
    std::vector<float> bufL, bufR;
    size_t writeIdx = 0;
    double sampleRate = 48000.0;
    double lfoPhase = 0.0;

    void configure(double sr) {
        sampleRate = std::max(8000.0, sr);
        const size_t maxSamples = static_cast<size_t>(sampleRate * 0.05) + 16;
        bufL.assign(maxSamples, 0.0f);
        bufR.assign(maxSamples, 0.0f);
        writeIdx = 0;
        lfoPhase = 0.0;
    }

    inline void process(float inL, float inR, float mix, float& outL, float& outR) {
        if (mix <= 0.002f || bufL.empty()) {
            outL = inL;
            outR = inR;
            return;
        }
        const size_t len = bufL.size();
        lfoPhase = std::fmod(lfoPhase + kTwoPi * 0.55 / sampleRate, kTwoPi);
        const double dL = (0.011 + 0.0045 * std::sin(lfoPhase)) * sampleRate;
        const double dR = (0.012 + 0.0045 * std::cos(lfoPhase)) * sampleRate;
        auto readInterp = [&](const std::vector<float>& b, double dSamp) -> float {
            double rPos = static_cast<double>(writeIdx) - std::clamp(dSamp, 4.0, static_cast<double>(len - 4));
            while (rPos < 0.0) rPos += static_cast<double>(len);
            const size_t i0 = static_cast<size_t>(rPos) % len;
            const size_t i1 = (i0 + 1) % len;
            const float frac = static_cast<float>(rPos - std::floor(rPos));
            return b[i0] * (1.0f - frac) + b[i1] * frac;
        };
        const float wL = readInterp(bufL, dL);
        const float wR = readInterp(bufR, dR);
        bufL[writeIdx] = inL;
        bufR[writeIdx] = inR;
        writeIdx = (writeIdx + 1) % len;
        outL = inL * (1.0f - mix * 0.30f) + wL * mix * 0.65f;
        outR = inR * (1.0f - mix * 0.30f) + wR * mix * 0.65f;
    }
};

struct ShimmerReverb {
    std::vector<float> grainBuf;
    size_t writeIdx = 0;
    double grainPhase = 0.0;
    float fbL = 0.0f, fbR = 0.0f;
    AllpassStage apL, apR;

    void configure(double sr) {
        const size_t gLen = std::max<size_t>(1024, static_cast<size_t>(sr * 0.08));
        grainBuf.assign(gLen, 0.0f);
        writeIdx = 0;
        grainPhase = 0.0;
        fbL = fbR = 0.0f;
        apL.configure(static_cast<size_t>(787.0 * (sr / 48000.0)));
        apR.configure(static_cast<size_t>(863.0 * (sr / 48000.0)));
    }

    inline void process(float inL, float inR, float mix, float& outL, float& outR) {
        if (mix <= 0.002f || grainBuf.empty()) {
            outL = inL;
            outR = inR;
            return;
        }
        const size_t len = grainBuf.size();
        const float mono = 0.5f * (inL + inR) + 0.32f * (fbL + fbR);
        grainBuf[writeIdx] = std::tanh(mono);

        // Dual-grain octave-up (2x playback rate) pitch shifter with Hann crossfade
        const double step = 1.0 / static_cast<double>(len);
        grainPhase = std::fmod(grainPhase + step, 1.0);
        const double p1 = grainPhase;
        const double p2 = std::fmod(grainPhase + 0.5, 1.0);
        const float w1 = static_cast<float>(0.5 - 0.5 * std::cos(kTwoPi * p1));
        const float w2 = static_cast<float>(0.5 - 0.5 * std::cos(kTwoPi * p2));
        auto readGrain = [&](double phaseNorm) -> float {
            double rPos = static_cast<double>(writeIdx) - (1.0 - phaseNorm) * static_cast<double>(len - 2);
            while (rPos < 0.0) rPos += static_cast<double>(len);
            const size_t i0 = static_cast<size_t>(rPos) % len;
            const size_t i1 = (i0 + 1) % len;
            const float frac = static_cast<float>(rPos - std::floor(rPos));
            return grainBuf[i0] * (1.0f - frac) + grainBuf[i1] * frac;
        };
        const float octUp = readGrain(p1) * w1 + readGrain(p2) * w2;
        writeIdx = (writeIdx + 1) % len;

        fbL = apL.process(octUp * 0.72f, 0.58f);
        fbR = apR.process(octUp * 0.72f, 0.58f);
        outL = inL + fbL * mix * 0.70f;
        outR = inR + fbR * mix * 0.70f;
    }
};

// Frente 1: Pre-allocated 3-string coupled sympathetic waveguide bank (zero heap allocations)
struct SympatheticWaveguideBank {
    std::array<std::array<float, 2048>, 3> lines{};
    std::array<int, 3> lengths{256, 192, 128};
    std::array<int, 3> idx{0, 0, 0};
    std::array<float, 3> lp{0.0f, 0.0f, 0.0f};

    void reset() {
        for (auto& line : lines) line.fill(0.0f);
        idx = {0, 0, 0};
        lp = {0.0f, 0.0f, 0.0f};
    }

    void configure(double sr, double f0, double f1, double f2) {
        const double freqs[3] = {f0, f1, f2};
        for (int s = 0; s < 3; ++s) {
            const double f = std::clamp(freqs[s], 55.0, 2400.0);
            const int len = std::clamp(static_cast<int>(std::lround(sr / f)), 16, 2040);
            lengths[s] = len;
            if (idx[s] >= len) idx[s] = 0;
        }
    }

    inline void process(double inMono, double& outL, double& outR) {
        constexpr float kFeedback = 0.985f;
        constexpr float kDamp = 0.42f;
        const float excite = static_cast<float>(inMono) * 0.045f;
        float sOut[3] = {0.0f, 0.0f, 0.0f};
        for (int s = 0; s < 3; ++s) {
            const int len = lengths[s];
            const int i = idx[s];
            const float delayed = lines[s][i];
            lp[s] = delayed * (1.0f - kDamp) + lp[s] * kDamp;
            const float fb = std::clamp(lp[s] * kFeedback + excite, -1.5f, 1.5f);
            lines[s][i] = fb;
            idx[s] = (i + 1) % len;
            sOut[s] = delayed;
        }
        outL = static_cast<double>(sOut[0] * 0.45f + sOut[1] * 0.65f + sOut[2] * 0.25f);
        outR = static_cast<double>(sOut[0] * 0.45f + sOut[1] * 0.25f + sOut[2] * 0.65f);
    }
};

} // namespace

struct SayrDSPKernel {
    double sampleRate = 48000.0;
    int32_t timbreId = SAYR_TIMBRE_OUD;
    double rishaPosition = 0.42;
    double roomAmbience = 0.24;
    double irMix = 0.55;
    double sympatheticAmount = 0.32;
    double targetPitchRatio = 1.0;
    double smoothPitchRatio = 1.0;
    double exprPressure = 0.0;
    double exprSlide = 0.5;
    double compEnv = 0.0;
    double compThresholdLinear = 0.40;
    double compRatio = 2.4;
    double compMakeupGain = 1.0;
    double vibratoRateHz = 5.2;
    double vibratoDepthCents = 0.0;
    double vibratoPhase = 0.0;
    double portamentoGlideMs = 0.0;
    double lastTriggeredFreqHz = 0.0;
    bool sustainPedal = false;

    // Master Mini-Mixer & Per-Drum Mixer
    double instrumentGain = 1.0;
    double droneBusGain = 1.0;
    double percussionGain = 1.0;
    double dumGain = 1.0;
    double takGain = 1.0;
    double kaGain = 0.90;
    double riqqGain = 0.85;

    bool droneEnabled = false;
    int32_t droneTimbreId = SAYR_DRONE_BOURDON;
    double droneRootHz = 130.81;
    double droneGain = 0.0;
    double droneTargetGain = 0.22;
    double dronePhase1 = 0.0;
    double dronePhase2 = 0.0;
    double dronePhase3 = 0.0;
    double dronePhaseDetL = 0.0;
    double dronePhaseDetR = 0.0;
    double droneLfoPhase = 0.0;

    uint64_t rng = 0x5A72A0D101234567ULL;

    std::array<KSStringVoice, kMaxVoices> voices{};
    int nextVoiceSlot = 0;

    std::array<DrumSynthVoice, kMaxDrums> drums{};
    int nextDrumSlot = 0;

    BiquadFilter bodyM1, bodyM2, bodyM3;
    BiquadFilter plateM1, plateM2, plateM3;
    BiquadFilter symp1, symp2, symp3, symp4, symp5;
    SympatheticWaveguideBank sympWaveguide;
    BiquadFilter eqLowL, eqMidL, eqHighL;
    BiquadFilter eqLowR, eqMidR, eqHighR;
    BiquadFilter micWarmth, micAir;
    double stereoMicPos = 0.35;
    double stereoWidth = 1.0;
    double hybridPickAttack = 0.32;
    double hybridBodyResonance = 0.38;
    double pickBurstEnv = 0.0;
    ChamberReverb reverb;
    StereoTapeDelay tapeDelay;
    BBDChorus bbdChorus;
    ShimmerReverb shimmerFx;
    double fxDelayMix = 0.0;
    double fxDelayTimeMs = 340.0;
    double fxDelayFeedback = 0.36;
    double fxChorusMix = 0.0;
    double fxSaturationDrive = 0.0;
    double fxShimmerMix = 0.0;
    double lufsPower = 0.0;

    /* Built-in 192-tap Acoustic Body IRs (5 timbres) + Double-Buffered External .wav Custom IR (up to 4096 taps) */
    std::array<std::array<float, kBuiltInIRLength>, 5> bodyIRs{};
    std::array<std::array<float, kMaxIRLength>, 2> customIRSlots{};
    std::atomic<int32_t> activeCustomIRSlot{0};
    std::atomic<int32_t> customIRLength{0};
    std::atomic<bool> useCustomIR{false};
    std::atomic<uint32_t> irGeneration{0};
    uint32_t lastSeenIrGeneration = 0;
    int32_t irFadeSamplesRemaining = 0;
    int32_t convTailFramesRemaining = 0;
    float smoothedCpuPercent = 0.0f;

    std::array<float, kMaxBlockFrames + kMaxIRLength> convInputBuf{};
    std::array<float, kMaxBlockFrames> dryMonoBuf{};
    std::array<float, kMaxBlockFrames> convOutputBuf{};
    std::array<float, kMaxBlockFrames> stereoDeltaBuf{};

    /* Lock-free Single-Producer Single-Consumer (SPSC) Ring Buffer */
    std::array<DSPEvent, kEventQueueSize> queue{};
    std::atomic<uint32_t> writeHead{0};
    std::atomic<uint32_t> readHead{0};
    double courseDetuneCents = 2.2;
    int32_t exciterMode = 0;
    double humanizeAmount = 0.25;

    /* Lock-free oscilloscope ring buffer */
    std::array<float, kScopeSize> scopeRing{};
    std::atomic<uint32_t> scopeWriteIdx{0};
    int scopeDecimCounter = 0;

    /* Real-time telemetry (relaxed atomics) */
    std::atomic<int32_t> telemetryVoices{0};
    std::atomic<float> telemetryPeak{0.0f};
    std::atomic<float> telemetryRms{0.0f};
    std::atomic<float> telemetryCpu{0.0f};
    std::atomic<float> telemetryGainReductionDb{0.0f};
    std::atomic<float> telemetryLufs{-70.0f};

    explicit SayrDSPKernel(double sr) : sampleRate((std::isfinite(sr) && sr >= 8000.0) ? std::clamp(sr, 8000.0, 384000.0) : 48000.0) {
        configureFormants(SAYR_TIMBRE_OUD);
        configureSoundboardPlates();
        configureSympatheticBank(droneRootHz);
        configureMasterEQ(0.0, 0.0, 0.0);
        configureStereoStage(0.35, 1.0);
        reverb.configure(sampleRate);
        tapeDelay.configure(sampleRate);
        bbdChorus.configure(sampleRate);
        shimmerFx.configure(sampleRate);
        buildBodyImpulseResponses();
        customIRSlots[0].fill(0.0f);
        customIRSlots[1].fill(0.0f);
        convInputBuf.fill(0.0f);
        dryMonoBuf.fill(0.0f);
        convOutputBuf.fill(0.0f);
        stereoDeltaBuf.fill(0.0f);
        scopeRing.fill(0.0f);
    }

    struct TimbreBusProfile {
        double dryWeight;
        double irWeight;
        double formantWeight;
        double pickWeight;
        double plateWeight;
        double sympWeight;
    };

    static TimbreBusProfile busProfileFor(int32_t t) {
        switch (t) {
            case SAYR_TIMBRE_PIPE_ORGAN:
            case SAYR_TIMBRE_CELESTA:
            case SAYR_TIMBRE_HARMONIUM:
                return { 0.94, 0.06, 0.10, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_HARPSICHORD:
                return { 0.90, 0.10, 0.22, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_CONCERT_PIANO:
                return { 0.84, 0.16, 0.18, 0.00, 0.06, 0.10 };
            case SAYR_TIMBRE_CLAVICHORD:
                return { 0.86, 0.14, 0.20, 0.00, 0.04, 0.05 };
            case SAYR_TIMBRE_ACOUSTIC_BASS:
                return { 0.82, 0.18, 0.24, 0.00, 0.08, 0.00 };
            case SAYR_TIMBRE_ELECTRIC_BASS:
                return { 0.90, 0.10, 0.18, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_FRETLESS_BASS:
                return { 0.86, 0.14, 0.22, 0.00, 0.04, 0.00 };
            case SAYR_TIMBRE_MODAL_VOICE:
                return { 0.82, 0.18, 0.38, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_NEY:
            case SAYR_TIMBRE_PERSIAN_NEY:
            case SAYR_TIMBRE_DUDUK:
                return { 0.86, 0.14, 0.30, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_BOWED:
            case SAYR_TIMBRE_KAMANCHEH:
            case SAYR_TIMBRE_UPRIGHT_ARCO:
                return { 0.74, 0.26, 0.34, 0.00, 0.10, 0.16 };
            case SAYR_TIMBRE_QANUN:
            case SAYR_TIMBRE_SANTUR:
                return { 0.56, 0.44, 0.34, 0.25, 0.20, 0.72 };
            case SAYR_TIMBRE_BAGLAMA:
            case SAYR_TIMBRE_TANBUR:
            case SAYR_TIMBRE_SETAR:
                return { 0.48, 0.52, 0.38, 0.50, 0.30, 0.82 };
            case SAYR_TIMBRE_TAR:
            case SAYR_TIMBRE_SAROD:
                return { 0.44, 0.56, 0.42, 0.60, 0.36, 0.88 };
            case SAYR_TIMBRE_GUITAR:
                return { 0.42, 0.58, 0.34, 0.45, 0.45, 0.40 };
            default: // SAYR_TIMBRE_OUD
                return { 0.26, 0.74, 0.42, 1.00, 1.00, 1.00 };
        }
    }

    void configureSoundboardPlates() {
        plateM1.configureBandpass(115.0, 7.5, sampleRate);
        plateM2.configureBandpass(248.0, 8.2, sampleRate);
        plateM3.configureBandpass(515.0, 6.8, sampleRate);
    }

    void configureSympatheticBank(double rootHz) {
        const double base = std::clamp(rootHz, 55.0, 440.0);
        symp1.configureBandpass(base * 2.0, 22.0, sampleRate);
        symp2.configureBandpass(base * 2.5, 24.0, sampleRate);
        symp3.configureBandpass(base * 3.0, 26.0, sampleRate);
        symp4.configureBandpass(base * 3.5, 26.0, sampleRate);
        symp5.configureBandpass(base * 4.0, 28.0, sampleRate);
        sympWaveguide.configure(sampleRate, base, base * 1.5, base * 2.0);
    }

    void configureSympatheticScale(double f1, double f2, double f3, double f4, double f5) {
        symp1.configureBandpass(std::clamp(f1, 65.0, 2400.0), 22.0, sampleRate);
        symp2.configureBandpass(std::clamp(f2, 65.0, 2400.0), 24.0, sampleRate);
        symp3.configureBandpass(std::clamp(f3, 65.0, 2400.0), 26.0, sampleRate);
        symp4.configureBandpass(std::clamp(f4, 65.0, 2400.0), 26.0, sampleRate);
        symp5.configureBandpass(std::clamp(f5, 65.0, 2400.0), 28.0, sampleRate);
        sympWaveguide.configure(sampleRate, f1, f3, f5);
    }

    void configureMasterEQ(double lowDb, double midDb, double highDb) {
        eqLowL.configureLowShelf(140.0, lowDb, sampleRate);
        eqLowR.configureLowShelf(140.0, lowDb, sampleRate);
        eqMidL.configurePeaking(1100.0, 1.1, midDb, sampleRate);
        eqMidR.configurePeaking(1100.0, 1.1, midDb, sampleRate);
        eqHighL.configureHighShelf(4800.0, highDb, sampleRate);
        eqHighR.configureHighShelf(4800.0, highDb, sampleRate);
    }

    void configureStereoStage(double micPosition, double width) {
        stereoMicPos = std::clamp(micPosition, 0.0, 1.0);
        stereoWidth = std::clamp(width, 0.0, 2.0);
        // 0.0 = close rosette (warm low-mid body), 1.0 = bridge/air (crisp presence)
        const double warmDb = (0.5 - stereoMicPos) * 5.0;
        const double airDb = (stereoMicPos - 0.5) * 6.0;
        micWarmth.configureLowShelf(220.0, warmDb, sampleRate);
        micAir.configureHighShelf(3600.0, airDb, sampleRate);
    }

    void buildBodyImpulseResponses() {
        struct ModeSpec { double freq; double decay; double amp; };
        const ModeSpec specs[5][5] = {
            // 0: Oud
            { {104.0, 26.0, 0.36}, {242.0, 34.0, 0.30}, {510.0, 48.0, 0.18}, {890.0, 65.0, 0.12}, {1620.0, 90.0, 0.07} },
            // 1: Guitar
            { {98.0, 24.0, 0.32}, {210.0, 32.0, 0.28}, {440.0, 46.0, 0.16}, {1150.0, 62.0, 0.16}, {2350.0, 88.0, 0.09} },
            // 2: Qanun
            { {310.0, 38.0, 0.24}, {980.0, 45.0, 0.28}, {1520.0, 52.0, 0.24}, {2850.0, 72.0, 0.18}, {4200.0, 95.0, 0.10} },
            // 3: Ney (reed tube resonance)
            { {420.0, 34.0, 0.26}, {860.0, 42.0, 0.24}, {1480.0, 56.0, 0.18}, {2450.0, 76.0, 0.12}, {3800.0, 105.0, 0.06} },
            // 4: Bowed (Rabab / Cello chamber)
            { {128.0, 22.0, 0.36}, {275.0, 28.0, 0.32}, {590.0, 42.0, 0.20}, {1220.0, 58.0, 0.14}, {2600.0, 82.0, 0.08} }
        };

        for (int t = 0; t < 5; ++t) {
            auto& ir = bodyIRs[t];
            ir.fill(0.0f);
            ir[0] = 0.55f;
            float energy = ir[0] * ir[0];
            for (int n = 1; n < kBuiltInIRLength; ++n) {
                const double sec = static_cast<double>(n) / sampleRate;
                double val = 0.0;
                for (int m = 0; m < 5; ++m) {
                    const auto& sp = specs[t][m];
                    val += sp.amp * std::exp(-sec * sp.decay) * std::sin(kTwoPi * sp.freq * sec);
                }
                ir[n] = static_cast<float>(val * 0.16);
                energy += ir[n] * ir[n];
            }
            const float norm = 1.0f / std::max(0.25f, std::sqrt(energy));
            for (int n = 0; n < kBuiltInIRLength; ++n) {
                ir[n] *= norm;
            }
        }
    }

    int32_t loadCustomIR(const float* samples, int32_t count) {
        if (!samples || count <= 0) return 0;
        const int32_t len = std::min<int32_t>(count, kMaxIRLength);
        const int32_t curSlot = activeCustomIRSlot.load(std::memory_order_acquire);
        const int32_t nextSlot = 1 - curSlot;
        auto& dst = customIRSlots[nextSlot];
        dst.fill(0.0f);

        float energy = 0.0f;
        for (int32_t i = 0; i < len; ++i) {
            const float raw = samples[i];
            const float v = std::isfinite(raw) ? std::clamp(raw, -1.0f, 1.0f) : 0.0f;
            dst[i] = v;
            energy += v * v;
        }
        const float norm = 1.0f / std::max(0.15f, std::sqrt(energy));
        for (int32_t i = 0; i < len; ++i) {
            dst[i] *= norm;
        }

        activeCustomIRSlot.store(nextSlot, std::memory_order_release);
        customIRLength.store(len, std::memory_order_release);
        useCustomIR.store(true, std::memory_order_release);
        irGeneration.fetch_add(1, std::memory_order_release);
        return len;
    }

    int32_t loadIRPreset(int32_t presetId) {
        if (presetId <= 0) {
            resetIR();
            return kBuiltInIRLength;
        }
        const int32_t len = (presetId == 1 || presetId == 2) ? 512 : (presetId == 3 ? 1024 : 2048);
        std::array<float, kMaxIRLength> ir{};
        ir[0] = 0.62f;
        uint64_t seed = 0x9E3779B97F4A7C15ULL ^ static_cast<uint64_t>(presetId * 2654435761U);
        auto nextNoise = [&seed]() -> double {
            seed = seed * 6364136223846793005ULL + 1442695040888963407ULL;
            return static_cast<double>(static_cast<int64_t>(seed) >> 33) / static_cast<double>(1 << 30);
        };
        for (int32_t n = 1; n < len; ++n) {
            const double t = static_cast<double>(n) / sampleRate;
            double v = 0.0;
            if (presetId == 1) {
                // Oud Sírio (cedro quente, ressonância grave 96Hz / 228Hz)
                v += 0.34 * std::exp(-t * 22.0) * std::sin(kTwoPi * 96.0 * t);
                v += 0.28 * std::exp(-t * 30.0) * std::sin(kTwoPi * 228.0 * t);
                v += 0.18 * std::exp(-t * 44.0) * std::sin(kTwoPi * 485.0 * t);
                v += 0.11 * std::exp(-t * 62.0) * std::sin(kTwoPi * 940.0 * t);
                v += 0.06 * std::exp(-t * 85.0) * nextNoise();
            } else if (presetId == 2) {
                // Oud Turco (abeto brilhante, ataque rápido 118Hz / 285Hz / 1.4kHz)
                v += 0.30 * std::exp(-t * 28.0) * std::sin(kTwoPi * 118.0 * t);
                v += 0.28 * std::exp(-t * 36.0) * std::sin(kTwoPi * 285.0 * t);
                v += 0.22 * std::exp(-t * 48.0) * std::sin(kTwoPi * 710.0 * t);
                v += 0.16 * std::exp(-t * 68.0) * std::sin(kTwoPi * 1460.0 * t);
                v += 0.08 * std::exp(-t * 90.0) * nextNoise();
            } else if (presetId == 3) {
                // Sala de Câmara (madeira e reflexões iniciais suaves)
                const double env = std::exp(-t * 24.0);
                v += 0.24 * std::exp(-t * 18.0) * std::sin(kTwoPi * 132.0 * t);
                v += 0.16 * std::exp(-t * 26.0) * std::sin(kTwoPi * 360.0 * t);
                v += 0.28 * env * nextNoise();
                if (n == 96 || n == 210 || n == 345 || n == 520) v += 0.24 * env;
            } else {
                // Pátio de Pedra (cauda difusa longa com reflexões de pátio otomano)
                const double env = std::exp(-t * 13.5);
                v += 0.18 * std::exp(-t * 12.0) * std::sin(kTwoPi * 165.0 * t);
                v += 0.34 * env * nextNoise();
                if (n == 140 || n == 310 || n == 640 || n == 980 || n == 1420) v += 0.26 * env;
            }
            ir[static_cast<size_t>(n)] = static_cast<float>(v * 0.22);
        }
        return loadCustomIR(ir.data(), len);
    }

    void resetIR() {
        useCustomIR.store(false, std::memory_order_release);
        irGeneration.fetch_add(1, std::memory_order_release);
    }

    void configureFormants(int32_t t) {
        if (t == SAYR_TIMBRE_GUITAR) {
            bodyM1.configureBandpass(98.0, 3.2, sampleRate);
            bodyM2.configureBandpass(210.0, 3.8, sampleRate);
            bodyM3.configureBandpass(1150.0, 2.6, sampleRate);
        } else if (t == SAYR_TIMBRE_QANUN) {
            bodyM1.configureBandpass(320.0, 2.8, sampleRate);
            bodyM2.configureBandpass(1450.0, 3.5, sampleRate);
            bodyM3.configureBandpass(3100.0, 3.2, sampleRate);
        } else if (t == SAYR_TIMBRE_NEY) {
            bodyM1.configureBandpass(460.0, 3.0, sampleRate);
            bodyM2.configureBandpass(1180.0, 3.6, sampleRate);
            bodyM3.configureBandpass(2650.0, 2.8, sampleRate);
        } else if (t == SAYR_TIMBRE_BOWED) {
            bodyM1.configureBandpass(135.0, 3.2, sampleRate);
            bodyM2.configureBandpass(310.0, 3.8, sampleRate);
            bodyM3.configureBandpass(1280.0, 2.8, sampleRate);
        } else if (t == SAYR_TIMBRE_BAGLAMA) {
            bodyM1.configureBandpass(190.0, 3.5, sampleRate);
            bodyM2.configureBandpass(640.0, 3.8, sampleRate);
            bodyM3.configureBandpass(2250.0, 3.2, sampleRate);
        } else if (t == SAYR_TIMBRE_SANTUR) {
            bodyM1.configureBandpass(260.0, 2.6, sampleRate);
            bodyM2.configureBandpass(1220.0, 3.2, sampleRate);
            bodyM3.configureBandpass(3400.0, 3.0, sampleRate);
        } else if (t == SAYR_TIMBRE_KAMANCHEH) {
            bodyM1.configureBandpass(295.0, 4.0, sampleRate);
            bodyM2.configureBandpass(980.0, 4.2, sampleRate);
            bodyM3.configureBandpass(2480.0, 3.4, sampleRate);
        } else if (t == SAYR_TIMBRE_TAR) {
            bodyM1.configureBandpass(165.0, 3.6, sampleRate);
            bodyM2.configureBandpass(520.0, 3.8, sampleRate);
            bodyM3.configureBandpass(1950.0, 3.4, sampleRate);
        } else if (t == SAYR_TIMBRE_SETAR) {
            bodyM1.configureBandpass(230.0, 3.4, sampleRate);
            bodyM2.configureBandpass(780.0, 4.0, sampleRate);
            bodyM3.configureBandpass(2680.0, 3.0, sampleRate);
        } else if (t == SAYR_TIMBRE_SAROD) {
            bodyM1.configureBandpass(118.0, 3.2, sampleRate);
            bodyM2.configureBandpass(340.0, 3.8, sampleRate);
            bodyM3.configureBandpass(1480.0, 3.0, sampleRate);
        } else if (t == SAYR_TIMBRE_TANBUR) {
            bodyM1.configureBandpass(185.0, 3.8, sampleRate);
            bodyM2.configureBandpass(860.0, 4.2, sampleRate);
            bodyM3.configureBandpass(2920.0, 3.4, sampleRate);
        } else if (t == SAYR_TIMBRE_DUDUK) {
            bodyM1.configureBandpass(360.0, 3.6, sampleRate);
            bodyM2.configureBandpass(890.0, 4.0, sampleRate);
            bodyM3.configureBandpass(1820.0, 3.0, sampleRate);
        } else if (t == SAYR_TIMBRE_PERSIAN_NEY) {
            bodyM1.configureBandpass(510.0, 3.2, sampleRate);
            bodyM2.configureBandpass(1340.0, 3.8, sampleRate);
            bodyM3.configureBandpass(2980.0, 3.0, sampleRate);
        } else if (t == SAYR_TIMBRE_CONCERT_PIANO) {
            bodyM1.configureBandpass(115.0, 2.8, sampleRate);
            bodyM2.configureBandpass(390.0, 3.0, sampleRate);
            bodyM3.configureBandpass(1650.0, 2.4, sampleRate);
        } else if (t == SAYR_TIMBRE_HARPSICHORD) {
            bodyM1.configureBandpass(280.0, 2.8, sampleRate);
            bodyM2.configureBandpass(1350.0, 3.4, sampleRate);
            bodyM3.configureBandpass(3800.0, 3.0, sampleRate);
        } else if (t == SAYR_TIMBRE_PIPE_ORGAN) {
            bodyM1.configureBandpass(160.0, 2.4, sampleRate);
            bodyM2.configureBandpass(680.0, 2.6, sampleRate);
            bodyM3.configureBandpass(2200.0, 2.4, sampleRate);
        } else if (t == SAYR_TIMBRE_CLAVICHORD) {
            bodyM1.configureBandpass(210.0, 3.2, sampleRate);
            bodyM2.configureBandpass(760.0, 3.6, sampleRate);
            bodyM3.configureBandpass(2450.0, 3.0, sampleRate);
        } else if (t == SAYR_TIMBRE_CELESTA) {
            bodyM1.configureBandpass(420.0, 2.6, sampleRate);
            bodyM2.configureBandpass(1680.0, 3.0, sampleRate);
            bodyM3.configureBandpass(4200.0, 2.8, sampleRate);
        } else if (t == SAYR_TIMBRE_HARMONIUM) {
            bodyM1.configureBandpass(240.0, 3.0, sampleRate);
            bodyM2.configureBandpass(820.0, 3.4, sampleRate);
            bodyM3.configureBandpass(2100.0, 2.8, sampleRate);
        } else if (t == SAYR_TIMBRE_ACOUSTIC_BASS) {
            bodyM1.configureBandpass(78.0, 3.2, sampleRate);
            bodyM2.configureBandpass(185.0, 3.6, sampleRate);
            bodyM3.configureBandpass(620.0, 2.6, sampleRate);
        } else if (t == SAYR_TIMBRE_ELECTRIC_BASS) {
            bodyM1.configureBandpass(68.0, 2.6, sampleRate);
            bodyM2.configureBandpass(260.0, 2.8, sampleRate);
            bodyM3.configureBandpass(1420.0, 2.2, sampleRate);
        } else if (t == SAYR_TIMBRE_FRETLESS_BASS) {
            bodyM1.configureBandpass(72.0, 3.0, sampleRate);
            bodyM2.configureBandpass(440.0, 3.4, sampleRate);
            bodyM3.configureBandpass(1280.0, 2.4, sampleRate);
        } else if (t == SAYR_TIMBRE_UPRIGHT_ARCO) {
            bodyM1.configureBandpass(62.0, 3.6, sampleRate);
            bodyM2.configureBandpass(165.0, 3.8, sampleRate);
            bodyM3.configureBandpass(540.0, 2.8, sampleRate);
        } else if (t == SAYR_TIMBRE_MODAL_VOICE) {
            bodyM1.configureBandpass(540.0, 3.6, sampleRate);
            bodyM2.configureBandpass(1180.0, 4.0, sampleRate);
            bodyM3.configureBandpass(2650.0, 3.2, sampleRate);
        } else {
            bodyM1.configureBandpass(105.0, 3.4, sampleRate);
            bodyM2.configureBandpass(245.0, 4.2, sampleRate);
            bodyM3.configureBandpass(680.0, 3.0, sampleRate);
        }
    }

    void pushEvent(const DSPEvent& ev) {
        const uint32_t w = writeHead.load(std::memory_order_relaxed);
        const uint32_t nextW = (w + 1) & (kEventQueueSize - 1);
        if (nextW == readHead.load(std::memory_order_acquire)) {
            return;
        }
        queue[w] = ev;
        writeHead.store(nextW, std::memory_order_release);
    }

    void drainEvents() {
        uint32_t r = readHead.load(std::memory_order_relaxed);
        const uint32_t w = writeHead.load(std::memory_order_acquire);
        while (r != w) {
            const DSPEvent& ev = queue[r];
            switch (ev.type) {
                case EventType::Pluck: {
                    const double vel = std::clamp(ev.d2, 0.1, 1.0);
                    const bool isDoubleCourse = (
                        timbreId == SAYR_TIMBRE_OUD || timbreId == SAYR_TIMBRE_QANUN ||
                        timbreId == SAYR_TIMBRE_BAGLAMA || timbreId == SAYR_TIMBRE_SANTUR ||
                        timbreId == SAYR_TIMBRE_TAR || timbreId == SAYR_TIMBRE_SETAR ||
                        timbreId == SAYR_TIMBRE_TANBUR
                    );
                    const auto busProf = busProfileFor(timbreId);
                    const double spread = isDoubleCourse ? -0.09 : 0.0;
                    const double prevF = lastTriggeredFreqHz;
                    lastTriggeredFreqHz = ev.d1;
                    if (busProf.pickWeight > 0.01) {
                        pickBurstEnv = std::max(pickBurstEnv, vel * hybridPickAttack * busProf.pickWeight);
                    }
                    voices[nextVoiceSlot].trigger(ev.d1, sampleRate, vel, timbreId, rishaPosition, spread, rng, exciterMode, prevF, portamentoGlideMs);
                    nextVoiceSlot = (nextVoiceSlot + 1) % kMaxVoices;

                    if (isDoubleCourse && courseDetuneCents > 0.05) {
                        const double detune = std::pow(2.0, courseDetuneCents / 1200.0);
                        voices[nextVoiceSlot].trigger(ev.d1 * detune, sampleRate, vel * 0.78, timbreId, std::min(1.0, rishaPosition + 0.08), 0.09, rng, exciterMode, prevF > 0.0 ? prevF * detune : 0.0, portamentoGlideMs);
                        nextVoiceSlot = (nextVoiceSlot + 1) % kMaxVoices;
                    }
                    break;
                }
                case EventType::Drum: {
                    if (ev.iArg != SAYR_DRUM_REST) {
                        auto& d = drums[nextDrumSlot];
                        d.kind = ev.iArg;
                        d.age = 0.0;
                        d.phase = 0.0;
                        d.phase2 = 0.0;
                        d.phase3 = 0.0;
                        d.phase4 = 0.0;
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double rnd = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double rnd2 = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double rnd3 = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double hum = std::clamp(humanizeAmount, 0.0, 1.0);
                        d.pitchJitter = 1.0 + rnd * (0.006 + hum * 0.030);
                        d.decayJitter = std::clamp(1.0 + rnd2 * (0.04 + hum * 0.08), 0.85, 1.18);
                        d.toneJitter = std::clamp(1.0 + rnd3 * (0.05 + hum * 0.10), 0.82, 1.20);
                        const double velJitter = 1.0 + rnd * (hum * 0.14);
                        d.vel = std::clamp(ev.d1 * velJitter, 0.15, 1.0);
                        d.active = true;
                        nextDrumSlot = (nextDrumSlot + 1) % kMaxDrums;
                    }
                    break;
                }
                case EventType::Model: {
                    const int32_t clampedT = std::clamp(ev.iArg, 0, 24);
                    if (clampedT != timbreId) {
                        timbreId = clampedT;
                        configureFormants(timbreId);
                    }
                    rishaPosition = std::clamp(ev.d1, 0.0, 1.0);
                    roomAmbience = std::clamp(ev.d2, 0.0, 0.85);
                    irMix = std::clamp(ev.d3, 0.0, 1.0);
                    break;
                }
                case EventType::Drone: {
                    droneEnabled = (ev.iArg != 0);
                    if (ev.d1 > 30.0 && std::abs(ev.d1 - droneRootHz) > 0.05) {
                        droneRootHz = ev.d1;
                        configureSympatheticBank(droneRootHz);
                    }
                    droneTargetGain = std::clamp(ev.d2, 0.0, 1.0) * 0.42;
                    break;
                }
                case EventType::DroneTimbre: {
                    droneTimbreId = std::clamp(ev.iArg, 0, 2);
                    break;
                }
                case EventType::Sympathetic: {
                    sympatheticAmount = std::clamp(ev.d1, 0.0, 1.0);
                    break;
                }
                case EventType::Mixer: {
                    instrumentGain = std::clamp(ev.d1, 0.0, 1.5);
                    droneBusGain = std::clamp(ev.d2, 0.0, 1.5);
                    percussionGain = std::clamp(ev.d3, 0.0, 1.5);
                    break;
                }
                case EventType::DrumMix: {
                    dumGain = std::clamp(ev.d1, 0.0, 1.5);
                    takGain = std::clamp(ev.d2, 0.0, 1.5);
                    kaGain = std::clamp(ev.d3, 0.0, 1.5);
                    riqqGain = std::clamp(ev.d4, 0.0, 1.5);
                    break;
                }
                case EventType::MasterEQ: {
                    configureMasterEQ(ev.d1, ev.d2, ev.d3);
                    break;
                }
                case EventType::PitchBend: {
                    const double cents = std::clamp(ev.d1, -4800.0, 4800.0);
                    targetPitchRatio = std::pow(2.0, cents / 1200.0);
                    break;
                }
                case EventType::Expression: {
                    exprPressure = std::clamp(ev.d1, 0.0, 1.0);
                    exprSlide = std::clamp(ev.d2, 0.0, 1.0);
                    break;
                }
                case EventType::Articulation: {
                    courseDetuneCents = std::clamp(ev.d1, 0.0, 8.0);
                    exciterMode = std::clamp(ev.iArg, 0, 3);
                    humanizeAmount = std::clamp(ev.d2, 0.0, 1.0);
                    break;
                }
                case EventType::StereoStage: {
                    configureStereoStage(ev.d1, ev.d2);
                    break;
                }
                case EventType::Vibrato: {
                    vibratoRateHz = std::clamp(ev.d1, 0.5, 12.0);
                    vibratoDepthCents = std::clamp(ev.d2, 0.0, 65.0);
                    break;
                }
                case EventType::Portamento: {
                    portamentoGlideMs = std::clamp(ev.d1, 0.0, 400.0);
                    break;
                }
                case EventType::Compressor: {
                    const double thrDb = std::clamp(ev.d1, -24.0, -1.0);
                    compThresholdLinear = std::pow(10.0, thrDb / 20.0);
                    compRatio = std::clamp(ev.d2, 1.0, 12.0);
                    compMakeupGain = std::pow(10.0, std::clamp(ev.d3, -6.0, 12.0) / 20.0);
                    break;
                }
                case EventType::SympatheticScale: {
                    configureSympatheticScale(ev.d1, ev.d2, ev.d3, ev.d4, ev.d5);
                    break;
                }
                case EventType::HybridBody: {
                    hybridPickAttack = std::clamp(ev.d1, 0.0, 1.0);
                    hybridBodyResonance = std::clamp(ev.d2, 0.0, 1.0);
                    break;
                }
                case EventType::Sustain: {
                    const bool wasOn = sustainPedal;
                    sustainPedal = (ev.iArg != 0);
                    if (wasOn && !sustainPedal) {
                        for (auto& v : voices) {
                            if (v.active && v.sustainLatched) {
                                v.released = true;
                                v.sustainLatched = false;
                            }
                        }
                    }
                    break;
                }
                case EventType::NoteOff: {
                    const double targetF = ev.d1;
                    for (auto& v : voices) {
                        if (v.active && !v.released) {
                            const double relDiff = std::abs(v.freqHz - targetF) / std::max(20.0, targetF);
                            if (relDiff < 0.015) {
                                if (sustainPedal) {
                                    v.sustainLatched = true;
                                } else {
                                    v.released = true;
                                }
                            }
                        }
                    }
                    break;
                }
                case EventType::FXRack: {
                    fxDelayMix = std::clamp(ev.d1, 0.0, 1.0);
                    fxDelayTimeMs = std::clamp(ev.d2, 20.0, 1100.0);
                    fxDelayFeedback = std::clamp(ev.d3, 0.0, 0.88);
                    fxChorusMix = std::clamp(ev.d4, 0.0, 1.0);
                    fxSaturationDrive = std::clamp(ev.d5, 0.0, 1.0);
                    fxShimmerMix = std::clamp(ev.d6, 0.0, 1.0);
                    break;
                }
                case EventType::Panic: {
                    targetPitchRatio = 1.0;
                    smoothPitchRatio = 1.0;
                    lastTriggeredFreqHz = 0.0;
                    droneEnabled = false;
                    droneGain = 0.0;
                    for (auto& v : voices) v.active = false;
                    for (auto& d : drums) d.active = false;
                    break;
                }
            }
            r = (r + 1) & (kEventQueueSize - 1);
        }
        readHead.store(r, std::memory_order_release);
    }

    void render(float* outLeft, float* outRight, int32_t frameCount) {
        if (frameCount <= 0) return;
        int32_t offset = 0;
        while (offset < frameCount) {
            const int32_t chunk = std::min<int32_t>(frameCount - offset, kMaxBlockFrames);
            renderChunk(outLeft ? (outLeft + offset) : nullptr, outRight ? (outRight + offset) : nullptr, chunk);
            offset += chunk;
        }
    }

    void renderChunk(float* outLeft, float* outRight, int32_t frameCount) {
        const auto renderStart = std::chrono::steady_clock::now();
        drainEvents();
        if (frameCount <= 0) return;

        const int frames = std::min(frameCount, kMaxBlockFrames);
        const double invSr = 1.0 / sampleRate;

        int32_t activeCount = 0;
        for (int i = 0; i < kMaxVoices; ++i) {
            if (voices[i].active) ++activeCount;
        }

        // Write mono voice sum after (kMaxIRLength - 1) overlap history + stereo side delta
        const int histOffset = kMaxIRLength - 1;
        float voiceBlockPeak = 0.0f;
        for (int f = 0; f < frames; ++f) {
            smoothPitchRatio += (targetPitchRatio - smoothPitchRatio) * 0.0028;
            double effPitchRatio = smoothPitchRatio;
            if (vibratoDepthCents > 0.05 || exprPressure > 0.05) {
                vibratoPhase = std::fmod(vibratoPhase + kTwoPi * vibratoRateHz * invSr, kTwoPi);
                const double depth = vibratoDepthCents + exprPressure * 14.0;
                const double vibCents = std::sin(vibratoPhase) * depth;
                effPitchRatio *= std::pow(2.0, vibCents / 1200.0);
            }
            float sMono = 0.0f;
            float sDiff = 0.0f;
            for (int i = 0; i < kMaxVoices; ++i) {
                if (voices[i].active) {
                    const float sample = voices[i].nextSample(rng, effPitchRatio, exprPressure, exprSlide, sustainPedal);
                    const float l = sample * voices[i].panL;
                    const float r = sample * voices[i].panR;
                    sMono += 0.5f * (l + r);
                    sDiff += 0.5f * (l - r);
                }
            }
            convInputBuf[histOffset + f] = sMono;
            dryMonoBuf[f] = sMono;
            stereoDeltaBuf[f] = sDiff;
            const float absS = std::fabs(sMono);
            if (absS > voiceBlockPeak) voiceBlockPeak = absS;
        }

        // Select active IR (external custom .wav IR or built-in acoustic body IR)
        const bool customActive = useCustomIR.load(std::memory_order_acquire);
        const int32_t irLen = customActive
            ? std::clamp(customIRLength.load(std::memory_order_acquire), 1, kMaxIRLength)
            : kBuiltInIRLength;
        const uint32_t curIrGen = irGeneration.load(std::memory_order_acquire);
        if (curIrGen != lastSeenIrGeneration) {
            lastSeenIrGeneration = curIrGen;
            irFadeSamplesRemaining = 256; // click-free 256-sample raised-cosine fade-in on IR switch
        }
        int irSlotIdx = 0;
        switch (timbreId) {
            case SAYR_TIMBRE_GUITAR:
            case SAYR_TIMBRE_CONCERT_PIANO:
            case SAYR_TIMBRE_ACOUSTIC_BASS:
            case SAYR_TIMBRE_ELECTRIC_BASS:
            case SAYR_TIMBRE_FRETLESS_BASS: irSlotIdx = 1; break;
            case SAYR_TIMBRE_QANUN:
            case SAYR_TIMBRE_BAGLAMA:
            case SAYR_TIMBRE_SANTUR:
            case SAYR_TIMBRE_SETAR:
            case SAYR_TIMBRE_TANBUR:
            case SAYR_TIMBRE_HARPSICHORD:
            case SAYR_TIMBRE_CLAVICHORD:
            case SAYR_TIMBRE_CELESTA: irSlotIdx = 2; break;
            case SAYR_TIMBRE_NEY:
            case SAYR_TIMBRE_DUDUK:
            case SAYR_TIMBRE_PERSIAN_NEY:
            case SAYR_TIMBRE_PIPE_ORGAN:
            case SAYR_TIMBRE_HARMONIUM:
            case SAYR_TIMBRE_MODAL_VOICE: irSlotIdx = 3; break;
            case SAYR_TIMBRE_BOWED:
            case SAYR_TIMBRE_KAMANCHEH:
            case SAYR_TIMBRE_UPRIGHT_ARCO: irSlotIdx = 4; break;
            default: irSlotIdx = 0; break;
        }
        const float* irPtr = customActive
            ? customIRSlots[activeCustomIRSlot.load(std::memory_order_acquire)].data()
            : bodyIRs[irSlotIdx].data();

        // CPU Optimization: bypass vDSP_conv completely when voice energy & IR tail are silent
        if (voiceBlockPeak > 1e-6f || activeCount > 0) {
            convTailFramesRemaining = irLen + frames;
        }
        if (convTailFramesRemaining > 0 && irMix > 0.002) {
            const int startIdx = histOffset - (irLen - 1);
            vDSP_conv(
                convInputBuf.data() + startIdx, 1,
                irPtr + (irLen - 1), -1,
                convOutputBuf.data(), 1,
                static_cast<vDSP_Length>(frames),
                static_cast<vDSP_Length>(irLen)
            );
            if (irFadeSamplesRemaining > 0) {
                for (int f = 0; f < frames && irFadeSamplesRemaining > 0; ++f) {
                    const double prog = 1.0 - (static_cast<double>(irFadeSamplesRemaining) / 256.0);
                    const float gain = static_cast<float>(0.5 - 0.5 * std::cos(3.14159265358979323846 * prog));
                    convOutputBuf[f] *= gain;
                    --irFadeSamplesRemaining;
                }
            }
            convTailFramesRemaining = std::max(0, convTailFramesRemaining - frames);
        } else {
            std::memset(convOutputBuf.data(), 0, static_cast<size_t>(frames) * sizeof(float));
        }

        // Shift overlap history for next block
        std::memmove(
            convInputBuf.data(),
            convInputBuf.data() + frames,
            static_cast<size_t>(histOffset) * sizeof(float)
        );

        const float irBlend = static_cast<float>(irMix);
        // Frente 1: Audible Close (Rosette) <-> Room mic ambience blend
        const float wetAmt = static_cast<float>(std::clamp(roomAmbience + (stereoMicPos - 0.35) * 0.28, 0.0, 0.88));
        const auto busProf = busProfileFor(timbreId);
        const double effIRMix = std::clamp(static_cast<double>(irBlend) * busProf.irWeight, 0.0, 1.0);
        const double effDryMix = 1.0 - effIRMix * 0.72;
        float peak = 0.0f;
        double sumSq = 0.0;

        for (int f = 0; f < frames; ++f) {
            const double drySample = static_cast<double>(dryMonoBuf[f]);
            const double convSample = static_cast<double>(convOutputBuf[f]);
            const double bodyBase = drySample * effDryMix + convSample * effIRMix;
            const double formant = (bodyM1.process(bodyBase) * 0.48
                + bodyM2.process(bodyBase) * 0.36
                + bodyM3.process(bodyBase) * 0.22) * busProf.formantWeight;
            double pickTransient = 0.0;
            if (pickBurstEnv > 0.0004 && busProf.pickWeight > 0.01) {
                rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                const double nPick = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                pickTransient = nPick * pickBurstEnv * 0.16;
                pickBurstEnv *= 0.965;
            } else if (pickBurstEnv > 0.0004) {
                pickBurstEnv *= 0.90;
            }
            double plateRes = 0.0;
            if (hybridBodyResonance > 0.01 && busProf.plateWeight > 0.01) {
                const double excite = bodyBase + pickTransient;
                plateRes = (plateM1.process(excite) * 0.45 + plateM2.process(excite) * 0.35 + plateM3.process(excite) * 0.20) * hybridBodyResonance * 0.42 * busProf.plateWeight;
            }
            const double rawInstMono = (bodyBase + formant + pickTransient + plateRes) * instrumentGain;
            const double instMono = micAir.process(micWarmth.process(rawInstMono));
            const double instSide = static_cast<double>(stereoDeltaBuf[f]) * instrumentGain * 0.85 * stereoWidth;

            // 5-String Modal Sympathetic Bank + Coupled 3-String Waveguide Bank
            double sympL = 0.0;
            double sympR = 0.0;
            const double effSymp = sympatheticAmount * busProf.sympWeight;
            if (effSymp > 0.005) {
                const double s1 = symp1.process(instMono);
                const double s2 = symp2.process(instMono);
                const double s3 = symp3.process(instMono);
                const double s4 = symp4.process(instMono);
                const double s5 = symp5.process(instMono);
                double wgL = 0.0, wgR = 0.0;
                sympWaveguide.process(instMono, wgL, wgR);
                const double amt = effSymp * 0.22;
                const double wgAmt = effSymp * 0.20;
                sympL = (s1 * 0.44 + s2 * 0.56 + s3 * 0.36 + s4 * 0.48 + s5 * 0.28) * amt + wgL * wgAmt;
                sympR = (s1 * 0.44 + s2 * 0.30 + s3 * 0.56 + s4 * 0.32 + s5 * 0.50) * amt + wgR * wgAmt;
            }

            // 3-Texture Master Drone (Bourdon, Tanpura, Pad)
            double droneL = 0.0;
            double droneR = 0.0;
            const double target = droneEnabled ? droneTargetGain : 0.0;
            droneGain += (target - droneGain) * 0.0018;
            if (droneGain > 0.0001) {
                const double f1 = droneRootHz;
                const double f2 = f1 * 1.5;
                const double f3 = f1 * 2.0;
                dronePhase1 = std::fmod(dronePhase1 + kTwoPi * f1 * invSr, kTwoPi);
                dronePhase2 = std::fmod(dronePhase2 + kTwoPi * f2 * invSr, kTwoPi);
                dronePhase3 = std::fmod(dronePhase3 + kTwoPi * f3 * invSr, kTwoPi);
                droneLfoPhase = std::fmod(droneLfoPhase + kTwoPi * 0.22 * invSr, kTwoPi);

                const double scale = droneGain * 0.42 * droneBusGain;
                if (droneTimbreId == SAYR_DRONE_TANPURA) {
                    // Shimmering Jiwari overtone sweep
                    const double sweep = 0.5 + 0.5 * std::sin(droneLfoPhase * 1.7);
                    const double shimmer = 0.40 * std::sin(dronePhase1)
                        + (0.26 + 0.14 * sweep) * std::sin(dronePhase1 * 2.0)
                        + (0.18 + 0.12 * (1.0 - sweep)) * std::sin(dronePhase1 * 3.0)
                        + 0.24 * std::sin(dronePhase2)
                        + (0.14 * sweep) * std::sin(dronePhase3 * 2.0)
                        + (0.09 * (1.0 - sweep)) * std::sin(dronePhase1 * 5.0);
                    const double spread = 0.16 * std::sin(dronePhase2 + 0.8) * sweep;
                    droneL = (shimmer + spread) * scale;
                    droneR = (shimmer - spread) * scale;
                } else if (droneTimbreId == SAYR_DRONE_PAD) {
                    // Velvety stereo detuned unison pad
                    dronePhaseDetL = std::fmod(dronePhaseDetL + kTwoPi * (f1 * 1.0032) * invSr, kTwoPi);
                    dronePhaseDetR = std::fmod(dronePhaseDetR + kTwoPi * (f1 * 0.9968) * invSr, kTwoPi);
                    const double breath = 0.86 + 0.14 * std::sin(droneLfoPhase);
                    const double basePad = 0.44 * std::sin(dronePhase1) + 0.26 * std::sin(dronePhase2) + 0.16 * std::sin(dronePhase3);
                    droneL = (basePad + 0.30 * std::sin(dronePhaseDetL) + 0.14 * std::sin(dronePhaseDetL * 2.0)) * breath * scale;
                    droneR = (basePad + 0.30 * std::sin(dronePhaseDetR) + 0.14 * std::sin(dronePhaseDetR * 2.0)) * breath * scale;
                } else {
                    // Bourdon: warm fundamental + 3:2 fifth with slow breathing LFO
                    const double breath = 0.90 + 0.10 * std::sin(droneLfoPhase);
                    const double d = (0.52 * std::sin(dronePhase1)
                        + 0.24 * std::sin(dronePhase1 * 2.0)
                        + 0.30 * std::sin(dronePhase2)
                        + 0.14 * std::sin(dronePhase3)) * breath * scale;
                    droneL = d;
                    droneR = d;
                }
            }

            // Percussion Voices (with upgraded membrane/rim/jingle physics & stereo placement)
            double percL = 0.0;
            double percR = 0.0;
            for (int i = 0; i < kMaxDrums; ++i) {
                auto& d = drums[i];
                if (!d.active) continue;
                const double t = d.age;
                switch (d.kind) {
                    case SAYR_DRUM_DUM: {
                        // Circular membrane Bessel modes (1.000, 1.594, 2.136, 2.296) + round-robin decay/tone variation
                        const double pitch = (64.0 + 84.0 * std::exp(-t * 29.0)) * d.pitchJitter;
                        d.phase += kTwoPi * pitch * invSr;
                        d.phase2 += kTwoPi * (pitch * 1.594) * invSr;
                        d.phase3 += kTwoPi * (pitch * 2.136) * invSr;
                        d.phase4 += kTwoPi * (pitch * 2.296) * invSr;
                        const double m0 = std::sin(d.phase) * std::exp(-t * 6.8 * d.decayJitter);
                        const double m1 = 0.26 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 16.5 * d.decayJitter);
                        const double m2 = 0.14 * d.toneJitter * std::sin(d.phase3) * std::exp(-t * 28.0 * d.decayJitter);
                        const double m3 = 0.09 * d.toneJitter * std::sin(d.phase4) * std::exp(-t * 36.0 * d.decayJitter);
                        const double s = (m0 + m1 + m2 + m3) * 0.54 * d.vel * dumGain;
                        percL += s;
                        percR += s;
                        if (t > 0.48) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_TAK: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double fRim = 455.0 * d.pitchJitter;
                        d.phase += kTwoPi * fRim * invSr;
                        d.phase2 += kTwoPi * (fRim * 1.594) * invSr;
                        d.phase3 += kTwoPi * (fRim * 2.296) * invSr;
                        const double modal = 0.42 * std::sin(d.phase) + 0.24 * d.toneJitter * std::sin(d.phase2) + 0.16 * d.toneJitter * std::sin(d.phase3);
                        const double s = (modal + 0.36 * d.toneJitter * noise * std::exp(-t * 58.0 * d.decayJitter)) * std::exp(-t * 34.0 * d.decayJitter) * 0.38 * d.vel * takGain;
                        percL += s * 0.86;
                        percR += s * 1.12;
                        if (t > 0.17) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_KA: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double fKa = 675.0 * d.pitchJitter;
                        d.phase += kTwoPi * fKa * invSr;
                        d.phase2 += kTwoPi * (fKa * 1.594) * invSr;
                        d.phase3 += kTwoPi * (fKa * 2.136) * invSr;
                        const double modal = 0.34 * std::sin(d.phase) + 0.20 * d.toneJitter * std::sin(d.phase2) + 0.14 * d.toneJitter * std::sin(d.phase3);
                        const double s = (modal + 0.48 * d.toneJitter * noise) * std::exp(-t * 50.0 * d.decayJitter) * 0.25 * d.vel * kaGain;
                        percL += s * 1.14;
                        percR += s * 0.84;
                        if (t > 0.11) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_RIQQ: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double fJingle = 5180.0 * d.pitchJitter;
                        d.phase += kTwoPi * fJingle * invSr;
                        d.phase2 += kTwoPi * (fJingle * 1.31) * invSr;
                        d.phase3 += kTwoPi * (fJingle * 1.73) * invSr;
                        const double shimmer = 0.32 * std::sin(d.phase)
                            + 0.26 * d.toneJitter * std::sin(d.phase2)
                            + 0.22 * d.toneJitter * std::sin(d.phase3)
                            + 0.44 * d.toneJitter * noise;
                        const double s = shimmer * std::exp(-t * 36.0 * d.decayJitter) * 0.22 * d.vel * riqqGain;
                        percL += s * 0.78;
                        percR += s * 1.20;
                        if (t > 0.16) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_BENDIR: {
                        // North African frame drum with buzzing gut snares stretched under the head
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double pitch = (92.0 + 36.0 * std::exp(-t * 20.0)) * d.pitchJitter;
                        d.phase += kTwoPi * pitch * invSr;
                        d.phase2 += kTwoPi * (pitch * 1.594) * invSr;
                        d.phase3 += kTwoPi * (pitch * 3.12) * invSr;
                        const double head = std::sin(d.phase) * std::exp(-t * 6.0 * d.decayJitter) + 0.28 * std::sin(d.phase2) * std::exp(-t * 14.0 * d.decayJitter);
                        const double snareBuzz = (0.34 * noise + 0.18 * std::sin(d.phase3)) * d.toneJitter * std::exp(-t * 11.5 * d.decayJitter) * (0.55 + 0.45 * std::abs(std::sin(d.phase)));
                        const double s = (head + snareBuzz) * 0.48 * d.vel * dumGain;
                        percL += s * 0.96;
                        percR += s * 1.04;
                        if (t > 0.42) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_DARBUKA_SLAP: {
                        // Crisp high-tension rim slap / pop
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double fSlap = 1180.0 * d.pitchJitter;
                        d.phase += kTwoPi * fSlap * invSr;
                        d.phase2 += kTwoPi * (fSlap * 1.62) * invSr;
                        const double snap = (0.52 * d.toneJitter * noise * std::exp(-t * 72.0 * d.decayJitter) + 0.36 * std::sin(d.phase) + 0.22 * d.toneJitter * std::sin(d.phase2)) * std::exp(-t * 42.0 * d.decayJitter);
                        const double s = snap * 0.44 * d.vel * takGain;
                        percL += s * 1.08;
                        percR += s * 0.92;
                        if (t > 0.12) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_DAF: {
                        // Persian deep frame drum with cascading interior metal rings
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double pitch = (74.0 + 48.0 * std::exp(-t * 18.0)) * d.pitchJitter;
                        d.phase += kTwoPi * pitch * invSr;
                        d.phase2 += kTwoPi * (pitch * 1.594) * invSr;
                        d.phase3 += kTwoPi * (3650.0 * d.pitchJitter) * invSr;
                        d.phase4 += kTwoPi * (4920.0 * d.pitchJitter) * invSr;
                        const double body = (std::sin(d.phase) * std::exp(-t * 5.2 * d.decayJitter) + 0.24 * std::sin(d.phase2) * std::exp(-t * 12.0 * d.decayJitter));
                        const double rings = (0.28 * std::sin(d.phase3) + 0.22 * std::sin(d.phase4) + 0.36 * noise) * d.toneJitter * std::exp(-t * 13.0 * d.decayJitter) * (1.0 - std::exp(-t * 65.0));
                        const double s = (body * 0.56 + rings * 0.36) * d.vel * dumGain;
                        percL += s * 0.90;
                        percR += s * 1.10;
                        if (t > 0.50) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_DRUMLAB_KICK: {
                        // DrumLab Kick: sub-sine pitch drop (148 Hz -> 45 Hz) + crisp beater click
                        const double fKick = (45.0 + 103.0 * std::exp(-t * 36.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fKick * invSr;
                        const double click = std::sin(t * kTwoPi * 1650.0) * std::exp(-t * 240.0 * d.decayJitter) * 0.28 * d.toneJitter;
                        const double sub = std::sin(d.phase) * std::exp(-t * 6.8 * d.decayJitter);
                        const double s = std::tanh((sub * 0.88 + click) * 1.25) * 0.68 * d.vel * dumGain;
                        percL += s;
                        percR += s;
                        if (t > 0.42) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_DRUMLAB_SNARE: {
                        // DrumLab Snare: 192 Hz shell resonance + tight snare-wire filtered noise
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double fShell = (192.0 + 62.0 * std::exp(-t * 48.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fShell * invSr;
                        d.phase2 += kTwoPi * (fShell * 1.73) * invSr;
                        const double body = (0.58 * std::sin(d.phase) + 0.22 * d.toneJitter * std::sin(d.phase2)) * std::exp(-t * 22.0 * d.decayJitter);
                        const double wires = noise * d.toneJitter * std::exp(-t * 17.5 * d.decayJitter) * 0.62;
                        const double s = (body + wires) * 0.52 * d.vel * takGain;
                        percL += s * 0.96;
                        percR += s * 1.04;
                        if (t > 0.26) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_DRUMLAB_HAT: {
                        // DrumLab Closed Hi-Hat: 4-oscillator metallic cluster + crispy high-frequency noise
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (4180.0 * d.pitchJitter) * invSr;
                        d.phase2 += kTwoPi * (5630.0 * d.pitchJitter) * invSr;
                        d.phase3 += kTwoPi * (7390.0 * d.pitchJitter) * invSr;
                        d.phase4 += kTwoPi * (9410.0 * d.pitchJitter) * invSr;
                        const double metal = 0.25 * (std::sin(d.phase) + std::sin(d.phase2) + std::sin(d.phase3) + std::sin(d.phase4));
                        const double s = (metal * 0.55 * d.toneJitter + noise * 0.45) * std::exp(-t * 44.0 * d.decayJitter) * 0.34 * d.vel * riqqGain;
                        percL += s * 1.08;
                        percR += s * 0.92;
                        if (t > 0.11) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_OPEN_HAT: {
                        // Open Hi-Hat: extended metallic shimmer + sizzling air decay
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (3920.0 * d.pitchJitter) * invSr;
                        d.phase2 += kTwoPi * (5410.0 * d.pitchJitter) * invSr;
                        d.phase3 += kTwoPi * (7120.0 * d.pitchJitter) * invSr;
                        d.phase4 += kTwoPi * (9180.0 * d.pitchJitter) * invSr;
                        const double metal = 0.25 * (std::sin(d.phase) + std::sin(d.phase2) + std::sin(d.phase3) + std::sin(d.phase4));
                        const double s = (metal * 0.52 * d.toneJitter + noise * 0.48) * std::exp(-t * 7.8 * d.decayJitter) * 0.36 * d.vel * riqqGain;
                        percL += s * 1.12;
                        percR += s * 0.88;
                        if (t > 0.52) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_RIDE: {
                        // Ride Cymbal: crystalline bronze ping + long shimmering bow sustain
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (2840.0 * d.pitchJitter) * invSr;
                        d.phase2 += kTwoPi * (4370.0 * d.pitchJitter) * invSr;
                        d.phase3 += kTwoPi * (6190.0 * d.pitchJitter) * invSr;
                        d.phase4 += kTwoPi * (8420.0 * d.pitchJitter) * invSr;
                        const double ping = (0.45 * std::sin(d.phase) + 0.35 * std::sin(d.phase2)) * std::exp(-t * 16.0 * d.decayJitter);
                        const double wash = (0.28 * std::sin(d.phase3) + 0.24 * std::sin(d.phase4) + 0.32 * noise) * std::exp(-t * 3.4 * d.decayJitter);
                        const double s = (ping * 0.62 + wash * 0.42 * d.toneJitter) * 0.36 * d.vel * riqqGain;
                        percL += s * 0.82;
                        percR += s * 1.18;
                        if (t > 0.95) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_CRASH: {
                        // Crash Cymbal: wide broadband bronze impact + lush stereo wash
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (2140.0 * d.pitchJitter) * invSr;
                        d.phase2 += kTwoPi * (3580.0 * d.pitchJitter) * invSr;
                        d.phase3 += kTwoPi * (5490.0 * d.pitchJitter) * invSr;
                        d.phase4 += kTwoPi * (7880.0 * d.pitchJitter) * invSr;
                        const double cluster = 0.25 * (std::sin(d.phase) + std::sin(d.phase2) + std::sin(d.phase3) + std::sin(d.phase4));
                        const double env = (1.0 - std::exp(-t * 180.0)) * std::exp(-t * 2.6 * d.decayJitter);
                        const double s = (cluster * 0.46 + noise * 0.54 * d.toneJitter) * env * 0.42 * d.vel * riqqGain;
                        percL += s * 1.15;
                        percR += s * 0.85;
                        if (t > 1.25) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_TOM_LOW: {
                        // Floor Tom: 84Hz resonant membrane with warm downward pitch envelope
                        const double fTom = (84.0 + 48.0 * std::exp(-t * 24.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fTom * invSr;
                        d.phase2 += kTwoPi * (fTom * 1.594) * invSr;
                        const double s = (std::sin(d.phase) * std::exp(-t * 5.8 * d.decayJitter) + 0.24 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 15.0 * d.decayJitter)) * 0.56 * d.vel * dumGain;
                        percL += s * 0.86;
                        percR += s * 1.14;
                        if (t > 0.52) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_TOM_MID: {
                        // Rack Tom Mid: 126Hz punchy shell
                        const double fTom = (126.0 + 58.0 * std::exp(-t * 28.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fTom * invSr;
                        d.phase2 += kTwoPi * (fTom * 1.594) * invSr;
                        const double s = (std::sin(d.phase) * std::exp(-t * 7.6 * d.decayJitter) + 0.26 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 19.0 * d.decayJitter)) * 0.52 * d.vel * dumGain;
                        percL += s * 0.94;
                        percR += s * 1.06;
                        if (t > 0.42) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_TOM_HIGH: {
                        // Rack Tom High: 176Hz bright melodic tom
                        const double fTom = (176.0 + 72.0 * std::exp(-t * 32.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fTom * invSr;
                        d.phase2 += kTwoPi * (fTom * 1.594) * invSr;
                        const double s = (std::sin(d.phase) * std::exp(-t * 9.5 * d.decayJitter) + 0.28 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 23.0 * d.decayJitter)) * 0.48 * d.vel * takGain;
                        percL += s * 1.12;
                        percR += s * 0.88;
                        if (t > 0.34) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_RIMSHOT: {
                        // Cross-Stick / Rimshot: woody 460Hz + 1680Hz sharp rim crack
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (460.0 * d.pitchJitter) * invSr;
                        d.phase2 += kTwoPi * (1680.0 * d.pitchJitter) * invSr;
                        d.phase3 += kTwoPi * (2940.0 * d.pitchJitter) * invSr;
                        const double crack = (0.48 * std::sin(d.phase) + 0.34 * std::sin(d.phase2) + 0.22 * std::sin(d.phase3) + 0.35 * noise) * std::exp(-t * 52.0 * d.decayJitter);
                        const double s = crack * 0.46 * d.vel * takGain;
                        percL += s * 0.90;
                        percR += s * 1.10;
                        if (t > 0.11) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_CLAP: {
                        // Hand Clap / Palmas: 4-tap micro-flam burst + warm midrange room tail
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        double burst = 0.0;
                        if (t < 0.009) burst = std::exp(-t * 160.0);
                        else if (t < 0.019) burst = std::exp(-(t - 0.009) * 150.0) * 0.88;
                        else if (t < 0.030) burst = std::exp(-(t - 0.019) * 140.0) * 0.82;
                        else burst = std::exp(-(t - 0.030) * 20.0 * d.decayJitter) * 0.72;
                        d.phase += kTwoPi * (1120.0 * d.pitchJitter) * invSr;
                        const double body = noise * 0.76 + 0.24 * std::sin(d.phase) * noise;
                        const double s = body * burst * 0.54 * d.vel * takGain;
                        percL += s * 1.06;
                        percR += s * 0.94;
                        if (t > 0.26) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_CAJON_BASS: {
                        // Flamenco / Peruvian Cajon Bass: warm 76Hz wooden box thump + front-plate knock
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        const double fBox = (76.0 + 52.0 * std::exp(-t * 34.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fBox * invSr;
                        d.phase2 += kTwoPi * (235.0 * d.pitchJitter) * invSr;
                        const double low = std::sin(d.phase) * std::exp(-t * 9.8 * d.decayJitter);
                        const double knock = (0.30 * std::sin(d.phase2) + 0.22 * noise) * std::exp(-t * 48.0 * d.decayJitter);
                        const double s = (low * 0.85 + knock) * 0.60 * d.vel * dumGain;
                        percL += s * 0.98;
                        percR += s * 1.02;
                        if (t > 0.34) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_CAJON_SNARE: {
                        // Cajon Snare Slap: crisp plywood corner slap + buzzing internal snare strings
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (310.0 * d.pitchJitter) * invSr;
                        d.phase2 += kTwoPi * (1420.0 * d.pitchJitter) * invSr;
                        const double wood = (0.42 * std::sin(d.phase) + 0.24 * std::sin(d.phase2)) * std::exp(-t * 36.0 * d.decayJitter);
                        const double wires = noise * d.toneJitter * std::exp(-t * 24.0 * d.decayJitter) * 0.56;
                        const double s = (wood + wires) * 0.50 * d.vel * takGain;
                        percL += s * 1.05;
                        percR += s * 0.95;
                        if (t > 0.22) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_CONGA_OPEN: {
                        // Open Conga / Atabaque: resonant hand-tuned drum 196Hz with harmonic overtone
                        const double fConga = (196.0 + 42.0 * std::exp(-t * 26.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fConga * invSr;
                        d.phase2 += kTwoPi * (fConga * 1.56) * invSr;
                        const double tone = std::sin(d.phase) * std::exp(-t * 8.4 * d.decayJitter) + 0.26 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 22.0 * d.decayJitter);
                        const double s = tone * 0.52 * d.vel * dumGain;
                        percL += s * 0.88;
                        percR += s * 1.12;
                        if (t > 0.36) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_CONGA_SLAP: {
                        // Conga Slap / Quinto: dry high-tension palm pop
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (780.0 * d.pitchJitter) * invSr;
                        d.phase2 += kTwoPi * (1520.0 * d.pitchJitter) * invSr;
                        const double pop = (0.44 * std::sin(d.phase) + 0.26 * std::sin(d.phase2) + 0.42 * noise * std::exp(-t * 68.0)) * std::exp(-t * 44.0 * d.decayJitter);
                        const double s = pop * 0.48 * d.vel * takGain;
                        percL += s * 1.10;
                        percR += s * 0.90;
                        if (t > 0.14) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_AGOGO_BELL: {
                        // Agogo / Gongue / Cowbell: bright dual-mode struck iron bell
                        const double fBell = 880.0 * d.pitchJitter;
                        d.phase += kTwoPi * fBell * invSr;
                        d.phase2 += kTwoPi * (fBell * 1.504) * invSr;
                        d.phase3 += kTwoPi * (fBell * 2.756) * invSr;
                        const double bell = 0.52 * std::sin(d.phase) * std::exp(-t * 11.5 * d.decayJitter)
                            + 0.36 * std::sin(d.phase2) * std::exp(-t * 16.0 * d.decayJitter)
                            + 0.18 * d.toneJitter * std::sin(d.phase3) * std::exp(-t * 28.0 * d.decayJitter);
                        const double s = bell * 0.42 * d.vel * kaGain;
                        percL += s * 0.80;
                        percR += s * 1.20;
                        if (t > 0.34) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_SHAKER_CAXIXI: {
                        // Shaker / Caxixi: rhythmic granular basket bead envelope
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * (5850.0 * d.pitchJitter) * invSr;
                        const double swell = std::sin(std::min(1.0, t / 0.045) * 3.14159265358979323846) * std::exp(-t * 22.0 * d.decayJitter);
                        const double beads = (0.65 * noise + 0.35 * std::sin(d.phase) * noise) * swell;
                        const double s = beads * 0.38 * d.vel * riqqGain;
                        percL += s * 1.14;
                        percR += s * 0.86;
                        if (t > 0.16) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_SURDO_ZABUMBA: {
                        // Brazilian Surdo / Zabumba: deep 56Hz felt-mallet resonance
                        const double fSurdo = (56.0 + 34.0 * std::exp(-t * 18.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fSurdo * invSr;
                        d.phase2 += kTwoPi * (fSurdo * 1.594) * invSr;
                        const double bloom = 1.0 - std::exp(-t * 140.0);
                        const double skin = (std::sin(d.phase) * std::exp(-t * 4.4 * d.decayJitter) + 0.22 * std::sin(d.phase2) * std::exp(-t * 12.0 * d.decayJitter)) * bloom;
                        const double s = std::tanh(skin * 1.20) * 0.64 * d.vel * dumGain;
                        percL += s;
                        percR += s;
                        if (t > 0.68) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_TABLA_DAYAN: {
                        // Hindustani Tabla Dayan (Na/Tin): harmonic syahi-loaded circular membrane (1:2:3 harmonic modes)
                        const double fTabla = (312.0 + 18.0 * std::exp(-t * 22.0)) * d.pitchJitter;
                        d.phase += kTwoPi * fTabla * invSr;
                        d.phase2 += kTwoPi * (fTabla * 2.0) * invSr;
                        d.phase3 += kTwoPi * (fTabla * 3.01) * invSr;
                        const double ring = 0.56 * std::sin(d.phase) * std::exp(-t * 7.2 * d.decayJitter)
                            + 0.32 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 10.5 * d.decayJitter)
                            + 0.16 * d.toneJitter * std::sin(d.phase3) * std::exp(-t * 18.0 * d.decayJitter);
                        const double s = ring * 0.46 * d.vel * takGain;
                        percL += s * 0.92;
                        percR += s * 1.08;
                        if (t > 0.46) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_808_SUB: {
                        // 808 Sub Kick: long pitched 42Hz sine tail + crisp transient punch
                        const double f808 = (42.0 + 118.0 * std::exp(-t * 42.0)) * d.pitchJitter;
                        d.phase += kTwoPi * f808 * invSr;
                        const double sub = std::sin(d.phase) * std::exp(-t * 3.2 * d.decayJitter);
                        const double punch = std::sin(t * kTwoPi * 1200.0) * std::exp(-t * 280.0) * 0.18;
                        const double s = std::tanh((sub * 0.94 + punch) * 1.35) * 0.70 * d.vel * dumGain;
                        percL += s;
                        percR += s;
                        if (t > 0.85) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_CLAVE_WOOD: {
                        // Rosewood Clave / Woodblock: resonant 2420Hz + 3810Hz woody strike
                        const double fClave = 2420.0 * d.pitchJitter;
                        d.phase += kTwoPi * fClave * invSr;
                        d.phase2 += kTwoPi * (fClave * 1.574) * invSr;
                        const double wood = (0.70 * std::sin(d.phase) + 0.30 * d.toneJitter * std::sin(d.phase2)) * std::exp(-t * 48.0 * d.decayJitter);
                        const double s = wood * 0.42 * d.vel * kaGain;
                        percL += s * 1.12;
                        percR += s * 0.88;
                        if (t > 0.10) d.active = false;
                        break;
                    }
                    default:
                        d.active = false;
                        break;
                }
                d.age += invSr;
            }

            const double preL = (instMono + instSide) + sympL + droneL + percL * percussionGain;
            const double preR = (instMono - instSide) + sympR + droneR + percR * percussionGain;
            const double midBus = 0.5 * (preL + preR);
            const double sideBus = 0.5 * (preL - preR) * stereoWidth;
            double mixL = midBus + sideBus;
            double mixR = midBus - sideBus;

            // Post-FX Rack Stage 1: Asymmetric Tube Saturation
            if (fxSaturationDrive > 0.005) {
                const double drv = 1.0 + fxSaturationDrive * 3.6;
                const double comp = 1.0 / (1.0 + fxSaturationDrive * 0.65);
                mixL = (std::tanh(mixL * drv + 0.06 * fxSaturationDrive) - std::tanh(0.06 * fxSaturationDrive)) * comp;
                mixR = (std::tanh(mixR * drv + 0.06 * fxSaturationDrive) - std::tanh(0.06 * fxSaturationDrive)) * comp;
            }

            // Post-FX Rack Stage 2: BBD Stereo Chorus
            float fxL = static_cast<float>(mixL), fxR = static_cast<float>(mixR);
            bbdChorus.process(fxL, fxR, static_cast<float>(fxChorusMix), fxL, fxR);

            // Post-FX Rack Stage 3: Stereo Tape Delay
            tapeDelay.process(fxL, fxR, static_cast<float>(fxDelayMix), fxDelayTimeMs, fxDelayFeedback, fxL, fxR);

            // Stage 4: Chamber Reverb + Shimmer Reverb
            float wetL = 0.0f, wetR = 0.0f;
            reverb.process(fxL, fxR, wetAmt, wetL, wetR);
            shimmerFx.process(wetL, wetR, static_cast<float>(fxShimmerMix), wetL, wetR);

            // 3-Band Master EQ + Configurable Soft-Knee Optical Compressor + Soft True-Peak Limiter
            const double eqL = eqHighL.process(eqMidL.process(eqLowL.process(static_cast<double>(wetL))));
            const double eqR = eqHighR.process(eqMidR.process(eqLowR.process(static_cast<double>(wetR))));
            const double det = std::max(std::abs(eqL), std::abs(eqR));
            const double envCoeff = (det > compEnv) ? 0.008 : 0.00065;
            compEnv += (det - compEnv) * envCoeff;
            double compGain = 1.0;
            if (compEnv > compThresholdLinear && compRatio > 1.01) {
                const double over = compEnv - compThresholdLinear;
                const double target = compThresholdLinear + over / compRatio;
                compGain = target / std::max(1e-6, compEnv);
            }
            const double totalCompGain = compGain * compMakeupGain;
            float outL = static_cast<float>(std::tanh(eqL * totalCompGain));
            float outR = static_cast<float>(std::tanh(eqR * totalCompGain));
            if (!std::isfinite(outL) || std::abs(outL) < 1e-24f) outL = 0.0f;
            if (!std::isfinite(outR) || std::abs(outR) < 1e-24f) outR = 0.0f;

            if (outLeft) outLeft[f] = outL;
            if (outRight) outRight[f] = outR;

            // Decimate master mono output (every 6 samples -> 8kHz effective rate for 256-sample scope & spectrum)
            if (++scopeDecimCounter >= 6) {
                scopeDecimCounter = 0;
                const uint32_t wIdx = scopeWriteIdx.load(std::memory_order_relaxed);
                scopeRing[wIdx & (kScopeSize - 1)] = 0.5f * (outL + outR);
                scopeWriteIdx.store(wIdx + 1, std::memory_order_release);
            }

            const float absMax = std::max(std::abs(outL), std::abs(outR));
            if (absMax > peak) peak = absMax;
            sumSq += 0.5 * (static_cast<double>(outL) * outL + static_cast<double>(outR) * outR);
        }

        for (int f = frames; f < frameCount; ++f) {
            if (outLeft) outLeft[f] = 0.0f;
            if (outRight) outRight[f] = 0.0f;
        }

        const double blockMeanSq = sumSq / std::max(1, frames);
        const double lufsAlpha = 1.0 - std::exp(-static_cast<double>(frames) / std::max(1.0, sampleRate * 0.40));
        lufsPower += (blockMeanSq - lufsPower) * lufsAlpha;
        const float lufsVal = static_cast<float>(std::clamp(-0.691 + 10.0 * std::log10(std::max(1e-10, lufsPower)), -70.0, 0.0));
        const float rms = static_cast<float>(std::sqrt(blockMeanSq));
        double lastCompGain = 1.0;
        if (compEnv > compThresholdLinear && compRatio > 1.01) {
            lastCompGain = (compThresholdLinear + (compEnv - compThresholdLinear) / compRatio) / std::max(1e-6, compEnv);
        }
        const float grDb = static_cast<float>(std::max(0.0, -20.0 * std::log10(std::max(1e-4, lastCompGain))));
        telemetryVoices.store(activeCount, std::memory_order_relaxed);
        telemetryPeak.store(peak, std::memory_order_relaxed);
        telemetryRms.store(rms, std::memory_order_relaxed);
        telemetryGainReductionDb.store(grDb, std::memory_order_relaxed);
        telemetryLufs.store(lufsVal, std::memory_order_relaxed);
        const auto renderElapsedNs = std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now() - renderStart).count();
        const double budgetNs = (static_cast<double>(frames) / std::max(8000.0, sampleRate)) * 1e9;
        const float rawCpuPct = static_cast<float>(std::clamp((static_cast<double>(renderElapsedNs) / std::max(1.0, budgetNs)) * 100.0, 0.1, 99.0));
        smoothedCpuPercent = smoothedCpuPercent * 0.85f + rawCpuPct * 0.15f;
        telemetryCpu.store(smoothedCpuPercent, std::memory_order_relaxed);
    }

    int32_t copyWaveform(float* dst, int32_t maxSamples) const {
        if (!dst || maxSamples <= 0) return 0;
        const int32_t count = std::min<int32_t>(maxSamples, kScopeSize);
        const uint32_t wIdx = scopeWriteIdx.load(std::memory_order_acquire);
        const uint32_t start = wIdx - static_cast<uint32_t>(count);
        for (int32_t i = 0; i < count; ++i) {
            dst[i] = scopeRing[(start + static_cast<uint32_t>(i)) & (kScopeSize - 1)];
        }
        return count;
    }

    int32_t copySpectrum(float* dst, int32_t bins) const {
        if (!dst || bins <= 0) return 0;
        const int32_t outBins = std::min<int32_t>(bins, 64);
        std::array<float, kScopeSize> win{};
        const uint32_t wIdx = scopeWriteIdx.load(std::memory_order_acquire);
        const uint32_t start = wIdx - static_cast<uint32_t>(kScopeSize);
        for (int i = 0; i < kScopeSize; ++i) {
            const double hann = 0.5 * (1.0 - std::cos(kTwoPi * static_cast<double>(i) / static_cast<double>(kScopeSize - 1)));
            win[i] = static_cast<float>(scopeRing[(start + static_cast<uint32_t>(i)) & (kScopeSize - 1)] * hann);
        }
        const double effSr = sampleRate / 6.0;
        const double fMin = 55.0;
        const double fMax = std::min(3600.0, effSr * 0.45);
        for (int32_t b = 0; b < outBins; ++b) {
            const double frac = (outBins > 1) ? static_cast<double>(b) / static_cast<double>(outBins - 1) : 0.0;
            const double freq = fMin * std::pow(fMax / fMin, frac);
            const double w = kTwoPi * freq / effSr;
            const double coeff = 2.0 * std::cos(w);
            double s0 = 0.0, s1 = 0.0, s2 = 0.0;
            for (int i = 0; i < kScopeSize; ++i) {
                s0 = static_cast<double>(win[i]) + coeff * s1 - s2;
                s2 = s1;
                s1 = s0;
            }
            const double power = std::max(0.0, s1 * s1 + s2 * s2 - coeff * s1 * s2);
            const double mag = std::sqrt(power) / (static_cast<double>(kScopeSize) * 0.25);
            const double norm = std::clamp(std::log1p(mag * 18.0) / std::log1p(18.0), 0.0, 1.0);
            dst[b] = static_cast<float>(norm);
        }
        return outBins;
    }
};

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

// MARK: - Lock-Free SPSC Microphone Ring Buffer + Real-Time Energy-Flux Onset Detector

struct SayrMicRing {
    static constexpr uint32_t kRingSize = 4096;
    static constexpr uint32_t kRingMask = kRingSize - 1;
    static constexpr int32_t kWindowSize = 1536;
    static constexpr int32_t kHopSize = 512;

    std::array<float, kRingSize> buffer{};
    std::atomic<uint32_t> writeHead{0};
    std::atomic<uint32_t> totalWritten{0};
    std::atomic<int32_t> samplesSinceHop{0};
    std::atomic<double> sampleRate{48000.0};
    std::atomic<double> hpfCutoffHz{75.0};
    std::atomic<int32_t> hpfEnabled{1};
    std::atomic<int32_t> channelMode{0}; // 0=monoCh1, 1=monoCh2, 2=stereoSum
    std::atomic<uint32_t> configGeneration{0};
    uint32_t appliedGeneration{0};

    // RT-thread-only 2nd-order Butterworth HPF state
    double b0{1.0}, b1{0.0}, b2{0.0}, a1{0.0}, a2{0.0};
    double z1{0.0}, z2{0.0};

    // RT-thread-only onset envelope tracker
    double fastEnv{0.0};
    double slowEnv{0.0};
    int32_t onsetCooldownSamples{0};
    std::atomic<float> latestOnsetStrength{0.0f};
    std::atomic<int32_t> onsetFlag{0};

    void reconfigureHPF(double sr, double cutoff) {
        const double safeSr = std::max(8000.0, sr);
        const double fc = std::clamp(cutoff, 20.0, safeSr * 0.42);
        const double w0 = 2.0 * 3.14159265358979323846 * fc / safeSr;
        const double cosW0 = std::cos(w0);
        const double sinW0 = std::sin(w0);
        const double alpha = sinW0 / 1.4142135623730951;
        const double a0 = 1.0 + alpha;
        b0 = ((1.0 + cosW0) * 0.5) / a0;
        b1 = -(1.0 + cosW0) / a0;
        b2 = ((1.0 + cosW0) * 0.5) / a0;
        a1 = (-2.0 * cosW0) / a0;
        a2 = (1.0 - alpha) / a0;
    }

    SayrMicRing() {
        reconfigureHPF(48000.0, 75.0);
    }
};

extern "C" {

SayrMicRing* sayr_mic_ring_create(void) {
    return new SayrMicRing();
}

void sayr_mic_ring_destroy(SayrMicRing* ring) {
    delete ring;
}

void sayr_mic_ring_reset(SayrMicRing* ring, double sampleRate, double hpfCutoffHz, int32_t hpfEnabled, int32_t channelMode) {
    if (!ring) return;
    ring->buffer.fill(0.0f);
    ring->writeHead.store(0, std::memory_order_release);
    ring->totalWritten.store(0, std::memory_order_release);
    ring->samplesSinceHop.store(0, std::memory_order_release);
    ring->sampleRate.store(sampleRate > 8000.0 ? sampleRate : 48000.0, std::memory_order_relaxed);
    ring->hpfCutoffHz.store(hpfCutoffHz, std::memory_order_relaxed);
    ring->hpfEnabled.store(hpfEnabled, std::memory_order_relaxed);
    ring->channelMode.store(channelMode, std::memory_order_relaxed);
    ring->z1 = 0.0;
    ring->z2 = 0.0;
    ring->fastEnv = 0.0;
    ring->slowEnv = 0.0;
    ring->onsetCooldownSamples = 0;
    ring->latestOnsetStrength.store(0.0f, std::memory_order_relaxed);
    ring->onsetFlag.store(0, std::memory_order_release);
    ring->configGeneration.fetch_add(1, std::memory_order_release);
}

void sayr_mic_ring_configure(SayrMicRing* ring, double sampleRate, double hpfCutoffHz, int32_t hpfEnabled, int32_t channelMode) {
    if (!ring) return;
    if (sampleRate > 8000.0) {
        ring->sampleRate.store(sampleRate, std::memory_order_relaxed);
    }
    ring->hpfCutoffHz.store(hpfCutoffHz, std::memory_order_relaxed);
    ring->hpfEnabled.store(hpfEnabled, std::memory_order_relaxed);
    ring->channelMode.store(channelMode, std::memory_order_relaxed);
    ring->configGeneration.fetch_add(1, std::memory_order_release);
}

int32_t sayr_mic_ring_push_rt(SayrMicRing* ring, const float* ch0, const float* ch1, int32_t frameCount) {
    if (!ring || !ch0 || frameCount <= 0) return 0;
    const uint32_t gen = ring->configGeneration.load(std::memory_order_acquire);
    if (gen != ring->appliedGeneration) {
        ring->appliedGeneration = gen;
        ring->reconfigureHPF(
            ring->sampleRate.load(std::memory_order_relaxed),
            ring->hpfCutoffHz.load(std::memory_order_relaxed)
        );
    }
    const int32_t mode = ring->channelMode.load(std::memory_order_relaxed);
    const bool useHpf = ring->hpfEnabled.load(std::memory_order_relaxed) != 0;
    uint32_t wp = ring->writeHead.load(std::memory_order_relaxed);

    const double b0 = ring->b0, b1 = ring->b1, b2 = ring->b2, a1 = ring->a1, a2 = ring->a2;
    double z1 = ring->z1, z2 = ring->z2;
    double fastEnv = ring->fastEnv;
    double slowEnv = ring->slowEnv;
    int32_t cooldown = ring->onsetCooldownSamples;
    const double sr = ring->sampleRate.load(std::memory_order_relaxed);
    const int32_t minCooldown = static_cast<int32_t>(sr * 0.065); // 65ms refractory period

    for (int32_t i = 0; i < frameCount; ++i) {
        float raw = ch0[i];
        if (mode == 1 && ch1 != nullptr) {
            raw = ch1[i];
        } else if (mode == 2 && ch1 != nullptr) {
            raw = 0.5f * (ch0[i] + ch1[i]);
        }
        float outSample = raw;
        if (useHpf) {
            const double x = static_cast<double>(raw);
            const double y = b0 * x + z1;
            z1 = b1 * x - a1 * y + z2;
            z2 = b2 * x - a2 * y;
            outSample = static_cast<float>(y);
        }
        ring->buffer[wp] = outSample;
        wp = (wp + 1) & SayrMicRing::kRingMask;

        const double absVal = std::abs(static_cast<double>(outSample));
        fastEnv = fastEnv * 0.96 + absVal * 0.04;
        slowEnv = slowEnv * 0.996 + absVal * 0.004;
        if (cooldown > 0) {
            --cooldown;
        } else if (fastEnv > 0.022 && fastEnv > slowEnv * 2.15 + 0.008) {
            const float strength = static_cast<float>(std::clamp((fastEnv - slowEnv) * 6.0, 0.15, 1.0));
            ring->latestOnsetStrength.store(strength, std::memory_order_relaxed);
            ring->onsetFlag.store(1, std::memory_order_release);
            cooldown = minCooldown;
        }
    }
    ring->z1 = z1;
    ring->z2 = z2;
    ring->fastEnv = fastEnv;
    ring->slowEnv = slowEnv;
    ring->onsetCooldownSamples = cooldown;

    ring->writeHead.store(wp, std::memory_order_release);
    const uint32_t prevTotal = ring->totalWritten.load(std::memory_order_relaxed);
    const uint32_t newTotal = std::min<uint32_t>(SayrMicRing::kRingSize, prevTotal + static_cast<uint32_t>(frameCount));
    ring->totalWritten.store(newTotal, std::memory_order_release);
    const int32_t sinceHop = ring->samplesSinceHop.fetch_add(frameCount, std::memory_order_relaxed) + frameCount;
    if (newTotal >= static_cast<uint32_t>(SayrMicRing::kWindowSize) && sinceHop >= SayrMicRing::kHopSize) {
        ring->samplesSinceHop.store(0, std::memory_order_relaxed);
        return 1;
    }
    return 0;
}

int32_t sayr_mic_ring_read_window(SayrMicRing* ring, float* outWindow, int32_t maxSamples, float* outOnsetStrength, int32_t* outIsOnset) {
    if (!ring || !outWindow || maxSamples <= 0) return 0;
    const uint32_t total = ring->totalWritten.load(std::memory_order_acquire);
    const int32_t win = std::min<int32_t>(maxSamples, std::min<int32_t>(SayrMicRing::kWindowSize, static_cast<int32_t>(total)));
    if (win <= 0) return 0;
    const uint32_t wp = ring->writeHead.load(std::memory_order_acquire);
    uint32_t start = (wp + SayrMicRing::kRingSize - static_cast<uint32_t>(win)) & SayrMicRing::kRingMask;
    const int32_t firstPart = std::min<int32_t>(win, static_cast<int32_t>(SayrMicRing::kRingSize - start));
    std::memcpy(outWindow, &ring->buffer[start], static_cast<size_t>(firstPart) * sizeof(float));
    if (firstPart < win) {
        std::memcpy(outWindow + firstPart, &ring->buffer[0], static_cast<size_t>(win - firstPart) * sizeof(float));
    }
    const int32_t isOnset = ring->onsetFlag.exchange(0, std::memory_order_acq_rel);
    if (outIsOnset) *outIsOnset = isOnset;
    if (outOnsetStrength) *outOnsetStrength = ring->latestOnsetStrength.load(std::memory_order_relaxed);
    return win;
}

} // extern "C"
