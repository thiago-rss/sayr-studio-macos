#pragma once

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>

namespace sayr::oudrig {

inline constexpr double kPi = 3.14159265358979323846;
inline constexpr double kTwoPi = 6.28318530717958647692;
inline constexpr float kTruePeakCeiling = 0.891f; // -1.0 dBTP

inline float sanitizeFinite(float v, float fallback = 0.0f) noexcept {
    return std::isfinite(v) ? v : fallback;
}

inline double sanitizeFiniteD(double v, double fallback = 0.0) noexcept {
    return std::isfinite(v) ? v : fallback;
}

inline float clampF(float v, float lo, float hi) noexcept {
    v = sanitizeFinite(v, lo);
    return v < lo ? lo : (v > hi ? hi : v);
}

inline double clampD(double v, double lo, double hi) noexcept {
    v = sanitizeFiniteD(v, lo);
    return v < lo ? lo : (v > hi ? hi : v);
}

inline float softLimitTruePeak(float x) noexcept {
    x = sanitizeFinite(x, 0.0f);
    if (std::fabs(x) <= 0.78f) return x;
    return kTruePeakCeiling * std::tanh(x / kTruePeakCeiling);
}

struct OnePoleSmoother {
    float current = 0.0f;
    float target = 0.0f;
    float coeff = 0.005f;

    void configure(double sampleRate, double timeMs) noexcept {
        double sr = clampD(sampleRate, 8000.0, 384000.0);
        double tc = std::max(0.5, timeMs) * 0.001;
        coeff = static_cast<float>(1.0 - std::exp(-1.0 / (sr * tc)));
    }
    void setImmediate(float v) noexcept {
        v = sanitizeFinite(v, 0.0f);
        current = v;
        target = v;
    }
    void setTarget(float v) noexcept { target = sanitizeFinite(v, target); }
    inline float next() noexcept {
        current += (target - current) * coeff;
        return current;
    }
};

struct BiquadFilter {
    float b0 = 1.0f, b1 = 0.0f, b2 = 0.0f, a1 = 0.0f, a2 = 0.0f;
    float z1 = 0.0f, z2 = 0.0f;

    void reset() noexcept { z1 = 0.0f; z2 = 0.0f; }

    void setHighpass(double sr, double freqHz, double q = 0.70710678) noexcept {
        double f = clampD(freqHz, 20.0, sr * 0.45);
        double w0 = kTwoPi * f / sr;
        double c = std::cos(w0);
        double s = std::sin(w0);
        double alpha = s / (2.0 * std::max(0.2, q));
        double a0 = 1.0 + alpha;
        b0 = static_cast<float>(((1.0 + c) * 0.5) / a0);
        b1 = static_cast<float>((-(1.0 + c)) / a0);
        b2 = static_cast<float>(((1.0 + c) * 0.5) / a0);
        a1 = static_cast<float>((-2.0 * c) / a0);
        a2 = static_cast<float>((1.0 - alpha) / a0);
    }

    void setLowpass(double sr, double freqHz, double q = 0.70710678) noexcept {
        double f = clampD(freqHz, 40.0, sr * 0.45);
        double w0 = kTwoPi * f / sr;
        double c = std::cos(w0);
        double s = std::sin(w0);
        double alpha = s / (2.0 * std::max(0.2, q));
        double a0 = 1.0 + alpha;
        b0 = static_cast<float>(((1.0 - c) * 0.5) / a0);
        b1 = static_cast<float>((1.0 - c) / a0);
        b2 = static_cast<float>(((1.0 - c) * 0.5) / a0);
        a1 = static_cast<float>((-2.0 * c) / a0);
        a2 = static_cast<float>((1.0 - alpha) / a0);
    }

    void setPeaking(double sr, double freqHz, double q, double gainDb) noexcept {
        double f = clampD(freqHz, 40.0, sr * 0.45);
        double A = std::pow(10.0, clampD(gainDb, -24.0, 18.0) / 40.0);
        double w0 = kTwoPi * f / sr;
        double c = std::cos(w0);
        double s = std::sin(w0);
        double alpha = s / (2.0 * std::max(0.3, q));
        double a0 = 1.0 + alpha / A;
        b0 = static_cast<float>((1.0 + alpha * A) / a0);
        b1 = static_cast<float>((-2.0 * c) / a0);
        b2 = static_cast<float>((1.0 - alpha * A) / a0);
        a1 = static_cast<float>((-2.0 * c) / a0);
        a2 = static_cast<float>((1.0 - alpha / A) / a0);
    }

    inline float process(float x) noexcept {
        float y = b0 * x + z1;
        z1 = b1 * x - a1 * y + z2;
        z2 = b2 * x - a2 * y;
        if (!std::isfinite(y)) { reset(); return 0.0f; }
        return y;
    }
};

// 8 core Maqamat in 24-TET quarter-tone steps (matching SayrRetuner/SayrDream)
inline constexpr std::array<std::array<int, 7>, 8> kMaqamSteps24 = {{
    {{0, 4, 7, 10, 14, 18, 21}}, // 0: Rast
    {{0, 3, 6, 10, 14, 16, 20}}, // 1: Bayati
    {{0, 2, 8, 10, 14, 16, 20}}, // 2: Hijaz
    {{0, 4, 6, 10, 14, 16, 20}}, // 3: Nahawand
    {{0, 2, 6, 10, 14, 16, 20}}, // 4: Kurd
    {{0, 3, 6, 8,  14, 16, 20}}, // 5: Saba
    {{0, 3, 7, 10, 14, 17, 21}}, // 6: Sikah
    {{0, 4, 8, 10, 14, 18, 22}}  // 7: Ajam
}};

struct OudMpeEvent {
    uint8_t kind = 0;       // 0=NoteOn, 1=NoteOff, 2=PitchBend, 3=SlideCC74, 4=Pressure
    uint8_t channel = 1;    // 0-based MPE member channel (1..14 => MIDI Ch 2..15)
    uint8_t data1 = 60;     // MIDI note or CC/pressure value
    uint8_t data2 = 0;      // velocity or secondary byte
    uint16_t bend14 = 8192; // 14-bit pitch bend (0..16383)
    float freqHz = 0.0f;
    float centsError = 0.0f;
};

struct OudRigTelemetry {
    float detectedHz = 0.0f;
    float confidence = 0.0f;
    float centsDeviation = 0.0f;
    float rishaVelocity = 0.0f;
    float spectralCentroidNorm = 0.5f;
    float inputPeak = 0.0f;
    float outputPeak = 0.0f;
    float dePiezoReductionDb = 0.0f;
    int32_t nearestQuarterTone = 120;
    int32_t beatingSuppressed = 0;
    int32_t activeMpeNote = -1;
};

/// Double-Course Tolerant Pitch Tracker (pYIN + Unison Beating Hysteresis + Risha Onset)
class DoubleCoursePitchTracker {
public:
    static constexpr int kRingSize = 4096;
    static constexpr int kWinHigh = 1024;
    static constexpr int kWinLow = 2048;
    static constexpr int kHopSize = 128;

    void prepare(double sampleRate) noexcept;
    void reset() noexcept;

    /// Ingests one mono sample; returns true whenever a new hop frame is analyzed.
    bool pushSample(float x, float gateDb) noexcept;

    float detectedHz() const noexcept { return stableHz_; }
    float confidence() const noexcept { return confidence_; }
    float rmsFast() const noexcept { return rmsFast_; }
    float rmsSlow() const noexcept { return rmsSlow_; }
    float spectralBrightness() const noexcept { return brightness_; }
    bool onsetTriggered() const noexcept { return onsetJustFired_; }
    float onsetVelocity() const noexcept { return onsetVel_; }
    bool beatingSuppressed() const noexcept { return beatingHeld_; }

private:
    double sr_ = 48000.0;
    BiquadFilter bpLow_{};
    BiquadFilter bpHigh_{};
    BiquadFilter rishaHpf_{};
    std::array<float, kRingSize> ring_{};
    std::array<float, 1024> yinDiff_{};
    std::array<float, 1024> yinCmndf_{};
    int writePos_ = 0;
    int hopCounter_ = 0;

    float rmsFast_ = 0.0f;
    float rmsSlow_ = 0.0f;
    float rishaEnvFast_ = 0.0f;
    float rishaEnvSlow_ = 0.0f;
    float brightness_ = 0.5f;

    float stableHz_ = 0.0f;
    float confidence_ = 0.0f;
    float onsetVel_ = 0.0f;
    bool onsetJustFired_ = false;
    bool beatingHeld_ = false;
    int beatHoldHops_ = 0;
    int onsetCooldownHops_ = 0;
    int silentHops_ = 0;

    float runYinWindow(int winLen, int tauMin, int tauMax, float& outMinCmndf) noexcept;
    float evaluateCmndfAtTau(int winLen, int targetTau) noexcept;
};

/// Unified C++20 Oud Real Rig Kernel:
/// De-Piezo -> Phase/Delay Align -> Oud Body IR -> DoubleCoursePitchTracker
/// -> 24-TET Modal Harmonizer + Dynamic Sympathetic Strings + Audio-to-MPE Emitter.
class SayrOudRigKernel {
public:
    static constexpr int kMaxIrTaps = 512;
    static constexpr int kMicroDelayCap = 256;
    static constexpr int kPitchBufSize = 4096;
    static constexpr int kSympStrings = 6;
    static constexpr int kSympBufSize = 2048;
    static constexpr int kDelayBufSize = 65536;
    static constexpr int kMpeQueueCap = 64;

    void prepare(double sampleRate) noexcept;
    void reset() noexcept;

    // Stage 1: Input & De-Piezo
    void setInputParams(float hpfHz, float dePiezoAmount, float transientSoften, int phaseInvert, float phaseDelayMs) noexcept;
    void setInputProfile(int profileIndex) noexcept;
    // Stage 2: Body Sculptor IR
    void setBodyParams(int bodyPreset, float bodyMix, float airGain) noexcept;
    int loadCustomIR(const float* monoSamples, int count) noexcept;
    // Stage 3: Maqam / Scala Tuning
    void setMaqam(int rootPitchClass, int maqamIndex) noexcept;
    void setCustomScala128(const double* freqTable128) noexcept;
    void clearCustomScala() noexcept;
    // Stage 4: Modal Harmonizer (2 Voices), Jawari Bridge, Dynamic Sympathetic & Maqam-Locked Delay/Shimmer
    void setEffectsParams(int harmMode, float harmMix, float sympAmount, float wetMix) noexcept;
    void setV2FxParams(float jawariAmount, float jawariToneHz, int harmVoice2Mode, float delayTimeMs, float delayFeedback, float delayMix, float shimmerAmount) noexcept;
    // Stage 5: Audio-to-MPE Bridge Parameters
    void setMpeParams(int enabled, int quantizeMode, float gravityAmount, float bendRangeSemitones, float gateDb) noexcept;

    // Real-time stereo audio processing (lock-free, allocation-free, <= -1.0 dBTP)
    void process(const float* inL, const float* inR, float* outL, float* outR, int numFrames) noexcept;

    // Drain Audio-to-MPE events generated since last poll
    int pollMpeEvents(OudMpeEvent* outEvents, int maxEvents) noexcept;
    OudRigTelemetry getTelemetry() const noexcept;

private:
    double sr_ = 48000.0;

    // Input & De-Piezo
    BiquadFilter hpf1L_{}, hpf2L_{}, hpf1R_{}, hpf2R_{};
    BiquadFilter quack1L_{}, quack2L_{}, quack1R_{}, quack2R_{};
    BiquadFilter airShelfL_{}, airShelfR_{};
    float hpfHz_ = 70.0f;
    float dePiezoAmt_ = 0.55f;
    float transientSoften_ = 0.30f;
    float phaseSign_ = 1.0f;
    float phaseDelaySamples_ = 0.0f;
    float rishaTransientEnv_ = 0.0f;
    float lastDePiezoDb_ = 0.0f;
    std::array<float, kMicroDelayCap> microDelayL_{};
    std::array<float, kMicroDelayCap> microDelayR_{};
    int microDelayWrite_ = 0;

    // Body IR Convolver
    std::array<float, kMaxIrTaps> irL_{};
    std::array<float, kMaxIrTaps> irR_{};
    std::array<float, kMaxIrTaps> irHistL_{};
    std::array<float, kMaxIrTaps> irHistR_{};
    int irLen_ = 256;
    int irHistPos_ = 0;
    int bodyPreset_ = 0;
    OnePoleSmoother bodyMixSm_{};
    float airGain_ = 0.0f;

    // Double-Course Pitch Tracker
    DoubleCoursePitchTracker tracker_{};

    // Maqam / Scala
    int rootPitchClass_ = 0;
    int maqamIndex_ = 0;
    bool useCustomScala_ = false;
    std::array<double, 128> customScalaHz_{};

    // Modal Harmonizer (2 independent voices, Dual-Head Phase-Coherent PSOLA-style Pitch Shifters)
    int harmMode_ = 0;       // Voice 1: 0=Off, 1=Modal 3rd, 2=4th/Ghammaz, 3=5th, 4=-Oct, 5=+Oct
    int harmVoice2Mode_ = 0; // Voice 2: 0=Off, 1=Modal 3rd, 2=4th/Ghammaz, 3=5th, 4=-Oct, 5=+Oct
    OnePoleSmoother harmMixSm_{};
    OnePoleSmoother sympSm_{};
    OnePoleSmoother wetMixSm_{};
    OnePoleSmoother jawariSm_{};
    OnePoleSmoother delayMixSm_{};
    std::array<float, kPitchBufSize> harmRing_{};
    int harmWrite_ = 0;
    double harmPhase_ = 0.0;
    float harmRatioSmoothed_ = 1.0f;
    double harm2Phase_ = 0.0;
    float harm2RatioSmoothed_ = 1.0f;

    // Jawari / Modeled Sympathetic Bridge Stage (v48.0)
    BiquadFilter jawariToneL_{}, jawariToneR_{};
    float jawariToneHz_ = 2600.0f;

    // Maqam-Locked Microtonal Delay / Shimmer (v48.0)
    std::array<float, kDelayBufSize> delayBufL_{};
    std::array<float, kDelayBufSize> delayBufR_{};
    int delayWrite_ = 0;
    float delayTimeMs_ = 320.0f;
    float delayFeedback_ = 0.38f;
    float shimmerAmount_ = 0.0f;
    float delayLpL_ = 0.0f;
    float delayLpR_ = 0.0f;
    double shimmerPhase_ = 0.0;

    // Dynamic 6-String Sympathetic Bank
    std::array<std::array<float, kSympBufSize>, kSympStrings> sympBuf_{};
    std::array<int, kSympStrings> sympWrite_{};
    std::array<float, kSympStrings> sympLp_{};
    std::array<float, kSympStrings> sympDelaySamples_{};
    float sympDuckGain_ = 1.0f;

    // Audio-to-MPE State & Ring Queue
    bool mpeEnabled_ = true;
    int mpeQuantizeMode_ = 0; // 0=Continuous, 1=Gravity Assist, 2=Snap 24-TET/Scala
    float mpeGravity_ = 0.35f;
    float mpeBendRange_ = 48.0f;
    float gateDb_ = -46.0f;

    int activeMpeNote_ = -1;
    uint8_t activeMpeChan_ = 1;
    uint8_t nextMpeChan_ = 1;
    float activeMpeBaseHz_ = 0.0f;
    int mpeCcThrottle_ = 0;
    uint8_t lastSentCc74_ = 255;
    uint8_t lastSentPressure_ = 255;
    uint16_t lastSentBend_ = 8192;

    std::array<OudMpeEvent, kMpeQueueCap> mpeQueue_{};
    int mpeQueueHead_ = 0;
    int mpeQueueTail_ = 0;

    // Telemetry
    float inputPeak_ = 0.0f;
    float outputPeak_ = 0.0f;
    float lastCentsDev_ = 0.0f;
    int32_t lastNearestQ_ = 120;

    void buildPresetIR(int preset) noexcept;
    void updateSympatheticTunings() noexcept;
    double snapFrequencyToActiveScale(double hz, double& outNearestQ, double& outCentsDiff) const noexcept;
    double computeModalHarmonyRatioForMode(double fundamentalHz, int mode) const noexcept;
    double computeModalHarmonyRatio(double fundamentalHz) const noexcept;
    void pushMpeEvent(const OudMpeEvent& ev) noexcept;
    void updateMpeFromTracker() noexcept;
};

} // namespace sayr::oudrig
