// SayrFXPhase8.hpp — Phase 8B & 8D Zero-Allocation C++20 DSP Processors:
// 1. ModalHarmonizerFX (Dual-Voice 24-TET / Scala-Aware Microtonal Pitch-Shifter)
// 2. GranularCloudFX (8-Grain Ring-Buffer Microtonal Cloud Texture Engine)
// 3. MagneticTapeEchoFX (Warm Saturating Tape Echo with Wow/Flutter & Odd-Cycle Iqa' Sync)
// 4. MidSideProcessor (Stereo Width + Low-End Mono-Maker HPF on Side Channel)
// 5. ModMatrixEngine (6-Slot Modulation Matrix: LFO1/LFO2/Env/Vel/Keytrack -> DSP Destinations)
// 6. AcousticStage2DPanner (Binaural-Inspired 2D Chamber Stage: Azimuth ITD/ILD + Distance Air-Absorption)
#pragma once

#include "SayrDSPCommon.hpp"

namespace {

// MARK: - 1. Modal Harmonizer (2-Voice Microtonal Overlap-Add Pitch-Shifter)

struct ModalHarmonizerFX {
    static constexpr int kBufSize = 4096; // power of 2
    static constexpr int kBufMask = kBufSize - 1;
    std::array<float, kBufSize> ring{};
    int writeIdx = 0;
    double phase1 = 0.0;
    double phase2 = 0.0;
    double sampleRate = 48000.0;

    double mix = 0.0;
    double voice1Cents = 350.0; // Default: Rast neutral 3rd (+350c)
    double voice2Cents = 700.0; // Default: Pure 5th / Ghammaz (+700c)

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        reset();
    }

    void reset() {
        ring.fill(0.0f);
        writeIdx = 0;
        phase1 = 0.0;
        phase2 = 0.0;
    }

    inline float readFrac(double delaySamples) const {
        const double rPos = static_cast<double>(writeIdx) - delaySamples;
        int i0 = static_cast<int>(std::floor(rPos));
        const double frac = rPos - static_cast<double>(i0);
        i0 &= kBufMask;
        const int i1 = (i0 + 1) & kBufMask;
        return static_cast<float>(static_cast<double>(ring[i0]) * (1.0 - frac) + static_cast<double>(ring[i1]) * frac);
    }

    inline float processVoice(double& phase, double cents, double winSamples) const {
        const double ratio = std::pow(2.0, std::clamp(cents, -2400.0, 2400.0) / 1200.0);
        const double rate = (1.0 - ratio) / winSamples;
        phase += rate;
        if (phase >= 1.0) phase -= std::floor(phase);
        if (phase < 0.0) phase += 1.0 - std::ceil(phase);

        const double pA = phase;
        const double pB = (phase >= 0.5) ? (phase - 0.5) : (phase + 0.5);
        const double wA = 0.5 - 0.5 * std::cos(kTwoPi * pA);
        const double wB = 0.5 - 0.5 * std::cos(kTwoPi * pB);

        const float sA = readFrac(16.0 + pA * winSamples);
        const float sB = readFrac(16.0 + pB * winSamples);
        return static_cast<float>(sA * wA + sB * wB);
    }

    inline void process(double inL, double inR, double& outL, double& outR) {
        const float mono = static_cast<float>(0.5 * (inL + inR));
        ring[writeIdx] = mono;
        if (mix <= 0.002) {
            writeIdx = (writeIdx + 1) & kBufMask;
            outL = inL;
            outR = inR;
            return;
        }
        const double winSamples = std::clamp(sampleRate * 0.036, 512.0, 2048.0);
        const double v1 = static_cast<double>(processVoice(phase1, voice1Cents, winSamples));
        const double v2 = static_cast<double>(processVoice(phase2, voice2Cents, winSamples));
        writeIdx = (writeIdx + 1) & kBufMask;

        const double dry = 1.0 - mix * 0.35;
        const double wet = mix * 0.62;
        outL = inL * dry + (v1 * 0.72 + v2 * 0.38) * wet;
        outR = inR * dry + (v1 * 0.38 + v2 * 0.72) * wet;
    }
};

// MARK: - 2. Granular Cloud Engine (8 Concurrent Hann-Windowed Grains)

struct GranularCloudFX {
    static constexpr int kBufSize = 65536; // ~1.36s @ 48 kHz, power of 2
    static constexpr int kBufMask = kBufSize - 1;
    static constexpr int kMaxGrains = 8;

    struct Grain {
        bool active = false;
        double readPos = 0.0;
        double rate = 1.0;
        double age = 0.0;
        double length = 4800.0;
        double panL = 0.707;
        double panR = 0.707;
    };

    std::array<float, kBufSize> ring{};
    std::array<Grain, kMaxGrains> grains{};
    int writeIdx = 0;
    int spawnCounter = 0;
    uint64_t rng = 0x736179724752414EULL;
    double sampleRate = 48000.0;

    double mix = 0.0;
    double grainMs = 140.0;
    double pitchCents = 700.0; // Modal fifth or octave cloud
    double spray = 0.55;

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        reset();
    }

    void reset() {
        ring.fill(0.0f);
        for (auto& g : grains) g.active = false;
        writeIdx = 0;
        spawnCounter = 0;
    }

    inline double nextRand01() {
        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
        return static_cast<double>((rng >> 33) & 0x7FFFFFFFULL) / static_cast<double>(0x7FFFFFFFULL);
    }

    inline float readRing(double pos) const {
        int i0 = static_cast<int>(std::floor(pos));
        const double frac = pos - static_cast<double>(i0);
        i0 &= kBufMask;
        const int i1 = (i0 + 1) & kBufMask;
        return static_cast<float>(static_cast<double>(ring[i0]) * (1.0 - frac) + static_cast<double>(ring[i1]) * frac);
    }

    inline void process(double inL, double inR, double effectiveMix, double& outL, double& outR) {
        ring[writeIdx] = static_cast<float>(0.5 * (inL + inR));
        const double effMix = std::clamp(effectiveMix, 0.0, 1.0);
        if (effMix <= 0.002) {
            writeIdx = (writeIdx + 1) & kBufMask;
            outL = inL;
            outR = inR;
            return;
        }

        const double grainLen = std::clamp(grainMs * 0.001 * sampleRate, 1024.0, 20000.0);
        const int spawnInterval = std::max(256, static_cast<int>(grainLen * 0.28));
        if (++spawnCounter >= spawnInterval) {
            spawnCounter = 0;
            for (auto& g : grains) {
                if (!g.active) {
                    const double backSamples = 512.0 + nextRand01() * (2400.0 + spray * 28000.0);
                    g.readPos = static_cast<double>(writeIdx) - backSamples;
                    // Alternate between root (0c), target pitchCents, and octave-softened harmonic
                    const double rChoice = nextRand01();
                    const double cShift = (rChoice < 0.45) ? pitchCents : ((rChoice < 0.80) ? 0.0 : (pitchCents + 1200.0));
                    g.rate = std::pow(2.0, std::clamp(cShift, -1200.0, 2400.0) / 1200.0);
                    g.age = 0.0;
                    g.length = grainLen * (0.85 + 0.30 * nextRand01());
                    const double pan = 0.5 + (nextRand01() - 0.5) * spray * 0.9;
                    g.panL = std::cos(pan * 1.5707963);
                    g.panR = std::sin(pan * 1.5707963);
                    g.active = true;
                    break;
                }
            }
        }

        double cloudL = 0.0, cloudR = 0.0;
        for (auto& g : grains) {
            if (!g.active) continue;
            const double normAge = g.age / g.length;
            if (normAge >= 1.0) {
                g.active = false;
                continue;
            }
            const double win = 0.5 - 0.5 * std::cos(kTwoPi * normAge);
            const double s = static_cast<double>(readRing(g.readPos)) * win;
            cloudL += s * g.panL;
            cloudR += s * g.panR;
            g.readPos += g.rate;
            g.age += 1.0;
        }

        writeIdx = (writeIdx + 1) & kBufMask;
        const double dry = 1.0 - effMix * 0.35;
        const double wet = effMix * 0.48;
        outL = inL * dry + cloudL * wet;
        outR = inR * dry + cloudR * wet;
    }
};

// MARK: - 3. Magnetic Tape Echo (Wow/Flutter + Soft Tape Saturation + Odd-Cycle Iqa' Sync)

struct MagneticTapeEchoFX {
    static constexpr int kMaxTapeSamples = 96000; // 2.0s @ 48 kHz
    std::array<float, kMaxTapeSamples> bufL{};
    std::array<float, kMaxTapeSamples> bufR{};
    int writeIdx = 0;
    double wowPhase = 0.0;
    double flutterPhase = 0.0;
    double lpL = 0.0, lpR = 0.0;
    double hpL = 0.0, hpR = 0.0;
    double sampleRate = 48000.0;

    double mix = 0.0;
    double timeMs = 375.0;
    double feedback = 0.42;
    double wowFlutter = 0.28;

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        reset();
    }

    void reset() {
        bufL.fill(0.0f);
        bufR.fill(0.0f);
        writeIdx = 0;
        wowPhase = 0.0;
        flutterPhase = 0.0;
        lpL = lpR = hpL = hpR = 0.0;
    }

    inline float readDelay(const std::array<float, kMaxTapeSamples>& buf, double delaySamp) const {
        double pos = static_cast<double>(writeIdx) - delaySamp;
        while (pos < 0.0) pos += static_cast<double>(kMaxTapeSamples);
        int i0 = static_cast<int>(pos) % kMaxTapeSamples;
        int i1 = (i0 + 1) % kMaxTapeSamples;
        const double frac = pos - std::floor(pos);
        return static_cast<float>(static_cast<double>(buf[i0]) * (1.0 - frac) + static_cast<double>(buf[i1]) * frac);
    }

    inline void process(double inL, double inR, double effectiveFeedback, double& outL, double& outR) {
        if (mix <= 0.002) {
            outL = inL;
            outR = inR;
            return;
        }
        const double invSr = 1.0 / sampleRate;
        wowPhase = std::fmod(wowPhase + kTwoPi * 0.55 * invSr, kTwoPi);
        flutterPhase = std::fmod(flutterPhase + kTwoPi * 6.4 * invSr, kTwoPi);

        const double modMs = wowFlutter * (1.8 * std::sin(wowPhase) + 0.35 * std::sin(flutterPhase));
        const double baseDelay = std::clamp((timeMs + modMs) * 0.001 * sampleRate, 64.0, static_cast<double>(kMaxTapeSamples - 8));
        const double delayR = std::clamp(baseDelay * 1.015, 64.0, static_cast<double>(kMaxTapeSamples - 8));

        double tapL = static_cast<double>(readDelay(bufL, baseDelay));
        double tapR = static_cast<double>(readDelay(bufR, delayR));

        // Tape head tone shaping (warm 3.2 kHz LP + 90 Hz HPF to prevent mud buildup)
        lpL += 0.28 * (tapL - lpL);
        lpR += 0.28 * (tapR - lpR);
        hpL += 0.012 * (lpL - hpL);
        hpR += 0.012 * (lpR - hpR);
        const double shapedL = lpL - hpL;
        const double shapedR = lpR - hpR;

        const double fb = std::clamp(effectiveFeedback, 0.0, 0.88);
        // Gentle magnetic tape hysteresis saturation on feedback write
        bufL[writeIdx] = static_cast<float>(std::tanh((inL + shapedR * fb) * 1.12));
        bufR[writeIdx] = static_cast<float>(std::tanh((inR + shapedL * fb) * 1.12));
        writeIdx = (writeIdx + 1) % kMaxTapeSamples;

        outL = inL + shapedL * mix * 0.80;
        outR = inR + shapedR * mix * 0.80;
    }
};

// MARK: - 4. Mid/Side Width + Low-End Bass Mono-Maker

struct MidSideProcessor {
    double width = 1.0;        // 0.0 = mono, 1.0 = natural, 2.0 = wide
    double bassMonoHz = 120.0; // frequencies below this on Side channel are folded to mono
    double sideLpState = 0.0;
    double alpha = 0.015;
    double sampleRate = 48000.0;

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        updateCoeff();
        sideLpState = 0.0;
    }

    void updateCoeff() {
        const double fc = std::clamp(bassMonoHz, 0.0, 500.0);
        alpha = (fc <= 1.0) ? 0.0 : std::clamp(1.0 - std::exp(-kTwoPi * fc / sampleRate), 0.0, 0.5);
    }

    inline void process(double inL, double inR, double effectiveWidth, double& outL, double& outR) {
        const double mid = 0.5 * (inL + inR);
        double side = 0.5 * (inL - inR);
        if (alpha > 1e-6) {
            sideLpState += alpha * (side - sideLpState);
            side -= sideLpState; // Remove low-end from Side -> pure mono bass!
        }
        const double w = std::clamp(effectiveWidth, 0.0, 2.0);
        side *= w;
        outL = mid + side;
        outR = mid - side;
    }
};

// MARK: - 5. Acoustic Stage 2D Panner (Azimuth ITD/ILD + Distance Air-Absorption)

struct AcousticStage2DPanner {
    static constexpr int kMaxITD = 64;
    std::array<float, kMaxITD> itdBufL{};
    std::array<float, kMaxITD> itdBufR{};
    int writeIdx = 0;
    double airLpL = 0.0, airLpR = 0.0;
    double sampleRate = 48000.0;

    double azimuth = 0.0;  // -1.0 (left) .. 0.0 (center) .. +1.0 (right)
    double distance = 0.0; // 0.0 (close front) .. 1.0 (back of chamber)

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        reset();
    }

    void reset() {
        itdBufL.fill(0.0f);
        itdBufR.fill(0.0f);
        writeIdx = 0;
        airLpL = airLpR = 0.0;
    }

    inline void process(double inL, double inR, double& outL, double& outR) {
        if (std::abs(azimuth) < 0.005 && distance < 0.005) {
            outL = inL;
            outR = inR;
            return;
        }
        itdBufL[writeIdx] = static_cast<float>(inL);
        itdBufR[writeIdx] = static_cast<float>(inR);

        // Interaural Time Difference up to ~0.62 ms (~30 samples @ 48 kHz)
        const double maxItdSamples = std::clamp(sampleRate * 0.00062, 4.0, 48.0);
        const int delayL = (azimuth > 0.0) ? static_cast<int>(azimuth * maxItdSamples) : 0;
        const int delayR = (azimuth < 0.0) ? static_cast<int>(-azimuth * maxItdSamples) : 0;

        const double dL = static_cast<double>(itdBufL[(writeIdx - delayL + kMaxITD) % kMaxITD]);
        const double dR = static_cast<double>(itdBufR[(writeIdx - delayR + kMaxITD) % kMaxITD]);
        writeIdx = (writeIdx + 1) % kMaxITD;

        // Interaural Level Difference (gentle head-shadowing)
        const double gainL = 1.0 - std::max(0.0, azimuth) * 0.34;
        const double gainR = 1.0 - std::max(0.0, -azimuth) * 0.34;

        // Distance attenuation + subtle high-frequency air absorption
        const double distGain = 1.0 - distance * 0.28;
        const double airAlpha = std::clamp(1.0 - distance * 0.72, 0.16, 1.0);
        airLpL += airAlpha * (dL * gainL * distGain - airLpL);
        airLpR += airAlpha * (dR * gainR * distGain - airLpR);

        outL = airLpL;
        outR = airLpR;
    }
};

// MARK: - 6. 6-Slot Modulation Matrix Engine + Phase 8 Orchestrator

struct ModMatrixSlot {
    int32_t source = 0; // 0=Off, 1=LFO1, 2=LFO2, 3=EnvFollower, 4=LastVelocity, 5=Keytrack
    int32_t dest = 0;   // 0=Off, 1=SVF Cutoff, 2=Phaser Mix, 3=Tremolo Depth, 4=Tape Feedback, 5=Granular Mix, 6=Stereo Width
    double amount = 0.0; // -1.0 .. +1.0
};

struct SayrFXPhase8Engine {
    static constexpr int kModSlots = 6;
    ModalHarmonizerFX harmonizer;
    GranularCloudFX granular;
    MagneticTapeEchoFX tapeEcho;
    MidSideProcessor midSide;
    AcousticStage2DPanner stage2D;

    std::array<ModMatrixSlot, kModSlots> modSlots{};
    double lfo2Phase = 0.0;
    double lastVelocity = 0.0;
    double lastKeytrack = 0.5;
    double sampleRate = 48000.0;

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        harmonizer.configure(sampleRate);
        granular.configure(sampleRate);
        tapeEcho.configure(sampleRate);
        midSide.configure(sampleRate);
        stage2D.configure(sampleRate);
    }

    void reset() {
        harmonizer.reset();
        granular.reset();
        tapeEcho.reset();
        stage2D.reset();
        lfo2Phase = 0.0;
    }

    void setModSlot(int32_t index, int32_t source, int32_t dest, double amount) {
        if (index < 0 || index >= kModSlots) return;
        modSlots[index].source = std::clamp(source, 0, 5);
        modSlots[index].dest = std::clamp(dest, 0, 6);
        modSlots[index].amount = std::clamp(amount, -1.0, 1.0);
    }

    void noteTriggered(double freqHz, double velocity) {
        lastVelocity = std::clamp(velocity, 0.0, 1.0);
        // Normalize keytrack across ~65 Hz .. 1046 Hz into [0, 1]
        const double semi = std::log2(std::clamp(freqHz, 65.0, 1046.0) / 65.0) / 4.0;
        lastKeytrack = std::clamp(semi, 0.0, 1.0);
    }

    struct ModOffsets {
        double svfCutoffNorm = 0.0;
        double phaserMix = 0.0;
        double tremoloDepth = 0.0;
        double tapeFeedback = 0.0;
        double granularMix = 0.0;
        double stereoWidth = 0.0;
    };

    inline ModOffsets evaluateMatrix(double lfo1Val, double lfo1RateHz, double envVal) {
        lfo2Phase = std::fmod(lfo2Phase + kTwoPi * (lfo1RateHz * 1.5 + 0.17) / sampleRate, kTwoPi);
        const double lfo2Val = std::sin(lfo2Phase);

        ModOffsets m{};
        for (int i = 0; i < kModSlots; ++i) {
            const auto& slot = modSlots[i];
            if (slot.source == 0 || slot.dest == 0 || std::abs(slot.amount) < 1e-4) continue;
            double sVal = 0.0;
            switch (slot.source) {
                case 1: sVal = lfo1Val; break;
                case 2: sVal = lfo2Val; break;
                case 3: sVal = envVal; break;
                case 4: sVal = lastVelocity; break;
                case 5: sVal = lastKeytrack; break;
                default: break;
            }
            const double delta = sVal * slot.amount;
            switch (slot.dest) {
                case 1: m.svfCutoffNorm += delta; break;
                case 2: m.phaserMix += delta * 0.6; break;
                case 3: m.tremoloDepth += delta * 0.6; break;
                case 4: m.tapeFeedback += delta * 0.45; break;
                case 5: m.granularMix += delta * 0.6; break;
                case 6: m.stereoWidth += delta * 0.7; break;
                default: break;
            }
        }
        return m;
    }

    inline void processBlockSample(double inL, double inR, const ModOffsets& mod, double& outL, double& outR) {
        double xL = inL, xR = inR;
        harmonizer.process(xL, xR, xL, xR);
        granular.process(xL, xR, granular.mix + mod.granularMix, xL, xR);
        tapeEcho.process(xL, xR, tapeEcho.feedback + mod.tapeFeedback, xL, xR);
        stage2D.process(xL, xR, xL, xR);
        midSide.process(xL, xR, midSide.width + mod.stereoWidth, outL, outR);
    }
};

} // namespace
