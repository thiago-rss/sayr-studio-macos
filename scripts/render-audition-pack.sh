#!/usr/bin/env bash
set -euo pipefail

# Phase 5 + Phase 10D: Render 24-bit Stereo WAV Audition Pack for A/B listening & spectral inspection
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="$MACOS_DIR/build/audition"
mkdir -p "$OUT_DIR"

SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"

cat > "$OUT_DIR/render_audition.cpp" <<'EOF'
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <string>
#include <vector>
#include "../../Sources/SayrDSPKernel/SayrDSPKernel.h"

struct AuditionItem {
    int32_t id;
    const char* slug;
    const char* label;
    double notesHz[4];
};

static void writeWav24(const std::string& path, const std::vector<float>& left, const std::vector<float>& right, int sampleRate) {
    const uint32_t frames = static_cast<uint32_t>(left.size());
    const uint16_t channels = 2;
    const uint16_t bits = 24;
    const uint32_t dataBytes = frames * channels * (bits / 8);
    const uint32_t riffSize = 36 + dataBytes;
    const uint32_t byteRate = sampleRate * channels * (bits / 8);
    const uint16_t blockAlign = channels * (bits / 8);

    std::ofstream out(path, std::ios::binary);
    auto u16 = [&](uint16_t v) { out.write(reinterpret_cast<const char*>(&v), 2); };
    auto u32 = [&](uint32_t v) { out.write(reinterpret_cast<const char*>(&v), 4); };

    out.write("RIFF", 4); u32(riffSize); out.write("WAVE", 4);
    out.write("fmt ", 4); u32(16); u16(1); u16(channels); u32(sampleRate); u32(byteRate); u16(blockAlign); u16(bits);
    out.write("data", 4); u32(dataBytes);

    for (uint32_t i = 0; i < frames; ++i) {
        float pair[2] = { left[i], right[i] };
        for (int c = 0; c < 2; ++c) {
            double clamped = std::fmax(-1.0, std::fmin(1.0, static_cast<double>(pair[c])));
            int32_t s24 = static_cast<int32_t>(std::llround(clamped * 8388607.0));
            uint8_t b[3] = {
                static_cast<uint8_t>(s24 & 0xFF),
                static_cast<uint8_t>((s24 >> 8) & 0xFF),
                static_cast<uint8_t>((s24 >> 16) & 0xFF)
            };
            out.write(reinterpret_cast<const char*>(b), 3);
        }
    }
}

static double spectralCentroidHz(const std::vector<float>& mono, int startIdx, int winSize, double sr) {
    const int N = winSize;
    const int maxBin = std::min(N / 2, static_cast<int>(std::floor(5500.0 * N / sr)));
    double num = 0.0, den = 0.0;
    const double twoPi = 6.28318530717958647692;
    for (int k = 1; k <= maxBin; ++k) {
        double re = 0.0, im = 0.0;
        const double w = twoPi * static_cast<double>(k) / static_cast<double>(N);
        for (int n = 0; n < N; ++n) {
            const double hann = 0.5 * (1.0 - std::cos(twoPi * n / (N - 1)));
            const double x = static_cast<double>(mono[startIdx + n]) * hann;
            re += x * std::cos(w * n);
            im -= x * std::sin(w * n);
        }
        const double mag = std::sqrt(re * re + im * im);
        const double freq = static_cast<double>(k) * sr / static_cast<double>(N);
        num += freq * mag;
        den += mag;
    }
    return den > 1e-9 ? (num / den) : 0.0;
}

static void analyzeAndWrite(const std::string& wavPath, const char* label, const std::vector<float>& outL, const std::vector<float>& outR, int sr) {
    const size_t totalFrames = outL.size();
    double sq = 0.0;
    float peak = 0.0f;
    for (size_t i = 0; i < totalFrames; ++i) {
        sq += 0.5 * (static_cast<double>(outL[i]) * outL[i] + static_cast<double>(outR[i]) * outR[i]);
        peak = std::fmax(peak, std::fmax(std::fabs(outL[i]), std::fabs(outR[i])));
    }
    const double rmsDb = 20.0 * std::log10(std::max(1e-6, std::sqrt(sq / static_cast<double>(totalFrames))));
    const double peakDb = 20.0 * std::log10(std::max(1e-6, static_cast<double>(peak)));
    const double centroid = spectralCentroidHz(outL, 1024, 1024, static_cast<double>(sr));
    writeWav24(wavPath, outL, outR, sr);
    std::printf("%-22s | %7.2f  | %7.2f  | %7.1f Hz\n", label, rmsDb, peakDb, centroid);
}

int main(int argc, char** argv) {
    const std::string outDir = (argc > 1) ? argv[1] : ".";
    constexpr int sr = 48000;
    constexpr int noteFrames = sr / 2;   // 0.5s per note
    constexpr int tailFrames = sr;       // 1.0s tail
    constexpr int totalFrames = 4 * noteFrames + tailFrames; // 3.0s clip

    const AuditionItem items[] = {
        { SAYR_TIMBRE_OUD,             "01_oud",              "Oud",             { 196.00, 220.00, 239.91, 293.66 } },
        { SAYR_TIMBRE_GUITAR,          "02_steel_guitar",     "Steel Guitar",    { 196.00, 220.00, 239.91, 293.66 } },
        { SAYR_TIMBRE_NYLON_GUITAR,    "03_nylon_guitar",     "Nylon Guitar",    { 196.00, 220.00, 239.91, 293.66 } },
        { SAYR_TIMBRE_ELECTRIC_GUITAR, "04_electric_guitar",  "Electric Guitar", { 196.00, 220.00, 239.91, 293.66 } },
        { SAYR_TIMBRE_ELECTRIC_BASS,   "05_electric_bass",    "Electric Bass",   {  65.41,  73.42,  80.06,  98.00 } },
        { SAYR_TIMBRE_FRETLESS_BASS,   "06_fretless_bass",    "Fretless Bass",   {  65.41,  73.42,  80.06,  98.00 } },
        { SAYR_TIMBRE_ACOUSTIC_BASS,   "07_acoustic_bass",    "Acoustic Bass",   {  65.41,  73.42,  80.06,  98.00 } },
        { SAYR_TIMBRE_UPRIGHT_ARCO,    "08_upright_arco",     "Upright Arco",    {  65.41,  73.42,  80.06,  98.00 } },
        { SAYR_TIMBRE_CONCERT_PIANO,   "09_concert_piano",    "Concert Piano",   { 261.63, 293.66, 320.24, 392.00 } },
        { SAYR_TIMBRE_ELECTRIC_PIANO,  "10_electric_piano",   "Electric Piano",  { 261.63, 293.66, 320.24, 392.00 } },
        { SAYR_TIMBRE_NEY,             "11_ney",              "Ney",             { 293.66, 329.63, 359.46, 440.00 } },
        { SAYR_TIMBRE_KAMANCHEH,       "12_kamancheh",        "Kamancheh",       { 293.66, 329.63, 359.46, 440.00 } }
    };

    std::printf("=== [1/2] Core 12-Timbre Reference Pack ===\n");
    std::printf("%-22s | %8s | %8s | %10s\n", "Timbre", "RMS(dB)", "Peak(dB)", "Centroid");
    std::printf("-----------------------+----------+----------+------------\n");

    for (const auto& item : items) {
        SayrDSPKernel* k = sayr_dsp_create(static_cast<double>(sr));
        sayr_dsp_set_acoustic_model(k, item.id, 0.48, 0.22, 0.55);
        sayr_dsp_set_drone(k, 0, 130.81, 0.0);

        std::vector<float> outL(totalFrames, 0.0f);
        std::vector<float> outR(totalFrames, 0.0f);
        for (int n = 0; n < 4; ++n) {
            sayr_dsp_enqueue_pluck(k, item.notesHz[n], 0.80);
            const int start = n * noteFrames;
            sayr_dsp_render(k, outL.data() + start, outR.data() + start, noteFrames);
            sayr_dsp_enqueue_note_off(k, item.notesHz[n]);
        }
        sayr_dsp_render(k, outL.data() + 4 * noteFrames, outR.data() + 4 * noteFrames, tailFrames);
        analyzeAndWrite(outDir + "/" + item.slug + ".wav", item.label, outL, outR, sr);
        sayr_dsp_destroy(k);
    }

    // Phase 10D: Phase 9C A/B Calibration Pack (Micro-Realism + 5 Mic/Preamp Profiles on Oud)
    std::printf("\n=== [2/2] Phase 9C A/B Calibration (Oud: Micro-Realism & 5 Mic/Preamp Profiles) ===\n");
    std::printf("%-22s | %8s | %8s | %10s\n", "Profile", "RMS(dB)", "Peak(dB)", "Centroid");
    std::printf("-----------------------+----------+----------+------------\n");

    struct PreampCase { int32_t profileId; double mrAmount; double drive; const char* slug; const char* label; };
    const PreampCase cases[] = {
        { 0, 0.00, 0.00, "13_oud_dry_flat",        "Oud Flat (MR Off)" },
        { 0, 0.45, 0.00, "14_oud_micro_realism",   "Oud Micro-Realism" },
        { 1, 0.35, 0.22, "15_oud_condenser_ldc",   "Oud Condenser LDC" },
        { 2, 0.35, 0.22, "16_oud_warm_ribbon",     "Oud Warm Ribbon" },
        { 3, 0.35, 0.22, "17_oud_piezo",           "Oud Piezo" },
        { 4, 0.35, 0.42, "18_oud_tube_preamp",     "Oud Tube Preamp" }
    };
    const double oudPhrase[4] = { 196.00, 220.00, 239.91, 293.66 };
    for (const auto& c : cases) {
        SayrDSPKernel* k = sayr_dsp_create(static_cast<double>(sr));
        sayr_dsp_set_acoustic_model(k, SAYR_TIMBRE_OUD, 0.48, 0.22, 0.55);
        sayr_dsp_set_micro_realism(k, c.mrAmount, 0.55, 0.40, 0.18);
        sayr_dsp_set_mic_preamp(k, c.profileId, c.drive, 0.60);
        std::vector<float> outL(totalFrames, 0.0f);
        std::vector<float> outR(totalFrames, 0.0f);
        for (int n = 0; n < 4; ++n) {
            sayr_dsp_enqueue_pluck(k, oudPhrase[n], 0.80);
            const int start = n * noteFrames;
            sayr_dsp_render(k, outL.data() + start, outR.data() + start, noteFrames);
            sayr_dsp_enqueue_note_off(k, oudPhrase[n]);
        }
        sayr_dsp_render(k, outL.data() + 4 * noteFrames, outR.data() + 4 * noteFrames, tailFrames);
        analyzeAndWrite(outDir + "/" + c.slug + ".wav", c.label, outL, outR, sr);
        sayr_dsp_destroy(k);
    }
    return 0;
}
EOF

clang++ -O2 -std=c++20 \
  -arch "${ARCH}" \
  -mmacosx-version-min=14.0 \
  -isysroot "$SDK" \
  -framework Accelerate \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
  "$OUT_DIR/render_audition.cpp" \
  -o "$OUT_DIR/render_audition"

"$OUT_DIR/render_audition" "$OUT_DIR"
echo "OK [render-audition-pack]: 18 clipes 24-bit WAV (12 timbres + 6 A/B Fase 9C) gerados em $OUT_DIR"
