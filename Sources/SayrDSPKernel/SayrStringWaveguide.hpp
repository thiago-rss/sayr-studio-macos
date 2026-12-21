// SayrStringWaveguide.hpp — Physical waveguide, Karplus-Strong, bowed/wind/keyboard/bass/guitar voice synthesis.
#pragma once

#include "SayrDSPCommon.hpp"

namespace {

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

    // Expressive modal / bowed / bass / keyboard / guitar voice state + Portamento Glide
    int timbreMode = SAYR_TIMBRE_OUD;
    double freqHz = 220.0;
    double sampleRate = 48000.0;
    double velocity = 0.85;
    double phase = 0.0;
    double phaseCont = 0.0; // Unwrapped phase for true stretched-partial inharmonicity (Concert Piano)
    double vibPhase = 0.0;
    double breathLP = 0.0;
    double svfLow = 0.0;    // Per-voice 2-pole State-Variable Filter (Bass LPF sweep, Guitar cab, Mwah formant)
    double svfBand = 0.0;
    double dispX1 = 0.0;    // Phase 1: 1st-order allpass string stiffness dispersion filter
    double dispY1 = 0.0;
    double dispCoeff = 0.0;
    double rishaBrightness = 0.45;
    double glideRatio = 1.0;
    double glideCoeff = 1.0;
    // Phase 6: True Per-Voice MPE state (independent pitch bend, pressure & slide per active voice)
    int32_t voiceId = 0;
    double targetVoicePitchRatio = 1.0;
    double smoothVoicePitchRatio = 1.0;
    double voicePressure = 0.0;
    double voiceSlide = 0.5;
    float panL = 0.707f;
    float panR = 0.707f;

    void setPan(double pan) {
        const double p = std::clamp(pan, -0.75, 0.75);
        const double angle = (p + 1.0) * 0.25 * 3.14159265358979323846;
        panL = static_cast<float>(std::cos(angle));
        panR = static_cast<float>(std::sin(angle));
    }

    inline double processSVFLow(double x, double cutoffHz, double q) {
        const double fc = std::clamp(cutoffHz, 35.0, sampleRate * 0.42);
        const double f = 2.0 * std::sin(3.14159265358979323846 * fc / sampleRate);
        const double damp = 1.0 / std::clamp(q, 0.55, 6.0);
        // 2x oversampled Chamberlin SVF for rock-solid high-frequency stability
        for (int s = 0; s < 2; ++s) {
            svfLow += (f * 0.5) * svfBand;
            const double hp = x - svfLow - damp * svfBand;
            svfBand += (f * 0.5) * hp;
        }
        return svfLow;
    }

    // Phase 11A: Lock-free Legato / Hammer-on / Pull-off / Continuous Zahfa glide on an active voice
    void legatoRetune(double newFreqHz, double glideMs, double vel, uint64_t& rng) {
        const double clamped = std::clamp(newFreqHz, 28.0, 3600.0);
        const double prevF = std::max(28.0, freqHz);
        freqHz = clamped;
        released = false;
        sustainLatched = false;
        releaseGain = 1.0;
        ageSamples = std::min(ageSamples, std::max(0, maxSamples / 3));
        const double effGlideMs = std::clamp(glideMs, 4.0, 600.0);
        glideRatio = std::clamp(prevF / clamped, 0.25, 4.0);
        const double tauSamples = std::max(16.0, (effGlideMs * 0.001) * sampleRate * 0.38);
        glideCoeff = 1.0 - std::exp(-1.0 / tauSamples);

        // Update delay line target for Karplus-Strong plucked strings with soft finger-impact excitation
        const double exactDelay = std::clamp((sampleRate / clamped) - 0.5, 8.0, static_cast<double>(kMaxDelaySamples - 4));
        const double apPhaseDelay = (dispCoeff > 0.001) ? ((1.0 - dispCoeff) / (1.0 + dispCoeff)) : 0.0;
        delayLength = std::clamp(exactDelay - apPhaseDelay, 6.0, static_cast<double>(kMaxDelaySamples - 4));
        const int neededLen = std::min(kMaxDelaySamples, static_cast<int>(std::ceil(exactDelay)) + 4);
        if (neededLen > bufLen) {
            for (int i = bufLen; i < neededLen; ++i) buf[i] = 0.0f;
            bufLen = neededLen;
        }
        // Subtle hammer-on/pull-off finger tap energy injection without harsh pick attack
        const float tapScale = static_cast<float>(std::clamp(vel, 0.1, 1.0) * 0.14);
        const int injectLen = std::min(bufLen, 24);
        for (int i = 0; i < injectLen; ++i) {
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const int pos = (writeIdx + i) % bufLen;
            buf[pos] = std::clamp(buf[pos] + static_cast<float>(white) * tapScale * (1.0f - static_cast<float>(i) / static_cast<float>(injectLen)), -1.5f, 1.5f);
        }
        active = true;
    }

    void trigger(double fHz, double sr, double vel, int timbreId, double rishaPos, double panOffset, uint64_t& rng, int exciterMode = 0, double prevFreqHz = 0.0, double glideMs = 0.0, int32_t mpeVoiceId = 0) {
        const double clamped = std::clamp(fHz, 28.0, 3600.0);
        freqHz = clamped;
        sampleRate = sr;
        velocity = vel;
        timbreMode = timbreId;
        voiceId = mpeVoiceId;
        targetVoicePitchRatio = 1.0;
        smoothVoicePitchRatio = 1.0;
        voicePressure = 0.0;
        voiceSlide = 0.5;
        rishaBrightness = std::clamp(rishaPos + (vel - 0.72) * 0.24, 0.05, 1.0);
        ageSamples = 0;
        phase = 0.0;
        phaseCont = 0.0;
        vibPhase = 0.0;
        breathLP = 0.0;
        svfLow = 0.0;
        svfBand = 0.0;
        dispX1 = 0.0;
        dispY1 = 0.0;
        dispCoeff = 0.0;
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
            gain = (timbreId == SAYR_TIMBRE_UPRIGHT_ARCO) ? 0.54 : ((timbreId == SAYR_TIMBRE_KAMANCHEH) ? 0.45 : 0.44);
            maxSamples = static_cast<int>(sr * (timbreId == SAYR_TIMBRE_UPRIGHT_ARCO ? 3.8 : 2.9));
            return;
        }
        if (timbreId == SAYR_TIMBRE_CONCERT_PIANO || timbreId == SAYR_TIMBRE_ELECTRIC_PIANO ||
            timbreId == SAYR_TIMBRE_HARPSICHORD || timbreId == SAYR_TIMBRE_CLAVICHORD ||
            timbreId == SAYR_TIMBRE_ACOUSTIC_BASS || timbreId == SAYR_TIMBRE_ELECTRIC_BASS ||
            timbreId == SAYR_TIMBRE_FRETLESS_BASS) {
            if (timbreId == SAYR_TIMBRE_CONCERT_PIANO) {
                gain = 0.54;
                // Pitch-scaled max lifetime (bass rings up to 6.5s, treble ~1.6s)
                const double lifeSec = std::clamp(6.2 * std::pow(130.81 / clamped, 0.42), 1.4, 6.8);
                maxSamples = static_cast<int>(sr * lifeSec);
            } else if (timbreId == SAYR_TIMBRE_ELECTRIC_PIANO) {
                gain = 0.54;
                const double lifeSec = std::clamp(5.0 * std::pow(196.0 / clamped, 0.35), 1.6, 5.5);
                maxSamples = static_cast<int>(sr * lifeSec);
            } else if (timbreId == SAYR_TIMBRE_HARPSICHORD) {
                gain = 0.44;
                maxSamples = static_cast<int>(sr * 2.8);
            } else if (timbreId == SAYR_TIMBRE_CLAVICHORD) {
                gain = 0.46;
                maxSamples = static_cast<int>(sr * 2.4);
            } else if (timbreId == SAYR_TIMBRE_ELECTRIC_BASS) {
                gain = 0.62;
                maxSamples = static_cast<int>(sr * 4.2);
            } else if (timbreId == SAYR_TIMBRE_FRETLESS_BASS) {
                gain = 0.62;
                maxSamples = static_cast<int>(sr * 4.4);
            } else { // SAYR_TIMBRE_ACOUSTIC_BASS
                gain = 0.64;
                maxSamples = static_cast<int>(sr * 3.8);
            }
            return;
        }
        if (timbreId == SAYR_TIMBRE_PIPE_ORGAN || timbreId == SAYR_TIMBRE_CELESTA || timbreId == SAYR_TIMBRE_HARMONIUM || timbreId == SAYR_TIMBRE_MODAL_VOICE) {
            gain = (timbreId == SAYR_TIMBRE_CELESTA) ? 0.48 : (timbreId == SAYR_TIMBRE_MODAL_VOICE ? 0.48 : (timbreId == SAYR_TIMBRE_HARMONIUM ? 0.45 : 0.44));
            maxSamples = static_cast<int>(sr * (timbreId == SAYR_TIMBRE_PIPE_ORGAN ? 3.8 : (timbreId == SAYR_TIMBRE_HARMONIUM ? 3.4 : (timbreId == SAYR_TIMBRE_MODAL_VOICE ? 3.3 : 3.2))));
            return;
        }

        // Physical Karplus-Strong Waveguide (Oud, Steel Guitar, Nylon Guitar, Electric Guitar, Qanun, Baglama, etc.)
        const double exactDelay = std::clamp((sr / clamped) - 0.5, 8.0, static_cast<double>(kMaxDelaySamples - 4));
        bufLen = std::min(kMaxDelaySamples, static_cast<int>(std::ceil(exactDelay)) + 4);
        delayLength = exactDelay;
        writeIdx = 0;
        lpState = 0.0;

        double pickFrac = 0.08 + (1.0 - rishaBrightness) * 0.40;
        if (timbreId == SAYR_TIMBRE_NYLON_GUITAR) pickFrac = 0.24 + (1.0 - rishaBrightness) * 0.22;
        else if (timbreId == SAYR_TIMBRE_GUITAR) pickFrac = 0.14 + (1.0 - rishaBrightness) * 0.20;
        else if (timbreId == SAYR_TIMBRE_ELECTRIC_GUITAR) pickFrac = 0.16 + (1.0 - rishaBrightness) * 0.18;
        const int combOffset = std::max(1, static_cast<int>(exactDelay * pickFrac));

        double excSmooth = 0.46;
        switch (timbreId) {
            case SAYR_TIMBRE_QANUN:
            case SAYR_TIMBRE_SANTUR: excSmooth = 0.16; break;
            case SAYR_TIMBRE_TANBUR: excSmooth = 0.17; break;
            case SAYR_TIMBRE_TAR: excSmooth = 0.19; break;
            case SAYR_TIMBRE_BAGLAMA: excSmooth = 0.22; break;
            case SAYR_TIMBRE_GUITAR: excSmooth = 0.24; break;           // Crisp steel-string pick
            case SAYR_TIMBRE_ELECTRIC_GUITAR: excSmooth = 0.28; break;  // Clean electric pick
            case SAYR_TIMBRE_SETAR: excSmooth = 0.28; break;
            case SAYR_TIMBRE_SAROD: excSmooth = 0.32; break;
            case SAYR_TIMBRE_NYLON_GUITAR: excSmooth = 0.58; break;     // Warm classical nylon fingertip
            default: excSmooth = 0.46; break;                           // Oud cedar/risha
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
            } else if (timbreId == SAYR_TIMBRE_NYLON_GUITAR) {
                // Soft warm rounded nylon string pluck: stronger fundamental, gentle 2nd harmonic
                sample = sample * 0.62 + 0.34 * std::sin(kTwoPi * normPos) + 0.12 * std::sin(kTwoPi * 2.0 * normPos);
            } else if (timbreId == SAYR_TIMBRE_GUITAR) {
                // Steel-string acoustic shimmer: crisp fundamental + bright 2nd/3rd harmonics
                sample = sample * 0.78 + 0.16 * std::sin(kTwoPi * normPos) + 0.14 * std::sin(kTwoPi * 2.0 * normPos) + 0.08 * std::sin(kTwoPi * 3.0 * normPos);
            } else if (timbreId == SAYR_TIMBRE_ELECTRIC_GUITAR) {
                // Clean electric string: tight fundamental + balanced upper energy before magnetic pickup comb
                sample = sample * 0.82 + 0.18 * std::sin(kTwoPi * normPos) + 0.12 * std::sin(kTwoPi * 2.0 * normPos);
            }
            raw[i] = static_cast<float>(sample);
        }

        for (int i = 0; i < bufLen; ++i) {
            const float delayed = (i >= combOffset) ? raw[i - combOffset] : 0.0f;
            const float combMix = (timbreId == SAYR_TIMBRE_NYLON_GUITAR) ? 0.52f
                : ((timbreId == SAYR_TIMBRE_ELECTRIC_GUITAR) ? 0.58f : 0.68f);
            buf[i] = static_cast<float>((raw[i] - delayed * combMix) * vel);
        }
        // Remove random DC bias from initial Karplus-Strong noise burst so delay line stays zero-mean
        double dcSum = 0.0;
        for (int i = 0; i < bufLen; ++i) dcSum += static_cast<double>(buf[i]);
        const float dcMean = static_cast<float>(dcSum / static_cast<double>(std::max(1, bufLen)));
        for (int i = 0; i < bufLen; ++i) buf[i] -= dcMean;

        // Frequency-adaptive sustain for guitars so bass strings ring full and treble strings sing naturally
        const double guitarFreqFB = (clamped < 120.0) ? 0.9986 : ((clamped < 280.0) ? 0.9978 : ((clamped < 560.0) ? 0.9968 : 0.9952));

        // Phase 1: Material-dependent string stiffness dispersion (steel vs nylon/gut)
        switch (timbreId) {
            case SAYR_TIMBRE_SANTUR:
                damping = 0.16; decayFeedback = 0.9974; dispCoeff = 0.20; gain = 0.36; maxSamples = static_cast<int>(sr * 3.6); break;
            case SAYR_TIMBRE_SAROD:
                damping = 0.20; decayFeedback = 0.9978; dispCoeff = 0.08; gain = 0.42; maxSamples = static_cast<int>(sr * 3.8); break;
            case SAYR_TIMBRE_TANBUR:
                damping = 0.19; decayFeedback = 0.9975; dispCoeff = 0.18; gain = 0.38; maxSamples = static_cast<int>(sr * 3.6); break;
            case SAYR_TIMBRE_TAR:
                damping = 0.25; decayFeedback = 0.9958; dispCoeff = 0.14; gain = 0.41; maxSamples = static_cast<int>(sr * 2.7); break;
            case SAYR_TIMBRE_SETAR:
                damping = 0.28; decayFeedback = 0.9964; dispCoeff = 0.15; gain = 0.39; maxSamples = static_cast<int>(sr * 3.0); break;
            case SAYR_TIMBRE_BAGLAMA:
                damping = 0.26; decayFeedback = 0.9962; dispCoeff = 0.16; gain = 0.40; maxSamples = static_cast<int>(sr * 2.9); break;
            case SAYR_TIMBRE_QANUN:
                damping = 0.24; decayFeedback = 0.9968; dispCoeff = 0.10; gain = 0.38; maxSamples = static_cast<int>(sr * 3.2); break;
            case SAYR_TIMBRE_GUITAR: // Steel-String Acoustic Guitar (phosphor-bronze stiffness)
                damping = 0.22; decayFeedback = guitarFreqFB; dispCoeff = 0.18; gain = 0.46; maxSamples = static_cast<int>(sr * 3.5); break;
            case SAYR_TIMBRE_NYLON_GUITAR: // Classical Nylon Guitar (low-stiffness warm nylon)
                damping = 0.46; decayFeedback = std::min(0.9972, guitarFreqFB - 0.0008); dispCoeff = 0.03; gain = 0.48; maxSamples = static_cast<int>(sr * 3.0); break;
            case SAYR_TIMBRE_ELECTRIC_GUITAR: // Clean / Jazz Electric Guitar (nickel-wound steel)
                damping = 0.26; decayFeedback = std::min(0.9990, guitarFreqFB + 0.0007); dispCoeff = 0.15; gain = 0.48; maxSamples = static_cast<int>(sr * 4.0); break;
            default: // Oud (warm nylon/pvdf low-tension course)
                damping = 0.46; decayFeedback = 0.9946; dispCoeff = 0.04; gain = 0.44; maxSamples = static_cast<int>(sr * 2.6); break;
        }
        // Compensate 1st-order allpass DC phase delay (1-a)/(1+a) so 24-TET / 53-TET pitch remains sub-cent accurate
        if (dispCoeff > 0.001) {
            const double apPhaseDelay = (1.0 - dispCoeff) / (1.0 + dispCoeff);
            delayLength = std::clamp(exactDelay - apPhaseDelay, 6.0, static_cast<double>(bufLen - 2));
        }
    }

    inline float nextSample(uint64_t& rng, double pitchRatio, double exprPressure, double exprSlide, bool sustainHeld = false) {
        if (!active) return 0.0f;
        if (released && !sustainHeld) {
            const double relSec = (timbreMode == SAYR_TIMBRE_PIPE_ORGAN || timbreMode == SAYR_TIMBRE_HARMONIUM) ? 0.14
                : ((timbreMode == SAYR_TIMBRE_CONCERT_PIANO || timbreMode == SAYR_TIMBRE_ELECTRIC_PIANO) ? 0.18 : 0.22);
            const double relCoeff = std::exp(-1.0 / std::max(64.0, sampleRate * relSec));
            releaseGain *= relCoeff;
            if (releaseGain < 0.0005) {
                active = false;
                return 0.0f;
            }
        }
        smoothVoicePitchRatio += (targetVoicePitchRatio - smoothVoicePitchRatio) * 0.0045;
        const double effRatio = (voiceId != 0) ? (pitchRatio * smoothVoicePitchRatio) : pitchRatio;
        const double effPress = (voiceId != 0) ? std::clamp(exprPressure + voicePressure, 0.0, 1.0) : exprPressure;
        const double effSlide = (voiceId != 0) ? std::clamp(voiceSlide, 0.0, 1.0) : exprSlide;
        const float raw = nextSampleCore(rng, effRatio, effPress, effSlide, sustainHeld);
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

        // =========================================================================
        // 1. WINDS (NEY, DUDUK, PERSIAN NEY)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_NEY || timbreMode == SAYR_TIMBRE_DUDUK || timbreMode == SAYR_TIMBRE_PERSIAN_NEY) {
            const bool isDuduk = (timbreMode == SAYR_TIMBRE_DUDUK);
            const bool isPersian = (timbreMode == SAYR_TIMBRE_PERSIAN_NEY);
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / (isDuduk ? 0.14 : (isPersian ? 0.075 : 0.085)));
            const double pressureSustain = std::clamp(exprPressure, 0.0, 1.0);
            const double slideBloom = std::clamp(exprSlide, 0.0, 1.0);
            const double decayRate = ((isDuduk ? 1.15 : (isPersian ? 1.55 : 1.65)) - pressureSustain * 0.65) * susDecayMult;
            const double decay = std::exp(-std::max(0.0, t - 0.12) * std::max(0.10, decayRate));
            const double effEnvDecay = released ? decay : std::max(decay, pressureSustain * 0.88);
            const double env = attack * effEnvDecay;

            const double vibRate = isDuduk ? 4.8 : (isPersian ? 5.7 : 5.2);
            const double vibBase = isDuduk ? 0.0072 : (isPersian ? 0.0105 : 0.0085);
            const double vibDepth = (std::clamp((t - 0.15) * 1.4, 0.0, 1.0) * vibBase) + pressureSustain * 0.007;
            vibPhase += kTwoPi * vibRate * invSr;
            const double instFreq = freqHz * clampedRatio * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * (isDuduk ? 0.84 : (isPersian ? 0.64 : 0.72)) + white * (isDuduk ? 0.16 : (isPersian ? 0.36 : 0.28));
            const double bloomH2 = pressureSustain * (0.14 + 0.12 * slideBloom);
            const double bloomH3 = pressureSustain * (0.08 + 0.09 * slideBloom);
            const double airTurb = breathLP * (pressureSustain * 0.10 + slideBloom * 0.06);

            double tone = 0.0;
            if (isDuduk) {
                const double reedBuzz = (0.045 + 0.04 * effBright) * breathLP + airTurb * 0.6;
                tone = 0.64 * std::sin(phase)
                    + (0.30 + 0.10 * effBright + bloomH2) * std::sin(phase * 2.0 + 0.15)
                    + (0.22 + 0.08 * effBright + bloomH3) * std::sin(phase * 3.0)
                    + 0.10 * std::sin(phase * 4.0)
                    + 0.07 * std::sin(phase * 5.0)
                    + reedBuzz;
            } else if (isPersian) {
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

            // Phase 1: Turbulent breath chiff + embouchure-coupled overblowing harmonic bloom
            const double chiffTransient = breathLP * (0.16 + 0.20 * velocity) * std::exp(-t * 38.0);
            const double embouchureEdge = std::tanh(tone * (1.12 + 0.32 * pressureSustain + 0.18 * slideBloom)) * 0.92;
            tone = embouchureEdge + chiffTransient;

            ++ageSamples;
            if ((ageSamples > effMaxSamples && (released || pressureSustain < 0.15)) || effEnvDecay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        // =========================================================================
        // 2. BOWED STRINGS (RABAB, KAMANCHEH, UPRIGHT BASS ARCO)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_BOWED || timbreMode == SAYR_TIMBRE_KAMANCHEH || timbreMode == SAYR_TIMBRE_UPRIGHT_ARCO) {
            const bool isKam = (timbreMode == SAYR_TIMBRE_KAMANCHEH);
            const bool isUprightArco = (timbreMode == SAYR_TIMBRE_UPRIGHT_ARCO);
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / (isUprightArco ? 0.18 : (isKam ? 0.075 : 0.13)));
            const double pressureSustain = std::clamp(exprPressure, 0.0, 1.0);
            const double slideBloom = std::clamp(exprSlide, 0.0, 1.0);
            const double baseDecay = isUprightArco ? 0.92 : (isKam ? 1.55 : 1.35);
            const double decay = std::exp(-std::max(0.0, t - 0.14) * std::max(0.10, (baseDecay - pressureSustain * 0.65) * susDecayMult));
            const double effEnvDecay = released ? decay : std::max(decay, pressureSustain * 0.90);
            const double env = attack * effEnvDecay;

            const double vibRate = isUprightArco ? 3.8 : (isKam ? 6.1 : 5.0);
            const double vibDepth = (std::clamp((t - 0.22) * 1.4, 0.0, 1.0) * (isUprightArco ? 0.0040 : (isKam ? 0.0095 : 0.0068))) + pressureSustain * 0.006;
            vibPhase += kTwoPi * vibRate * invSr;
            const double instFreq = freqHz * clampedRatio * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double bright = std::clamp((isUprightArco ? 0.24 : 0.35) + (isUprightArco ? 0.42 : 0.65) * effBright + pressureSustain * 0.20, 0.10, 1.20);
            const double bowBloom = 1.0 + pressureSustain * (0.28 + 0.25 * slideBloom);
            const double s1 = std::sin(phase) * (isUprightArco ? 1.25 : (isKam ? 0.82 : 1.0));
            const double s2 = std::sin(phase * 2.0) * ((isUprightArco ? 0.56 : (isKam ? 0.56 : 0.48)) * bright);
            const double s3 = std::sin(phase * 3.0) * ((isUprightArco ? 0.32 : (isKam ? 0.46 : 0.28)) * bright * bowBloom);
            const double s4 = std::sin(phase * 4.0) * ((isUprightArco ? 0.16 : (isKam ? 0.30 : 0.16)) * bright * bowBloom);
            const double s5 = std::sin(phase * 5.0) * ((isUprightArco ? 0.08 : (isKam ? 0.15 : 0.09)) * bright * bowBloom);

            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * (isUprightArco ? 0.90 : (isKam ? 0.72 : 0.80)) + white * (isUprightArco ? 0.10 : (isKam ? 0.28 : 0.20));
            const double rosinBite = 1.0 + pressureSustain * 0.55 + slideBloom * 0.35;
            const double rosin = breathLP * ((isUprightArco ? 0.050 : (isKam ? 0.075 : 0.045)) + 0.045 * bright) * attack * rosinBite;

            // Phase 1: Helmholtz stick-slip bow friction nonlinearity coupled to MPE pressure
            const double rawBow = (s1 + s2 + s3 + s4 + s5) * 0.48;
            const double stickSlipDrive = 1.12 + 0.45 * pressureSustain + 0.22 * velocity;
            double tone = std::tanh(rawBow * stickSlipDrive) * 0.88 + rosin;
            if (isUprightArco) {
                // Deep wooden upright chamber low-pass warmth + Helmholtz A0/T1 body weight
                const double bowCutoff = std::clamp(instFreq * (3.2 + 2.6 * effBright), 230.0, 880.0);
                tone = processSVFLow(tone, bowCutoff, 0.96) * 1.18;
            }

            ++ageSamples;
            if ((ageSamples > effMaxSamples && (released || pressureSustain < 0.15)) || effEnvDecay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        // =========================================================================
        // 3. CONCERT GRAND PIANO (True Stretched Inharmonicity + Pitch-Scaled Decay)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_CONCERT_PIANO) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0038);
            const double instFreq = freqHz * clampedRatio;
            phaseCont += kTwoPi * instFreq * invSr;

            const double nyq = sampleRate * 0.43;
            // Pitch-scaled decay: low notes (65 Hz) ring long (0.42/s), middle C (261 Hz) ~0.88/s, high C6 (1046 Hz) ~2.35/s
            const double pitchRatio261 = std::clamp(instFreq / 261.63, 0.14, 8.0);
            const double baseDecay = 0.85 * std::pow(pitchRatio261, 0.62) * susDecayMult;
            // Velocity-coupled hammer brightness (soft touch = warm felt, forte = rich upper partials)
            const double velBright = std::clamp(0.26 + 0.74 * std::pow(velocity, 0.85) * (0.62 + 0.52 * effBright), 0.18, 1.15);
            // Authentic acoustic piano string stiffness coefficient B
            const double B = 0.00016 * std::pow(pitchRatio261, 1.32);

            double sum = 0.0;
            // Phase 1: Two-stage envelope + progressive trichord unison detune (0.8c..1.6c across registers)
            const double fastBloom = std::exp(-t * (4.2 + 2.2 * pitchRatio261));
            const double trichordCents = std::clamp(0.82 + 0.35 * std::log2(std::max(0.25, pitchRatio261)), 0.78, 1.58);
            const double unisonBeat1 = std::pow(2.0, trichordCents / 1200.0);
            const double unisonBeat2 = std::pow(2.0, -(trichordCents * 0.86) / 1200.0);

            for (int k = 1; k <= 12; ++k) {
                const double kd = static_cast<double>(k);
                const double inharm = std::sqrt(1.0 + B * kd * kd);
                const double fk = instFreq * kd * inharm;
                if (fk >= nyq) break;

                // Natural harmonic roll-off steeper on treble notes, brighter on bass strings
                const double rolloffExp = (instFreq < 160.0) ? 1.18 : ((instFreq < 480.0) ? 1.38 : 1.62);
                const double baseAmp = std::pow(kd, -rolloffExp) * (k == 1 ? 1.0 : velBright);
                // Higher partials decay faster than fundamental
                const double partDecay = std::exp(-t * baseDecay * (1.0 + 0.48 * std::pow(kd - 1.0, 1.24)));
                const double bloomMix = (k >= 2 && k <= 6) ? (0.76 + 0.24 * fastBloom) : 1.0;

                const double phK = phaseCont * kd * inharm;
                double sigK;
                if (k <= 3) {
                    // Rich 3-string unison chorus on lower partials
                    sigK = 0.50 * std::sin(phK)
                         + 0.27 * std::sin(phK * unisonBeat1 + 0.11 * kd)
                         + 0.23 * std::sin(phK * unisonBeat2 - 0.09 * kd);
                } else {
                    sigK = std::sin(phK + 0.19 * kd);
                }
                sum += baseAmp * partDecay * bloomMix * sigK;
            }

            // Warm felt-on-wood hammer thump (low-passed noise burst in first ~11ms)
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.88 + white * 0.12;
            const double hammerThump = breathLP * (0.14 + 0.18 * velocity) * std::exp(-t * 165.0);
            // Gentle soundboard warmth LPF so upper partials never sound synthetic/harsh
            const double sbCutoff = std::clamp(instFreq * (4.5 + 8.0 * velBright), 1100.0, 9600.0);
            const double tone = processSVFLow(sum * 0.56 + hammerThump, sbCutoff, 0.72);

            ++ageSamples;
            if (ageSamples > effMaxSamples || std::exp(-t * baseDecay) < 0.0005) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        // =========================================================================
        // 4. ELECTRIC PIANO (RHODES / TINE + WARM BELL BARK)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_ELECTRIC_PIANO) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0032);
            const double instFreq = freqHz * clampedRatio;
            phaseCont += kTwoPi * instFreq * invSr;
            vibPhase += kTwoPi * 3.8 * invSr;

            const double pitchRatio261 = std::clamp(instFreq / 261.63, 0.2, 6.0);
            const double baseDecay = 0.62 * std::pow(pitchRatio261, 0.45) * susDecayMult;
            const double eBody = std::exp(-t * baseDecay);
            const double eHarm2 = std::exp(-t * baseDecay * 2.1);
            const double eTine = std::exp(-t * (22.0 + 10.0 * pitchRatio261));

            // Warm Rhodes tone-bar body (fundamental + subtle velocity-driven bark on 2nd/3rd)
            const double bark = std::clamp((velocity - 0.35) * 1.4, 0.0, 1.0) * (0.55 + 0.55 * effBright);
            const double body = 0.88 * eBody * std::sin(phaseCont)
                + (0.20 + 0.22 * bark) * eHarm2 * std::sin(phaseCont * 2.0 + 0.08)
                + (0.06 + 0.14 * bark) * std::exp(-t * baseDecay * 3.8) * std::sin(phaseCont * 3.0);

            // Signature Rhodes steel tine strike (short glassy 3.5x & 6.75x bell overtone that vanishes quickly)
            const double nyq = sampleRate * 0.43;
            double tine = 0.0;
            if (instFreq * 3.5 < nyq) tine += 0.20 * (0.4 + 0.8 * velocity) * std::sin(phaseCont * 3.504);
            if (instFreq * 6.75 < nyq) tine += 0.09 * velocity * std::sin(phaseCont * 6.752);
            tine *= eTine * (0.55 + 0.65 * effBright);

            // Subtle warm stereo suitcase tremolo (gentle amplitude breathing)
            const double trem = 0.92 + 0.08 * std::sin(vibPhase);
            // Phase 1: Velocity-driven asymmetric Rhodes bark preamp nonlinearity
            const double raw = (body + tine) * 0.72 * trem;
            const double asymBias = 0.075 * bark;
            const double tone = (std::tanh(raw * (1.18 + 0.62 * bark) + asymBias) - std::tanh(asymBias)) * 0.88;

            ++ageSamples;
            if (ageSamples > effMaxSamples || eBody < 0.0005) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        // =========================================================================
        // 5. HARPSICHORD (8' + 4' Baroque Choir)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_HARPSICHORD) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0022);
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);
            vibPhase = std::fmod(vibPhase + kTwoPi * (instFreq * 2.0011) * invSr, kTwoPi);

            const double nyq = sampleRate * 0.44;
            const double pitchScale = std::pow(std::clamp(instFreq / 261.63, 0.25, 6.0), 0.42);
            const double bright = 0.55 + 0.45 * effBright;
            double sum = 0.0;
            const double hWeights[10] = { 0.46, 0.68, 0.52, 0.48, 0.34, 0.28, 0.20, 0.16, 0.11, 0.08 };
            for (int k = 1; k <= 10; ++k) {
                if (instFreq * k >= nyq) break;
                const double dec = std::exp(-t * (1.15 + 0.34 * k) * pitchScale * susDecayMult);
                sum += hWeights[k - 1] * (k > 2 ? bright : 1.0) * dec * std::sin(phase * k + 0.18 * k);
            }
            const double choir4 = (instFreq * 2.0 < nyq) ? (0.28 * std::exp(-t * 1.9 * pitchScale * susDecayMult) * std::sin(vibPhase)) : 0.0;
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.35 + white * 0.65;
            const double quill = (white - breathLP) * 0.22 * std::exp(-t * 220.0);
            const double tone = (sum + choir4) * 0.40 + quill;

            ++ageSamples;
            if (ageSamples > effMaxSamples || std::exp(-t * 1.15 * pitchScale * susDecayMult) < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        // =========================================================================
        // 6. CLAVICHORD (Brass-Tangent Intimate Keyboard)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_CLAVICHORD) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0035);
            const double bebung = 1.0 + 0.0065 * std::exp(-t * 16.0);
            const double instFreq = freqHz * clampedRatio * bebung;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double nyq = sampleRate * 0.44;
            const double pitchScale = std::pow(std::clamp(instFreq / 261.63, 0.25, 6.0), 0.40);
            const double bright = 0.45 + 0.55 * effBright;
            double sum = 0.0;
            const double w[7] = { 0.62, 0.52, 0.38, 0.24, 0.19, 0.13, 0.08 };
            for (int k = 1; k <= 7; ++k) {
                if (instFreq * k >= nyq) break;
                const double dec = std::exp(-t * (1.65 + 0.52 * k) * pitchScale * susDecayMult);
                sum += w[k - 1] * (k > 2 ? bright : 1.0) * dec * std::sin(phase * k + 0.25 * k);
            }
            const double tangentPing = 0.12 * std::exp(-t * 95.0) * std::sin(phase * 3.0);
            const double tone = sum * 0.46 + tangentPing;

            ++ageSamples;
            if (ageSamples > effMaxSamples || std::exp(-t * 1.65 * pitchScale * susDecayMult) < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        // =========================================================================
        // 7. ACOUSTIC UPRIGHT BASS (Woody Pizzicato — Zero Bell Chime!)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_ACOUSTIC_BASS) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0095);
            // Authentic heavy upright string pitch-drop on hard pizzicato (+9¢ -> 0¢ in 35ms)
            const double pluckBend = 1.0 + 0.0052 * velocity * std::exp(-t * 32.0);
            const double instFreq = freqHz * clampedRatio * pluckBend;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double nyq = sampleRate * 0.43;
            const double pitchScale = std::pow(std::clamp(instFreq / 65.41, 0.5, 5.0), 0.36);
            const double envBody = std::exp(-t * 0.96 * pitchScale * susDecayMult);

            // Rich band-limited warm plucked-string harmonic stack (pure integer harmonics, zero metallic beating!)
            double strSig = 0.0;
            const double hAmp[8] = { 1.00, 0.58, 0.30, 0.16, 0.09, 0.05, 0.025, 0.012 };
            for (int k = 1; k <= 8; ++k) {
                if (instFreq * k >= nyq) break;
                const double hDec = std::exp(-t * (0.96 + 0.52 * (k - 1)) * pitchScale * susDecayMult);
                strSig += hAmp[k - 1] * hDec * std::sin(phase * k);
            }

            // Soft woody finger-on-ebony thump + Helmholtz double-bass body resonance (A0 ~62 Hz, T1 ~115 Hz)
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.92 + white * 0.08;
            const double woodThump = breathLP * (0.26 + 0.16 * velocity) * std::exp(-t * 68.0);
            const double helmBody = (0.14 * std::sin(kTwoPi * 62.0 * t) * std::exp(-t * 16.0)
                                   + 0.09 * std::sin(kTwoPi * 115.0 * t) * std::exp(-t * 24.0)) * velocity;

            // Dynamic 2-pole SVF lowpass pluck sweep: opens to 340-600Hz on pluck, settles warm to 145-220Hz
            const double sweepEnv = std::exp(-t * 10.5);
            const double baseCut = std::clamp(instFreq * 2.55, 130.0, 285.0);
            const double peakCut = baseCut + (185.0 + 320.0 * effBright * velocity) * sweepEnv;
            const double filtered = processSVFLow(strSig * 0.68 + woodThump + helmBody, peakCut, 1.05);
            // Warm wooden-chamber soft saturation
            const double tone = std::tanh(filtered * 1.25) * 0.92;

            ++ageSamples;
            if (ageSamples > effMaxSamples || envBody < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        // =========================================================================
        // 8. ELECTRIC BASS (J/P Magnetic Pickup Comb + Warm Amp LPF Sweep)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_ELECTRIC_BASS) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.0042);
            // Tight string tension relaxation on attack (+6¢ -> 0¢)
            const double pluckBend = 1.0 + 0.0035 * velocity * std::exp(-t * 45.0);
            const double instFreq = freqHz * clampedRatio * pluckBend;
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double nyq = sampleRate * 0.43;
            const double pitchScale = std::pow(std::clamp(instFreq / 65.41, 0.5, 5.0), 0.30);
            const double envBody = std::exp(-t * 0.64 * pitchScale * susDecayMult);

            // Magnetic P/J pickup harmonic profile: sin(k * pi * pickupPos) creates authentic electric bass hollowness
            const double pickupPos = 0.19 + 0.06 * (1.0 - effBright);
            double strSig = 0.0;
            for (int k = 1; k <= 12; ++k) {
                if (instFreq * k >= nyq) break;
                const double kd = static_cast<double>(k);
                // Natural 1/k sawtooth string energy sculpted by magnetic pickup comb
                const double pickupWeight = 0.32 + 0.68 * std::abs(std::sin(3.14159265358979323846 * kd * pickupPos));
                const double baseW = (k == 1 ? 1.15 : (1.0 / std::pow(kd, 0.92))) * pickupWeight;
                const double hDec = std::exp(-t * (0.64 + 0.36 * (kd - 1.0)) * pitchScale * susDecayMult);
                strSig += baseW * hDec * std::sin(phase * kd);
            }

            // Crisp finger/pick attack transient + P/J inductive pickup warm low-mid punch (zero bell sine!)
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.74 + white * 0.26;
            const double stringClick = breathLP * (0.11 + 0.20 * effBright * velocity) * std::exp(-t * 95.0);

            // Authentic P/J electric bass amp + inductive pickup resonance settling into tight sub-fundamental
            const double sweepEnv = std::exp(-t * (8.5 - 1.8 * effBright));
            const double baseCut = std::clamp(instFreq * (2.75 + 1.85 * effBright), 180.0, 490.0);
            const double peakCut = baseCut + (360.0 + 1280.0 * effBright * velocity) * sweepEnv;
            const double filtered = processSVFLow(strSig * 0.62 + stringClick, peakCut, 1.22 + 0.38 * effBright);
            // Warm analog tube bass preamp drive (subtle even-harmonic warmth)
            const double asym = 0.045 * velocity;
            const double tone = (std::tanh(filtered * (1.30 + 0.24 * effBright) + asym) - std::tanh(asym)) * 0.90;

            ++ageSamples;
            if (ageSamples > effMaxSamples || envBody < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        // =========================================================================
        // 9. FRETLESS BASS (Singing 'Mwah' Resonant Formant + Warm Vibrato)
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_FRETLESS_BASS) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.013);
            const double settle = 1.0 - 0.0036 * std::exp(-t * 16.0);
            vibPhase += kTwoPi * 4.4 * invSr;
            const double vibDepth = std::clamp((t - 0.24) * 0.85, 0.0, 1.0) * 0.0035;
            const double instFreq = freqHz * clampedRatio * settle * (1.0 + std::sin(vibPhase) * vibDepth);
            phase = std::fmod(phase + kTwoPi * instFreq * invSr, kTwoPi);

            const double nyq = sampleRate * 0.43;
            const double pitchScale = std::pow(std::clamp(instFreq / 65.41, 0.5, 5.0), 0.28);
            const double envBody = std::exp(-t * 0.58 * pitchScale * susDecayMult);

            // Singing fretless bloom peaking around 65–240ms
            const double mwahEnv = (1.0 - std::exp(-t * 15.0)) * std::exp(-t * 2.4);
            double strSig = 0.0;
            for (int k = 1; k <= 9; ++k) {
                if (instFreq * k >= nyq) break;
                const double kd = static_cast<double>(k);
                const double baseW = (k == 1) ? 1.10 : (0.95 / std::pow(kd, 1.05));
                const double hDec = std::exp(-t * (0.58 + 0.30 * (kd - 1.0)) * pitchScale * susDecayMult);
                strSig += baseW * hDec * std::sin(phase * kd);
            }

            // Phase 1: Resonant SVF 'mwah' vocal formant sweep + subtle ebony fingerboard micro-buzz
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.86 + white * 0.14;
            const double fingerboardBuzz = breathLP * mwahEnv * (0.045 + 0.055 * velocity) * std::abs(std::sin(phase));
            const double mwahCut = std::clamp(instFreq * (2.55 + 2.45 * mwahEnv) + 185.0 * effBright, 210.0, 1020.0);
            const double qRes = 1.50 + 1.25 * mwahEnv;
            const double filtered = processSVFLow(strSig * 0.60 + fingerboardBuzz, mwahCut, qRes);
            const double tone = std::tanh(filtered * 1.24) * 0.90;

            ++ageSamples;
            if (ageSamples > effMaxSamples || envBody < 0.0006) active = false;
            return static_cast<float>(tone * attack * velocity * gain * exprGain);
        }

        // =========================================================================
        // 10. PIPE ORGAN, CELESTA, HARMONIUM, MODAL VOICE
        // =========================================================================
        if (timbreMode == SAYR_TIMBRE_PIPE_ORGAN) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.028);
            const double sustainDecay = std::exp(-std::max(0.0, t - 0.95) * std::max(0.10, (0.78 - exprPressure * 0.30) * susDecayMult));
            const double env = attack * sustainDecay;
            const double instFreq = freqHz * clampedRatio;
            phase = std::fmod(phase + kTwoPi * (instFreq * 0.5) * invSr, kTwoPi);

            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double white = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            breathLP = breathLP * 0.68 + white * 0.32;
            const double chiff = breathLP * (0.14 + 0.10 * effBright) * std::exp(-t * 32.0);
            // Phase 1: Subtle mechanical pallet/key-click impulse (< 6ms)
            const double keyClick = (white - breathLP) * 0.075 * std::exp(-t * 260.0);

            const double bright = 0.40 + 0.60 * effBright;
            const double rank16 = 0.30 * std::sin(phase);
            const double rank8  = 0.56 * std::sin(phase * 2.0);
            const double rank4  = (0.34 + 0.12 * bright) * std::sin(phase * 4.0);
            const double rankNazard = (0.20 * bright) * std::sin(phase * 6.0);
            const double rank2  = (0.18 * bright) * std::sin(phase * 8.0);
            const double rankTierce = (0.10 * bright) * std::sin(phase * 10.0);
            const double tone = (rank16 + rank8 + rank4 + rankNazard + rank2 + rankTierce) * 0.58 + chiff + keyClick;

            ++ageSamples;
            if (ageSamples > effMaxSamples || sustainDecay < 0.0005) active = false;
            return static_cast<float>(tone * env * velocity * gain * exprGain);
        }

        if (timbreMode == SAYR_TIMBRE_CELESTA) {
            const double t = static_cast<double>(ageSamples) * invSr;
            const double attack = std::min(1.0, t / 0.003);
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

        // =========================================================================
        // 11. KARPLUS-STRONG PLUCKED STRINGS (Oud, Steel/Nylon/Electric Guitar, Qanun, etc.)
        // =========================================================================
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
        // Phase 1: 1st-order allpass dispersion filter for steel vs nylon string stiffness
        double loopSample = lpState;
        if (dispCoeff > 0.001) {
            const double apOut = dispCoeff * (loopSample - dispY1) + dispX1;
            dispX1 = loopSample;
            dispY1 = apOut;
            loopSample = apOut;
        }
        buf[writeIdx] = static_cast<float>(loopSample * effFeedback);

        double outSample = static_cast<double>(delayed);

        if (timbreMode == SAYR_TIMBRE_ELECTRIC_GUITAR) {
            // Phase 1: Dual magnetic pickup comb (neck/bridge blend) + asymmetric tube preamp + 12" open-back cab LPF
            double puPos1 = readPos + effDelay * (0.19 + 0.08 * (1.0 - effBright));
            while (puPos1 >= static_cast<double>(bufLen)) puPos1 -= static_cast<double>(bufLen);
            double puPos2 = readPos + effDelay * 0.31;
            while (puPos2 >= static_cast<double>(bufLen)) puPos2 -= static_cast<double>(bufLen);
            const double pickupSig = 0.72 * outSample - 0.20 * static_cast<double>(buf[static_cast<int>(puPos1) % bufLen]) - 0.08 * static_cast<double>(buf[static_cast<int>(puPos2) % bufLen]);
            const double cabCut = 2450.0 + 1750.0 * effBright;
            const double preCab = processSVFLow(pickupSig, cabCut, 0.88);
            const double asym = 0.05 * velocity;
            outSample = (std::tanh(preCab * (1.45 + 0.30 * effBright) + asym) - std::tanh(asym)) * 0.86;
        } else if (timbreMode == SAYR_TIMBRE_NYLON_GUITAR) {
            // Classical cedar/nylon warmth: smooth gentle upper-treble roll-off, zero Oud metallic/plate edge
            const double nylonCut = 1850.0 + 1350.0 * effBright;
            outSample = processSVFLow(outSample, nylonCut, 0.72) * 1.08;
        } else if (timbreMode == SAYR_TIMBRE_GUITAR) {
            // Steel-string acoustic shimmer: crisp top-end brilliance + balanced dreadnought clarity
            const double t = static_cast<double>(ageSamples) * invSr;
            phase = std::fmod(phase + kTwoPi * (freqHz * clampedRatio) * invSr, kTwoPi);
            const double steelShimmer = std::exp(-t * 3.4 * susDecayMult) * (0.06 + 0.08 * effBright) * velocity;
            outSample = outSample * 0.94 + steelShimmer * (std::sin(phase * 2.0) + 0.45 * std::sin(phase * 3.0));
        } else if (timbreMode == SAYR_TIMBRE_QANUN || timbreMode == SAYR_TIMBRE_SANTUR) {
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

        // Advance write index after pickup tap
        ++writeIdx;
        if (writeIdx >= bufLen) writeIdx = 0;

        // Oud / Eastern lute soundboard thump (explicitly excluded from Guitars!)
        if (ageSamples < static_cast<int>(sampleRate * 0.025) && (
            timbreMode == SAYR_TIMBRE_OUD ||
            timbreMode == SAYR_TIMBRE_TAR || timbreMode == SAYR_TIMBRE_SAROD ||
            timbreMode == SAYR_TIMBRE_SETAR || timbreMode == SAYR_TIMBRE_BAGLAMA ||
            timbreMode == SAYR_TIMBRE_TANBUR)) {
            const double tThump = static_cast<double>(ageSamples) * invSr;
            const double thumpFreq = (timbreMode == SAYR_TIMBRE_OUD) ? 122.0 : 152.0;
            outSample += std::sin(kTwoPi * thumpFreq * tThump) * std::exp(-tThump * 140.0) * 0.085 * velocity;
        }

        ++ageSamples;
        if (ageSamples > effMaxSamples) active = false;
        return static_cast<float>(outSample * gain);
    }
};


} // namespace
