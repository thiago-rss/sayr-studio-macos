// SayrDSPKernel.cpp — CoreAudio real-time DSP orchestrator (modularized by acoustic domain).
#include "SayrDSPCommon.hpp"
#include "SayrStringWaveguide.hpp"
#include "SayrHybridSampler.hpp"
#include "SayrBodyAndFX.hpp"
#include "SayrPercussionSynth.hpp"
#include "SayrFXModulation.hpp"
#include "SayrFXPhase8.hpp"
#include "SayrFXPhase9.hpp"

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
    SayrHybridSampler hybridSampler{};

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
    SayrFXModulationEngine fxMod;
    SayrFXPhase8Engine fxPhase8;
    SayrMicroRealismEngine microRealism;
    SayrMicPreampStage micPreamp;
    double fxDelayMix = 0.0;
    double fxDelayTimeMs = 340.0;
    double fxDelayFeedback = 0.36;
    double fxChorusMix = 0.0;
    double fxSaturationDrive = 0.0;
    double fxShimmerMix = 0.0;
    double percMembraneTension = 1.0;
    double percStrikePosition = 0.35;
    bool spectralFreezeEnabled = false;
    double spectralFreezeMix = 0.45;
    double freezeEnv = 0.0;
    double freezeLfoPhase = 0.0;
    std::array<double, 5> freezePhase{};
    std::array<double, 5> freezeFreqs{261.63, 392.0, 523.25, 659.25, 783.99};
    double lufsPower = 0.0;
    double dcPrevInL = 0.0, dcPrevOutL = 0.0;
    double dcPrevInR = 0.0, dcPrevOutR = 0.0;

    /* Phase 2 + Phase 11A: Built-in 512-tap IRs + External Custom Mono IR + True Stereo 4-Channel IR (LL/LR/RL/RR) */
    std::array<std::array<float, kBuiltInIRLength>, kBuiltInIRSlots> bodyIRs{};
    std::array<std::array<float, kMaxIRLength>, 2> customIRSlots{};
    std::array<std::array<float, kMaxIRLength>, 2> trueStereoIRLL{};
    std::array<std::array<float, kMaxIRLength>, 2> trueStereoIRLR{};
    std::array<std::array<float, kMaxIRLength>, 2> trueStereoIRRL{};
    std::array<std::array<float, kMaxIRLength>, 2> trueStereoIRRR{};
    std::atomic<int32_t> activeCustomIRSlot{0};
    std::atomic<int32_t> customIRLength{0};
    std::atomic<bool> useCustomIR{false};
    std::atomic<bool> useTrueStereoIR{false};
    std::atomic<uint32_t> irGeneration{0};
    uint32_t lastSeenIrGeneration = 0;
    int32_t irFadeSamplesRemaining = 0;
    int32_t convTailFramesRemaining = 0;
    float smoothedCpuPercent = 0.0f;

    std::array<float, kMaxBlockFrames + kMaxIRLength> convInputBuf{};
    std::array<float, kMaxBlockFrames + kMaxIRLength> convInputBufR{};
    std::array<float, kMaxBlockFrames> dryMonoBuf{};
    std::array<float, kMaxBlockFrames> convOutputBuf{};
    std::array<float, kMaxBlockFrames> convOutputBufR{};
    std::array<float, kMaxBlockFrames> convScratchBuf{};
    std::array<float, kMaxBlockFrames> stereoDeltaBuf{};

    /* Phase 11A: Expressive Articulation (Legato / Hammer-on / Pull-off / Continuous Zahfa / Rash Tremolo) */
    bool legatoMode = false;
    double zahfaGlideMs = 45.0;
    double rashTremoloRateHz = 10.5;
    double rashTremoloDepth = 0.0;
    double rashPhase = 0.0;
    int lastActiveVoiceIdx = -1;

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
        fxMod.configure(sampleRate);
        fxPhase8.configure(sampleRate);
        microRealism.configure(sampleRate);
        micPreamp.configure(sampleRate);
        buildBodyImpulseResponses();
        customIRSlots[0].fill(0.0f);
        customIRSlots[1].fill(0.0f);
        trueStereoIRLL[0].fill(0.0f); trueStereoIRLL[1].fill(0.0f);
        trueStereoIRLR[0].fill(0.0f); trueStereoIRLR[1].fill(0.0f);
        trueStereoIRRL[0].fill(0.0f); trueStereoIRRL[1].fill(0.0f);
        trueStereoIRRR[0].fill(0.0f); trueStereoIRRR[1].fill(0.0f);
        convInputBuf.fill(0.0f);
        convInputBufR.fill(0.0f);
        dryMonoBuf.fill(0.0f);
        convOutputBuf.fill(0.0f);
        convOutputBufR.fill(0.0f);
        convScratchBuf.fill(0.0f);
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
                return { 0.96, 0.04, 0.10, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_ELECTRIC_PIANO:
                return { 0.98, 0.00, 0.10, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_HARPSICHORD:
                return { 0.94, 0.06, 0.18, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_CONCERT_PIANO:
                return { 0.94, 0.04, 0.14, 0.00, 0.00, 0.06 };
            case SAYR_TIMBRE_CLAVICHORD:
                return { 0.92, 0.08, 0.16, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_ACOUSTIC_BASS:
                return { 0.84, 0.16, 0.22, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_ELECTRIC_BASS:
                return { 0.96, 0.00, 0.14, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_FRETLESS_BASS:
                return { 0.92, 0.06, 0.18, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_UPRIGHT_ARCO:
                return { 0.80, 0.20, 0.26, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_MODAL_VOICE:
                return { 0.84, 0.16, 0.36, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_NEY:
            case SAYR_TIMBRE_PERSIAN_NEY:
            case SAYR_TIMBRE_DUDUK:
                return { 0.86, 0.14, 0.30, 0.00, 0.00, 0.00 };
            case SAYR_TIMBRE_BOWED:
            case SAYR_TIMBRE_KAMANCHEH:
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
                return { 0.66, 0.34, 0.26, 0.18, 0.00, 0.00 };
            case SAYR_TIMBRE_NYLON_GUITAR:
                return { 0.70, 0.30, 0.28, 0.06, 0.00, 0.00 };
            case SAYR_TIMBRE_ELECTRIC_GUITAR:
                return { 0.78, 0.22, 0.16, 0.06, 0.00, 0.00 };
            default: // SAYR_TIMBRE_OUD
                return { 0.26, 0.74, 0.42, 1.00, 1.00, 1.00 };
        }
    }

    // Phase 5: Per-timbre loudness calibration trim targeting consistent ~-18 LUFS nominal across all 28 instruments
    static double timbreLoudnessTrim(int32_t t) {
        switch (t) {
            case SAYR_TIMBRE_OUD:             return 1.95;
            case SAYR_TIMBRE_GUITAR:          return 2.50;
            case SAYR_TIMBRE_NYLON_GUITAR:    return 3.40;
            case SAYR_TIMBRE_ELECTRIC_GUITAR: return 1.60;
            case SAYR_TIMBRE_QANUN:           return 1.68;
            case SAYR_TIMBRE_SANTUR:          return 1.60;
            case SAYR_TIMBRE_BAGLAMA:         return 1.45;
            case SAYR_TIMBRE_TAR:             return 2.35;
            case SAYR_TIMBRE_SETAR:           return 2.70;
            case SAYR_TIMBRE_SAROD:           return 1.44;
            case SAYR_TIMBRE_TANBUR:          return 1.40;
            case SAYR_TIMBRE_NEY:             return 1.18;
            case SAYR_TIMBRE_PERSIAN_NEY:     return 1.18;
            case SAYR_TIMBRE_DUDUK:           return 1.02;
            case SAYR_TIMBRE_BOWED:           return 0.94;
            case SAYR_TIMBRE_KAMANCHEH:       return 1.02;
            case SAYR_TIMBRE_CONCERT_PIANO:   return 1.21;
            case SAYR_TIMBRE_ELECTRIC_PIANO:  return 0.84;
            case SAYR_TIMBRE_HARPSICHORD:     return 2.02;
            case SAYR_TIMBRE_PIPE_ORGAN:      return 1.13;
            case SAYR_TIMBRE_CLAVICHORD:      return 2.48;
            case SAYR_TIMBRE_CELESTA:         return 1.44;
            case SAYR_TIMBRE_HARMONIUM:       return 1.72;
            case SAYR_TIMBRE_MODAL_VOICE:     return 1.36;
            case SAYR_TIMBRE_ACOUSTIC_BASS:   return 0.45;
            case SAYR_TIMBRE_ELECTRIC_BASS:   return 0.68;
            case SAYR_TIMBRE_FRETLESS_BASS:   return 0.56;
            case SAYR_TIMBRE_UPRIGHT_ARCO:    return 0.47;
            default:                          return 1.00;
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
        // Phase 2: 512-tap high-resolution luthiery & cabinet IRs (8 dedicated acoustic/cab slots + early reflections)
        struct ModeSpec { double freq; double decay; double amp; };
        const ModeSpec specs[kBuiltInIRSlots][6] = {
            // 0: Syrian/Arabic Oud (cedar top + walnut bowl Helmholtz & rosette reflections)
            { {98.0, 22.0, 0.36}, {235.0, 30.0, 0.30}, {495.0, 44.0, 0.19}, {890.0, 62.0, 0.12}, {1580.0, 86.0, 0.07}, {2650.0, 120.0, 0.03} },
            // 1: Steel-String Acoustic Guitar (dreadnought Sitka spruce top + rosewood back)
            { {96.0, 24.0, 0.34}, {202.0, 34.0, 0.28}, {415.0, 48.0, 0.18}, {820.0, 72.0, 0.12}, {1680.0, 96.0, 0.07}, {3200.0, 130.0, 0.04} },
            // 2: Classical Nylon Guitar (Spanish cedar fan-braced soundboard, silky warm highs)
            { {102.0, 25.0, 0.36}, {224.0, 34.0, 0.30}, {445.0, 50.0, 0.18}, {760.0, 78.0, 0.09}, {1320.0, 115.0, 0.04}, {2100.0, 150.0, 0.015} },
            // 3: Electric Guitar 12" Open-Back Combo Cab (speaker cone resonance + woody mid-bark, steep >4.8kHz roll-off)
            { {115.0, 34.0, 0.34}, {280.0, 42.0, 0.24}, {820.0, 54.0, 0.22}, {1640.0, 68.0, 0.18}, {2450.0, 82.0, 0.12}, {3800.0, 145.0, 0.03} },
            // 4: Qanun / Santur / Harpsichord (bright trapezoidal spruce soundboard + bridge reflections)
            { {310.0, 36.0, 0.24}, {980.0, 44.0, 0.28}, {1520.0, 52.0, 0.24}, {2850.0, 70.0, 0.18}, {4200.0, 94.0, 0.10}, {5600.0, 135.0, 0.04} },
            // 5: Ney / Wind / Pipe Organ Chamber (resonant bamboo air-column & stone room early reflections)
            { {420.0, 32.0, 0.26}, {860.0, 40.0, 0.24}, {1480.0, 54.0, 0.18}, {2450.0, 74.0, 0.12}, {3800.0, 102.0, 0.06}, {5100.0, 140.0, 0.02} },
            // 6: Bowed Chamber (Rabab / Kamancheh / Cello resonant bridge & wood chamber)
            { {128.0, 20.0, 0.36}, {275.0, 26.0, 0.32}, {590.0, 40.0, 0.20}, {1220.0, 56.0, 0.14}, {2480.0, 80.0, 0.08}, {3900.0, 120.0, 0.03} },
            // 7: Upright Bass Wood Chamber & Bass Cab (strictly low-end Helmholtz A0 62Hz / T1 115Hz, zero metallic ring)
            { {62.0, 20.0, 0.44}, {115.0, 26.0, 0.36}, {235.0, 42.0, 0.18}, {390.0, 70.0, 0.07}, {580.0, 105.0, 0.025}, {760.0, 140.0, 0.008} }
        };

        for (int t = 0; t < kBuiltInIRSlots; ++t) {
            auto& ir = bodyIRs[t];
            ir.fill(0.0f);
            ir[0] = 0.54f;
            float energy = ir[0] * ir[0];
            uint64_t irSeed = 0xD1B54A32D192ED03ULL ^ static_cast<uint64_t>(t * 1610612741U);
            const double diffuseAmt = (t == 7 || t == 3) ? 0.018 : 0.035;
            for (int n = 1; n < kBuiltInIRLength; ++n) {
                const double sec = static_cast<double>(n) / sampleRate;
                double val = 0.0;
                for (int m = 0; m < 6; ++m) {
                    const auto& sp = specs[t][m];
                    val += sp.amp * std::exp(-sec * sp.decay) * std::sin(kTwoPi * sp.freq * sec);
                }
                // Subtle wood-chamber / early-reflection micro-diffusion (deterministic)
                irSeed = irSeed * 6364136223846793005ULL + 1442695040888963407ULL;
                const double microDiff = (static_cast<double>(static_cast<int64_t>(irSeed) >> 33) / static_cast<double>(1 << 30)) * diffuseAmt * std::exp(-sec * 65.0);
                // Discrete early-reflection taps inside chamber (3.5ms, 6.2ms, 8.9ms)
                double er = 0.0;
                if (n == 168 || n == 298 || n == 427) {
                    er = (t == 7 ? 0.06 : 0.11) * std::exp(-sec * 32.0);
                }
                ir[n] = static_cast<float>((val * 0.15) + microDiff + er);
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
        useTrueStereoIR.store(false, std::memory_order_release);
        useCustomIR.store(true, std::memory_order_release);
        irGeneration.fetch_add(1, std::memory_order_release);
        return len;
    }

    int32_t loadTrueStereoIR(const float* ll, const float* lr, const float* rl, const float* rr, int32_t count) {
        if (!ll || !rr || count <= 0) return 0;
        const int32_t len = std::min<int32_t>(count, kMaxIRLength);
        const int32_t curSlot = activeCustomIRSlot.load(std::memory_order_acquire);
        const int32_t nextSlot = 1 - curSlot;
        auto& dLL = trueStereoIRLL[nextSlot];
        auto& dLR = trueStereoIRLR[nextSlot];
        auto& dRL = trueStereoIRRL[nextSlot];
        auto& dRR = trueStereoIRRR[nextSlot];
        dLL.fill(0.0f); dLR.fill(0.0f); dRL.fill(0.0f); dRR.fill(0.0f);

        double energyL = 0.0, energyR = 0.0;
        for (int32_t i = 0; i < len; ++i) {
            const float vLL = (ll && std::isfinite(ll[i])) ? std::clamp(ll[i], -1.0f, 1.0f) : 0.0f;
            const float vLR = (lr && std::isfinite(lr[i])) ? std::clamp(lr[i], -1.0f, 1.0f) : 0.0f;
            const float vRL = (rl && std::isfinite(rl[i])) ? std::clamp(rl[i], -1.0f, 1.0f) : 0.0f;
            const float vRR = (rr && std::isfinite(rr[i])) ? std::clamp(rr[i], -1.0f, 1.0f) : 0.0f;
            dLL[i] = vLL; dLR[i] = vLR; dRL[i] = vRL; dRR[i] = vRR;
            energyL += static_cast<double>(vLL) * vLL + static_cast<double>(vRL) * vRL;
            energyR += static_cast<double>(vRR) * vRR + static_cast<double>(vLR) * vLR;
        }
        const float norm = 1.0f / std::max(0.15f, static_cast<float>(std::sqrt(0.5 * (energyL + energyR))));
        for (int32_t i = 0; i < len; ++i) {
            dLL[i] *= norm; dLR[i] *= norm; dRL[i] *= norm; dRR[i] *= norm;
        }
        activeCustomIRSlot.store(nextSlot, std::memory_order_release);
        customIRLength.store(len, std::memory_order_release);
        useTrueStereoIR.store(true, std::memory_order_release);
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
        useTrueStereoIR.store(false, std::memory_order_release);
        useCustomIR.store(false, std::memory_order_release);
        irGeneration.fetch_add(1, std::memory_order_release);
    }

    void configureFormants(int32_t t) {
        if (t == SAYR_TIMBRE_GUITAR) {
            bodyM1.configureBandpass(98.0, 2.8, sampleRate);
            bodyM2.configureBandpass(205.0, 3.2, sampleRate);
            bodyM3.configureBandpass(1650.0, 2.2, sampleRate);
        } else if (t == SAYR_TIMBRE_NYLON_GUITAR) {
            bodyM1.configureBandpass(102.0, 3.0, sampleRate);
            bodyM2.configureBandpass(228.0, 3.4, sampleRate);
            bodyM3.configureBandpass(720.0, 2.4, sampleRate);
        } else if (t == SAYR_TIMBRE_ELECTRIC_GUITAR) {
            bodyM1.configureBandpass(140.0, 2.0, sampleRate);
            bodyM2.configureBandpass(780.0, 2.2, sampleRate);
            bodyM3.configureBandpass(2350.0, 2.0, sampleRate);
        } else if (t == SAYR_TIMBRE_ELECTRIC_PIANO) {
            bodyM1.configureBandpass(160.0, 2.2, sampleRate);
            bodyM2.configureBandpass(540.0, 2.4, sampleRate);
            bodyM3.configureBandpass(1900.0, 2.2, sampleRate);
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
                    fxPhase8.noteTriggered(ev.d1, vel);
                    microRealism.onNoteOn(timbreId, vel, ev.d1);
                    if (busProf.pickWeight > 0.01) {
                        pickBurstEnv = std::max(pickBurstEnv, vel * hybridPickAttack * busProf.pickWeight);
                    }
                    // Phase 11A: Auto-legato / Hammer-on / Pull-off / Zahfa when legatoMode is enabled and a voice is singing
                    if (legatoMode && lastActiveVoiceIdx >= 0 && lastActiveVoiceIdx < kMaxVoices && voices[lastActiveVoiceIdx].active && !voices[lastActiveVoiceIdx].released) {
                        voices[lastActiveVoiceIdx].legatoRetune(ev.d1, std::max(zahfaGlideMs, portamentoGlideMs), vel, rng);
                        break;
                    }
                    // Phase 3: Trigger matched hybrid multi-sample zone if loaded; transparently falls back to 100% physics otherwise
                    const double physScale = hybridSampler.triggerIfMatched(timbreId, ev.d1, vel, sampleRate, spread);
                    const double physVel = std::clamp(vel * physScale, 0.08, 1.0);
                    const double effGlide = (zahfaGlideMs > 1.0) ? std::max(portamentoGlideMs, zahfaGlideMs) : portamentoGlideMs;
                    lastActiveVoiceIdx = nextVoiceSlot;
                    voices[nextVoiceSlot].trigger(ev.d1, sampleRate, physVel, timbreId, rishaPosition, spread, rng, exciterMode, prevF, effGlide);
                    nextVoiceSlot = (nextVoiceSlot + 1) % kMaxVoices;

                    if (isDoubleCourse && courseDetuneCents > 0.05) {
                        const double detune = std::pow(2.0, courseDetuneCents / 1200.0);
                        voices[nextVoiceSlot].trigger(ev.d1 * detune, sampleRate, physVel * 0.78, timbreId, std::min(1.0, rishaPosition + 0.08), 0.09, rng, exciterMode, prevF > 0.0 ? prevF * detune : 0.0, effGlide);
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
                    const int32_t clampedT = std::clamp(ev.iArg, 0, 27);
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
                        hybridSampler.releaseSustainLatched();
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
                    hybridSampler.noteOff(targetF, sustainPedal);
                    microRealism.onNoteOff(timbreId);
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
                case EventType::MPENoteOn: {
                    const double vel = std::clamp(ev.d2, 0.1, 1.0);
                    const int32_t vid = ev.iArg;
                    const double prevF = lastTriggeredFreqHz;
                    lastTriggeredFreqHz = ev.d1;
                    fxPhase8.noteTriggered(ev.d1, vel);
                    microRealism.onNoteOn(timbreId, vel, ev.d1);
                    const double physScale = hybridSampler.triggerIfMatched(timbreId, ev.d1, vel, sampleRate, 0.0);
                    const double physVel = std::clamp(vel * physScale, 0.08, 1.0);
                    voices[nextVoiceSlot].trigger(ev.d1, sampleRate, physVel, timbreId, rishaPosition, 0.0, rng, exciterMode, prevF, portamentoGlideMs, vid);
                    nextVoiceSlot = (nextVoiceSlot + 1) % kMaxVoices;
                    break;
                }
                case EventType::MPENoteOff: {
                    const int32_t vid = ev.iArg;
                    for (auto& v : voices) {
                        if (v.active && v.voiceId == vid && !v.released) {
                            if (sustainPedal) v.sustainLatched = true;
                            else v.released = true;
                        }
                    }
                    microRealism.onNoteOff(timbreId);
                    break;
                }
                case EventType::VoicePitchBend: {
                    const int32_t vid = ev.iArg;
                    const double cents = std::clamp(ev.d1, -4800.0, 4800.0);
                    const double ratio = std::pow(2.0, cents / 1200.0);
                    for (auto& v : voices) {
                        if (v.active && v.voiceId == vid) {
                            v.targetVoicePitchRatio = ratio;
                        }
                    }
                    break;
                }
                case EventType::VoiceExpression: {
                    const int32_t vid = ev.iArg;
                    const double press = std::clamp(ev.d1, 0.0, 1.0);
                    const double sld = std::clamp(ev.d2, 0.0, 1.0);
                    for (auto& v : voices) {
                        if (v.active && v.voiceId == vid) {
                            v.voicePressure = press;
                            v.voiceSlide = sld;
                        }
                    }
                    break;
                }
                case EventType::SpectralFreeze: {
                    const bool enable = (ev.iArg != 0);
                    spectralFreezeMix = std::clamp(ev.d1, 0.0, 1.0);
                    if (enable && !spectralFreezeEnabled) {
                        const double base = (lastTriggeredFreqHz >= 40.0 && lastTriggeredFreqHz <= 1400.0) ? lastTriggeredFreqHz : droneRootHz;
                        freezeFreqs = { base, base * 1.5, base * 2.0, base * 2.5, base * 3.0 };
                    }
                    spectralFreezeEnabled = enable;
                    break;
                }
                case EventType::PercussionPhysics: {
                    percMembraneTension = std::clamp(ev.d1, 0.5, 1.8);
                    percStrikePosition = std::clamp(ev.d2, 0.0, 1.0);
                    break;
                }
                case EventType::FXRackV2: {
                    fxMod.svfMode = std::clamp(ev.iArg, 0, 3);
                    fxMod.svfCutoffHz = std::clamp(ev.d1, 45.0, 18000.0);
                    fxMod.svfResonance = std::clamp(ev.d2, 0.5, 8.5);
                    fxMod.phaserMix = std::clamp(ev.d3, 0.0, 1.0);
                    fxMod.tremoloDepth = std::clamp(ev.d4, 0.0, 1.0);
                    fxMod.tremoloRateHz = std::clamp(ev.d5, 0.2, 16.0);
                    fxMod.springMix = std::clamp(ev.d6, 0.0, 1.0);
                    break;
                }
                case EventType::Modulation: {
                    fxMod.lfoRateHz = std::clamp(ev.d1, 0.05, 12.0);
                    fxMod.lfoToFilter = std::clamp(ev.d2, -1.0, 1.0);
                    fxMod.envToFilter = std::clamp(ev.d3, -1.0, 1.0);
                    fxMod.tremoloStereoSpread = std::clamp(ev.d4, 0.0, 1.0);
                    fxMod.duckShimmer = std::clamp(ev.d5, 0.0, 1.0);
                    break;
                }
                case EventType::Harmonizer: {
                    fxPhase8.harmonizer.mix = std::clamp(ev.d1, 0.0, 1.0);
                    fxPhase8.harmonizer.voice1Cents = std::clamp(ev.d2, -2400.0, 2400.0);
                    fxPhase8.harmonizer.voice2Cents = std::clamp(ev.d3, -2400.0, 2400.0);
                    break;
                }
                case EventType::Granular: {
                    fxPhase8.granular.mix = std::clamp(ev.d1, 0.0, 1.0);
                    fxPhase8.granular.grainMs = std::clamp(ev.d2, 30.0, 400.0);
                    fxPhase8.granular.pitchCents = std::clamp(ev.d3, -1200.0, 2400.0);
                    fxPhase8.granular.spray = std::clamp(ev.d4, 0.0, 1.0);
                    break;
                }
                case EventType::TapeEcho: {
                    fxPhase8.tapeEcho.mix = std::clamp(ev.d1, 0.0, 1.0);
                    fxPhase8.tapeEcho.timeMs = std::clamp(ev.d2, 20.0, 1800.0);
                    fxPhase8.tapeEcho.feedback = std::clamp(ev.d3, 0.0, 0.88);
                    fxPhase8.tapeEcho.wowFlutter = std::clamp(ev.d4, 0.0, 1.0);
                    break;
                }
                case EventType::MidSide: {
                    fxPhase8.midSide.width = std::clamp(ev.d1, 0.0, 2.0);
                    fxPhase8.midSide.bassMonoHz = std::clamp(ev.d2, 0.0, 500.0);
                    fxPhase8.midSide.updateCoeff();
                    break;
                }
                case EventType::ModSlot: {
                    fxPhase8.setModSlot(ev.iArg, static_cast<int32_t>(ev.d1), static_cast<int32_t>(ev.d2), ev.d3);
                    break;
                }
                case EventType::Stage2D: {
                    fxPhase8.stage2D.azimuth = std::clamp(ev.d1, -1.0, 1.0);
                    fxPhase8.stage2D.distance = std::clamp(ev.d2, 0.0, 1.0);
                    break;
                }
                case EventType::MicroRealism: {
                    microRealism.amount = std::clamp(ev.d1, 0.0, 1.0);
                    microRealism.fretNoise = std::clamp(ev.d2, 0.0, 1.0);
                    microRealism.keyRelease = std::clamp(ev.d3, 0.0, 1.0);
                    microRealism.breathNoise = std::clamp(ev.d4, 0.0, 1.0);
                    break;
                }
                case EventType::MicPreamp: {
                    micPreamp.setParams(ev.iArg, ev.d1, ev.d2);
                    break;
                }
                case EventType::ExpressiveArticulation: {
                    legatoMode = (ev.iArg != 0);
                    zahfaGlideMs = std::clamp(ev.d1, 0.0, 600.0);
                    rashTremoloRateHz = std::clamp(ev.d2, 3.0, 20.0);
                    rashTremoloDepth = std::clamp(ev.d3, 0.0, 1.0);
                    break;
                }
                case EventType::LegatoNote: {
                    const double vel = std::clamp(ev.d2, 0.1, 1.0);
                    const double prevF = lastTriggeredFreqHz;
                    lastTriggeredFreqHz = ev.d1;
                    if (lastActiveVoiceIdx >= 0 && lastActiveVoiceIdx < kMaxVoices && voices[lastActiveVoiceIdx].active && !voices[lastActiveVoiceIdx].released) {
                        voices[lastActiveVoiceIdx].legatoRetune(ev.d1, std::max(12.0, zahfaGlideMs), vel, rng);
                    } else {
                        lastActiveVoiceIdx = nextVoiceSlot;
                        voices[nextVoiceSlot].trigger(ev.d1, sampleRate, vel * 0.86, timbreId, rishaPosition, 0.0, rng, exciterMode, prevF, std::max(12.0, zahfaGlideMs));
                        nextVoiceSlot = (nextVoiceSlot + 1) % kMaxVoices;
                    }
                    break;
                }
                case EventType::Panic: {
                    targetPitchRatio = 1.0;
                    smoothPitchRatio = 1.0;
                    lastTriggeredFreqHz = 0.0;
                    droneEnabled = false;
                    droneGain = 0.0;
                    spectralFreezeEnabled = false;
                    freezeEnv = 0.0;
                    dcPrevInL = dcPrevOutL = dcPrevInR = dcPrevOutR = 0.0;
                    for (auto& v : voices) v.active = false;
                    hybridSampler.panic();
                    for (auto& d : drums) d.active = false;
                    fxMod.reset();
                    fxPhase8.reset();
                    microRealism.reset();
                    micPreamp.reset();
                    break;
                }
            }
            r = (r + 1) & (kEventQueueSize - 1);
        }
        readHead.store(r, std::memory_order_release);
    }

    void processEffect(const float* inLeft, const float* inRight, float* outLeft, float* outRight, int32_t frameCount, double dryWetMix) {
        if (frameCount <= 0) return;
        int32_t offset = 0;
        while (offset < frameCount) {
            const int32_t chunk = std::min<int32_t>(frameCount - offset, kMaxBlockFrames);
            processEffectChunk(
                inLeft ? (inLeft + offset) : nullptr,
                inRight ? (inRight + offset) : nullptr,
                outLeft ? (outLeft + offset) : nullptr,
                outRight ? (outRight + offset) : nullptr,
                chunk,
                dryWetMix
            );
            offset += chunk;
        }
    }

    void processEffectChunk(const float* inLeft, const float* inRight, float* outLeft, float* outRight, int32_t frameCount, double dryWetMix) {
        drainEvents();
        if (frameCount <= 0) return;
        const int frames = std::min(frameCount, kMaxBlockFrames);
        const double invSr = 1.0 / sampleRate;
        const double wetBlend = std::clamp(dryWetMix, 0.0, 1.0);
        const double dryBlend = 1.0 - wetBlend;
        const int histOffset = kMaxIRLength - 1;

        for (int f = 0; f < frames; ++f) {
            const float inL = inLeft ? inLeft[f] : 0.0f;
            const float inR = inRight ? inRight[f] : inL;
            const float mono = 0.5f * (inL + inR);
            convInputBuf[histOffset + f] = mono;
            dryMonoBuf[f] = mono;
            stereoDeltaBuf[f] = 0.5f * (inL - inR);
        }

        const bool customActive = useCustomIR.load(std::memory_order_acquire);
        const int32_t irLen = customActive
            ? std::clamp(customIRLength.load(std::memory_order_acquire), 1, kMaxIRLength)
            : kBuiltInIRLength;
        const float* irPtr = customActive
            ? customIRSlots[activeCustomIRSlot.load(std::memory_order_acquire)].data()
            : bodyIRs[0].data();

        if (irMix > 0.002) {
            const int startIdx = histOffset - (irLen - 1);
#ifdef __APPLE__
            vDSP_conv(convInputBuf.data() + startIdx, 1, irPtr + (irLen - 1), -1, convOutputBuf.data(), 1, static_cast<vDSP_Length>(frames), static_cast<vDSP_Length>(irLen));
#else
            for (int f = 0; f < frames; ++f) {
                float acc = 0.0f;
                const float* xPtr = convInputBuf.data() + startIdx + f;
                for (int k = 0; k < irLen; ++k) acc += xPtr[irLen - 1 - k] * irPtr[k];
                convOutputBuf[f] = acc;
            }
#endif
        } else {
            std::memset(convOutputBuf.data(), 0, static_cast<size_t>(frames) * sizeof(float));
        }
        std::memmove(convInputBuf.data(), convInputBuf.data() + frames, static_cast<size_t>(histOffset) * sizeof(float));

        const double dcR = std::clamp(1.0 - (kTwoPi * 12.0 * invSr), 0.90, 0.9995);
        const float revWet = static_cast<float>(std::clamp(roomAmbience, 0.0, 0.88));
        for (int f = 0; f < frames; ++f) {
            const double inL = inLeft ? static_cast<double>(inLeft[f]) : 0.0;
            const double inR = inRight ? static_cast<double>(inRight[f]) : inL;
            const double mono = static_cast<double>(dryMonoBuf[f]);
            const double side = static_cast<double>(stereoDeltaBuf[f]);
            const double irSig = mono * (1.0 - irMix * 0.65) + static_cast<double>(convOutputBuf[f]) * irMix;

            double sympL = 0.0, sympR = 0.0;
            if (sympatheticAmount > 0.005) {
                const double s1 = symp1.process(irSig);
                const double s2 = symp2.process(irSig);
                const double s3 = symp3.process(irSig);
                const double s4 = symp4.process(irSig);
                const double s5 = symp5.process(irSig);
                double wgL = 0.0, wgR = 0.0;
                sympWaveguide.process(irSig, wgL, wgR);
                const double amt = sympatheticAmount * 0.34;
                const double wgAmt = sympatheticAmount * 0.28;
                sympL = (s1 * 0.44 + s2 * 0.56 + s3 * 0.36 + s4 * 0.48 + s5 * 0.28) * amt + wgL * wgAmt;
                sympR = (s1 * 0.44 + s2 * 0.30 + s3 * 0.56 + s4 * 0.32 + s5 * 0.50) * amt + wgR * wgAmt;
            }

            double frzL = 0.0, frzR = 0.0;
            const double frzTarget = spectralFreezeEnabled ? spectralFreezeMix : 0.0;
            freezeEnv += (frzTarget - freezeEnv) * 0.0009;
            if (freezeEnv > 0.0002) {
                freezeLfoPhase = std::fmod(freezeLfoPhase + kTwoPi * 0.18 * invSr, kTwoPi);
                const double breath = 0.85 + 0.15 * std::sin(freezeLfoPhase);
                const double weights[5] = { 0.42, 0.24, 0.18, 0.10, 0.06 };
                for (int p = 0; p < 5; ++p) {
                    freezePhase[p] = std::fmod(freezePhase[p] + kTwoPi * freezeFreqs[p] * invSr, kTwoPi);
                    const double osc = std::sin(freezePhase[p]) * weights[p];
                    const double pan = (p % 2 == 0) ? 0.58 : 0.42;
                    frzL += osc * pan;
                    frzR += osc * (1.0 - pan);
                }
                frzL *= freezeEnv * breath * 0.55;
                frzR *= freezeEnv * breath * 0.55;
            }

            double procL = irSig + side * stereoWidth + sympL + frzL;
            double procR = irSig - side * stereoWidth + sympR + frzR;
            micPreamp.processStereo(procL, procR, procL, procR);
            if (fxSaturationDrive > 0.005) {
                const double drv = 1.0 + fxSaturationDrive * 3.2;
                const double comp = 1.0 / (1.0 + fxSaturationDrive * 0.6);
                procL = (std::tanh(procL * drv + 0.05 * fxSaturationDrive) - std::tanh(0.05 * fxSaturationDrive)) * comp;
                procR = (std::tanh(procR * drv + 0.05 * fxSaturationDrive) - std::tanh(0.05 * fxSaturationDrive)) * comp;
            }
            const auto mod8 = fxPhase8.evaluateMatrix(std::sin(fxMod.lfo1Phase), fxMod.lfoRateHz, fxMod.envFollower);
            const double shimmerDuck = fxMod.processPreReverb(procL, procR, procL, procR, mod8.svfCutoffNorm, mod8.phaserMix, mod8.tremoloDepth);
            fxPhase8.processBlockSample(procL, procR, mod8, procL, procR);
            float fxL = static_cast<float>(procL), fxR = static_cast<float>(procR);
            bbdChorus.process(fxL, fxR, static_cast<float>(fxChorusMix), fxL, fxR);
            tapeDelay.process(fxL, fxR, static_cast<float>(fxDelayMix), fxDelayTimeMs, fxDelayFeedback, fxL, fxR);
            float rL = 0.0f, rR = 0.0f;
            reverb.process(fxL, fxR, revWet, rL, rR);
            fxMod.processSpring(rL, rR, rL, rR);
            shimmerFx.process(rL, rR, static_cast<float>(fxShimmerMix * shimmerDuck), rL, rR);

            const double dcOutL = static_cast<double>(rL) - dcPrevInL + dcR * dcPrevOutL;
            const double dcOutR = static_cast<double>(rR) - dcPrevInR + dcR * dcPrevOutR;
            dcPrevInL = static_cast<double>(rL); dcPrevOutL = dcOutL;
            dcPrevInR = static_cast<double>(rR); dcPrevOutR = dcOutR;
            const double eqL = eqHighL.process(eqMidL.process(eqLowL.process(dcOutL)));
            const double eqR = eqHighR.process(eqMidR.process(eqLowR.process(dcOutR)));

            const double mixedL = inL * dryBlend + eqL * wetBlend;
            const double mixedR = inR * dryBlend + eqR * wetBlend;
            float oL = static_cast<float>(kTruePeakCeiling * std::tanh(mixedL / kTruePeakCeiling));
            float oR = static_cast<float>(kTruePeakCeiling * std::tanh(mixedR / kTruePeakCeiling));
            if (!std::isfinite(oL)) oL = 0.0f;
            if (!std::isfinite(oR)) oR = 0.0f;
            if (outLeft) outLeft[f] = oL;
            if (outRight) outRight[f] = oR;
        }
    }

    void renderMultibus(float* instLeft, float* instRight, float* percLeft, float* percRight, float* droneLeft, float* droneRight, int32_t frameCount) {
        if (frameCount <= 0) return;
        int32_t offset = 0;
        while (offset < frameCount) {
            const int32_t chunk = std::min<int32_t>(frameCount - offset, kMaxBlockFrames);
            renderChunkInternal(
                nullptr, nullptr,
                instLeft ? (instLeft + offset) : nullptr, instRight ? (instRight + offset) : nullptr,
                percLeft ? (percLeft + offset) : nullptr, percRight ? (percRight + offset) : nullptr,
                droneLeft ? (droneLeft + offset) : nullptr, droneRight ? (droneRight + offset) : nullptr,
                chunk, true
            );
            offset += chunk;
        }
    }

    void render(float* outLeft, float* outRight, int32_t frameCount) {
        if (frameCount <= 0) return;
        int32_t offset = 0;
        while (offset < frameCount) {
            const int32_t chunk = std::min<int32_t>(frameCount - offset, kMaxBlockFrames);
            renderChunkInternal(outLeft ? (outLeft + offset) : nullptr, outRight ? (outRight + offset) : nullptr, nullptr, nullptr, nullptr, nullptr, nullptr, nullptr, chunk, false);
            offset += chunk;
        }
    }

    void renderChunkInternal(float* outLeft, float* outRight, float* instLeft, float* instRight, float* percLeft, float* percRight, float* droneLeft, float* droneRight, int32_t frameCount, bool splitBus) {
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
            // Phase 3: Blend active hybrid multi-sample voices (if any zones loaded)
            hybridSampler.renderSample(effPitchRatio, sampleRate, sustainPedal, sMono, sDiff);
            convInputBuf[histOffset + f] = sMono + sDiff;
            convInputBufR[histOffset + f] = sMono - sDiff;
            dryMonoBuf[f] = sMono;
            stereoDeltaBuf[f] = sDiff;
            const float absS = std::max(std::fabs(sMono), std::fabs(sDiff));
            if (absS > voiceBlockPeak) voiceBlockPeak = absS;
        }

        // Select active IR (Phase 11A True Stereo 4ch, external custom .wav IR, or built-in 8-slot 512-tap IR)
        const bool customActive = useCustomIR.load(std::memory_order_acquire);
        const bool trueStereoActive = customActive && useTrueStereoIR.load(std::memory_order_acquire);
        const int32_t activeSlot = activeCustomIRSlot.load(std::memory_order_acquire);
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
            case SAYR_TIMBRE_CONCERT_PIANO: irSlotIdx = 1; break;
            case SAYR_TIMBRE_NYLON_GUITAR: irSlotIdx = 2; break;
            case SAYR_TIMBRE_ELECTRIC_GUITAR:
            case SAYR_TIMBRE_ELECTRIC_PIANO: irSlotIdx = 3; break;
            case SAYR_TIMBRE_QANUN:
            case SAYR_TIMBRE_BAGLAMA:
            case SAYR_TIMBRE_SANTUR:
            case SAYR_TIMBRE_SETAR:
            case SAYR_TIMBRE_TANBUR:
            case SAYR_TIMBRE_HARPSICHORD:
            case SAYR_TIMBRE_CLAVICHORD:
            case SAYR_TIMBRE_CELESTA: irSlotIdx = 4; break;
            case SAYR_TIMBRE_NEY:
            case SAYR_TIMBRE_DUDUK:
            case SAYR_TIMBRE_PERSIAN_NEY:
            case SAYR_TIMBRE_PIPE_ORGAN:
            case SAYR_TIMBRE_HARMONIUM:
            case SAYR_TIMBRE_MODAL_VOICE: irSlotIdx = 5; break;
            case SAYR_TIMBRE_BOWED:
            case SAYR_TIMBRE_KAMANCHEH: irSlotIdx = 6; break;
            case SAYR_TIMBRE_ACOUSTIC_BASS:
            case SAYR_TIMBRE_ELECTRIC_BASS:
            case SAYR_TIMBRE_FRETLESS_BASS:
            case SAYR_TIMBRE_UPRIGHT_ARCO: irSlotIdx = 7; break;
            default: irSlotIdx = 0; break;
        }
        const float* irPtr = customActive
            ? customIRSlots[activeSlot].data()
            : bodyIRs[irSlotIdx].data();

        auto runConv = [&](const float* inBuf, const float* kernelIR, float* outBuf) {
            const int startIdx = histOffset - (irLen - 1);
#ifdef __APPLE__
            vDSP_conv(
                inBuf + startIdx, 1,
                kernelIR + (irLen - 1), -1,
                outBuf, 1,
                static_cast<vDSP_Length>(frames),
                static_cast<vDSP_Length>(irLen)
            );
#else
            for (int f = 0; f < frames; ++f) {
                float acc = 0.0f;
                const float* xPtr = inBuf + startIdx + f;
                for (int k = 0; k < irLen; ++k) {
                    acc += xPtr[irLen - 1 - k] * kernelIR[k];
                }
                outBuf[f] = acc;
            }
#endif
        };

        // CPU Optimization: bypass convolution completely when voice energy & IR tail are silent
        if (voiceBlockPeak > 1e-6f || activeCount > 0) {
            convTailFramesRemaining = irLen + frames;
        }
        if (convTailFramesRemaining > 0 && irMix > 0.002) {
            if (trueStereoActive) {
                // Phase 11A: 4-Channel True Stereo Convolution (outL = inL*LL + inR*RL, outR = inL*LR + inR*RR)
                runConv(convInputBuf.data(), trueStereoIRLL[activeSlot].data(), convOutputBuf.data());
                runConv(convInputBufR.data(), trueStereoIRRL[activeSlot].data(), convScratchBuf.data());
                for (int f = 0; f < frames; ++f) convOutputBuf[f] += convScratchBuf[f];

                runConv(convInputBuf.data(), trueStereoIRLR[activeSlot].data(), convOutputBufR.data());
                runConv(convInputBufR.data(), trueStereoIRRR[activeSlot].data(), convScratchBuf.data());
                for (int f = 0; f < frames; ++f) convOutputBufR[f] += convScratchBuf[f];
            } else {
                // Mono IR convolution on mid signal
                for (int f = 0; f < frames; ++f) convInputBuf[histOffset + f] = dryMonoBuf[f];
                runConv(convInputBuf.data(), irPtr, convOutputBuf.data());
                std::memcpy(convOutputBufR.data(), convOutputBuf.data(), static_cast<size_t>(frames) * sizeof(float));
            }
            if (irFadeSamplesRemaining > 0) {
                for (int f = 0; f < frames && irFadeSamplesRemaining > 0; ++f) {
                    const double prog = 1.0 - (static_cast<double>(irFadeSamplesRemaining) / 256.0);
                    const float gain = static_cast<float>(0.5 - 0.5 * std::cos(3.14159265358979323846 * prog));
                    convOutputBuf[f] *= gain;
                    convOutputBufR[f] *= gain;
                    --irFadeSamplesRemaining;
                }
            }
            convTailFramesRemaining = std::max(0, convTailFramesRemaining - frames);
        } else {
            std::memset(convOutputBuf.data(), 0, static_cast<size_t>(frames) * sizeof(float));
            std::memset(convOutputBufR.data(), 0, static_cast<size_t>(frames) * sizeof(float));
        }

        // Shift overlap histories for next block
        std::memmove(
            convInputBuf.data(),
            convInputBuf.data() + frames,
            static_cast<size_t>(histOffset) * sizeof(float)
        );
        std::memmove(
            convInputBufR.data(),
            convInputBufR.data() + frames,
            static_cast<size_t>(histOffset) * sizeof(float)
        );

        const float irBlend = static_cast<float>(irMix);
        // Frente 1: Audible Close (Rosette) <-> Room mic ambience blend
        const float wetAmt = static_cast<float>(std::clamp(roomAmbience + (stereoMicPos - 0.35) * 0.28, 0.0, 0.88));
        const auto busProf = busProfileFor(timbreId);
        const double effIRMix = std::clamp(static_cast<double>(irBlend) * busProf.irWeight, 0.0, 1.0);
        const double effDryMix = 1.0 - effIRMix * 0.72;
        const double dcR = std::clamp(1.0 - (kTwoPi * 12.0 * invSr), 0.90, 0.9995);
        float peak = 0.0f;
        double sumSq = 0.0;

        for (int f = 0; f < frames; ++f) {
            const double drySample = static_cast<double>(dryMonoBuf[f]);
            const double convL = static_cast<double>(convOutputBuf[f]);
            const double convR = static_cast<double>(convOutputBufR[f]);
            const double convSample = 0.5 * (convL + convR);
            const double convSide = trueStereoActive ? (0.5 * (convL - convR) * effIRMix) : 0.0;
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
            // Phase 11A: Expressive Tremolo Rash (modulated by rashTremoloDepth + aftertouch exprPressure)
            double rashGain = 1.0;
            const double effRashDepth = std::clamp(rashTremoloDepth + (rashTremoloDepth > 0.01 ? exprPressure * 0.35 : 0.0), 0.0, 0.92);
            if (effRashDepth > 0.005) {
                rashPhase = std::fmod(rashPhase + kTwoPi * rashTremoloRateHz * invSr, kTwoPi);
                const double rishaPulse = 0.5 + 0.5 * std::sin(rashPhase);
                const double shapedPulse = std::pow(rishaPulse, 0.65);
                rashGain = (1.0 - effRashDepth * 0.58) + effRashDepth * 0.58 * shapedPulse;
            }
            const double loudTrim = timbreLoudnessTrim(timbreId);
            const double microNoise = microRealism.processSample(rng);
            const double rawInstMono = (bodyBase + formant + pickTransient + plateRes + microNoise) * rashGain * instrumentGain * loudTrim;
            const double instMono = micAir.process(micWarmth.process(rawInstMono));
            const double instSide = (static_cast<double>(stereoDeltaBuf[f]) * 0.85 + convSide) * rashGain * instrumentGain * loudTrim * stereoWidth;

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

            // Phase 6: Spectral Freeze Organic Harmonic Drone
            double freezeL = 0.0;
            double freezeR = 0.0;
            const double frzTarget = spectralFreezeEnabled ? spectralFreezeMix : 0.0;
            freezeEnv += (frzTarget - freezeEnv) * 0.0009;
            if (freezeEnv > 0.0002) {
                freezeLfoPhase = std::fmod(freezeLfoPhase + kTwoPi * 0.18 * invSr, kTwoPi);
                const double breath = 0.85 + 0.15 * std::sin(freezeLfoPhase);
                const double weights[5] = { 0.42, 0.24, 0.18, 0.10, 0.06 };
                for (int p = 0; p < 5; ++p) {
                    freezePhase[p] = std::fmod(freezePhase[p] + kTwoPi * freezeFreqs[p] * invSr, kTwoPi);
                    const double osc = std::sin(freezePhase[p]) * weights[p];
                    const double pan = (p % 2 == 0) ? 0.58 : 0.42;
                    freezeL += osc * pan;
                    freezeR += osc * (1.0 - pan);
                }
                freezeL *= freezeEnv * breath * 0.48 * droneBusGain;
                freezeR *= freezeEnv * breath * 0.48 * droneBusGain;
            }

            // Percussion Voices (with upgraded membrane/rim/jingle + tension/strike physics)
            double percL = 0.0;
            double percR = 0.0;
            for (int i = 0; i < kMaxDrums; ++i) {
                auto& d = drums[i];
                if (!d.active) continue;
                renderDrumSample(d, invSr, rng, dumGain, takGain, kaGain, riqqGain, percL, percR, percMembraneTension, percStrikePosition);
            }

            const double preL = splitBus
                ? ((instMono + instSide) + sympL)
                : ((instMono + instSide) + sympL + droneL + freezeL + percL * percussionGain);
            const double preR = splitBus
                ? ((instMono - instSide) + sympR)
                : ((instMono - instSide) + sympR + droneR + freezeR + percR * percussionGain);
            const double midBus = 0.5 * (preL + preR);
            const double sideBus = 0.5 * (preL - preR) * stereoWidth;
            double mixL = midBus + sideBus;
            double mixR = midBus - sideBus;

            // Phase 9C: Mic & Preamp Modeling Stage
            micPreamp.processStereo(mixL, mixR, mixL, mixR);

            // Post-FX Rack Stage 1: Asymmetric Tube Saturation
            if (fxSaturationDrive > 0.005) {
                const double drv = 1.0 + fxSaturationDrive * 3.6;
                const double comp = 1.0 / (1.0 + fxSaturationDrive * 0.65);
                mixL = (std::tanh(mixL * drv + 0.06 * fxSaturationDrive) - std::tanh(0.06 * fxSaturationDrive)) * comp;
                mixR = (std::tanh(mixR * drv + 0.06 * fxSaturationDrive) - std::tanh(0.06 * fxSaturationDrive)) * comp;
            }

            // Post-FX Rack v2 & v3 (Phase 7B + 8B): Mod Matrix 6xN + SVF + Optical Phaser + Tremolo + Modal Harmonizer + Granular Cloud + Magnetic Tape Echo + 2D Stage + Mid/Side
            const auto mod8 = fxPhase8.evaluateMatrix(std::sin(fxMod.lfo1Phase), fxMod.lfoRateHz, fxMod.envFollower);
            const double shimmerDuck = fxMod.processPreReverb(mixL, mixR, mixL, mixR, mod8.svfCutoffNorm, mod8.phaserMix, mod8.tremoloDepth);
            fxPhase8.processBlockSample(mixL, mixR, mod8, mixL, mixR);

            // Post-FX Rack Stage 2: BBD Stereo Chorus
            float fxL = static_cast<float>(mixL), fxR = static_cast<float>(mixR);
            bbdChorus.process(fxL, fxR, static_cast<float>(fxChorusMix), fxL, fxR);

            // Post-FX Rack Stage 3: Stereo Tape Delay
            tapeDelay.process(fxL, fxR, static_cast<float>(fxDelayMix), fxDelayTimeMs, fxDelayFeedback, fxL, fxR);

            // Stage 4: Chamber Reverb + Dispersive Spring Reverb + Ducked Shimmer Reverb
            float wetL = 0.0f, wetR = 0.0f;
            reverb.process(fxL, fxR, wetAmt, wetL, wetR);
            fxMod.processSpring(wetL, wetR, wetL, wetR);
            shimmerFx.process(wetL, wetR, static_cast<float>(fxShimmerMix * shimmerDuck), wetL, wetR);

            // Master Stereo DC Blocker (~12 Hz) + 3-Band Master EQ + Soft-Knee Compressor + Soft Limiter
            const double dcInL = static_cast<double>(wetL);
            const double dcInR = static_cast<double>(wetR);
            const double dcOutL = dcInL - dcPrevInL + dcR * dcPrevOutL;
            const double dcOutR = dcInR - dcPrevInR + dcR * dcPrevOutR;
            dcPrevInL = dcInL; dcPrevOutL = dcOutL;
            dcPrevInR = dcInR; dcPrevOutR = dcOutR;
            const double eqL = eqHighL.process(eqMidL.process(eqLowL.process(dcOutL)));
            const double eqR = eqHighR.process(eqMidR.process(eqLowR.process(dcOutR)));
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
            // Phase 5: -1.0 dBTP True-Peak soft-ceiling limiter (transparent below -3 dBFS, never exceeds -1.0 dBTP)
            float outL = static_cast<float>(kTruePeakCeiling * std::tanh((eqL * totalCompGain) / kTruePeakCeiling));
            float outR = static_cast<float>(kTruePeakCeiling * std::tanh((eqR * totalCompGain) / kTruePeakCeiling));
            if (!std::isfinite(outL) || std::abs(outL) < 1e-24f) outL = 0.0f;
            if (!std::isfinite(outR) || std::abs(outR) < 1e-24f) outR = 0.0f;

            float meterL = outL;
            float meterR = outR;
            if (splitBus) {
                if (instLeft) instLeft[f] = outL;
                if (instRight) instRight[f] = outR;
                float pL = static_cast<float>(kTruePeakCeiling * std::tanh((percL * percussionGain) / kTruePeakCeiling));
                float pR = static_cast<float>(kTruePeakCeiling * std::tanh((percR * percussionGain) / kTruePeakCeiling));
                float dL = static_cast<float>(kTruePeakCeiling * std::tanh((droneL + freezeL) / kTruePeakCeiling));
                float dR = static_cast<float>(kTruePeakCeiling * std::tanh((droneR + freezeR) / kTruePeakCeiling));
                if (!std::isfinite(pL)) pL = 0.0f; if (!std::isfinite(pR)) pR = 0.0f;
                if (!std::isfinite(dL)) dL = 0.0f; if (!std::isfinite(dR)) dR = 0.0f;
                if (percLeft) percLeft[f] = pL;
                if (percRight) percRight[f] = pR;
                if (droneLeft) droneLeft[f] = dL;
                if (droneRight) droneRight[f] = dR;
                meterL = outL + pL + dL;
                meterR = outR + pR + dR;
            } else {
                if (outLeft) outLeft[f] = outL;
                if (outRight) outRight[f] = outR;
            }

            // Decimate master mono output (every 6 samples -> 8kHz effective rate for 256-sample scope & spectrum)
            if (++scopeDecimCounter >= 6) {
                scopeDecimCounter = 0;
                const uint32_t wIdx = scopeWriteIdx.load(std::memory_order_relaxed);
                scopeRing[wIdx & (kScopeSize - 1)] = 0.5f * (meterL + meterR);
                scopeWriteIdx.store(wIdx + 1, std::memory_order_release);
            }

            const float absMax = std::max(std::abs(meterL), std::abs(meterR));
            if (absMax > peak) peak = absMax;
            sumSq += 0.5 * (static_cast<double>(meterL) * meterL + static_cast<double>(meterR) * meterR);
        }

        for (int f = frames; f < frameCount; ++f) {
            if (outLeft) outLeft[f] = 0.0f;
            if (outRight) outRight[f] = 0.0f;
            if (instLeft) instLeft[f] = 0.0f;
            if (instRight) instRight[f] = 0.0f;
            if (percLeft) percLeft[f] = 0.0f;
            if (percRight) percRight[f] = 0.0f;
            if (droneLeft) droneLeft[f] = 0.0f;
            if (droneRight) droneRight[f] = 0.0f;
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


#include "SayrDSPBridge.hpp"
#include "SayrMicRing.hpp"
