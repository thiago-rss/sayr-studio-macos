// SayrMicRing.hpp — Lock-free SPSC microphone ring buffer and C ABI.
#pragma once

// MARK: - Lock-Free SPSC Microphone Ring Buffer + Real-Time Energy-Flux Onset Detector

struct SayrMicRing {
    static constexpr uint32_t kRingSize = 4096;
    static constexpr uint32_t kRingMask = kRingSize - 1;
    static constexpr int32_t kWindowSize = 1536;
    static constexpr int32_t kHopSize = 512;

    std::array<float, kRingSize> buffer{};
    std::atomic<uint32_t> writeHead{0};
    std::atomic<uint32_t> totalWritten{0};
    std::atomic<int32_t> samplesSinceHop{0};
    std::atomic<double> sampleRate{48000.0};
    std::atomic<double> hpfCutoffHz{75.0};
    std::atomic<int32_t> hpfEnabled{1};
    std::atomic<int32_t> channelMode{0}; // 0=monoCh1, 1=monoCh2, 2=stereoSum
    std::atomic<uint32_t> configGeneration{0};
    uint32_t appliedGeneration{0};

    // RT-thread-only 2nd-order Butterworth HPF state
    double b0{1.0}, b1{0.0}, b2{0.0}, a1{0.0}, a2{0.0};
    double z1{0.0}, z2{0.0};

    // RT-thread-only onset envelope tracker
    double fastEnv{0.0};
    double slowEnv{0.0};
    int32_t onsetCooldownSamples{0};
    std::atomic<float> latestOnsetStrength{0.0f};
    std::atomic<int32_t> onsetFlag{0};

    void reconfigureHPF(double sr, double cutoff) {
        const double safeSr = std::max(8000.0, sr);
        const double fc = std::clamp(cutoff, 20.0, safeSr * 0.42);
        const double w0 = 2.0 * 3.14159265358979323846 * fc / safeSr;
        const double cosW0 = std::cos(w0);
        const double sinW0 = std::sin(w0);
        const double alpha = sinW0 / 1.4142135623730951;
        const double a0 = 1.0 + alpha;
        b0 = ((1.0 + cosW0) * 0.5) / a0;
        b1 = -(1.0 + cosW0) / a0;
        b2 = ((1.0 + cosW0) * 0.5) / a0;
        a1 = (-2.0 * cosW0) / a0;
        a2 = (1.0 - alpha) / a0;
    }

    SayrMicRing() {
        reconfigureHPF(48000.0, 75.0);
    }
};

extern "C" {

SayrMicRing* sayr_mic_ring_create(void) {
    return new SayrMicRing();
}

void sayr_mic_ring_destroy(SayrMicRing* ring) {
    delete ring;
}

void sayr_mic_ring_reset(SayrMicRing* ring, double sampleRate, double hpfCutoffHz, int32_t hpfEnabled, int32_t channelMode) {
    if (!ring) return;
    ring->buffer.fill(0.0f);
    ring->writeHead.store(0, std::memory_order_release);
    ring->totalWritten.store(0, std::memory_order_release);
    ring->samplesSinceHop.store(0, std::memory_order_release);
    ring->sampleRate.store(sampleRate > 8000.0 ? sampleRate : 48000.0, std::memory_order_relaxed);
    ring->hpfCutoffHz.store(hpfCutoffHz, std::memory_order_relaxed);
    ring->hpfEnabled.store(hpfEnabled, std::memory_order_relaxed);
    ring->channelMode.store(channelMode, std::memory_order_relaxed);
    ring->z1 = 0.0;
    ring->z2 = 0.0;
    ring->fastEnv = 0.0;
    ring->slowEnv = 0.0;
    ring->onsetCooldownSamples = 0;
    ring->latestOnsetStrength.store(0.0f, std::memory_order_relaxed);
    ring->onsetFlag.store(0, std::memory_order_release);
    ring->configGeneration.fetch_add(1, std::memory_order_release);
}

void sayr_mic_ring_configure(SayrMicRing* ring, double sampleRate, double hpfCutoffHz, int32_t hpfEnabled, int32_t channelMode) {
    if (!ring) return;
    if (sampleRate > 8000.0) {
        ring->sampleRate.store(sampleRate, std::memory_order_relaxed);
    }
    ring->hpfCutoffHz.store(hpfCutoffHz, std::memory_order_relaxed);
    ring->hpfEnabled.store(hpfEnabled, std::memory_order_relaxed);
    ring->channelMode.store(channelMode, std::memory_order_relaxed);
    ring->configGeneration.fetch_add(1, std::memory_order_release);
}

int32_t sayr_mic_ring_push_rt(SayrMicRing* ring, const float* ch0, const float* ch1, int32_t frameCount) {
    if (!ring || !ch0 || frameCount <= 0) return 0;
    const uint32_t gen = ring->configGeneration.load(std::memory_order_acquire);
    if (gen != ring->appliedGeneration) {
        ring->appliedGeneration = gen;
        ring->reconfigureHPF(
            ring->sampleRate.load(std::memory_order_relaxed),
            ring->hpfCutoffHz.load(std::memory_order_relaxed)
        );
    }
    const int32_t mode = ring->channelMode.load(std::memory_order_relaxed);
    const bool useHpf = ring->hpfEnabled.load(std::memory_order_relaxed) != 0;
    uint32_t wp = ring->writeHead.load(std::memory_order_relaxed);

    const double b0 = ring->b0, b1 = ring->b1, b2 = ring->b2, a1 = ring->a1, a2 = ring->a2;
    double z1 = ring->z1, z2 = ring->z2;
    double fastEnv = ring->fastEnv;
    double slowEnv = ring->slowEnv;
    int32_t cooldown = ring->onsetCooldownSamples;
    const double sr = ring->sampleRate.load(std::memory_order_relaxed);
    const int32_t minCooldown = static_cast<int32_t>(sr * 0.065); // 65ms refractory period

    for (int32_t i = 0; i < frameCount; ++i) {
        float raw = ch0[i];
        if (mode == 1 && ch1 != nullptr) {
            raw = ch1[i];
        } else if (mode == 2 && ch1 != nullptr) {
            raw = 0.5f * (ch0[i] + ch1[i]);
        }
        float outSample = raw;
        if (useHpf) {
            const double x = static_cast<double>(raw);
            const double y = b0 * x + z1;
            z1 = b1 * x - a1 * y + z2;
            z2 = b2 * x - a2 * y;
            outSample = static_cast<float>(y);
        }
        ring->buffer[wp] = outSample;
        wp = (wp + 1) & SayrMicRing::kRingMask;

        const double absVal = std::abs(static_cast<double>(outSample));
        fastEnv = fastEnv * 0.96 + absVal * 0.04;
        slowEnv = slowEnv * 0.996 + absVal * 0.004;
        if (cooldown > 0) {
            --cooldown;
        } else if (fastEnv > 0.022 && fastEnv > slowEnv * 2.15 + 0.008) {
            const float strength = static_cast<float>(std::clamp((fastEnv - slowEnv) * 6.0, 0.15, 1.0));
            ring->latestOnsetStrength.store(strength, std::memory_order_relaxed);
            ring->onsetFlag.store(1, std::memory_order_release);
            cooldown = minCooldown;
        }
    }
    ring->z1 = z1;
    ring->z2 = z2;
    ring->fastEnv = fastEnv;
    ring->slowEnv = slowEnv;
    ring->onsetCooldownSamples = cooldown;

    ring->writeHead.store(wp, std::memory_order_release);
    const uint32_t prevTotal = ring->totalWritten.load(std::memory_order_relaxed);
    const uint32_t newTotal = std::min<uint32_t>(SayrMicRing::kRingSize, prevTotal + static_cast<uint32_t>(frameCount));
    ring->totalWritten.store(newTotal, std::memory_order_release);
    const int32_t sinceHop = ring->samplesSinceHop.fetch_add(frameCount, std::memory_order_relaxed) + frameCount;
    if (newTotal >= static_cast<uint32_t>(SayrMicRing::kWindowSize) && sinceHop >= SayrMicRing::kHopSize) {
        ring->samplesSinceHop.store(0, std::memory_order_relaxed);
        return 1;
    }
    return 0;
}

int32_t sayr_mic_ring_read_window(SayrMicRing* ring, float* outWindow, int32_t maxSamples, float* outOnsetStrength, int32_t* outIsOnset) {
    if (!ring || !outWindow || maxSamples <= 0) return 0;
    const uint32_t total = ring->totalWritten.load(std::memory_order_acquire);
    const int32_t win = std::min<int32_t>(maxSamples, std::min<int32_t>(SayrMicRing::kWindowSize, static_cast<int32_t>(total)));
    if (win <= 0) return 0;
    const uint32_t wp = ring->writeHead.load(std::memory_order_acquire);
    uint32_t start = (wp + SayrMicRing::kRingSize - static_cast<uint32_t>(win)) & SayrMicRing::kRingMask;
    const int32_t firstPart = std::min<int32_t>(win, static_cast<int32_t>(SayrMicRing::kRingSize - start));
    std::memcpy(outWindow, &ring->buffer[start], static_cast<size_t>(firstPart) * sizeof(float));
    if (firstPart < win) {
        std::memcpy(outWindow + firstPart, &ring->buffer[0], static_cast<size_t>(win - firstPart) * sizeof(float));
    }
    const int32_t isOnset = ring->onsetFlag.exchange(0, std::memory_order_acq_rel);
    if (outIsOnset) *outIsOnset = isOnset;
    if (outOnsetStrength) *outOnsetStrength = ring->latestOnsetStrength.load(std::memory_order_relaxed);
    return win;
}

} // extern "C"
