#include "SayrDSPKernel.h"

#include <Accelerate/Accelerate.h>
#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <vector>

namespace {

constexpr double kTwoPi = 6.28318530717958647692;
constexpr int kMaxVoices = 24;
constexpr int kMaxDrums = 12;
constexpr int kMaxDelaySamples = 2048;
constexpr int kIRLength = 192;
constexpr int kMaxBlockFrames = 2048;
constexpr uint32_t kEventQueueSize = 128; // power of 2

enum class EventType : uint8_t {
    Pluck = 1,
    Drum = 2,
    Model = 3,
    Drone = 4,
    Panic = 5
};

struct DSPEvent {
    EventType type = EventType::Panic;
    int32_t iArg = 0;
    double d1 = 0.0;
    double d2 = 0.0;
    double d3 = 0.0;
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

    void trigger(double freqHz, double sr, double velocity, int timbreId, double rishaPos, uint64_t& rng) {
        const double clamped = std::clamp(freqHz, 45.0, 3600.0);
        const double exactDelay = std::clamp((sr / clamped) - 0.5, 8.0, static_cast<double>(kMaxDelaySamples - 4));
        bufLen = std::min(kMaxDelaySamples, static_cast<int>(std::ceil(exactDelay)) + 4);
        delayLength = exactDelay;
        writeIdx = 0;
        lpState = 0.0;
        ageSamples = 0;
        active = true;

        const double pickFrac = 0.08 + (1.0 - std::clamp(rishaPos, 0.0, 1.0)) * 0.40;
        const int combOffset = std::max(1, static_cast<int>(exactDelay * pickFrac));
        const double excSmooth = (timbreId == SAYR_TIMBRE_QANUN) ? 0.18 : (timbreId == SAYR_TIMBRE_GUITAR ? 0.35 : 0.48);

        std::array<float, kMaxDelaySamples> raw{};
        double smooth = 0.0;
        for (int i = 0; i < bufLen; ++i) {
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            smooth = smooth * excSmooth + white * (1.0 - excSmooth);
            raw[i] = static_cast<float>(smooth);
        }

        for (int i = 0; i < bufLen; ++i) {
            const float delayed = (i >= combOffset) ? raw[i - combOffset] : 0.0f;
            buf[i] = static_cast<float>((raw[i] - delayed * 0.68f) * velocity);
        }

        damping = (timbreId == SAYR_TIMBRE_QANUN) ? 0.24 : (timbreId == SAYR_TIMBRE_GUITAR ? 0.38 : 0.46);
        decayFeedback = (timbreId == SAYR_TIMBRE_QANUN) ? 0.9968 : (timbreId == SAYR_TIMBRE_GUITAR ? 0.9960 : 0.9946);
        gain = (timbreId == SAYR_TIMBRE_QANUN) ? 0.38 : 0.44;
        maxSamples = static_cast<int>(sr * (timbreId == SAYR_TIMBRE_QANUN ? 3.2 : 2.6));
    }

    inline float nextSample() {
        if (!active) return 0.0f;
        double readPos = static_cast<double>(writeIdx) - delayLength;
        while (readPos < 0.0) readPos += static_cast<double>(bufLen);
        const int idx0 = static_cast<int>(readPos) % bufLen;
        const int idx1 = (idx0 + 1) % bufLen;
        const float frac = static_cast<float>(readPos - std::floor(readPos));

        const float delayed = buf[idx0] * (1.0f - frac) + buf[idx1] * frac;
        lpState = lpState * damping + static_cast<double>(delayed) * (1.0 - damping);
        buf[writeIdx] = static_cast<float>(lpState * decayFeedback);

        ++writeIdx;
        if (writeIdx >= bufLen) writeIdx = 0;

        ++ageSamples;
        if (ageSamples > maxSamples) active = false;
        return delayed * static_cast<float>(gain);
    }
};

struct DrumSynthVoice {
    int32_t kind = SAYR_DRUM_REST;
    double age = 0.0;
    double phase = 0.0;
    double vel = 1.0;
    bool active = false;
};

struct BiquadBP {
    double b0 = 0, b1 = 0, b2 = 0, a1 = 0, a2 = 0;
    double z1 = 0, z2 = 0;

    void configure(double freq, double q, double sr) {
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

    inline double process(double x) {
        const double y = b0 * x + z1;
        z1 = b1 * x - a1 * y + z2;
        z2 = b2 * x - a2 * y;
        return y;
    }
};

struct ChamberReverb {
    std::vector<float> c1, c2, c3, c4;
    size_t i1 = 0, i2 = 0, i3 = 0, i4 = 0;
    float lp1 = 0, lp2 = 0, lp3 = 0, lp4 = 0;

    void configure(double sr) {
        const double s = sr / 48000.0;
        c1.assign(std::max<size_t>(64, static_cast<size_t>(1557.0 * s)), 0.0f);
        c2.assign(std::max<size_t>(64, static_cast<size_t>(1617.0 * s)), 0.0f);
        c3.assign(std::max<size_t>(64, static_cast<size_t>(1491.0 * s)), 0.0f);
        c4.assign(std::max<size_t>(64, static_cast<size_t>(1422.0 * s)), 0.0f);
        i1 = i2 = i3 = i4 = 0;
        lp1 = lp2 = lp3 = lp4 = 0.0f;
    }

    inline void process(float x, float wet, float& outL, float& outR) {
        if (wet <= 0.002f) {
            outL = x;
            outR = x;
            return;
        }
        constexpr float fb = 0.76f;
        constexpr float damp = 0.34f;

        const float o1 = c1[i1];
        lp1 = o1 * (1.0f - damp) + lp1 * damp;
        c1[i1] = x + lp1 * fb;
        i1 = (i1 + 1) % c1.size();

        const float o2 = c2[i2];
        lp2 = o2 * (1.0f - damp) + lp2 * damp;
        c2[i2] = x + lp2 * fb;
        i2 = (i2 + 1) % c2.size();

        const float o3 = c3[i3];
        lp3 = o3 * (1.0f - damp) + lp3 * damp;
        c3[i3] = x + lp3 * fb;
        i3 = (i3 + 1) % c3.size();

        const float o4 = c4[i4];
        lp4 = o4 * (1.0f - damp) + lp4 * damp;
        c4[i4] = x + lp4 * fb;
        i4 = (i4 + 1) % c4.size();

        const float dry = 1.0f - wet * 0.35f;
        outL = x * dry + (o1 + o3) * 0.32f * wet;
        outR = x * dry + (o2 + o4) * 0.32f * wet;
    }
};

} // namespace

struct SayrDSPKernel {
    double sampleRate = 48000.0;
    int32_t timbreId = SAYR_TIMBRE_OUD;
    double rishaPosition = 0.42;
    double roomAmbience = 0.24;
    double irMix = 0.55;

    bool droneEnabled = false;
    double droneRootHz = 130.81;
    double droneGain = 0.0;
    double droneTargetGain = 0.22;
    double dronePhase1 = 0.0;
    double dronePhase2 = 0.0;
    double dronePhase3 = 0.0;

    uint64_t rng = 0x5A72A0D101234567ULL;

    std::array<KSStringVoice, kMaxVoices> voices{};
    int nextVoiceSlot = 0;

    std::array<DrumSynthVoice, kMaxDrums> drums{};
    int nextDrumSlot = 0;

    BiquadBP bodyM1, bodyM2, bodyM3;
    ChamberReverb reverb;

    /* Physically synthesized Acoustic Body Impulse Responses (Oud, Guitar, Qanun) for Accelerate vDSP_conv */
    std::array<std::array<float, kIRLength>, 3> bodyIRs{};
    std::array<float, kMaxBlockFrames + kIRLength> convInputBuf{};
    std::array<float, kMaxBlockFrames> convOutputBuf{};

    /* Lock-free Single-Producer Single-Consumer (SPSC) Ring Buffer */
    std::array<DSPEvent, kEventQueueSize> queue{};
    std::atomic<uint32_t> writeHead{0};
    std::atomic<uint32_t> readHead{0};

    /* Real-time telemetry (relaxed atomics) */
    std::atomic<int32_t> telemetryVoices{0};
    std::atomic<float> telemetryPeak{0.0f};
    std::atomic<float> telemetryCpu{0.0f};

    explicit SayrDSPKernel(double sr) : sampleRate(sr > 8000.0 ? sr : 48000.0) {
        configureFormants(SAYR_TIMBRE_OUD);
        reverb.configure(sampleRate);
        buildBodyImpulseResponses();
        convInputBuf.fill(0.0f);
        convOutputBuf.fill(0.0f);
    }

    void buildBodyImpulseResponses() {
        struct ModeSpec { double freq; double decay; double amp; };
        const ModeSpec specs[3][5] = {
            // 0: Oud (Cedro & Nogueira — corpo pera profundo, helmholtz ~104Hz + tampo 242Hz + brilho 680Hz)
            { {104.0, 26.0, 0.36}, {242.0, 34.0, 0.30}, {510.0, 48.0, 0.18}, {890.0, 65.0, 0.12}, {1620.0, 90.0, 0.07} },
            // 1: Guitarra / Violão Clássico (Abeto — corpo 98Hz + 210Hz + presença 1150Hz)
            { {98.0, 24.0, 0.32}, {210.0, 32.0, 0.28}, {440.0, 46.0, 0.16}, {1150.0, 62.0, 0.16}, {2350.0, 88.0, 0.09} },
            // 2: Qanun (Tampo de pele/madeira esticada — brilho metálico e ataque rápido)
            { {310.0, 38.0, 0.24}, {980.0, 45.0, 0.28}, {1520.0, 52.0, 0.24}, {2850.0, 72.0, 0.18}, {4200.0, 95.0, 0.10} }
        };

        for (int t = 0; t < 3; ++t) {
            auto& ir = bodyIRs[t];
            ir.fill(0.0f);
            ir[0] = 0.55f; // direct bridge transient
            float energy = ir[0] * ir[0];
            for (int n = 1; n < kIRLength; ++n) {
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
            for (int n = 0; n < kIRLength; ++n) {
                ir[n] *= norm;
            }
        }
    }

    void configureFormants(int32_t t) {
        if (t == SAYR_TIMBRE_GUITAR) {
            bodyM1.configure(98.0, 3.2, sampleRate);
            bodyM2.configure(210.0, 3.8, sampleRate);
            bodyM3.configure(1150.0, 2.6, sampleRate);
        } else if (t == SAYR_TIMBRE_QANUN) {
            bodyM1.configure(320.0, 2.8, sampleRate);
            bodyM2.configure(1450.0, 3.5, sampleRate);
            bodyM3.configure(3100.0, 3.2, sampleRate);
        } else {
            bodyM1.configure(105.0, 3.4, sampleRate);
            bodyM2.configure(245.0, 4.2, sampleRate);
            bodyM3.configure(680.0, 3.0, sampleRate);
        }
    }

    void pushEvent(const DSPEvent& ev) {
        const uint32_t w = writeHead.load(std::memory_order_relaxed);
        const uint32_t nextW = (w + 1) & (kEventQueueSize - 1);
        if (nextW == readHead.load(std::memory_order_acquire)) {
            return; // Queue full; drop rather than block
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
                    voices[nextVoiceSlot].trigger(ev.d1, sampleRate, vel, timbreId, rishaPosition, rng);
                    nextVoiceSlot = (nextVoiceSlot + 1) % kMaxVoices;

                    // Double-course sympathetic string for Oud & Qanun
                    if (timbreId == SAYR_TIMBRE_OUD || timbreId == SAYR_TIMBRE_QANUN) {
                        const double detune = (timbreId == SAYR_TIMBRE_QANUN) ? 1.0018 : 1.0011;
                        voices[nextVoiceSlot].trigger(ev.d1 * detune, sampleRate, vel * 0.78, timbreId, std::min(1.0, rishaPosition + 0.08), rng);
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
                        d.vel = std::clamp(ev.d1, 0.15, 1.0);
                        d.active = true;
                        nextDrumSlot = (nextDrumSlot + 1) % kMaxDrums;
                    }
                    break;
                }
                case EventType::Model: {
                    const int32_t clampedT = std::clamp(ev.iArg, 0, 2);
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
                    if (ev.d1 > 30.0) droneRootHz = ev.d1;
                    droneTargetGain = std::clamp(ev.d2, 0.0, 1.0) * 0.42;
                    break;
                }
                case EventType::Panic: {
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
        drainEvents();
        if (frameCount <= 0) return;

        const int frames = std::min(frameCount, kMaxBlockFrames);
        const double invSr = 1.0 / sampleRate;

        // 1. Render Karplus-Strong string voices into convInputBuf[kIRLength - 1 ..]
        int32_t activeCount = 0;
        for (int i = 0; i < kMaxVoices; ++i) {
            if (voices[i].active) ++activeCount;
        }

        for (int f = 0; f < frames; ++f) {
            float sSum = 0.0f;
            for (int i = 0; i < kMaxVoices; ++i) {
                if (voices[i].active) {
                    sSum += voices[i].nextSample();
                }
            }
            convInputBuf[(kIRLength - 1) + f] = sSum;
        }

        // 2. Hardware-accelerated SIMD Acoustic Body Convolution via Accelerate vDSP_conv
        const int tIdx = std::clamp(timbreId, 0, 2);
        const float* ir = bodyIRs[tIdx].data();
        // vDSP_conv computes correlation/convolution; pass reversed kernel pointer with stride -1
        vDSP_conv(
            convInputBuf.data(), 1,
            ir + (kIRLength - 1), -1,
            convOutputBuf.data(), 1,
            static_cast<vDSP_Length>(frames),
            static_cast<vDSP_Length>(kIRLength)
        );

        // Shift overlap history for next audio block
        std::memmove(
            convInputBuf.data(),
            convInputBuf.data() + frames,
            static_cast<size_t>(kIRLength - 1) * sizeof(float)
        );

        // 3. Mix Body Formants + Convolved IR + Drone + Percussion + Atelier Chamber Reverb
        const float irBlend = static_cast<float>(irMix);
        const float wetAmt = static_cast<float>(roomAmbience);
        float peak = 0.0f;

        for (int f = 0; f < frames; ++f) {
            const float dryString = convInputBuf[(kIRLength - 1) + f - frames >= 0 ? (kIRLength - 1) : 0];
            (void)dryString;
            // Use convolved output blended with 3-mode biquad formant resonance
            const double convSample = static_cast<double>(convOutputBuf[f]);
            const double formant = bodyM1.process(convSample) * 0.48
                + bodyM2.process(convSample) * 0.36
                + bodyM3.process(convSample) * 0.22;
            double sample = convSample * (0.72 + 0.28 * irBlend) + formant * (0.45 * (1.0 - irBlend * 0.45));

            // 3:2 Master Drone
            const double target = droneEnabled ? droneTargetGain : 0.0;
            droneGain += (target - droneGain) * 0.0018;
            if (droneGain > 0.0001) {
                const double f1 = droneRootHz;
                const double f2 = f1 * 1.5;
                const double f3 = f1 * 2.0;
                dronePhase1 = std::fmod(dronePhase1 + kTwoPi * f1 * invSr, kTwoPi);
                dronePhase2 = std::fmod(dronePhase2 + kTwoPi * f2 * invSr, kTwoPi);
                dronePhase3 = std::fmod(dronePhase3 + kTwoPi * f3 * invSr, kTwoPi);
                const double d = 0.52 * std::sin(dronePhase1)
                    + 0.24 * std::sin(dronePhase1 * 2.0)
                    + 0.30 * std::sin(dronePhase2)
                    + 0.14 * std::sin(dronePhase3);
                sample += d * droneGain * 0.42;
            }

            // Percussion Voices (Dum / Tak / Ka / Riqq Jingles)
            for (int i = 0; i < kMaxDrums; ++i) {
                auto& d = drums[i];
                if (!d.active) continue;
                const double t = d.age;
                switch (d.kind) {
                    case SAYR_DRUM_DUM: {
                        const double pitch = 68.0 + 78.0 * std::exp(-t * 28.0);
                        d.phase += kTwoPi * pitch * invSr;
                        sample += std::sin(d.phase) * std::exp(-t * 7.5) * 0.55 * d.vel;
                        if (t > 0.42) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_TAK: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * 460.0 * invSr;
                        sample += (0.55 * std::sin(d.phase) + 0.45 * noise) * std::exp(-t * 36.0) * 0.36 * d.vel;
                        if (t > 0.16) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_KA: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * 680.0 * invSr;
                        sample += (0.40 * std::sin(d.phase) + 0.60 * noise) * std::exp(-t * 52.0) * 0.24 * d.vel;
                        if (t > 0.10) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_RIQQ: {
                        // Metallic brass jingles (Riqq / Pandeiro árabe)
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * 5240.0 * invSr;
                        const double shimmer = 0.45 * std::sin(d.phase) + 0.30 * std::sin(d.phase * 1.41) + 0.55 * noise;
                        sample += shimmer * std::exp(-t * 42.0) * 0.22 * d.vel;
                        if (t > 0.13) d.active = false;
                        break;
                    }
                    default:
                        d.active = false;
                        break;
                }
                d.age += invSr;
            }

            float wetL = 0.0f, wetR = 0.0f;
            reverb.process(static_cast<float>(sample), wetAmt, wetL, wetR);
            const float clippedL = std::tanh(wetL);
            const float clippedR = std::tanh(wetR);
            if (outLeft) outLeft[f] = clippedL;
            if (outRight) outRight[f] = clippedR;

            const float absMax = std::max(std::abs(clippedL), std::abs(clippedR));
            if (absMax > peak) peak = absMax;
        }

        // Handle any frames beyond kMaxBlockFrames gracefully
        for (int f = frames; f < frameCount; ++f) {
            if (outLeft) outLeft[f] = 0.0f;
            if (outRight) outRight[f] = 0.0f;
        }

        telemetryVoices.store(activeCount, std::memory_order_relaxed);
        telemetryPeak.store(peak, std::memory_order_relaxed);
        const float estLoad = std::min(99.0f, 1.4f + static_cast<float>(activeCount) * 0.65f + (irBlend > 0.01f ? 1.8f : 0.0f));
        telemetryCpu.store(estLoad, std::memory_order_relaxed);
    }
};

extern "C" {

SayrDSPKernel* sayr_dsp_create(double sampleRate) {
    return new SayrDSPKernel(sampleRate);
}

void sayr_dsp_destroy(SayrDSPKernel* kernel) {
    delete kernel;
}

void sayr_dsp_enqueue_pluck(SayrDSPKernel* kernel, double frequencyHz, double velocity) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Pluck;
    ev.d1 = frequencyHz;
    ev.d2 = velocity;
    kernel->pushEvent(ev);
}

void sayr_dsp_enqueue_drum(SayrDSPKernel* kernel, int32_t drumKind, double velocity) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Drum;
    ev.iArg = drumKind;
    ev.d1 = velocity;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_acoustic_model(SayrDSPKernel* kernel, int32_t timbreId, double rishaPosition, double roomAmbience, double irMix) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Model;
    ev.iArg = timbreId;
    ev.d1 = rishaPosition;
    ev.d2 = roomAmbience;
    ev.d3 = irMix;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_drone(SayrDSPKernel* kernel, int32_t enabled, double rootHz, double volume) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Drone;
    ev.iArg = enabled;
    ev.d1 = rootHz;
    ev.d2 = volume;
    kernel->pushEvent(ev);
}

void sayr_dsp_panic(SayrDSPKernel* kernel) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Panic;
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
    t.cpuLoadEstimate = kernel->telemetryCpu.load(std::memory_order_relaxed);
    t.irLengthTaps = kIRLength;
    return t;
}

} // extern "C"
