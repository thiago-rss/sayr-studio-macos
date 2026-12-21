// SayrFXPhase9.hpp — Phase 9C: Organic Micro-Realism Transients & Mic/Preamp Modeling Stage (100% RT-safe, zero heap allocation).
#pragma once

#include <algorithm>
#include <cmath>
#include <cstdint>

namespace {

struct Phase9Biquad {
    double b0 = 1.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0;
    double z1 = 0.0, z2 = 0.0;

    void reset() { z1 = 0.0; z2 = 0.0; }

    void setBypass() {
        b0 = 1.0; b1 = 0.0; b2 = 0.0; a1 = 0.0; a2 = 0.0;
    }

    void configureBandpass(double freqHz, double q, double sr) {
        const double f = std::clamp(freqHz, 30.0, sr * 0.45);
        const double w0 = 6.28318530717958647692 * f / sr;
        const double cosW = std::cos(w0);
        const double alpha = std::sin(w0) / (2.0 * std::max(0.25, q));
        const double a0 = 1.0 + alpha;
        b0 = alpha / a0;
        b1 = 0.0;
        b2 = -alpha / a0;
        a1 = (-2.0 * cosW) / a0;
        a2 = (1.0 - alpha) / a0;
    }

    void configureLowShelf(double freqHz, double gainDb, double sr) {
        if (std::abs(gainDb) < 0.01) { setBypass(); return; }
        const double f = std::clamp(freqHz, 30.0, sr * 0.45);
        const double A = std::pow(10.0, gainDb / 40.0);
        const double w0 = 6.28318530717958647692 * f / sr;
        const double cosW = std::cos(w0);
        const double sinW = std::sin(w0);
        const double sq = 2.0 * std::sqrt(A) * sinW * 0.7071067811865475;
        const double a0 = (A + 1.0) + (A - 1.0) * cosW + sq;
        b0 = (A * ((A + 1.0) - (A - 1.0) * cosW + sq)) / a0;
        b1 = (2.0 * A * ((A - 1.0) - (A + 1.0) * cosW)) / a0;
        b2 = (A * ((A + 1.0) - (A - 1.0) * cosW - sq)) / a0;
        a1 = (-2.0 * ((A - 1.0) + (A + 1.0) * cosW)) / a0;
        a2 = ((A + 1.0) + (A - 1.0) * cosW - sq) / a0;
    }

    void configureHighShelf(double freqHz, double gainDb, double sr) {
        if (std::abs(gainDb) < 0.01) { setBypass(); return; }
        const double f = std::clamp(freqHz, 120.0, sr * 0.45);
        const double A = std::pow(10.0, gainDb / 40.0);
        const double w0 = 6.28318530717958647692 * f / sr;
        const double cosW = std::cos(w0);
        const double sinW = std::sin(w0);
        const double sq = 2.0 * std::sqrt(A) * sinW * 0.7071067811865475;
        const double a0 = (A + 1.0) - (A - 1.0) * cosW + sq;
        b0 = (A * ((A + 1.0) + (A - 1.0) * cosW + sq)) / a0;
        b1 = (-2.0 * A * ((A - 1.0) + (A + 1.0) * cosW)) / a0;
        b2 = (A * ((A + 1.0) + (A - 1.0) * cosW - sq)) / a0;
        a1 = (2.0 * ((A - 1.0) - (A + 1.0) * cosW)) / a0;
        a2 = ((A + 1.0) - (A - 1.0) * cosW - sq) / a0;
    }

    void configurePeaking(double freqHz, double q, double gainDb, double sr) {
        if (std::abs(gainDb) < 0.01) { setBypass(); return; }
        const double f = std::clamp(freqHz, 40.0, sr * 0.45);
        const double A = std::pow(10.0, gainDb / 40.0);
        const double w0 = 6.28318530717958647692 * f / sr;
        const double cosW = std::cos(w0);
        const double alpha = std::sin(w0) / (2.0 * std::max(0.25, q));
        const double a0 = 1.0 + alpha / A;
        b0 = (1.0 + alpha * A) / a0;
        b1 = (-2.0 * cosW) / a0;
        b2 = (1.0 - alpha * A) / a0;
        a1 = (-2.0 * cosW) / a0;
        a2 = (1.0 - alpha / A) / a0;
    }

    inline double process(double x) {
        const double y = b0 * x + z1;
        z1 = b1 * x - a1 * y + z2;
        z2 = b2 * x - a2 * y;
        return y;
    }
};

/// Phase 9C-1: Family-aware organic performance micro-transients (fret/fingerboard slide, key-off damper thump, breath chiff).
struct SayrMicroRealismEngine {
    double sampleRate = 48000.0;
    double amount = 0.0;
    double fretNoise = 0.45;
    double keyRelease = 0.40;
    double breathNoise = 0.45;

    double fretEnv = 0.0;
    double keyEnv = 0.0;
    double keyPhase = 0.0;
    double breathEnv = 0.0;

    Phase9Biquad fretFilter;
    Phase9Biquad breathFilter;

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        fretFilter.configureBandpass(2150.0, 2.6, sampleRate);
        breathFilter.configureBandpass(1680.0, 1.8, sampleRate);
        reset();
    }

    void reset() {
        fretEnv = 0.0;
        keyEnv = 0.0;
        keyPhase = 0.0;
        breathEnv = 0.0;
        fretFilter.reset();
        breathFilter.reset();
    }

    static bool isWindFamily(int32_t t) {
        return t == SAYR_TIMBRE_NEY || t == SAYR_TIMBRE_PERSIAN_NEY ||
               t == SAYR_TIMBRE_DUDUK || t == SAYR_TIMBRE_MODAL_VOICE ||
               t == SAYR_TIMBRE_PIPE_ORGAN || t == SAYR_TIMBRE_HARMONIUM;
    }

    static bool isKeyboardFamily(int32_t t) {
        return t == SAYR_TIMBRE_CONCERT_PIANO || t == SAYR_TIMBRE_HARPSICHORD ||
               t == SAYR_TIMBRE_CLAVICHORD || t == SAYR_TIMBRE_CELESTA ||
               t == SAYR_TIMBRE_ELECTRIC_PIANO;
    }

    void onNoteOn(int32_t timbreId, double velocity, double freqHz) {
        if (amount <= 0.002) return;
        const double v = std::clamp(velocity, 0.1, 1.0);
        if (isWindFamily(timbreId)) {
            breathEnv = std::max(breathEnv, v * breathNoise * amount * 0.24);
        } else if (isKeyboardFamily(timbreId)) {
            keyEnv = std::max(keyEnv, v * keyRelease * amount * 0.16);
        } else {
            // Plucked/bowed string fret/fingerboard micro-slide
            const double pitchScale = std::clamp(freqHz / 260.0, 0.7, 1.5);
            fretFilter.configureBandpass(1750.0 * pitchScale, 2.4, sampleRate);
            fretEnv = std::max(fretEnv, v * fretNoise * amount * 0.20);
        }
    }

    void onNoteOff(int32_t timbreId) {
        if (amount <= 0.002) return;
        if (isKeyboardFamily(timbreId)) {
            keyEnv = std::max(keyEnv, keyRelease * amount * 0.22);
        } else if (!isWindFamily(timbreId)) {
            fretEnv = std::max(fretEnv, fretNoise * amount * 0.09);
        }
    }

    inline double processSample(uint64_t& rng) {
        if (fretEnv < 1e-5 && keyEnv < 1e-5 && breathEnv < 1e-5) return 0.0;
        rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
        const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
        double out = 0.0;
        if (fretEnv >= 1e-5) {
            out += fretFilter.process(noise) * fretEnv;
            fretEnv *= std::exp(-1.0 / (sampleRate * 0.022));
        }
        if (breathEnv >= 1e-5) {
            out += breathFilter.process(noise) * breathEnv;
            breathEnv *= std::exp(-1.0 / (sampleRate * 0.042));
        }
        if (keyEnv >= 1e-5) {
            keyPhase = std::fmod(keyPhase + 6.28318530717958647692 * 165.0 / sampleRate, 6.28318530717958647692);
            const double thump = std::sin(keyPhase) * 0.65 + noise * 0.18;
            out += thump * keyEnv;
            keyEnv *= std::exp(-1.0 / (sampleRate * 0.018));
        }
        return out;
    }
};

/// Phase 9C-2: Studio Microphone & Preamp Modeling Stage (0=Flat, 1=Condenser LDC, 2=Warm Ribbon, 3=Piezo, 4=Tube Preamp).
struct SayrMicPreampStage {
    double sampleRate = 48000.0;
    int32_t profileId = 0;
    double drive = 0.0;
    double color = 0.5;

    Phase9Biquad lowL, midL, highL;
    Phase9Biquad lowR, midR, highR;

    void configure(double sr) {
        sampleRate = (sr >= 8000.0) ? sr : 48000.0;
        updateFilters();
        reset();
    }

    void reset() {
        lowL.reset(); midL.reset(); highL.reset();
        lowR.reset(); midR.reset(); highR.reset();
    }

    void setParams(int32_t profile, double drv, double col) {
        profileId = std::clamp(profile, 0, 4);
        drive = std::clamp(drv, 0.0, 1.0);
        color = std::clamp(col, 0.0, 1.0);
        updateFilters();
    }

    void updateFilters() {
        const double c = 0.4 + color * 0.8; // 0.4x .. 1.2x EQ depth
        switch (profileId) {
            case 1: // Condenser LDC (open air + silky low-end)
                lowL.configureLowShelf(125.0, 1.2 * c, sampleRate);
                lowR.configureLowShelf(125.0, 1.2 * c, sampleRate);
                midL.configurePeaking(1400.0, 1.0, 0.6 * c, sampleRate);
                midR.configurePeaking(1400.0, 1.0, 0.6 * c, sampleRate);
                highL.configureHighShelf(4800.0, 2.4 * c, sampleRate);
                highR.configureHighShelf(4800.0, 2.4 * c, sampleRate);
                break;
            case 2: // Warm Ribbon (proximity warmth + smooth top roll-off)
                lowL.configureLowShelf(165.0, 2.8 * c, sampleRate);
                lowR.configureLowShelf(165.0, 2.8 * c, sampleRate);
                midL.configurePeaking(680.0, 0.9, 1.0 * c, sampleRate);
                midR.configurePeaking(680.0, 0.9, 1.0 * c, sampleRate);
                highL.configureHighShelf(5400.0, -3.6 * c, sampleRate);
                highR.configureHighShelf(5400.0, -3.6 * c, sampleRate);
                break;
            case 3: // Oud/Guitar Piezo (tight low cut + crisp attack presence)
                lowL.configureLowShelf(110.0, -2.4 * c, sampleRate);
                lowR.configureLowShelf(110.0, -2.4 * c, sampleRate);
                midL.configurePeaking(2950.0, 1.4, 3.2 * c, sampleRate);
                midR.configurePeaking(2950.0, 1.4, 3.2 * c, sampleRate);
                highL.configureHighShelf(7200.0, 1.2 * c, sampleRate);
                highR.configureHighShelf(7200.0, 1.2 * c, sampleRate);
                break;
            case 4: // Vintage Tube Preamp (harmonic weight + warm mids + gentle sheen)
                lowL.configureLowShelf(140.0, 1.8 * c, sampleRate);
                lowR.configureLowShelf(140.0, 1.8 * c, sampleRate);
                midL.configurePeaking(420.0, 0.85, 1.6 * c, sampleRate);
                midR.configurePeaking(420.0, 0.85, 1.6 * c, sampleRate);
                highL.configureHighShelf(6400.0, 1.0 * c, sampleRate);
                highR.configureHighShelf(6400.0, 1.0 * c, sampleRate);
                break;
            default: // 0: Flat / Bypass
                lowL.setBypass(); midL.setBypass(); highL.setBypass();
                lowR.setBypass(); midR.setBypass(); highR.setBypass();
                break;
        }
    }

    inline void processStereo(double inL, double inR, double& outL, double& outR) {
        if (profileId == 0 && drive <= 0.002) {
            outL = inL;
            outR = inR;
            return;
        }
        double l = highL.process(midL.process(lowL.process(inL)));
        double r = highR.process(midR.process(lowR.process(inR)));

        const double baseDrive = (profileId == 4) ? (0.28 + drive * 0.72)
                               : (profileId == 2) ? (0.14 + drive * 0.55)
                               : drive;
        if (baseDrive > 0.004) {
            const double gain = 1.0 + baseDrive * 2.8;
            const double bias = (profileId == 4 ? 0.08 : 0.03) * baseDrive;
            const double biasOffset = std::tanh(bias);
            const double comp = 1.0 / (1.0 + baseDrive * 0.52);
            l = (std::tanh(l * gain + bias) - biasOffset) * comp;
            r = (std::tanh(r * gain + bias) - biasOffset) * comp;
        }
        outL = l;
        outR = r;
    }
};

} // namespace
