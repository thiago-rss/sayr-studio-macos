// SayrStringWaveguide.hpp — Physical waveguide, Karplus-Strong, bowed/wind/keyboard voice synthesis.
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
        // Remove random DC bias from initial Karplus-Strong noise burst so delay line stays zero-mean
        double dcSum = 0.0;
        for (int i = 0; i < bufLen; ++i) dcSum += static_cast<double>(buf[i]);
        const float dcMean = static_cast<float>(dcSum / static_cast<double>(std::max(1, bufLen)));
        for (int i = 0; i < bufLen; ++i) buf[i] -= dcMean;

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


} // namespace
