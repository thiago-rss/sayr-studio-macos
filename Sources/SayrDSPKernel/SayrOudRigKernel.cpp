#include "SayrOudRigKernel.hpp"
#include "SayrOudRigKernel.h"

namespace sayr::oudrig {

// ============================================================================
// DoubleCoursePitchTracker — pYIN + Unison Beating Hysteresis + Risha Onset
// ============================================================================
void DoubleCoursePitchTracker::prepare(double sampleRate) noexcept {
    sr_ = clampD(sampleRate, 8000.0, 384000.0);
    bpLow_.setHighpass(sr_, 55.0, 0.707);
    bpHigh_.setLowpass(sr_, 1450.0, 0.707);
    rishaHpf_.setHighpass(sr_, 1650.0, 0.707);
    reset();
}

void DoubleCoursePitchTracker::reset() noexcept {
    ring_.fill(0.0f);
    yinDiff_.fill(0.0f);
    yinCmndf_.fill(0.0f);
    bpLow_.reset();
    bpHigh_.reset();
    rishaHpf_.reset();
    writePos_ = 0;
    hopCounter_ = 0;
    rmsFast_ = 0.0f;
    rmsSlow_ = 0.0f;
    rishaEnvFast_ = 0.0f;
    rishaEnvSlow_ = 0.0f;
    brightness_ = 0.5f;
    stableHz_ = 0.0f;
    confidence_ = 0.0f;
    onsetVel_ = 0.0f;
    onsetJustFired_ = false;
    beatingHeld_ = false;
    beatHoldHops_ = 0;
    onsetCooldownHops_ = 0;
    silentHops_ = 0;
}

float DoubleCoursePitchTracker::evaluateCmndfAtTau(int winLen, int targetTau) noexcept {
    int half = winLen / 2;
    if (targetTau < 8 || targetTau >= half) return 1.0f;
    double runningSum = 0.0;
    float valAtTarget = 1.0f;
    for (int tau = 1; tau <= targetTau; ++tau) {
        double sum = 0.0;
        for (int j = 0; j < half; ++j) {
            int idxA = (writePos_ - winLen + j) & (kRingSize - 1);
            int idxB = (writePos_ - winLen + j + tau) & (kRingSize - 1);
            float d = ring_[idxA] - ring_[idxB];
            sum += static_cast<double>(d) * d;
        }
        runningSum += sum;
        if (tau == targetTau) {
            valAtTarget = (runningSum > 1e-12)
                ? static_cast<float>((sum * tau) / runningSum)
                : 1.0f;
        }
    }
    return valAtTarget;
}

float DoubleCoursePitchTracker::runYinWindow(int winLen, int tauMin, int tauMax, float& outMinCmndf) noexcept {
    const int half = std::min(winLen / 2, 1023);
    const int tMin = std::max(8, std::min(tauMin, half - 2));
    const int tMax = std::max(tMin + 1, std::min(tauMax, half - 1));

    double runningSum = 0.0;
    yinCmndf_[0] = 1.0f;

    for (int tau = 1; tau <= tMax; ++tau) {
        double sum = 0.0;
        for (int j = 0; j < half; ++j) {
            int idxA = (writePos_ - winLen + j) & (kRingSize - 1);
            int idxB = (writePos_ - winLen + j + tau) & (kRingSize - 1);
            float d = ring_[idxA] - ring_[idxB];
            sum += static_cast<double>(d) * d;
        }
        yinDiff_[tau] = static_cast<float>(sum);
        runningSum += sum;
        yinCmndf_[tau] = (runningSum > 1e-12)
            ? static_cast<float>((sum * tau) / runningSum)
            : 1.0f;
    }

    // Standard YIN absolute threshold search (first local minimum below 0.18)
    int bestTau = -1;
    float bestVal = 1.0f;
    constexpr float kThreshold = 0.18f;
    for (int tau = tMin; tau < tMax; ++tau) {
        if (yinCmndf_[tau] < kThreshold) {
            while (tau + 1 < tMax && yinCmndf_[tau + 1] < yinCmndf_[tau]) {
                ++tau;
            }
            bestTau = tau;
            bestVal = yinCmndf_[tau];
            break;
        }
    }

    // Fallback: global minimum if slightly noisy (e.g., strong double-course beating)
    if (bestTau < 0) {
        for (int tau = tMin; tau < tMax; ++tau) {
            if (yinCmndf_[tau] < bestVal) {
                bestVal = yinCmndf_[tau];
                bestTau = tau;
            }
        }
    }

    outMinCmndf = bestVal;
    if (bestTau < tMin || bestVal > 0.34f) return 0.0f;

    // Parabolic interpolation for sub-cent precision
    double betterTau = static_cast<double>(bestTau);
    if (bestTau > tMin && bestTau < tMax - 1) {
        double s0 = yinCmndf_[bestTau - 1];
        double s1 = yinCmndf_[bestTau];
        double s2 = yinCmndf_[bestTau + 1];
        double denom = 2.0 * (2.0 * s1 - s2 - s0);
        if (std::fabs(denom) > 1e-9) {
            double shift = (s2 - s0) / denom;
            betterTau += clampD(shift, -0.5, 0.5);
        }
    }

    return static_cast<float>(sr_ / std::max(1.0, betterTau));
}

bool DoubleCoursePitchTracker::pushSample(float x, float gateDb) noexcept {
    x = sanitizeFinite(x, 0.0f);
    float filtered = bpHigh_.process(bpLow_.process(x));
    float hi = rishaHpf_.process(x);

    ring_[writePos_] = filtered;
    writePos_ = (writePos_ + 1) & (kRingSize - 1);

    float absX = std::fabs(x);
    float absHi = std::fabs(hi);

    rmsFast_ = rmsFast_ * 0.96f + absX * 0.04f;
    rmsSlow_ = rmsSlow_ * 0.996f + absX * 0.004f;
    rishaEnvFast_ = rishaEnvFast_ * 0.92f + absHi * 0.08f;
    rishaEnvSlow_ = rishaEnvSlow_ * 0.992f + absHi * 0.008f;

    if (++hopCounter_ < kHopSize) {
        return false;
    }
    hopCounter_ = 0;
    onsetJustFired_ = false;
    beatingHeld_ = false;

    if (onsetCooldownHops_ > 0) onsetCooldownHops_--;

    float gateLin = std::pow(10.0f, clampF(gateDb, -72.0f, -12.0f) / 20.0f);

    // Spectral brightness proxy (risha proximity to bridge vs fingerboard)
    float ratioHi = rishaEnvFast_ / std::max(1e-4f, rmsFast_ + 1e-4f);
    brightness_ = brightness_ * 0.80f + clampF(ratioHi * 1.4f, 0.0f, 1.0f) * 0.20f;

    // Risha onset detection (fast high-frequency attack over slow envelope)
    if (onsetCooldownHops_ == 0 && rmsFast_ > gateLin * 1.35f) {
        bool strongAttack = (rishaEnvFast_ > rishaEnvSlow_ * 2.15f + gateLin * 0.6f) ||
                            (rmsFast_ > rmsSlow_ * 2.0f + gateLin * 0.9f);
        if (strongAttack) {
            onsetJustFired_ = true;
            onsetVel_ = clampF(rmsFast_ * 2.8f, 0.15f, 1.0f);
            onsetCooldownHops_ = 14; // ~37 ms debounce
        }
    }

    // Check if signal is in a brief unison-beating cancellation dip (< 22 ms = 8 hops)
    bool inBeatingDip = (stableHz_ > 50.0f && rmsFast_ < rmsSlow_ * 0.48f && beatHoldHops_ < 8);

    if (rmsFast_ < gateLin && !inBeatingDip) {
        silentHops_++;
        if (silentHops_ > 10) {
            stableHz_ = 0.0f;
            confidence_ = 0.0f;
            beatHoldHops_ = 0;
        }
        return true;
    }
    silentHops_ = 0;

    // Dual-window YIN: fast 1024-sample window for mid/high courses, 2048-sample for low courses (< 145 Hz)
    int tauMinHigh = static_cast<int>(sr_ / 1350.0);
    int tauMaxHigh = static_cast<int>(sr_ / 135.0);
    float cmndfHigh = 1.0f;
    float hzHigh = runYinWindow(kWinHigh, tauMinHigh, tauMaxHigh, cmndfHigh);

    float candHz = hzHigh;
    float candCmndf = cmndfHigh;

    if (hzHigh <= 0.0f || cmndfHigh > 0.14f || (stableHz_ > 45.0f && stableHz_ < 155.0f)) {
        int tauMinLow = static_cast<int>(sr_ / 280.0);
        int tauMaxLow = static_cast<int>(sr_ / 55.0);
        float cmndfLow = 1.0f;
        float hzLow = runYinWindow(kWinLow, tauMinLow, tauMaxLow, cmndfLow);
        if (hzLow > 0.0f && (candHz <= 0.0f || cmndfLow < candCmndf + 0.03f)) {
            candHz = hzLow;
            candCmndf = cmndfLow;
        }
    }

    if (candHz <= 0.0f) {
        if (inBeatingDip) {
            beatHoldHops_++;
            beatingHeld_ = true;
            confidence_ *= 0.94f;
        } else {
            confidence_ *= 0.85f;
        }
        return true;
    }

    // Double-Course Unison Beating & Octave-Flip Hysteresis:
    // If candidate jumps by ~octave (2x or 0.5x) without a fresh risha onset, verify & hold stable fundamental.
    if (stableHz_ > 50.0f && !onsetJustFired_) {
        float ratio = candHz / stableHz_;
        bool octaveUp = std::fabs(ratio - 2.0f) < 0.09f;
        bool octaveDown = std::fabs(ratio - 0.5f) < 0.05f;
        if (octaveUp || octaveDown) {
            int expectedTau = static_cast<int>(std::round(sr_ / stableHz_));
            int checkWin = (stableHz_ < 150.0f) ? kWinLow : kWinHigh;
            float prevCmndf = evaluateCmndfAtTau(checkWin, expectedTau);
            if (prevCmndf < 0.36f || beatHoldHops_ < 8) {
                // Reject spurious double-course octave flip!
                beatHoldHops_++;
                beatingHeld_ = true;
                confidence_ = clampF(1.0f - prevCmndf, 0.35f, 0.98f);
                return true;
            }
        }
    }

    beatHoldHops_ = 0;
    float newConf = clampF(1.0f - candCmndf * 2.2f, 0.0f, 1.0f);

    if (stableHz_ <= 0.0f || onsetJustFired_ || std::fabs(1200.0 * std::log2(candHz / stableHz_)) > 75.0) {
        stableHz_ = candHz;
    } else {
        // Gentle smoothing inside the same note to absorb micro-beating jitter while preserving vibrato/zahfa
        stableHz_ = stableHz_ * 0.65f + candHz * 0.35f;
    }
    confidence_ = newConf;
    return true;
}

// ============================================================================
// SayrOudRigKernel — Full Real Oud Channel Strip & Audio-to-MPE Engine
// ============================================================================
void SayrOudRigKernel::prepare(double sampleRate) noexcept {
    sr_ = clampD(sampleRate, 8000.0, 384000.0);
    bodyMixSm_.configure(sr_, 18.0);
    harmMixSm_.configure(sr_, 22.0);
    sympSm_.configure(sr_, 25.0);
    wetMixSm_.configure(sr_, 15.0);
    jawariSm_.configure(sr_, 20.0);
    delayMixSm_.configure(sr_, 20.0);

    bodyMixSm_.setImmediate(0.45f);
    harmMixSm_.setImmediate(0.0f);
    sympSm_.setImmediate(0.28f);
    wetMixSm_.setImmediate(0.85f);
    jawariSm_.setImmediate(0.0f);
    delayMixSm_.setImmediate(0.0f);

    for (int m = 0; m < 128; ++m) {
        customScalaHz_[m] = 440.0 * std::pow(2.0, (m - 69) / 12.0);
    }

    tracker_.prepare(sr_);
    buildPresetIR(0);
    setInputParams(70.0f, 0.55f, 0.30f, 0, 0.0f);
    setBodyParams(0, 0.45f, 0.0f);
    setV2FxParams(0.0f, 2600.0f, 0, 320.0f, 0.38f, 0.0f, 0.0f);
    updateSympatheticTunings();
    reset();
}

void SayrOudRigKernel::reset() noexcept {
    hpf1L_.reset(); hpf2L_.reset(); hpf1R_.reset(); hpf2R_.reset();
    quack1L_.reset(); quack2L_.reset(); quack1R_.reset(); quack2R_.reset();
    airShelfL_.reset(); airShelfR_.reset();
    jawariToneL_.reset(); jawariToneR_.reset();
    microDelayL_.fill(0.0f);
    microDelayR_.fill(0.0f);
    microDelayWrite_ = 0;
    irHistL_.fill(0.0f);
    irHistR_.fill(0.0f);
    irHistPos_ = 0;
    harmRing_.fill(0.0f);
    harmWrite_ = 0;
    harmPhase_ = 0.0;
    harmRatioSmoothed_ = 1.0f;
    harm2Phase_ = 0.0;
    harm2RatioSmoothed_ = 1.0f;
    delayBufL_.fill(0.0f);
    delayBufR_.fill(0.0f);
    delayWrite_ = 0;
    delayLpL_ = 0.0f;
    delayLpR_ = 0.0f;
    shimmerPhase_ = 0.0;
    for (int s = 0; s < kSympStrings; ++s) {
        sympBuf_[s].fill(0.0f);
        sympWrite_[s] = 0;
        sympLp_[s] = 0.0f;
    }
    sympDuckGain_ = 1.0f;
    rishaTransientEnv_ = 0.0f;
    lastDePiezoDb_ = 0.0f;
    tracker_.reset();
    activeMpeNote_ = -1;
    mpeQueueHead_ = 0;
    mpeQueueTail_ = 0;
    inputPeak_ = 0.0f;
    outputPeak_ = 0.0f;
}

void SayrOudRigKernel::setInputParams(
    float hpfHz,
    float dePiezoAmount,
    float transientSoften,
    int phaseInvert,
    float phaseDelayMs
) noexcept {
    hpfHz_ = clampF(hpfHz, 45.0f, 140.0f);
    dePiezoAmt_ = clampF(dePiezoAmount, 0.0f, 1.0f);
    transientSoften_ = clampF(transientSoften, 0.0f, 1.0f);
    phaseSign_ = (phaseInvert != 0) ? -1.0f : 1.0f;
    phaseDelaySamples_ = clampF(phaseDelayMs, 0.0f, 2.0f) * static_cast<float>(sr_ * 0.001);

    hpf1L_.setHighpass(sr_, hpfHz_, 0.5412);
    hpf2L_.setHighpass(sr_, hpfHz_, 1.3066);
    hpf1R_.setHighpass(sr_, hpfHz_, 0.5412);
    hpf2R_.setHighpass(sr_, hpfHz_, 1.3066);
}

void SayrOudRigKernel::setInputProfile(int profileIndex) noexcept {
    switch (profileIndex) {
        case 0: // Oud Piezo / Fishman Blend
            setInputParams(75.0f, 0.65f, 0.35f, 0, 0.0f);
            gateDb_ = -46.0f;
            break;
        case 1: // Oud Mic Condensador
            setInputParams(60.0f, 0.25f, 0.15f, 0, 0.0f);
            gateDb_ = -50.0f;
            break;
        case 2: // Guitarra Eletrica (Magnet/Pedalboard)
            setInputParams(82.0f, 0.18f, 0.10f, 0, 0.0f);
            gateDb_ = -44.0f;
            break;
        default: // Linha / Pre-amp Direto
            setInputParams(55.0f, 0.30f, 0.20f, 0, 0.0f);
            gateDb_ = -48.0f;
            break;
    }
}

void SayrOudRigKernel::setBodyParams(int bodyPreset, float bodyMix, float airGain) noexcept {
    int p = std::max(0, std::min(3, bodyPreset));
    if (p != bodyPreset_) {
        bodyPreset_ = p;
        buildPresetIR(p);
    }
    bodyMixSm_.setTarget(clampF(bodyMix, 0.0f, 1.0f));
    airGain_ = clampF(airGain, -6.0f, 9.0f);
    airShelfL_.setPeaking(sr_, 6800.0, 0.7, airGain_);
    airShelfR_.setPeaking(sr_, 6800.0, 0.7, airGain_);
}

void SayrOudRigKernel::buildPresetIR(int preset) noexcept {
    // 4 curated deterministic woody Oud acoustic body IRs (256 taps)
    irLen_ = 256;
    irL_.fill(0.0f);
    irR_.fill(0.0f);

    static constexpr double kModes[4][6] = {
        { 112.0, 228.0, 445.0, 780.0, 1340.0, 2250.0 }, // 0: Damascus Cedar (warm)
        { 132.0, 274.0, 520.0, 910.0, 1580.0, 2650.0 }, // 1: Cairo Walnut (focused)
        { 152.0, 315.0, 610.0, 1080.0, 1890.0, 3100.0 },// 2: Baghdad Spruce (bright)
        { 124.0, 255.0, 495.0, 860.0, 1520.0, 2900.0 }  // 3: Studio Condenser Room
    };
    static constexpr double kDecays[4] = { 62.0, 54.0, 48.0, 88.0 };

    const int p = std::max(0, std::min(3, preset));
    irL_[0] = 0.62f;
    irR_[0] = 0.60f;
    double normL = 0.62 * 0.62, normR = 0.60 * 0.60;

    for (int i = 1; i < irLen_; ++i) {
        double env = std::exp(-static_cast<double>(i) / kDecays[p]);
        double sL = 0.0, sR = 0.0;
        for (int m = 0; m < 6; ++m) {
            double w = kTwoPi * kModes[p][m] * static_cast<double>(i) / sr_;
            double amp = 0.18 / (1.0 + 0.35 * m);
            sL += amp * std::sin(w + 0.17 * m);
            sR += amp * std::sin(w * 1.006 + 0.43 * m);
        }
        // Subtle early cabinet reflection
        if (p == 3 && (i == 41 || i == 79 || i == 131)) {
            sL += 0.16 * env;
            sR -= 0.14 * env;
        }
        irL_[i] = static_cast<float>(sL * env);
        irR_[i] = static_cast<float>(sR * env);
        normL += static_cast<double>(irL_[i]) * irL_[i];
        normR += static_cast<double>(irR_[i]) * irR_[i];
    }

    float gL = static_cast<float>(1.0 / std::max(0.25, std::sqrt(normL)));
    float gR = static_cast<float>(1.0 / std::max(0.25, std::sqrt(normR)));
    for (int i = 0; i < irLen_; ++i) {
        irL_[i] *= gL;
        irR_[i] *= gR;
    }
}

int SayrOudRigKernel::loadCustomIR(const float* monoSamples, int count) noexcept {
    if (!monoSamples || count <= 0) return 0;
    int n = std::min(count, kMaxIrTaps);
    double sumSq = 0.0;
    double dc = 0.0;
    for (int i = 0; i < n; ++i) {
        float v = sanitizeFinite(monoSamples[i], 0.0f);
        irL_[i] = v;
        dc += v;
    }
    dc /= static_cast<double>(n);
    for (int i = 0; i < n; ++i) {
        irL_[i] = static_cast<float>(irL_[i] - dc);
        sumSq += static_cast<double>(irL_[i]) * irL_[i];
    }
    if (sumSq < 1e-9) return 0;
    float inv = static_cast<float>(1.0 / std::sqrt(sumSq));
    for (int i = 0; i < n; ++i) {
        irL_[i] *= inv;
        // Subtle stereo decorrelation for right ear
        int j = (i > 0) ? (i - 1) : 0;
        irR_[i] = irL_[i] * 0.92f + irL_[j] * 0.08f;
    }
    irLen_ = n;
    return n;
}

void SayrOudRigKernel::setMaqam(int rootPitchClass, int maqamIndex) noexcept {
    rootPitchClass_ = ((rootPitchClass % 12) + 12) % 12;
    maqamIndex_ = std::max(0, std::min(7, maqamIndex));
    updateSympatheticTunings();
}

void SayrOudRigKernel::setCustomScala128(const double* freqTable128) noexcept {
    if (!freqTable128) return;
    for (int m = 0; m < 128; ++m) {
        customScalaHz_[m] = clampD(freqTable128[m], 16.0, 16000.0);
    }
    useCustomScala_ = true;
    updateSympatheticTunings();
}

void SayrOudRigKernel::clearCustomScala() noexcept {
    useCustomScala_ = false;
    updateSympatheticTunings();
}

void SayrOudRigKernel::updateSympatheticTunings() noexcept {
    const auto& steps = kMaqamSteps24[maqamIndex_];
    const int degIdx[kSympStrings] = { 0, 2, 3, 4, 6, 0 };
    const int octShift[kSympStrings] = { 0, 0, 0, 0, 0, 1 };

    for (int s = 0; s < kSympStrings; ++s) {
        double hz = 130.81;
        if (useCustomScala_) {
            int midi = 48 + rootPitchClass_ + (steps[degIdx[s]] / 2) + octShift[s] * 12;
            midi = std::max(24, std::min(96, midi));
            hz = customScalaHz_[midi];
        } else {
            int qBase = 96 + rootPitchClass_ * 2; // C3..B3
            int q = qBase + steps[degIdx[s]] + octShift[s] * 24;
            hz = 440.0 * std::pow(2.0, (static_cast<double>(q) - 138.0) / 24.0);
        }
        sympDelaySamples_[s] = clampF(static_cast<float>(sr_ / std::max(50.0, hz)), 16.0f, static_cast<float>(kSympBufSize - 4));
    }
}

void SayrOudRigKernel::setEffectsParams(int harmMode, float harmMix, float sympAmount, float wetMix) noexcept {
    harmMode_ = std::max(0, std::min(5, harmMode));
    harmMixSm_.setTarget(clampF(harmMix, 0.0f, 1.0f));
    sympSm_.setTarget(clampF(sympAmount, 0.0f, 1.0f));
    wetMixSm_.setTarget(clampF(wetMix, 0.0f, 1.0f));
}

void SayrOudRigKernel::setV2FxParams(
    float jawariAmount,
    float jawariToneHz,
    int harmVoice2Mode,
    float delayTimeMs,
    float delayFeedback,
    float delayMix,
    float shimmerAmount
) noexcept {
    jawariSm_.setTarget(clampF(jawariAmount, 0.0f, 1.0f));
    jawariToneHz_ = clampF(jawariToneHz, 800.0f, 5500.0f);
    jawariToneL_.setPeaking(sr_, jawariToneHz_, 1.6, 5.5);
    jawariToneR_.setPeaking(sr_, jawariToneHz_, 1.6, 5.5);
    harmVoice2Mode_ = std::max(0, std::min(5, harmVoice2Mode));
    delayTimeMs_ = clampF(delayTimeMs, 40.0f, 1200.0f);
    delayFeedback_ = clampF(delayFeedback, 0.0f, 0.82f);
    delayMixSm_.setTarget(clampF(delayMix, 0.0f, 1.0f));
    shimmerAmount_ = clampF(shimmerAmount, 0.0f, 1.0f);
}

void SayrOudRigKernel::setMpeParams(
    int enabled,
    int quantizeMode,
    float gravityAmount,
    float bendRangeSemitones,
    float gateDb
) noexcept {
    mpeEnabled_ = (enabled != 0);
    mpeQuantizeMode_ = std::max(0, std::min(2, quantizeMode));
    mpeGravity_ = clampF(gravityAmount, 0.0f, 1.0f);
    mpeBendRange_ = clampF(bendRangeSemitones, 2.0f, 48.0f);
    gateDb_ = clampF(gateDb, -72.0f, -18.0f);
}

double SayrOudRigKernel::snapFrequencyToActiveScale(double hz, double& outNearestQ, double& outCentsDiff) const noexcept {
    if (hz <= 20.0) {
        outNearestQ = 120.0;
        outCentsDiff = 0.0;
        return hz;
    }

    if (useCustomScala_) {
        int bestMidi = 60;
        double bestErr = 1e9;
        for (int m = 24; m <= 108; ++m) {
            double err = std::fabs(1200.0 * std::log2(hz / customScalaHz_[m]));
            if (err < bestErr) {
                bestErr = err;
                bestMidi = m;
            }
        }
        double targetHz = customScalaHz_[bestMidi];
        outNearestQ = 138.0 + 24.0 * std::log2(targetHz / 440.0);
        outCentsDiff = 1200.0 * std::log2(hz / targetHz);
        return targetHz;
    }

    // 24-TET active Maqam snapping
    double rawQ = 138.0 + 24.0 * std::log2(hz / 440.0);
    int rootQ = rootPitchClass_ * 2;
    const auto& steps = kMaqamSteps24[maqamIndex_];

    double bestTargetQ = std::round(rawQ);
    double bestDistQ = 1e9;
    int baseOct = static_cast<int>(std::floor((rawQ - rootQ) / 24.0));

    for (int oct = baseOct - 1; oct <= baseOct + 1; ++oct) {
        for (int deg : steps) {
            double candQ = static_cast<double>(oct * 24 + rootQ + deg);
            double dist = std::fabs(rawQ - candQ);
            if (dist < bestDistQ) {
                bestDistQ = dist;
                bestTargetQ = candQ;
            }
        }
    }

    outNearestQ = bestTargetQ;
    outCentsDiff = (rawQ - bestTargetQ) * 50.0;
    return 440.0 * std::pow(2.0, (bestTargetQ - 138.0) / 24.0);
}

double SayrOudRigKernel::computeModalHarmonyRatioForMode(double fundamentalHz, int mode) const noexcept {
    if (mode <= 0 || fundamentalHz <= 40.0) return 1.0;
    if (mode == 4) return 0.5;
    if (mode == 5) return 2.0;

    // Degree shift in active Maqam: 1 -> +2 degrees (3rd), 2 -> +3 degrees (4th/Ghammaz), 3 -> +4 degrees (5th)
    int shiftDeg = (mode == 1) ? 2 : ((mode == 2) ? 3 : 4);
    double rawQ = 138.0 + 24.0 * std::log2(fundamentalHz / 440.0);
    int rootQ = rootPitchClass_ * 2;
    const auto& steps = kMaqamSteps24[maqamIndex_];

    double relQ = std::fmod(rawQ - rootQ, 24.0);
    if (relQ < 0.0) relQ += 24.0;

    int bestIdx = 0;
    double bestDist = 1e9;
    for (int i = 0; i < 7; ++i) {
        double d = std::fabs(relQ - steps[i]);
        if (d > 12.0) d = 24.0 - d;
        if (d < bestDist) {
            bestDist = d;
            bestIdx = i;
        }
    }

    int targetIdx = bestIdx + shiftDeg;
    int octAdd = targetIdx / 7;
    targetIdx %= 7;
    double deltaQ = static_cast<double>(steps[targetIdx] - steps[bestIdx] + octAdd * 24);
    return std::pow(2.0, deltaQ / 24.0);
}

double SayrOudRigKernel::computeModalHarmonyRatio(double fundamentalHz) const noexcept {
    return computeModalHarmonyRatioForMode(fundamentalHz, harmMode_);
}

void SayrOudRigKernel::pushMpeEvent(const OudMpeEvent& ev) noexcept {
    int nextTail = (mpeQueueTail_ + 1) & (kMpeQueueCap - 1);
    if (nextTail == mpeQueueHead_) {
        mpeQueueHead_ = (mpeQueueHead_ + 1) & (kMpeQueueCap - 1); // overwrite oldest if full
    }
    mpeQueue_[mpeQueueTail_] = ev;
    mpeQueueTail_ = nextTail;
}

void SayrOudRigKernel::updateMpeFromTracker() noexcept {
    float hz = tracker_.detectedHz();
    float conf = tracker_.confidence();

    if (hz <= 45.0f || conf < 0.28f) {
        if (activeMpeNote_ >= 0) {
            OudMpeEvent off{};
            off.kind = 1; // NoteOff
            off.channel = activeMpeChan_;
            off.data1 = static_cast<uint8_t>(activeMpeNote_);
            off.data2 = 0;
            off.bend14 = 8192;
            pushMpeEvent(off);
            activeMpeNote_ = -1;
        }
        return;
    }

    double nearestQ = 120.0;
    double centsFromScale = 0.0;
    double snappedHz = snapFrequencyToActiveScale(static_cast<double>(hz), nearestQ, centsFromScale);
    lastNearestQ_ = static_cast<int32_t>(std::llround(nearestQ));
    lastCentsDev_ = static_cast<float>(centsFromScale);

    if (!mpeEnabled_) return;

    // Apply requested Audio-to-MPE pitch quantization mode
    double outHz = static_cast<double>(hz);
    if (mpeQuantizeMode_ == 1) {
        // Gravity Assist: pull smoothly toward active Maqam/Scala degree
        double centsPull = -centsFromScale * static_cast<double>(mpeGravity_);
        outHz = static_cast<double>(hz) * std::pow(2.0, centsPull / 1200.0);
    } else if (mpeQuantizeMode_ == 2) {
        // Hard Snap 24-TET / Scala
        outHz = snappedHz;
    }

    double midiFloat = 69.0 + 12.0 * std::log2(outHz / 440.0);
    int nearestMidi = std::max(24, std::min(108, static_cast<int>(std::llround(midiFloat))));

    auto computeBend14 = [&](double targetHz, int baseMidi) -> uint16_t {
        double baseHz = 440.0 * std::pow(2.0, (baseMidi - 69) / 12.0);
        double semis = 12.0 * std::log2(targetHz / baseHz);
        double norm = clampD(semis / static_cast<double>(mpeBendRange_), -1.0, 1.0);
        int v = static_cast<int>(std::llround(8192.0 + norm * 8191.0));
        return static_cast<uint16_t>(std::max(0, std::min(16383, v)));
    };

    bool needNewNote = (activeMpeNote_ < 0) || tracker_.onsetTriggered();
    if (!needNewNote && activeMpeNote_ >= 0) {
        double semisFromBase = std::fabs(12.0 * std::log2(outHz / std::max(20.0, static_cast<double>(activeMpeBaseHz_))));
        if (semisFromBase > static_cast<double>(mpeBendRange_) * 0.85 || (mpeQuantizeMode_ == 2 && nearestMidi != activeMpeNote_)) {
            needNewNote = true;
        }
    }

    if (needNewNote) {
        if (activeMpeNote_ >= 0) {
            OudMpeEvent off{};
            off.kind = 1;
            off.channel = activeMpeChan_;
            off.data1 = static_cast<uint8_t>(activeMpeNote_);
            off.bend14 = 8192;
            pushMpeEvent(off);
        }
        activeMpeChan_ = nextMpeChan_;
        nextMpeChan_ = static_cast<uint8_t>((nextMpeChan_ % 14) + 1); // MPE Lower Zone 1..14 (Ch 2..15)
        activeMpeNote_ = nearestMidi;
        activeMpeBaseHz_ = static_cast<float>(440.0 * std::pow(2.0, (nearestMidi - 69) / 12.0));

        uint16_t b14 = computeBend14(outHz, activeMpeNote_);
        lastSentBend_ = b14;

        // Emit Pitch Bend BEFORE Note-On (MPE spec best practice)
        OudMpeEvent pb{};
        pb.kind = 2;
        pb.channel = activeMpeChan_;
        pb.bend14 = b14;
        pb.freqHz = static_cast<float>(outHz);
        pb.centsError = static_cast<float>(centsFromScale);
        pushMpeEvent(pb);

        OudMpeEvent on{};
        on.kind = 0;
        on.channel = activeMpeChan_;
        on.data1 = static_cast<uint8_t>(activeMpeNote_);
        float velNorm = tracker_.onsetTriggered() ? tracker_.onsetVelocity() : clampF(tracker_.rmsFast() * 2.5f, 0.25f, 1.0f);
        on.data2 = static_cast<uint8_t>(std::max(1, std::min(127, static_cast<int>(std::round(velNorm * 127.0f)))));
        on.bend14 = b14;
        on.freqHz = static_cast<float>(outHz);
        on.centsError = static_cast<float>(centsFromScale);
        pushMpeEvent(on);
    } else {
        // Continuous pitch bend + throttled CC74 & Channel Pressure
        uint16_t b14 = computeBend14(outHz, activeMpeNote_);
        if (std::abs(static_cast<int>(b14) - static_cast<int>(lastSentBend_)) >= 6) {
            lastSentBend_ = b14;
            OudMpeEvent pb{};
            pb.kind = 2;
            pb.channel = activeMpeChan_;
            pb.bend14 = b14;
            pb.freqHz = static_cast<float>(outHz);
            pb.centsError = static_cast<float>(centsFromScale);
            pushMpeEvent(pb);
        }

        if (++mpeCcThrottle_ >= 4) { // ~94 Hz max CC/Pressure rate
            mpeCcThrottle_ = 0;
            uint8_t cc74 = static_cast<uint8_t>(std::max(0, std::min(127, static_cast<int>(std::round(tracker_.spectralBrightness() * 127.0f)))));
            if (std::abs(static_cast<int>(cc74) - static_cast<int>(lastSentCc74_)) >= 2) {
                lastSentCc74_ = cc74;
                OudMpeEvent cc{};
                cc.kind = 3;
                cc.channel = activeMpeChan_;
                cc.data1 = cc74;
                pushMpeEvent(cc);
            }
            uint8_t press = static_cast<uint8_t>(std::max(0, std::min(127, static_cast<int>(std::round(clampF(tracker_.rmsFast() * 2.6f, 0.0f, 1.0f) * 127.0f)))));
            if (std::abs(static_cast<int>(press) - static_cast<int>(lastSentPressure_)) >= 2) {
                lastSentPressure_ = press;
                OudMpeEvent pr{};
                pr.kind = 4;
                pr.channel = activeMpeChan_;
                pr.data1 = press;
                pushMpeEvent(pr);
            }
        }
    }
}

void SayrOudRigKernel::process(
    const float* inL,
    const float* inR,
    float* outL,
    float* outR,
    int numFrames
) noexcept {
    if (!outL || !outR || numFrames <= 0) return;

    // Update dynamic De-Piezo peaking EQ once per block using risha transient envelope
    float dynCut1 = -(dePiezoAmt_ * (5.5f + 6.0f * clampF(rishaTransientEnv_ * 3.0f, 0.0f, 1.0f)));
    float dynCut2 = -(dePiezoAmt_ * (4.0f + 5.0f * clampF(rishaTransientEnv_ * 3.0f, 0.0f, 1.0f)));
    lastDePiezoDb_ = -dynCut1;
    quack1L_.setPeaking(sr_, 2150.0, 2.2, dynCut1);
    quack2L_.setPeaking(sr_, 3150.0, 2.8, dynCut2);
    quack1R_.setPeaking(sr_, 2150.0, 2.2, dynCut1);
    quack2R_.setPeaking(sr_, 3150.0, 2.8, dynCut2);

    float blkInPeak = 0.0f;
    float blkOutPeak = 0.0f;

    const float grainSamples = static_cast<float>(sr_ * 0.028); // 28 ms dual-head PSOLA grain

    for (int i = 0; i < numFrames; ++i) {
        float dryL = inL ? sanitizeFinite(inL[i], 0.0f) : 0.0f;
        float dryR = inR ? sanitizeFinite(inR[i], 0.0f) : dryL;
        blkInPeak = std::fmax(blkInPeak, std::fmax(std::fabs(dryL), std::fabs(dryR)));

        // Stage 1: Subsonic 24 dB/oct HPF + Phase/Delay Alignment
        float sL = hpf2L_.process(hpf1L_.process(dryL)) * phaseSign_;
        float sR = hpf2R_.process(hpf1R_.process(dryR)) * phaseSign_;

        microDelayL_[microDelayWrite_] = sL;
        microDelayR_[microDelayWrite_] = sR;
        if (phaseDelaySamples_ > 0.01f) {
            float readIdx = static_cast<float>(microDelayWrite_) - phaseDelaySamples_;
            while (readIdx < 0.0f) readIdx += static_cast<float>(kMicroDelayCap);
            int i0 = static_cast<int>(readIdx) & (kMicroDelayCap - 1);
            int i1 = (i0 + 1) & (kMicroDelayCap - 1);
            float frac = readIdx - std::floor(readIdx);
            sL = microDelayL_[i0] * (1.0f - frac) + microDelayL_[i1] * frac;
            sR = microDelayR_[i0] * (1.0f - frac) + microDelayR_[i1] * frac;
        }
        microDelayWrite_ = (microDelayWrite_ + 1) & (kMicroDelayCap - 1);

        // Track risha transient for dynamic De-Piezo & sympathetic ducking
        float monoIn = 0.5f * (sL + sR);
        float absM = std::fabs(monoIn);
        rishaTransientEnv_ = (absM > rishaTransientEnv_)
            ? (rishaTransientEnv_ * 0.90f + absM * 0.10f)
            : (rishaTransientEnv_ * 0.9985f + absM * 0.0015f);

        // Apply De-Piezo Dynamic Shaper + gentle transient softener
        sL = quack2L_.process(quack1L_.process(sL));
        sR = quack2R_.process(quack1R_.process(sR));
        if (transientSoften_ > 0.01f) {
            float gainSoft = 1.0f / (1.0f + transientSoften_ * 1.4f * rishaTransientEnv_);
            sL *= gainSoft;
            sR *= gainSoft;
        }

        // Feed Double-Course Pitch Tracker + Audio-to-MPE Emitter
        if (tracker_.pushSample(monoIn, gateDb_)) {
            updateMpeFromTracker();
            if (tracker_.onsetTriggered()) {
                sympDuckGain_ = 0.55f;
            }
        }
        sympDuckGain_ += (1.0f - sympDuckGain_) * 0.0008f;

        // Stage 2: Oud Body Sculptor IR (direct convolution up to 512 taps)
        irHistL_[irHistPos_] = sL;
        irHistR_[irHistPos_] = sR;
        float convL = 0.0f, convR = 0.0f;
        int idx = irHistPos_;
        for (int t = 0; t < irLen_; ++t) {
            convL += irHistL_[idx] * irL_[t];
            convR += irHistR_[idx] * irR_[t];
            if (--idx < 0) idx = kMaxIrTaps - 1;
        }
        irHistPos_ = (irHistPos_ + 1) % kMaxIrTaps;

        float bodyMix = bodyMixSm_.next();
        float bodyL = sL * (1.0f - bodyMix) + convL * bodyMix;
        float bodyR = sR * (1.0f - bodyMix) + convR * bodyMix;
        if (std::fabs(airGain_) > 0.05f) {
            bodyL = airShelfL_.process(bodyL);
            bodyR = airShelfR_.process(bodyR);
        }

        // Stage 2b (v48.0): Jawari / Modeled Sympathetic Bridge Harmonic Enrichment
        float jawariAmt = jawariSm_.next();
        if (jawariAmt > 0.002f) {
            auto applyJawari = [&](float x, BiquadFilter& toneFlt) -> float {
                float buzz = (x + 0.55f * jawariAmt * x * std::fabs(x) + 0.22f * jawariAmt * x * x * x);
                float shaped = toneFlt.process(buzz) - x;
                return x + shaped * (0.45f * jawariAmt);
            };
            bodyL = applyJawari(bodyL, jawariToneL_);
            bodyR = applyJawari(bodyR, jawariToneR_);
        }

        // Stage 3: 24-TET Modal Harmonizer (2 independent voices, dual-head Hann-windowed pitch shifters)
        float harmMix = harmMixSm_.next();
        float bodyMono = 0.5f * (bodyL + bodyR);
        harmRing_[harmWrite_] = bodyMono;

        auto readPitchTap = [&](double ph) -> float {
            double delay = ph * static_cast<double>(grainSamples);
            double rPos = static_cast<double>(harmWrite_) - delay;
            while (rPos < 0.0) rPos += static_cast<double>(kPitchBufSize);
            int i0 = static_cast<int>(rPos) & (kPitchBufSize - 1);
            int i1 = (i0 + 1) & (kPitchBufSize - 1);
            float f = static_cast<float>(rPos - std::floor(rPos));
            float win = 0.5f * (1.0f - std::cos(static_cast<float>(kTwoPi * ph)));
            return (harmRing_[i0] * (1.0f - f) + harmRing_[i1] * f) * win;
        };

        float harmOutL = 0.0f;
        float harmOutR = 0.0f;
        if (harmMode_ > 0 && harmMix > 0.002f) {
            double targetRatio = computeModalHarmonyRatioForMode(static_cast<double>(tracker_.detectedHz()), harmMode_);
            harmRatioSmoothed_ += (static_cast<float>(targetRatio) - harmRatioSmoothed_) * 0.0015f;
            double rate = (1.0 - static_cast<double>(harmRatioSmoothed_)) / static_cast<double>(grainSamples);
            harmPhase_ += rate;
            harmPhase_ -= std::floor(harmPhase_);
            double phA = harmPhase_;
            double phB = harmPhase_ + 0.5;
            if (phB >= 1.0) phB -= 1.0;
            float v1 = (readPitchTap(phA) + readPitchTap(phB)) * harmMix;
            harmOutL += v1 * 0.92f;
            harmOutR += v1 * 0.78f;
        }
        if (harmVoice2Mode_ > 0 && harmMix > 0.002f) {
            double targetRatio2 = computeModalHarmonyRatioForMode(static_cast<double>(tracker_.detectedHz()), harmVoice2Mode_);
            harm2RatioSmoothed_ += (static_cast<float>(targetRatio2) - harm2RatioSmoothed_) * 0.0015f;
            double rate2 = (1.0 - static_cast<double>(harm2RatioSmoothed_)) / static_cast<double>(grainSamples);
            harm2Phase_ += rate2;
            harm2Phase_ -= std::floor(harm2Phase_);
            double ph2A = harm2Phase_;
            double ph2B = harm2Phase_ + 0.5;
            if (ph2B >= 1.0) ph2B -= 1.0;
            float v2 = (readPitchTap(ph2A) + readPitchTap(ph2B)) * harmMix * 0.80f;
            harmOutL += v2 * 0.72f;
            harmOutR += v2 * 0.96f;
        }
        harmWrite_ = (harmWrite_ + 1) & (kPitchBufSize - 1);

        // Stage 4: Dynamic 6-String Sympathetic Bank tuned to active Maqam/Scala
        float sympAmt = sympSm_.next();
        float sympL = 0.0f, sympR = 0.0f;
        if (sympAmt > 0.002f) {
            float excite = bodyMono * 0.045f * sympAmt;
            for (int s = 0; s < kSympStrings; ++s) {
                int w = sympWrite_[s];
                float dLen = sympDelaySamples_[s];
                float rPos = static_cast<float>(w) - dLen;
                while (rPos < 0.0f) rPos += static_cast<float>(kSympBufSize);
                int i0 = static_cast<int>(rPos) & (kSympBufSize - 1);
                int i1 = (i0 + 1) & (kSympBufSize - 1);
                float frac = rPos - std::floor(rPos);
                float delayed = sympBuf_[s][i0] * (1.0f - frac) + sympBuf_[s][i1] * frac;
                float damped = (sympLp_[s] * 0.42f + delayed * 0.58f) * 0.992f;
                sympLp_[s] = damped;
                sympBuf_[s][w] = softLimitTruePeak(damped + excite);
                sympWrite_[s] = (w + 1) & (kSympBufSize - 1);
                if ((s & 1) == 0) sympL += damped;
                else sympR += damped;
            }
            sympL *= (0.35f * sympDuckGain_);
            sympR *= (0.35f * sympDuckGain_);
        }

        // Stage 5 (v48.0): Maqam-Locked Microtonal Delay / Octave Shimmer
        float dMix = delayMixSm_.next();
        float dlyOutL = 0.0f, dlyOutR = 0.0f;
        if (dMix > 0.002f || delayFeedback_ > 0.01f) {
            float dSamplesL = clampF(delayTimeMs_ * static_cast<float>(sr_ * 0.001), 64.0f, static_cast<float>(kDelayBufSize - 64));
            float dSamplesR = clampF(dSamplesL * 0.75f, 64.0f, static_cast<float>(kDelayBufSize - 64));
            int rL = (delayWrite_ - static_cast<int>(dSamplesL)) & (kDelayBufSize - 1);
            int rR = (delayWrite_ - static_cast<int>(dSamplesR)) & (kDelayBufSize - 1);
            float tapL = delayBufL_[rL];
            float tapR = delayBufR_[rR];
            delayLpL_ = delayLpL_ * 0.35f + tapL * 0.65f;
            delayLpR_ = delayLpR_ * 0.35f + tapR * 0.65f;

            float shimTap = 0.0f;
            if (shimmerAmount_ > 0.01f) {
                shimmerPhase_ += (-1.0) / static_cast<double>(grainSamples);
                shimmerPhase_ -= std::floor(shimmerPhase_);
                double sA = shimmerPhase_;
                double sB = shimmerPhase_ + 0.5;
                if (sB >= 1.0) sB -= 1.0;
                shimTap = (readPitchTap(sA) + readPitchTap(sB)) * shimmerAmount_ * 0.42f;
            }
            float fbInL = (bodyL + harmOutL * 0.4f + sympL * 0.6f) + delayLpR_ * delayFeedback_ + shimTap;
            float fbInR = (bodyR + harmOutR * 0.4f + sympR * 0.6f) + delayLpL_ * delayFeedback_ + shimTap;
            delayBufL_[delayWrite_] = softLimitTruePeak(fbInL);
            delayBufR_[delayWrite_] = softLimitTruePeak(fbInR);
            delayWrite_ = (delayWrite_ + 1) & (kDelayBufSize - 1);
            dlyOutL = delayLpL_ * dMix;
            dlyOutR = delayLpR_ * dMix;
        }

        // Master Wet/Dry Blend + Strict -1.0 dBTP True-Peak Limiter
        float wet = wetMixSm_.next();
        float procL = bodyL + harmOutL + sympL + dlyOutL;
        float procR = bodyR + harmOutR + sympR + dlyOutR;
        float yL = softLimitTruePeak(dryL * (1.0f - wet) + procL * wet);
        float yR = softLimitTruePeak(dryR * (1.0f - wet) + procR * wet);

        outL[i] = yL;
        outR[i] = yR;
        blkOutPeak = std::fmax(blkOutPeak, std::fmax(std::fabs(yL), std::fabs(yR)));
    }

    inputPeak_ = std::fmax(blkInPeak, inputPeak_ * 0.82f);
    outputPeak_ = std::fmax(blkOutPeak, outputPeak_ * 0.82f);
}

int SayrOudRigKernel::pollMpeEvents(OudMpeEvent* outEvents, int maxEvents) noexcept {
    if (!outEvents || maxEvents <= 0) return 0;
    int count = 0;
    while (count < maxEvents && mpeQueueHead_ != mpeQueueTail_) {
        outEvents[count++] = mpeQueue_[mpeQueueHead_];
        mpeQueueHead_ = (mpeQueueHead_ + 1) & (kMpeQueueCap - 1);
    }
    return count;
}

OudRigTelemetry SayrOudRigKernel::getTelemetry() const noexcept {
    OudRigTelemetry t{};
    t.detectedHz = tracker_.detectedHz();
    t.confidence = tracker_.confidence();
    t.centsDeviation = lastCentsDev_;
    t.rishaVelocity = tracker_.onsetVelocity();
    t.spectralCentroidNorm = tracker_.spectralBrightness();
    t.inputPeak = inputPeak_;
    t.outputPeak = outputPeak_;
    t.dePiezoReductionDb = lastDePiezoDb_;
    t.nearestQuarterTone = lastNearestQ_;
    t.beatingSuppressed = tracker_.beatingSuppressed() ? 1 : 0;
    t.activeMpeNote = activeMpeNote_;
    return t;
}

} // namespace sayr::oudrig

// ============================================================================
// C-ABI Bridge
// ============================================================================
struct SayrOudRigHandle {
    sayr::oudrig::SayrOudRigKernel kernel;
};

extern "C" {

SayrOudRigHandle* sayr_oud_rig_create(double sampleRate) {
    auto* h = new SayrOudRigHandle();
    h->kernel.prepare(sampleRate);
    return h;
}

void sayr_oud_rig_destroy(SayrOudRigHandle* handle) {
    delete handle;
}

void sayr_oud_rig_reset(SayrOudRigHandle* handle) {
    if (handle) handle->kernel.reset();
}

void sayr_oud_rig_set_input(
    SayrOudRigHandle* handle,
    float hpfHz,
    float dePiezoAmount,
    float transientSoften,
    int32_t phaseInvert,
    float phaseDelayMs
) {
    if (handle) handle->kernel.setInputParams(hpfHz, dePiezoAmount, transientSoften, phaseInvert, phaseDelayMs);
}

void sayr_oud_rig_set_body(
    SayrOudRigHandle* handle,
    int32_t bodyPreset,
    float bodyMix,
    float airGain
) {
    if (handle) handle->kernel.setBodyParams(bodyPreset, bodyMix, airGain);
}

int32_t sayr_oud_rig_load_ir(
    SayrOudRigHandle* handle,
    const float* monoSamples,
    int32_t count
) {
    return handle ? handle->kernel.loadCustomIR(monoSamples, count) : 0;
}

void sayr_oud_rig_set_maqam(
    SayrOudRigHandle* handle,
    int32_t rootPitchClass,
    int32_t maqamIndex
) {
    if (handle) handle->kernel.setMaqam(rootPitchClass, maqamIndex);
}

void sayr_oud_rig_set_scala_128(
    SayrOudRigHandle* handle,
    const double* freqTable128
) {
    if (handle) handle->kernel.setCustomScala128(freqTable128);
}

void sayr_oud_rig_clear_scala(SayrOudRigHandle* handle) {
    if (handle) handle->kernel.clearCustomScala();
}

void sayr_oud_rig_set_input_profile(
    SayrOudRigHandle* handle,
    int32_t profileIndex
) {
    if (handle) handle->kernel.setInputProfile(profileIndex);
}

void sayr_oud_rig_set_effects(
    SayrOudRigHandle* handle,
    int32_t harmMode,
    float harmMix,
    float sympAmount,
    float wetMix
) {
    if (handle) handle->kernel.setEffectsParams(harmMode, harmMix, sympAmount, wetMix);
}

void sayr_oud_rig_set_v2_fx(
    SayrOudRigHandle* handle,
    float jawariAmount,
    float jawariToneHz,
    int32_t harmVoice2Mode,
    float delayTimeMs,
    float delayFeedback,
    float delayMix,
    float shimmerAmount
) {
    if (handle) {
        handle->kernel.setV2FxParams(
            jawariAmount, jawariToneHz, harmVoice2Mode,
            delayTimeMs, delayFeedback, delayMix, shimmerAmount
        );
    }
}

void sayr_oud_rig_set_mpe(
    SayrOudRigHandle* handle,
    int32_t enabled,
    int32_t quantizeMode,
    float gravityAmount,
    float bendRangeSemitones,
    float gateDb
) {
    if (handle) handle->kernel.setMpeParams(enabled, quantizeMode, gravityAmount, bendRangeSemitones, gateDb);
}

void sayr_oud_rig_process(
    SayrOudRigHandle* handle,
    const float* inL,
    const float* inR,
    float* outL,
    float* outR,
    int32_t numFrames
) {
    if (handle) handle->kernel.process(inL, inR, outL, outR, numFrames);
}

int32_t sayr_oud_rig_poll_mpe_events(
    SayrOudRigHandle* handle,
    SayrOudMpeEventC* outEvents,
    int32_t maxEvents
) {
    if (!handle || !outEvents || maxEvents <= 0) return 0;
    sayr::oudrig::OudMpeEvent tmp[64];
    int cap = maxEvents > 64 ? 64 : maxEvents;
    int n = handle->kernel.pollMpeEvents(tmp, cap);
    for (int i = 0; i < n; ++i) {
        outEvents[i].kind = tmp[i].kind;
        outEvents[i].channel = tmp[i].channel;
        outEvents[i].data1 = tmp[i].data1;
        outEvents[i].data2 = tmp[i].data2;
        outEvents[i].bend14 = tmp[i].bend14;
        outEvents[i].freqHz = tmp[i].freqHz;
        outEvents[i].centsError = tmp[i].centsError;
    }
    return n;
}

SayrOudRigTelemetryC sayr_oud_rig_get_telemetry(SayrOudRigHandle* handle) {
    SayrOudRigTelemetryC out{};
    if (!handle) return out;
    auto t = handle->kernel.getTelemetry();
    out.detectedHz = t.detectedHz;
    out.confidence = t.confidence;
    out.centsDeviation = t.centsDeviation;
    out.rishaVelocity = t.rishaVelocity;
    out.spectralCentroidNorm = t.spectralCentroidNorm;
    out.inputPeak = t.inputPeak;
    out.outputPeak = t.outputPeak;
    out.dePiezoReductionDb = t.dePiezoReductionDb;
    out.nearestQuarterTone = t.nearestQuarterTone;
    out.beatingSuppressed = t.beatingSuppressed;
    out.activeMpeNote = t.activeMpeNote;
    return out;
}

} // extern "C"
