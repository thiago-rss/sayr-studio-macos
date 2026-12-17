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
constexpr int kMaxDrums = 16;
constexpr int kMaxDelaySamples = 2048;
constexpr int kBuiltInIRLength = 192;
constexpr int kMaxIRLength = 4096;
constexpr int kMaxBlockFrames = 2048;
constexpr int kScopeSize = 128;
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
    Expression = 12
};

struct DSPEvent {
    EventType type = EventType::Panic;
    int32_t iArg = 0;
    double d1 = 0.0;
    double d2 = 0.0;
    double d3 = 0.0;
    double d4 = 0.0;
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

    // Expressive modal / bowed voice mode (Ney & Bowed)
    int timbreMode = SAYR_TIMBRE_OUD;
    double freqHz = 220.0;
    double sampleRate = 48000.0;
    double velocity = 0.85;
    double phase = 0.0;
    double vibPhase = 0.0;
    double breathLP = 0.0;
    double rishaBrightness = 0.45;
    float panL = 0.707f;
    float panR = 0.707f;

    void setPan(double pan) {
        const double p = std::clamp(pan, -0.75, 0.75);
        const double angle = (p + 1.0) * 0.25 * 3.14159265358979323846;
        panL = static_cast<float>(std::cos(angle));
        panR = static_cast<float>(std::sin(angle));
    }

    void trigger(double fHz, double sr, double vel, int timbreId, double rishaPos, double panOffset, uint64_t& rng) {
        const double clamped = std::clamp(fHz, 45.0, 3600.0);
        freqHz = clamped;
        sampleRate = sr;
        velocity = vel;
        timbreMode = timbreId;
        rishaBrightness = std::clamp(rishaPos, 0.0, 1.0);
        ageSamples = 0;
        phase = 0.0;
        vibPhase = 0.0;
        breathLP = 0.0;
        active = true;

        // Pitch-mapped gentle stereo field (-0.28 lows to +0.28 highs) + course offset
        const double pitchNorm = std::clamp((std::log2(clamped / 220.0)) * 0.14, -0.28, 0.28);
        setPan(pitchNorm + panOffset);

        if (timbreId == SAYR_TIMBRE_NEY) {
            gain = 0.42;
            maxSamples = static_cast<int>(sr * 2.5);
            return;
        }
        if (timbreId == SAYR_TIMBRE_BOWED) {
            gain = 0.40;
            maxSamples = static_cast<int>(sr * 2.8);
            return;
        }

        const double exactDelay = std::clamp((sr / clamped) - 0.5, 8.0, static_cast<double>(kMaxDelaySamples - 4));
        bufLen = std::min(kMaxDelaySamples, static_cast<int>(std::ceil(exactDelay)) + 4);
        delayLength = exactDelay;
        writeIdx = 0;
        lpState = 0.0;

        const double pickFrac = 0.08 + (1.0 - rishaBrightness) * 0.40;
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
            buf[i] = static_cast<float>((raw[i] - delayed * 0.68f) * vel);
        }

        damping = (timbreId == SAYR_TIMBRE_QANUN) ? 0.24 : (timbreId == SAYR_TIMBRE_GUITAR ? 0.38 : 0.46);
        decayFeedback = (timbreId == SAYR_TIMBRE_QANUN) ? 0.9968 : (timbreId == SAYR_TIMBRE_GUITAR ? 0.9960 : 0.9946);
        gain = (timbreId == SAYR_TIMBRE_QANUN) ? 0.38 : 0.44;
        maxSamples = static_cast<int>(sr * (timbreId == SAYR_TIMBRE_QANUN ? 3.2 : 2.6));
    }

    inline float nextSample(uint64_t& rng, double pitchRatio, double exprPressure, double exprSlide) {
        if (!active) return 0.0f;
        const double invSr = 1.0 / sampleRate;
        const double clampedRatio = std::clamp(pitchRatio, 0.25, 4.0);
        const double effBright = std::clamp(rishaBrightness * (0.70 + 0.60 * exprSlide), 0.05, 1.0);
        const double exprGain = 1.0 + exprPressure * 0.35;

        if (timbreMode == SAYR_TIMBRE_NEY) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.085);
            const double decay = std::exp(-std::max(0.0, t - 0.10) * (1.65 - exprPressure * 0.65));
            const double env = attack * decay;

            // Delayed 5.2 Hz organic vibrato modulated by aftertouch pressure
            const double vibDepth = (std::clamp((t - 0.16) * 1.4, 0.0, 1.0) * 0.0085) + exprPressure * 0.007;
            vibPhase += kTwoPi * 5.2 * invSr;
            const double instFreq = freqHz * clampedRatio * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            // Airy breath excitation
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.72 + white * 0.28;
            const double breathAmt = (0.14 + 0.18 * effBright) * (0.45 + 0.55 * std::exp(-t * 5.5));

            const double tone = 0.68 * std::sin(phase)
                + (0.20 + 0.12 * effBright) * std::sin(phase * 2.0 + 0.3)
                + 0.08 * std::sin(phase * 3.0)
                + breathLP * breathAmt;

            ++ageSamples;
            if (ageSamples > maxSamples || env < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_BOWED) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.13);
            const double decay = std::exp(-std::max(0.0, t - 0.14) * (1.35 - exprPressure * 0.55));
            const double env = attack * decay;

            const double vibDepth = (std::clamp((t - 0.18) * 1.5, 0.0, 1.0) * 0.0068) + exprPressure * 0.006;
            vibPhase += kTwoPi * 5.0 * invSr;
            const double instFreq = freqHz * clampedRatio * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            // Bowed string harmonic series (saw-like warm spectrum shaped by bow pressure/slide)
            const double bright = 0.35 + 0.65 * effBright;
            const double s1 = std::sin(phase);
            const double s2 = std::sin(phase * 2.0) * (0.48 * bright);
            const double s3 = std::sin(phase * 3.0) * (0.28 * bright);
            const double s4 = std::sin(phase * 4.0) * (0.16 * bright);
            const double s5 = std::sin(phase * 5.0) * (0.09 * bright);

            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.80 + white * 0.20;
            const double rosin = breathLP * (0.045 + 0.05 * bright) * attack;

            const double tone = (s1 + s2 + s3 + s4 + s5) * 0.52 + rosin;

            ++ageSamples;
            if (ageSamples > maxSamples || env < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        const double effDelay = std::clamp(delayLength / clampedRatio, 8.0, static_cast<double>(bufLen - 2));
        double readPos = static_cast<double>(writeIdx) - effDelay;
        while (readPos < 0.0) readPos += static_cast<double>(bufLen);
        const int idx0 = static_cast<int>(readPos) % bufLen;
        const int idx1 = (idx0 + 1) % bufLen;
        const float frac = static_cast<float>(readPos - std::floor(readPos));

        const float delayed = buf[idx0] * (1.0f - frac) + buf[idx1] * frac;
        const double effDamp = std::clamp(damping * (1.15 - 0.30 * exprSlide), 0.08, 0.82);
        lpState = lpState * effDamp + static_cast<double>(delayed) * (1.0 - effDamp);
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
    double phase2 = 0.0;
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
    BiquadFilter symp1, symp2, symp3;
    BiquadFilter eqLowL, eqMidL, eqHighL;
    BiquadFilter eqLowR, eqMidR, eqHighR;
    ChamberReverb reverb;

    /* Built-in 192-tap Acoustic Body IRs (5 timbres) + Double-Buffered External .wav Custom IR (up to 4096 taps) */
    std::array<std::array<float, kBuiltInIRLength>, 5> bodyIRs{};
    std::array<std::array<float, kMaxIRLength>, 2> customIRSlots{};
    std::atomic<int32_t> activeCustomIRSlot{0};
    std::atomic<int32_t> customIRLength{0};
    std::atomic<bool> useCustomIR{false};

    std::array<float, kMaxBlockFrames + kMaxIRLength> convInputBuf{};
    std::array<float, kMaxBlockFrames> convOutputBuf{};
    std::array<float, kMaxBlockFrames> stereoDeltaBuf{};

    /* Lock-free Single-Producer Single-Consumer (SPSC) Ring Buffer */
    std::array<DSPEvent, kEventQueueSize> queue{};
    std::atomic<uint32_t> writeHead{0};
    std::atomic<uint32_t> readHead{0};

    /* Lock-free 128-sample oscilloscope ring buffer */
    std::array<float, kScopeSize> scopeRing{};
    std::atomic<uint32_t> scopeWriteIdx{0};
    int scopeDecimCounter = 0;

    /* Real-time telemetry (relaxed atomics) */
    std::atomic<int32_t> telemetryVoices{0};
    std::atomic<float> telemetryPeak{0.0f};
    std::atomic<float> telemetryRms{0.0f};
    std::atomic<float> telemetryCpu{0.0f};

    explicit SayrDSPKernel(double sr) : sampleRate(sr > 8000.0 ? sr : 48000.0) {
        configureFormants(SAYR_TIMBRE_OUD);
        configureSympatheticBank(droneRootHz);
        configureMasterEQ(0.0, 0.0, 0.0);
        reverb.configure(sampleRate);
        buildBodyImpulseResponses();
        customIRSlots[0].fill(0.0f);
        customIRSlots[1].fill(0.0f);
        convInputBuf.fill(0.0f);
        convOutputBuf.fill(0.0f);
        stereoDeltaBuf.fill(0.0f);
        scopeRing.fill(0.0f);
    }

    void configureSympatheticBank(double rootHz) {
        const double base = std::clamp(rootHz, 55.0, 440.0);
        symp1.configureBandpass(base * 2.0, 22.0, sampleRate);
        symp2.configureBandpass(base * 3.0, 26.0, sampleRate);
        symp3.configureBandpass(base * 4.0, 28.0, sampleRate);
    }

    void configureMasterEQ(double lowDb, double midDb, double highDb) {
        eqLowL.configureLowShelf(140.0, lowDb, sampleRate);
        eqLowR.configureLowShelf(140.0, lowDb, sampleRate);
        eqMidL.configurePeaking(1100.0, 1.1, midDb, sampleRate);
        eqMidR.configurePeaking(1100.0, 1.1, midDb, sampleRate);
        eqHighL.configureHighShelf(4800.0, highDb, sampleRate);
        eqHighR.configureHighShelf(4800.0, highDb, sampleRate);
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
            const float v = std::clamp(samples[i], -1.0f, 1.0f);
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
        return len;
    }

    void resetIR() {
        useCustomIR.store(false, std::memory_order_release);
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
                    const double spread = (timbreId == SAYR_TIMBRE_OUD || timbreId == SAYR_TIMBRE_QANUN) ? -0.07 : 0.0;
                    voices[nextVoiceSlot].trigger(ev.d1, sampleRate, vel, timbreId, rishaPosition, spread, rng);
                    nextVoiceSlot = (nextVoiceSlot + 1) % kMaxVoices;

                    if (timbreId == SAYR_TIMBRE_OUD || timbreId == SAYR_TIMBRE_QANUN) {
                        const double detune = (timbreId == SAYR_TIMBRE_QANUN) ? 1.0018 : 1.0011;
                        voices[nextVoiceSlot].trigger(ev.d1 * detune, sampleRate, vel * 0.78, timbreId, std::min(1.0, rishaPosition + 0.08), 0.07, rng);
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
                        d.vel = std::clamp(ev.d1, 0.15, 1.0);
                        d.active = true;
                        nextDrumSlot = (nextDrumSlot + 1) % kMaxDrums;
                    }
                    break;
                }
                case EventType::Model: {
                    const int32_t clampedT = std::clamp(ev.iArg, 0, 4);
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
                case EventType::Panic: {
                    targetPitchRatio = 1.0;
                    smoothPitchRatio = 1.0;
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

        int32_t activeCount = 0;
        for (int i = 0; i < kMaxVoices; ++i) {
            if (voices[i].active) ++activeCount;
        }

        // Write mono voice sum after (kMaxIRLength - 1) overlap history + stereo side delta
        const int histOffset = kMaxIRLength - 1;
        for (int f = 0; f < frames; ++f) {
            smoothPitchRatio += (targetPitchRatio - smoothPitchRatio) * 0.0028;
            float sMono = 0.0f;
            float sDiff = 0.0f;
            for (int i = 0; i < kMaxVoices; ++i) {
                if (voices[i].active) {
                    const float sample = voices[i].nextSample(rng, smoothPitchRatio, exprPressure, exprSlide);
                    const float l = sample * voices[i].panL;
                    const float r = sample * voices[i].panR;
                    sMono += 0.5f * (l + r);
                    sDiff += 0.5f * (l - r);
                }
            }
            convInputBuf[histOffset + f] = sMono;
            stereoDeltaBuf[f] = sDiff;
        }

        // Select active IR (external custom .wav IR or built-in acoustic body IR)
        const bool customActive = useCustomIR.load(std::memory_order_acquire);
        const int32_t irLen = customActive
            ? std::clamp(customIRLength.load(std::memory_order_acquire), 1, kMaxIRLength)
            : kBuiltInIRLength;
        const float* irPtr = customActive
            ? customIRSlots[activeCustomIRSlot.load(std::memory_order_acquire)].data()
            : bodyIRs[std::clamp(timbreId, 0, 4)].data();

        // Hardware-accelerated SIMD Convolution via Accelerate vDSP_conv
        const int startIdx = histOffset - (irLen - 1);
        vDSP_conv(
            convInputBuf.data() + startIdx, 1,
            irPtr + (irLen - 1), -1,
            convOutputBuf.data(), 1,
            static_cast<vDSP_Length>(frames),
            static_cast<vDSP_Length>(irLen)
        );

        // Shift overlap history for next block
        std::memmove(
            convInputBuf.data(),
            convInputBuf.data() + frames,
            static_cast<size_t>(histOffset) * sizeof(float)
        );

        const float irBlend = static_cast<float>(irMix);
        const float wetAmt = static_cast<float>(roomAmbience);
        float peak = 0.0f;
        double sumSq = 0.0;

        for (int f = 0; f < frames; ++f) {
            const double convSample = static_cast<double>(convOutputBuf[f]);
            const double formant = bodyM1.process(convSample) * 0.48
                + bodyM2.process(convSample) * 0.36
                + bodyM3.process(convSample) * 0.22;
            const double instMono = (convSample * (0.72 + 0.28 * irBlend) + formant * (0.45 * (1.0 - irBlend * 0.45))) * instrumentGain;
            const double instSide = static_cast<double>(stereoDeltaBuf[f]) * instrumentGain * 0.85;

            // Sympathetic String Resonance Bank (tuned to root 2x, 3x, 4x)
            double sympL = 0.0;
            double sympR = 0.0;
            if (sympatheticAmount > 0.005) {
                const double s1 = symp1.process(instMono);
                const double s2 = symp2.process(instMono);
                const double s3 = symp3.process(instMono);
                const double amt = sympatheticAmount * 0.24;
                sympL = (s1 * 0.50 + s2 * 0.65 + s3 * 0.32) * amt;
                sympR = (s1 * 0.50 + s2 * 0.32 + s3 * 0.65) * amt;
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
                        const double pitch = 66.0 + 82.0 * std::exp(-t * 28.0);
                        d.phase += kTwoPi * pitch * invSr;
                        d.phase2 += kTwoPi * (pitch * 2.12) * invSr;
                        const double body = std::sin(d.phase) * std::exp(-t * 7.2);
                        const double overtone = 0.22 * std::sin(d.phase2) * std::exp(-t * 22.0);
                        const double s = (body + overtone) * 0.56 * d.vel * dumGain;
                        percL += s;
                        percR += s;
                        if (t > 0.44) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_TAK: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * 465.0 * invSr;
                        d.phase2 += kTwoPi * 1180.0 * invSr;
                        const double s = (0.46 * std::sin(d.phase) + 0.22 * std::sin(d.phase2) + 0.42 * noise) * std::exp(-t * 36.0) * 0.36 * d.vel * takGain;
                        percL += s * 0.86;
                        percR += s * 1.12;
                        if (t > 0.16) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_KA: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * 690.0 * invSr;
                        d.phase2 += kTwoPi * 1620.0 * invSr;
                        const double s = (0.36 * std::sin(d.phase) + 0.18 * std::sin(d.phase2) + 0.56 * noise) * std::exp(-t * 52.0) * 0.24 * d.vel * kaGain;
                        percL += s * 1.14;
                        percR += s * 0.84;
                        if (t > 0.10) d.active = false;
                        break;
                    }
                    case SAYR_DRUM_RIQQ: {
                        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
                        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
                        d.phase += kTwoPi * 5240.0 * invSr;
                        d.phase2 += kTwoPi * 6810.0 * invSr;
                        const double shimmer = 0.36 * std::sin(d.phase)
                            + 0.28 * std::sin(d.phase2)
                            + 0.20 * std::sin(d.phase * 1.62)
                            + 0.48 * noise;
                        const double s = shimmer * std::exp(-t * 40.0) * 0.22 * d.vel * riqqGain;
                        percL += s * 0.78;
                        percR += s * 1.20;
                        if (t > 0.14) d.active = false;
                        break;
                    }
                    default:
                        d.active = false;
                        break;
                }
                d.age += invSr;
            }

            const double mixL = (instMono + instSide) + sympL + droneL + percL * percussionGain;
            const double mixR = (instMono - instSide) + sympR + droneR + percR * percussionGain;

            float wetL = 0.0f, wetR = 0.0f;
            reverb.process(static_cast<float>(mixL), static_cast<float>(mixR), wetAmt, wetL, wetR);

            // 3-Band Master EQ + Soft Limiter
            const double eqL = eqHighL.process(eqMidL.process(eqLowL.process(static_cast<double>(wetL))));
            const double eqR = eqHighR.process(eqMidR.process(eqLowR.process(static_cast<double>(wetR))));
            const float outL = static_cast<float>(std::tanh(eqL));
            const float outR = static_cast<float>(std::tanh(eqR));

            if (outLeft) outLeft[f] = outL;
            if (outRight) outRight[f] = outR;

            // Decimate master mono output (every 6 samples -> ~16ms window at 48kHz for 128 samples)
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

        const float rms = static_cast<float>(std::sqrt(sumSq / std::max(1, frames)));
        telemetryVoices.store(activeCount, std::memory_order_relaxed);
        telemetryPeak.store(peak, std::memory_order_relaxed);
        telemetryRms.store(rms, std::memory_order_relaxed);
        const float irCost = customActive ? (static_cast<float>(irLen) / 1024.0f) * 2.2f : 1.8f;
        const float estLoad = std::min(99.0f, 1.6f + static_cast<float>(activeCount) * 0.65f + (irBlend > 0.01f ? irCost : 0.0f));
        telemetryCpu.store(estLoad, std::memory_order_relaxed);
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
    ev.d1 = amount;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_mixer(SayrDSPKernel* kernel, double instrumentGain, double droneBusGain, double percussionGain) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Mixer;
    ev.d1 = instrumentGain;
    ev.d2 = droneBusGain;
    ev.d3 = percussionGain;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_drum_mix(SayrDSPKernel* kernel, double dumGain, double takGain, double kaGain, double riqqGain) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::DrumMix;
    ev.d1 = dumGain;
    ev.d2 = takGain;
    ev.d3 = kaGain;
    ev.d4 = riqqGain;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_master_eq(SayrDSPKernel* kernel, double lowDb, double midDb, double highDb) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::MasterEQ;
    ev.d1 = lowDb;
    ev.d2 = midDb;
    ev.d3 = highDb;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_pitch_bend(SayrDSPKernel* kernel, double cents) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::PitchBend;
    ev.d1 = cents;
    kernel->pushEvent(ev);
}

void sayr_dsp_set_expression(SayrDSPKernel* kernel, double pressure, double slide) {
    if (!kernel) return;
    DSPEvent ev;
    ev.type = EventType::Expression;
    ev.d1 = pressure;
    ev.d2 = slide;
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
    return t;
}

int32_t sayr_dsp_copy_waveform(SayrDSPKernel* kernel, float* dst, int32_t maxSamples) {
    if (!kernel) return 0;
    return kernel->copyWaveform(dst, maxSamples);
}

} // extern "C"
