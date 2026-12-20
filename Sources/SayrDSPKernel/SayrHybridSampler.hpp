// SayrHybridSampler.hpp — Zero-allocation RT-safe hybrid multi-sample layer with 4-point Cubic Hermite microtonal pitch interpolation.
#pragma once

#include "SayrDSPCommon.hpp"

namespace {

constexpr int kMaxSampleZones = 16;
constexpr int kMaxSampleVoices = 12;
constexpr int32_t kMaxZoneSamples = 48000 * 8; // up to 8 seconds mono PCM per zone

struct HybridSampleZone {
    bool inUse = false;
    int32_t timbreId = SAYR_TIMBRE_OUD;
    double rootFreqHz = 261.63;
    double minFreqHz = 20.0;
    double maxFreqHz = 4000.0;
    double minVel = 0.0;
    double maxVel = 1.0;
    double blendMix = 0.72; // 0 = pure physics, 1 = pure sample (default blends with sympathetic/IR body)
    double sourceSampleRate = 48000.0;
    std::vector<float> pcm;
};

struct HybridSampleVoice {
    bool active = false;
    bool released = false;
    bool sustainLatched = false;
    int zoneIndex = -1;
    int32_t timbreId = 0;
    double targetFreqHz = 261.63;
    double pos = 0.0;
    double baseStep = 1.0;
    double vel = 0.8;
    double blendMix = 0.72;
    double releaseGain = 1.0;
    int ageSamples = 0;
    float panL = 0.707f;
    float panR = 0.707f;
};

struct SayrHybridSampler {
    std::array<HybridSampleZone, kMaxSampleZones> zones{};
    std::array<HybridSampleVoice, kMaxSampleVoices> voices{};
    int nextVoice = 0;
    // Lock-free write barrier: non-RT sets updating=true while mutating zones; RT skips sample layer if true.
    std::atomic<bool> zonesUpdating{false};
    std::atomic<int32_t> activeZoneCount{0};

    void clearZones(int32_t timbreId) {
        zonesUpdating.store(true, std::memory_order_release);
        for (auto& v : voices) {
            if (timbreId < 0 || v.timbreId == timbreId) {
                v.active = false;
            }
        }
        int32_t count = 0;
        for (auto& z : zones) {
            if (z.inUse && (timbreId < 0 || z.timbreId == timbreId)) {
                z.inUse = false;
                z.pcm.clear();
            }
            if (z.inUse) ++count;
        }
        activeZoneCount.store(count, std::memory_order_release);
        zonesUpdating.store(false, std::memory_order_release);
    }

    int32_t loadZone(int32_t timbreId, double rootFreqHz, double minFreqHz, double maxFreqHz,
                     double minVel, double maxVel, double blendMix,
                     const float* samples, int32_t sampleCount, double sourceSr) {
        if (!samples || sampleCount < 64 || !std::isfinite(rootFreqHz) || rootFreqHz < 20.0 || rootFreqHz > 8000.0) {
            return -1;
        }
        const int32_t clampedCount = std::min<int32_t>(sampleCount, kMaxZoneSamples);
        const double safeSr = (std::isfinite(sourceSr) && sourceSr >= 8000.0) ? std::clamp(sourceSr, 8000.0, 192000.0) : 48000.0;

        zonesUpdating.store(true, std::memory_order_release);
        int slot = -1;
        for (int i = 0; i < kMaxSampleZones; ++i) {
            if (!zones[i].inUse) {
                slot = i;
                break;
            }
        }
        if (slot < 0) {
            zonesUpdating.store(false, std::memory_order_release);
            return -1;
        }

        auto& z = zones[slot];
        z.timbreId = std::clamp(timbreId, 0, 27);
        z.rootFreqHz = rootFreqHz;
        z.minFreqHz = std::isfinite(minFreqHz) ? std::max(16.0, minFreqHz) : 20.0;
        z.maxFreqHz = std::isfinite(maxFreqHz) ? std::max(z.minFreqHz + 1.0, maxFreqHz) : 4000.0;
        z.minVel = std::isfinite(minVel) ? std::clamp(minVel, 0.0, 1.0) : 0.0;
        z.maxVel = std::isfinite(maxVel) ? std::clamp(maxVel, z.minVel, 1.0) : 1.0;
        z.blendMix = std::isfinite(blendMix) ? std::clamp(blendMix, 0.0, 1.0) : 0.72;
        z.sourceSampleRate = safeSr;
        z.pcm.resize(static_cast<size_t>(clampedCount));
        for (int32_t i = 0; i < clampedCount; ++i) {
            const float s = samples[i];
            z.pcm[static_cast<size_t>(i)] = std::isfinite(s) ? std::clamp(s, -1.0f, 1.0f) : 0.0f;
        }
        z.inUse = true;

        int32_t count = 0;
        for (const auto& item : zones) {
            if (item.inUse) ++count;
        }
        activeZoneCount.store(count, std::memory_order_release);
        zonesUpdating.store(false, std::memory_order_release);
        return slot;
    }

    int32_t zoneCountForTimbre(int32_t timbreId) const {
        if (zonesUpdating.load(std::memory_order_acquire)) return 0;
        int32_t count = 0;
        for (const auto& z : zones) {
            if (z.inUse && (timbreId < 0 || z.timbreId == timbreId)) ++count;
        }
        return count;
    }

    // Returns physical layer scale [0.0..1.0] so caller can seamlessly crossfade physics with matched PCM zone.
    double triggerIfMatched(int32_t timbreId, double freqHz, double vel, double engineSr, double pan) {
        if (activeZoneCount.load(std::memory_order_acquire) <= 0) return 1.0;
        if (zonesUpdating.load(std::memory_order_acquire)) return 1.0;

        int bestIdx = -1;
        double bestCentDist = 1e9;
        for (int i = 0; i < kMaxSampleZones; ++i) {
            const auto& z = zones[i];
            if (!z.inUse || z.timbreId != timbreId || z.pcm.size() < 64) continue;
            if (freqHz < z.minFreqHz || freqHz > z.maxFreqHz) continue;
            if (vel < z.minVel - 1e-4 || vel > z.maxVel + 1e-4) continue;
            const double centDist = std::abs(1200.0 * std::log2(freqHz / z.rootFreqHz));
            // Allow up to ±180¢ transposition for artifact-free 24-TET/53-TET microtuning
            if (centDist <= 180.0 && centDist < bestCentDist) {
                bestCentDist = centDist;
                bestIdx = i;
            }
        }
        if (bestIdx < 0) return 1.0;

        const auto& z = zones[bestIdx];
        auto& v = voices[nextVoice];
        nextVoice = (nextVoice + 1) % kMaxSampleVoices;

        v.active = true;
        v.released = false;
        v.sustainLatched = false;
        v.zoneIndex = bestIdx;
        v.timbreId = timbreId;
        v.targetFreqHz = freqHz;
        v.pos = 0.0;
        v.baseStep = (freqHz / z.rootFreqHz) * (z.sourceSampleRate / std::max(8000.0, engineSr));
        v.vel = std::clamp(vel, 0.05, 1.0);
        v.blendMix = z.blendMix;
        v.releaseGain = 1.0;
        v.ageSamples = 0;
        const double p = std::clamp(pan, -0.75, 0.75);
        const double angle = (p + 1.0) * 0.25 * 3.14159265358979323846;
        v.panL = static_cast<float>(std::cos(angle));
        v.panR = static_cast<float>(std::sin(angle));

        return std::clamp(1.0 - z.blendMix * 0.85, 0.15, 1.0);
    }

    void noteOff(double targetFreqHz, bool sustainPedal) {
        for (auto& v : voices) {
            if (v.active && !v.released) {
                const double relDiff = std::abs(v.targetFreqHz - targetFreqHz) / std::max(20.0, targetFreqHz);
                if (relDiff < 0.015) {
                    if (sustainPedal) v.sustainLatched = true;
                    else v.released = true;
                }
            }
        }
    }

    void releaseSustainLatched() {
        for (auto& v : voices) {
            if (v.active && v.sustainLatched) {
                v.released = true;
                v.sustainLatched = false;
            }
        }
    }

    void panic() {
        for (auto& v : voices) v.active = false;
    }

    static inline float hermite4(float ym1, float y0, float y1, float y2, float t) {
        const float c0 = y0;
        const float c1 = 0.5f * (y1 - ym1);
        const float c2 = ym1 - 2.5f * y0 + 2.0f * y1 - 0.5f * y2;
        const float c3 = 0.5f * (y2 - ym1) + 1.5f * (y0 - y1);
        return ((c3 * t + c2) * t + c1) * t + c0;
    }

    inline void renderSample(double pitchRatio, double engineSr, bool sustainHeld, float& outMono, float& outDiff) {
        if (activeZoneCount.load(std::memory_order_acquire) <= 0) return;
        if (zonesUpdating.load(std::memory_order_acquire)) return;

        const double clampedRatio = std::clamp(pitchRatio, 0.5, 2.0);
        const double relCoeff = std::exp(-1.0 / std::max(64.0, engineSr * 0.18));

        for (auto& v : voices) {
            if (!v.active || v.zoneIndex < 0 || v.zoneIndex >= kMaxSampleZones) continue;
            const auto& z = zones[v.zoneIndex];
            if (!z.inUse || z.pcm.size() < 4) {
                v.active = false;
                continue;
            }
            if (v.released && !sustainHeld) {
                v.releaseGain *= relCoeff;
                if (v.releaseGain < 0.0005) {
                    v.active = false;
                    continue;
                }
            }

            const size_t len = z.pcm.size();
            const int idx = static_cast<int>(v.pos);
            if (idx < 0 || static_cast<size_t>(idx) >= len - 2) {
                v.active = false;
                continue;
            }
            const float frac = static_cast<float>(v.pos - static_cast<double>(idx));
            const float ym1 = z.pcm[static_cast<size_t>(std::max(0, idx - 1))];
            const float y0  = z.pcm[static_cast<size_t>(idx)];
            const float y1  = z.pcm[static_cast<size_t>(std::min<size_t>(len - 1, static_cast<size_t>(idx + 1)))];
            const float y2  = z.pcm[static_cast<size_t>(std::min<size_t>(len - 1, static_cast<size_t>(idx + 2)))];

            // Gentle 2ms click-free fade-in + 12ms end-of-sample fade-out
            const double fadeIn = std::min(1.0, static_cast<double>(v.ageSamples) / std::max(16.0, engineSr * 0.002));
            const double remain = static_cast<double>(len - 2) - v.pos;
            const double fadeOut = std::clamp(remain / std::max(32.0, engineSr * 0.012), 0.0, 1.0);

            const float interp = hermite4(ym1, y0, y1, y2, frac);
            const float s = static_cast<float>(interp * v.vel * v.blendMix * v.releaseGain * fadeIn * fadeOut * 0.65);
            const float l = s * v.panL;
            const float r = s * v.panR;
            outMono += 0.5f * (l + r);
            outDiff += 0.5f * (l - r);

            v.pos += v.baseStep * clampedRatio;
            ++v.ageSamples;
        }
    }
};

} // namespace
