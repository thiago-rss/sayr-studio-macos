// SayrFXModulation.hpp — Phase 7B: Zero-Allocation Rack FX v2 + Modulation Engine.
// Includes: Cytomic ZDF Resonant SVF Filter (LP/BP/HP), 4-Stage Stereo Optical Phaser,
// Stereo Tremolo / Auto-Pan, 3-Tank Dispersive Spring Reverb, and LFO + Envelope Follower Modulation Engine.
#pragma once

#include "SayrDSPCommon.hpp"

namespace {

/// Cytomic ZDF Trapezoidal State-Variable Filter (stereo, unconditionally stable, zero allocations).
struct SVFFilterFX {
    double sr = 48000.0;
    double ic1L = 0.0, ic2L = 0.0;
    double ic1R = 0.0, ic2R = 0.0;

    void configure(double sampleRate) {
        sr = std::clamp(sampleRate, 8000.0, 384000.0);
        reset();
    }

    void reset() {
        ic1L = ic2L = ic1R = ic2R = 0.0;
    }

    inline void process(int32_t mode, double cutoffHz, double resonanceQ, double inL, double inR, double& outL, double& outR) {
        if (mode <= 0) {
            outL = inL;
            outR = inR;
            return;
        }
        const double fc = std::clamp(cutoffHz, 45.0, std::min(18000.0, sr * 0.44));
        const double q = std::clamp(resonanceQ, 0.5, 8.5);
        const double g = std::tan(3.14159265358979323846 * fc / sr);
        const double k = 1.0 / q;
        const double a1 = 1.0 / (1.0 + g * (g + k));
        const double a2 = g * a1;
        const double a3 = g * a2;

        // Left channel
        const double v3L = inL - ic2L;
        const double v1L = a1 * ic1L + a2 * v3L;
        const double v2L = ic2L + a2 * ic1L + a3 * v3L;
        ic1L = 2.0 * v1L - ic1L;
        ic2L = 2.0 * v2L - ic2L;

        // Right channel
        const double v3R = inR - ic2R;
        const double v1R = a1 * ic1R + a2 * v3R;
        const double v2R = ic2R + a2 * ic1R + a3 * v3R;
        ic1R = 2.0 * v1R - ic1R;
        ic2R = 2.0 * v2R - ic2R;

        if (mode == 2) {
            // Band-pass
            outL = v1L;
            outR = v1R;
        } else if (mode == 3) {
            // High-pass
            outL = inL - k * v1L - v2L;
            outR = inR - k * v1R - v2R;
        } else {
            // Low-pass (mode == 1)
            outL = v2L;
            outR = v2R;
        }
    }
};

/// 4-Stage Stereo Optical All-Pass Phaser with Quadrature L/R LFO and Warm Feedback.
struct OpticalPhaserFX {
    double sr = 48000.0;
    double lfoPhase = 0.0;
    std::array<double, 4> zL{};
    std::array<double, 4> zR{};
    double fbL = 0.0;
    double fbR = 0.0;

    void configure(double sampleRate) {
        sr = std::clamp(sampleRate, 8000.0, 384000.0);
        reset();
    }

    void reset() {
        lfoPhase = 0.0;
        zL.fill(0.0);
        zR.fill(0.0);
        fbL = fbR = 0.0;
    }

    inline void process(double inL, double inR, double mix, double rateHz, double envMod, double& outL, double& outR) {
        if (mix <= 0.004) {
            outL = inL;
            outR = inR;
            return;
        }
        const double rate = std::clamp(rateHz, 0.05, 8.0);
        lfoPhase = std::fmod(lfoPhase + kTwoPi * rate / sr, kTwoPi);
        const double sL = 0.5 + 0.5 * std::sin(lfoPhase);
        const double sR = 0.5 + 0.5 * std::sin(lfoPhase + 1.5707963267948966); // 90 deg stereo phase

        const double envShift = std::clamp(envMod, -0.5, 0.5);
        const double sweepL = std::clamp(sL + envShift, 0.0, 1.0);
        const double sweepR = std::clamp(sR + envShift, 0.0, 1.0);

        const double fL = 220.0 * std::pow(12.0, sweepL); // 220 Hz .. 2640 Hz
        const double fR = 220.0 * std::pow(12.0, sweepR);
        const double wL = std::tan(3.14159265358979323846 * std::min(fL, sr * 0.4) / sr);
        const double wR = std::tan(3.14159265358979323846 * std::min(fR, sr * 0.4) / sr);
        const double aL = (wL - 1.0) / (wL + 1.0);
        const double aR = (wR - 1.0) / (wR + 1.0);

        double xL = inL + fbL * 0.44;
        double xR = inR + fbR * 0.44;
        for (int i = 0; i < 4; ++i) {
            const double yL = aL * xL + zL[i];
            zL[i] = xL - aL * yL;
            xL = yL;

            const double yR = aR * xR + zR[i];
            zR[i] = xR - aR * yR;
            xR = yR;
        }
        fbL = std::clamp(xL, -1.2, 1.2);
        fbR = std::clamp(xR, -1.2, 1.2);

        const double m = std::clamp(mix, 0.0, 1.0);
        outL = inL * (1.0 - 0.5 * m) + xL * (0.5 * m);
        outR = inR * (1.0 - 0.5 * m) + xR * (0.5 * m);
    }
};

/// Stereo Optical Tremolo & Auto-Pan (zero-allocation).
struct StereoTremoloFX {
    double sr = 48000.0;
    double phase = 0.0;

    void configure(double sampleRate) {
        sr = std::clamp(sampleRate, 8000.0, 384000.0);
        phase = 0.0;
    }

    inline void process(double inL, double inR, double depth, double rateHz, double stereoSpread, double& outL, double& outR) {
        if (depth <= 0.004) {
            outL = inL;
            outR = inR;
            return;
        }
        const double rate = std::clamp(rateHz, 0.2, 16.0);
        const double d = std::clamp(depth, 0.0, 1.0);
        const double sp = std::clamp(stereoSpread, 0.0, 1.0);
        phase = std::fmod(phase + kTwoPi * rate / sr, kTwoPi);

        const double modL = 0.5 + 0.5 * std::sin(phase);
        const double modR = 0.5 + 0.5 * std::sin(phase + sp * 3.14159265358979323846);
        const double gainL = 1.0 - d * (1.0 - modL) * 0.85;
        const double gainR = 1.0 - d * (1.0 - modR) * 0.85;
        outL = inL * gainL;
        outR = inR * gainR;
    }
};

/// Classic 3-Tank Dispersive Spring Reverb (zero-allocation fixed buffers).
struct SpringReverbFX {
    static constexpr int kTap1 = 1361;
    static constexpr int kTap2 = 1699;
    static constexpr int kTap3 = 2027;
    static constexpr int kDisp1 = 89;
    static constexpr int kDisp2 = 131;

    std::array<float, kTap1> buf1{};
    std::array<float, kTap2> buf2{};
    std::array<float, kTap3> buf3{};
    std::array<float, kDisp1> ap1{};
    std::array<float, kDisp2> ap2{};
    int idx1 = 0, idx2 = 0, idx3 = 0, apIdx1 = 0, apIdx2 = 0;
    float lp1 = 0.0f, lp2 = 0.0f, lp3 = 0.0f;

    void configure(double /*sampleRate*/) {
        reset();
    }

    void reset() {
        buf1.fill(0.0f);
        buf2.fill(0.0f);
        buf3.fill(0.0f);
        ap1.fill(0.0f);
        ap2.fill(0.0f);
        idx1 = idx2 = idx3 = apIdx1 = apIdx2 = 0;
        lp1 = lp2 = lp3 = 0.0f;
    }

    inline void process(float inL, float inR, float mix, float& outL, float& outR) {
        if (mix <= 0.004f) {
            outL = inL;
            outR = inR;
            return;
        }
        const float mono = 0.5f * (inL + inR);
        // 2-stage spring dispersion all-pass chain (creates signature vintage spring chirp)
        const float d1 = ap1[apIdx1];
        const float v1 = mono - 0.62f * d1;
        ap1[apIdx1] = v1;
        const float disp1 = d1 + 0.62f * v1;
        if (++apIdx1 >= kDisp1) apIdx1 = 0;

        const float d2 = ap2[apIdx2];
        const float v2 = disp1 - 0.58f * d2;
        ap2[apIdx2] = v2;
        const float disp2 = d2 + 0.58f * v2;
        if (++apIdx2 >= kDisp2) apIdx2 = 0;

        // 3 parallel spring coils with warm damping
        const float s1 = buf1[idx1];
        lp1 = lp1 * 0.42f + s1 * 0.58f;
        buf1[idx1] = disp2 + lp1 * 0.72f;
        if (++idx1 >= kTap1) idx1 = 0;

        const float s2 = buf2[idx2];
        lp2 = lp2 * 0.46f + s2 * 0.54f;
        buf2[idx2] = disp2 - lp2 * 0.69f;
        if (++idx2 >= kTap2) idx2 = 0;

        const float s3 = buf3[idx3];
        lp3 = lp3 * 0.50f + s3 * 0.50f;
        buf3[idx3] = disp2 + lp3 * 0.66f;
        if (++idx3 >= kTap3) idx3 = 0;

        const float wetL = (s1 * 0.45f + s2 * 0.30f + s3 * 0.25f) * 0.55f;
        const float wetR = (s1 * 0.25f - s2 * 0.40f + s3 * 0.35f) * 0.55f;
        const float m = std::clamp(mix, 0.0f, 1.0f);
        outL = inL + wetL * m;
        outR = inR + wetR * m;
    }
};

/// Unified Phase 7B FX v2 & Modulation Processor (LFO + Envelope Follower + SVF + Optical Phaser + Tremolo + Spring Reverb).
struct SayrFXModulationEngine {
    double sr = 48000.0;
    // FX v2 parameters
    int32_t svfMode = 0; // 0=Off, 1=LP, 2=BP, 3=HP
    double svfCutoffHz = 6200.0;
    double svfResonance = 1.1;
    double phaserMix = 0.0;
    double tremoloDepth = 0.0;
    double tremoloRateHz = 4.2;
    double springMix = 0.0;

    // Modulation parameters
    double lfoRateHz = 0.65;
    double lfoToFilter = 0.0;       // -1.0 .. +1.0 (octaves of cutoff sweep)
    double envToFilter = 0.0;       // -1.0 .. +1.0 (auto-wah envelope sweep)
    double tremoloStereoSpread = 0.65; // 0 = mono tremolo, 1 = full auto-pan
    double duckShimmer = 0.0;       // 0 .. 1 (ducks shimmer/reverb tail on strong attacks)

    // Internal runtime state
    double lfo1Phase = 0.0;
    double envFollower = 0.0;
    double envAttackCoeff = 0.005;
    double envReleaseCoeff = 0.0002;

    SVFFilterFX svf;
    OpticalPhaserFX phaser;
    StereoTremoloFX tremolo;
    SpringReverbFX springRev;

    void configure(double sampleRate) {
        sr = std::clamp(sampleRate, 8000.0, 384000.0);
        envAttackCoeff = 1.0 - std::exp(-1.0 / (sr * 0.004));
        envReleaseCoeff = 1.0 - std::exp(-1.0 / (sr * 0.110));
        svf.configure(sr);
        phaser.configure(sr);
        tremolo.configure(sr);
        springRev.configure(sr);
    }

    void reset() {
        lfo1Phase = 0.0;
        envFollower = 0.0;
        svf.reset();
        phaser.reset();
        springRev.reset();
    }

    /// Processes stereo audio through the Modulation Engine (SVF -> Optical Phaser -> Stereo Tremolo) and returns dynamic shimmer ducking multiplier (0.15..1.0).
    inline double processPreReverb(double inL, double inR, double& outL, double& outR, double extraSvfOct = 0.0, double extraPhaserMix = 0.0, double extraTremDepth = 0.0) {
        // Update Envelope Follower (zero allocation)
        const double peak = std::max(std::abs(inL), std::abs(inR));
        const double coeff = (peak > envFollower) ? envAttackCoeff : envReleaseCoeff;
        envFollower += (peak - envFollower) * coeff;

        // Update LFO 1 continuously so Mod Matrix can always tap it
        lfo1Phase = std::fmod(lfo1Phase + kTwoPi * std::clamp(lfoRateHz, 0.05, 12.0) / sr, kTwoPi);
        const double lfoVal = std::sin(lfo1Phase);

        // Stage 1: Resonant Multimode SVF with LFO + Envelope Follower + Mod Matrix cutoff modulation
        double xL = inL;
        double xR = inR;
        if (svfMode > 0) {
            const double envOct = std::clamp(envFollower * 3.5, 0.0, 1.5) * envToFilter * 2.2;
            const double lfoOct = lfoVal * lfoToFilter * 1.8;
            const double modCutoff = svfCutoffHz * std::pow(2.0, std::clamp(envOct + lfoOct + extraSvfOct * 2.0, -3.5, 3.5));
            svf.process(svfMode, modCutoff, svfResonance, xL, xR, xL, xR);
        }

        // Stage 2: 4-Stage Stereo Optical Phaser
        phaser.process(xL, xR, std::clamp(phaserMix + extraPhaserMix, 0.0, 1.0), lfoRateHz, envFollower * envToFilter * 0.6, xL, xR);

        // Stage 3: Stereo Tremolo / Auto-Pan
        tremolo.process(xL, xR, std::clamp(tremoloDepth + extraTremDepth, 0.0, 1.0), tremoloRateHz, tremoloStereoSpread, outL, outR);

        // Compute Shimmer/Reverb Ducking gain multiplier
        if (duckShimmer > 0.005) {
            const double duckAmt = std::clamp(envFollower * 2.6 * duckShimmer, 0.0, 0.85);
            return 1.0 - duckAmt;
        }
        return 1.0;
    }

    /// Processes post-delay/reverb Spring Reverb tank.
    inline void processSpring(float inL, float inR, float& outL, float& outR) {
        springRev.process(inL, inR, static_cast<float>(springMix), outL, outR);
    }
};

} // namespace
