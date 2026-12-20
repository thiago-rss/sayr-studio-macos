// SayrBodyAndFX.hpp — Drum voice state, biquad filters, chamber/shimmer reverb, tape delay, BBD chorus & sympathetic waveguide bank.
#pragma once

#include "SayrDSPCommon.hpp"

namespace {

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
        constexpr float kFeedback = 0.992f;
        constexpr float kDamp = 0.34f;
        const float excite = static_cast<float>(inMono) * 0.095f;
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
