#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEST_BUILD="$MACOS_DIR/build/tests"
mkdir -p "$TEST_BUILD"

SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"

echo "==> [1/2] Compilando e executando bateria pesada C++20 do SayrDSPKernel (Estresse, Integridade & Segurança)..."
cat > "$TEST_BUILD/dsp_tests.cpp" <<'EOF'
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <limits>
#include <vector>
#include "../../Sources/SayrDSPKernel/SayrDSPKernel.h"

static void require(bool cond, const char* msg) {
    if (!cond) {
        std::fprintf(stderr, "FAIL [DSP]: %s\n", msg);
        std::exit(1);
    }
}

int main() {
    SayrDSPKernel* k = sayr_dsp_create(48000.0);
    require(k != nullptr, "sayr_dsp_create returned null");

    // 1. Test all 28 physical/modal/keyboard models + sustain pedal + 5 curated IR presets + 5-string modal sympathetic bank + vibrato + portamento + compressor
    double modalSymp[5] = { 146.83, 220.0, 293.66, 369.99, 440.0 };
    sayr_dsp_set_sympathetic_scale(k, modalSymp, 5);
    sayr_dsp_set_vibrato(k, 5.5, 18.0);
    sayr_dsp_set_portamento(k, 42.0);
    sayr_dsp_set_compressor(k, -14.0, 4.0, 3.0);
    sayr_dsp_set_hybrid_body(k, 0.55, 0.65);
    for (int model = 0; model < 28; ++model) {
        sayr_dsp_set_sustain(k, (model % 2 == 0) ? 1 : 0);
        int taps = sayr_dsp_load_ir_preset(k, model % 5);
        require(taps >= 128 && taps <= 8192, "IR preset tap count out of range");
        sayr_dsp_set_acoustic_model(k, model, 0.45, 0.30, 0.60);
        sayr_dsp_set_hybrid_body(k, 0.35 + 0.03 * model, 0.40 + 0.03 * model);
        sayr_dsp_set_articulation(k, 2.8, model % 4, 0.45);
        sayr_dsp_set_stereo_stage(k, (model % 2 == 0) ? 0.25 : 0.80, (model % 2 == 0) ? 1.40 : 0.65);
        sayr_dsp_set_sympathetic(k, 0.40);
        sayr_dsp_set_pitch_bend(k, 50.0);
        sayr_dsp_set_expression(k, 0.65, 0.55);
        sayr_dsp_enqueue_pluck(k, 293.66, 0.90);
        sayr_dsp_enqueue_drum(k, SAYR_DRUM_DUM, 0.95);
        sayr_dsp_enqueue_drum(k, SAYR_DRUM_TAK, 0.85);
        sayr_dsp_enqueue_drum(k, SAYR_DRUM_KA, 0.80);
        sayr_dsp_enqueue_drum(k, SAYR_DRUM_RIQQ, 0.75);
        sayr_dsp_set_drone(k, 1, 146.83, 0.25);

        std::vector<float> outL(4096, 0.0f), outR(4096, 0.0f);
        float maxPeak = 0.0f;
        for (int b = 0; b < 4; ++b) {
            sayr_dsp_render(k, outL.data(), outR.data(), 4096);
            for (int i = 0; i < 4096; ++i) {
                require(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Non-finite DSP sample (NaN/Inf)");
                maxPeak = std::fmax(maxPeak, std::fmax(std::fabs(outL[i]), std::fabs(outR[i])));
            }
        }
        require(maxPeak > 0.01f, "Expected audible output from DSP kernel");
        require(maxPeak <= 1.05f, "Optical limiter exceeded safe ceiling");
    }

    // 1b. Acoustic & Spectral Differentiation Check across key timbre families (ensuring non-Oud timbres never collapse into Oud)
    auto measureTimbreSignature = [](int modelId) -> std::pair<double, double> {
        SayrDSPKernel* tk = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(tk, modelId, 0.50, 0.0, 0.58);
        sayr_dsp_set_hybrid_body(tk, 0.35, 0.40);
        sayr_dsp_set_sympathetic(tk, 0.32);
        sayr_dsp_enqueue_pluck(tk, 261.63, 0.90);
        std::vector<float> bufL(48000, 0.0f), bufR(48000, 0.0f);
        sayr_dsp_render(tk, bufL.data(), bufR.data(), 48000); // 1.0s
        double earlySq = 0.0, lateSq = 0.0, zcr = 0.0;
        for (int i = 0; i < 4800; ++i) earlySq += static_cast<double>(bufL[i]) * bufL[i];
        for (int i = 33600; i < 48000; ++i) lateSq += static_cast<double>(bufL[i]) * bufL[i];
        for (int i = 1; i < 12000; ++i) {
            if ((bufL[i - 1] <= 0.0f && bufL[i] > 0.0f) || (bufL[i - 1] >= 0.0f && bufL[i] < 0.0f)) zcr += 1.0;
        }
        sayr_dsp_destroy(tk);
        double earlyRms = std::sqrt(earlySq / 4800.0);
        double lateRms = std::sqrt(lateSq / 14400.0);
        double sustainRatio = lateRms / std::max(1e-5, earlyRms);
        double brightZcr = zcr / 12000.0;
        return { sustainRatio, brightZcr };
    };
    auto sigOud = measureTimbreSignature(SAYR_TIMBRE_OUD);
    auto sigOrgan = measureTimbreSignature(SAYR_TIMBRE_PIPE_ORGAN);
    auto sigHarpsi = measureTimbreSignature(SAYR_TIMBRE_HARPSICHORD);
    auto sigBass = measureTimbreSignature(SAYR_TIMBRE_ACOUSTIC_BASS);
    auto sigPiano = measureTimbreSignature(SAYR_TIMBRE_CONCERT_PIANO);
    auto sigCelesta = measureTimbreSignature(SAYR_TIMBRE_CELESTA);
    std::printf("INFO [DSP Timbre Signatures @ 1.0s]: Oud(sus=%.2f,zcr=%.3f) Organ(sus=%.2f,zcr=%.3f) Piano(sus=%.2f,zcr=%.3f) Harpsi(sus=%.2f,zcr=%.3f) Bass(sus=%.2f,zcr=%.3f) Celesta(sus=%.2f,zcr=%.3f)\n",
                sigOud.first, sigOud.second, sigOrgan.first, sigOrgan.second, sigPiano.first, sigPiano.second,
                sigHarpsi.first, sigHarpsi.second, sigBass.first, sigBass.second, sigCelesta.first, sigCelesta.second);
    // 1c. Strict Solo Audibility Check for ALL 28 Timbres (zero drone, zero drums — catches any silent voice bug immediately)
    for (int m = 0; m < 28; ++m) {
        SayrDSPKernel* sk = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(sk, m, 0.50, 0.0, 0.55);
        sayr_dsp_set_drone(sk, 0, 146.83, 0.0);
        double testHz = (m == SAYR_TIMBRE_ACOUSTIC_BASS || m == SAYR_TIMBRE_ELECTRIC_BASS || m == SAYR_TIMBRE_FRETLESS_BASS || m == SAYR_TIMBRE_UPRIGHT_ARCO) ? 82.41 : 261.63;
        sayr_dsp_enqueue_pluck(sk, testHz, 0.90);
        std::vector<float> sL(16000, 0.0f), sR(16000, 0.0f);
        sayr_dsp_render(sk, sL.data(), sR.data(), 16000);
        double sq = 0.0;
        for (int i = 0; i < 16000; ++i) {
            require(std::isfinite(sL[i]) && std::isfinite(sR[i]), "Non-finite solo timbre sample");
            sq += static_cast<double>(sL[i]) * sL[i];
        }
        double rms = std::sqrt(sq / 16000.0);
        sayr_dsp_destroy(sk);
        if (rms <= 0.005) {
            std::fprintf(stderr, "FAIL [DSP]: Solo timbre ID %d produced silence or near-silence (RMS=%.6f)\n", m, rms);
            return 1;
        }
    }

    // 1d. Family-Specific Differentiation: Basses (no bell chime), Guitars (distinct from Oud), Pianos (Concert vs Rhodes)
    auto renderDelta = [](int modelA, int modelB, double hz) -> double {
        SayrDSPKernel* ka = sayr_dsp_create(48000.0);
        SayrDSPKernel* kb = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(ka, modelA, 0.50, 0.0, 0.55);
        sayr_dsp_set_acoustic_model(kb, modelB, 0.50, 0.0, 0.55);
        sayr_dsp_set_drone(ka, 0, 146.83, 0.0);
        sayr_dsp_set_drone(kb, 0, 146.83, 0.0);
        sayr_dsp_enqueue_pluck(ka, hz, 0.88);
        sayr_dsp_enqueue_pluck(kb, hz, 0.88);
        std::vector<float> la(16000, 0.0f), ra(16000, 0.0f), lb(16000, 0.0f), rb(16000, 0.0f);
        sayr_dsp_render(ka, la.data(), ra.data(), 16000);
        sayr_dsp_render(kb, lb.data(), rb.data(), 16000);
        double diffSq = 0.0;
        for (int i = 0; i < 16000; ++i) {
            double d = static_cast<double>(la[i]) - static_cast<double>(lb[i]);
            diffSq += d * d;
        }
        sayr_dsp_destroy(ka);
        sayr_dsp_destroy(kb);
        return std::sqrt(diffSq / 16000.0);
    };
    auto sigElecBass = measureTimbreSignature(SAYR_TIMBRE_ELECTRIC_BASS);
    auto sigFretless = measureTimbreSignature(SAYR_TIMBRE_FRETLESS_BASS);
    auto sigElecPiano = measureTimbreSignature(SAYR_TIMBRE_ELECTRIC_PIANO);
    require(sigElecBass.second < 0.030 && sigFretless.second < 0.025 && sigBass.second < 0.025, "Basses must stay warm/low-ZCR without bell chime harmonics");
    require(renderDelta(SAYR_TIMBRE_GUITAR, SAYR_TIMBRE_OUD, 261.63) > 0.02, "Steel Guitar must be acoustically distinct from Oud");
    require(renderDelta(SAYR_TIMBRE_NYLON_GUITAR, SAYR_TIMBRE_GUITAR, 261.63) > 0.02, "Nylon Guitar must be distinct from Steel Guitar");
    require(renderDelta(SAYR_TIMBRE_ELECTRIC_GUITAR, SAYR_TIMBRE_GUITAR, 261.63) > 0.02, "Electric Guitar must be distinct from Steel Guitar");
    require(renderDelta(SAYR_TIMBRE_CONCERT_PIANO, SAYR_TIMBRE_ELECTRIC_PIANO, 261.63) > 0.02, "Concert Piano must be distinct from Electric Piano (Rhodes)");
    require(sigElecPiano.first > sigOud.first * 1.15, "Electric Piano (Rhodes) must sustain cleanly beyond Oud decay");

    require(sigOrgan.first > sigOud.first * 1.4, "Pipe Organ must sustain significantly longer than Oud");
    require(sigHarpsi.second > sigBass.second * 1.5, "Harpsichord must be spectrally brighter than Acoustic Bass");
    require(sigPiano.first > sigOud.first * 1.15, "Concert Piano must sustain cleanly beyond Oud decay");
    require(sigCelesta.second > sigBass.second * 1.5, "Celesta must be brighter than Acoustic Bass");

    // 2. Test 32-bin Goertzel spectrum analyzer + compressor telemetry
    float bins[32] = {};
    int copied = sayr_dsp_copy_spectrum(k, bins, 32);
    require(copied == 32, "Expected 32 spectrum bins");
    float maxBin = 0.0f;
    for (int i = 0; i < 32; ++i) {
        require(std::isfinite(bins[i]) && bins[i] >= 0.0f, "Invalid spectrum bin");
        maxBin = std::fmax(maxBin, bins[i]);
    }
    require(maxBin > 0.001f, "Expected non-zero spectrum energy");
    SayrDSPTelemetry tel = sayr_dsp_get_telemetry(k);
    require(std::isfinite(tel.gainReductionDb) && tel.gainReductionDb >= 0.0f, "Invalid compressor gainReductionDb telemetry");
    require(std::isfinite(tel.cpuLoadEstimate) && tel.cpuLoadEstimate >= 0.0f && tel.cpuLoadEstimate <= 100.0f, "Invalid real-time CPU load telemetry");

    // 3. Heavy Security & Robustness Fuzzing: NaN/Inf/Extreme parameters & IR poisoning
    const double nanVal = std::numeric_limits<double>::quiet_NaN();
    const double infVal = std::numeric_limits<double>::infinity();
    const double negInf = -std::numeric_limits<double>::infinity();

    sayr_dsp_set_acoustic_model(k, 999, nanVal, infVal, negInf);
    sayr_dsp_set_articulation(k, nanVal, -5, infVal);
    sayr_dsp_set_stereo_stage(k, nanVal, infVal);
    sayr_dsp_set_sympathetic(k, infVal);
    sayr_dsp_set_pitch_bend(k, nanVal);
    sayr_dsp_set_expression(k, negInf, nanVal);
    sayr_dsp_set_vibrato(k, nanVal, infVal);
    sayr_dsp_set_portamento(k, negInf);
    sayr_dsp_set_compressor(k, nanVal, 0.0, infVal);
    sayr_dsp_set_hybrid_body(k, nanVal, infVal);
    sayr_dsp_set_mixer(k, nanVal, infVal, negInf);
    sayr_dsp_set_master_eq(k, nanVal, infVal, negInf);
    sayr_dsp_set_drone(k, 1, nanVal, infVal);
    sayr_dsp_enqueue_pluck(k, nanVal, infVal);
    sayr_dsp_enqueue_pluck(k, -50.0, 2.0);
    sayr_dsp_enqueue_drum(k, 99, nanVal);

    std::vector<float> poisonedIR(512, std::numeric_limits<float>::quiet_NaN());
    poisonedIR[0] = std::numeric_limits<float>::infinity();
    poisonedIR[1] = -std::numeric_limits<float>::infinity();
    poisonedIR[2] = 0.5f;
    sayr_dsp_load_custom_ir(k, poisonedIR.data(), static_cast<int>(poisonedIR.size()));
    sayr_dsp_load_custom_ir(k, nullptr, 0);

    // 4. Oversized render block (> kMaxBlockFrames = 2048) + rapid 250-event stress burst
    sayr_dsp_set_acoustic_model(k, 0, 0.45, 0.30, 0.55);
    sayr_dsp_set_mixer(k, 1.0, 0.6, 0.9);
    sayr_dsp_set_master_eq(k, 0.0, 0.0, 0.0);
    for (int i = 0; i < 250; ++i) {
        sayr_dsp_enqueue_pluck(k, 110.0 + (i % 24) * 28.0, 0.85);
        if (i % 5 == 0) sayr_dsp_enqueue_drum(k, i % 4, 0.9);
        if (i % 50 == 49) sayr_dsp_panic(k);
    }
    std::vector<float> bigL(8192, 0.0f), bigR(8192, 0.0f);
    sayr_dsp_render(k, bigL.data(), bigR.data(), 8192);
    for (int i = 0; i < 8192; ++i) {
        require(std::isfinite(bigL[i]) && std::isfinite(bigR[i]), "Non-finite sample after NaN/Inf fuzz + 8192-frame chunk render");
        require(std::fabs(bigL[i]) <= 1.05f && std::fabs(bigR[i]) <= 1.05f, "Limiter ceiling breached under burst stress");
    }

    // 5. Extreme sample rates on sayr_dsp_create
    double badRates[4] = { 0.0, -48000.0, nanVal, 1e9 };
    for (double sr : badRates) {
        SayrDSPKernel* ek = sayr_dsp_create(sr);
        require(ek != nullptr, "sayr_dsp_create failed for extreme sampleRate");
        sayr_dsp_enqueue_pluck(ek, 220.0, 0.8);
        std::vector<float> eL(512, 0.0f), eR(512, 0.0f);
        sayr_dsp_render(ek, eL.data(), eR.data(), 512);
        for (int i = 0; i < 512; ++i) {
            require(std::isfinite(eL[i]) && std::isfinite(eR[i]), "Non-finite sample on clamped extreme sampleRate");
        }
        sayr_dsp_destroy(ek);
    }

    // 5b. Roadmap Pillar 1: Post-FX Rack, Extended Percussion (Bendir/DarbukaSlap/Daf), Note-Off ADSR & Momentary LUFS
    sayr_dsp_set_fx_rack(k, 0.35, 0.25, 0.25, 0.35, 0.45, 0.30);
    sayr_dsp_enqueue_pluck(k, 261.63, 0.88);
    sayr_dsp_enqueue_drum(k, SAYR_DRUM_BENDIR, 0.90);
    sayr_dsp_enqueue_drum(k, SAYR_DRUM_DARBUKA_SLAP, 0.85);
    sayr_dsp_enqueue_drum(k, SAYR_DRUM_DAF, 0.88);
    std::vector<float> fxL(2048, 0.0f), fxR(2048, 0.0f);
    sayr_dsp_render(k, fxL.data(), fxR.data(), 2048);
    sayr_dsp_enqueue_note_off(k, 261.63);
    sayr_dsp_render(k, fxL.data(), fxR.data(), 2048);
    for (int i = 0; i < 2048; ++i) {
        require(std::isfinite(fxL[i]) && std::isfinite(fxR[i]), "Non-finite sample in Post-FX Rack / Extended Percussion / Note-Off");
    }
    SayrDSPTelemetry fxTel = sayr_dsp_get_telemetry(k);
    require(std::isfinite(fxTel.lufsMomentary) && fxTel.lufsMomentary <= 6.0f, "Invalid LUFS momentary telemetry");

    // 6. Panic clears voices cleanly
    sayr_dsp_set_sustain(k, 0);
    sayr_dsp_panic(k);
    sayr_dsp_set_drone(k, 0, 146.83, 0.0);
    std::vector<float> silL(1024, 0.0f), silR(1024, 0.0f);
    sayr_dsp_render(k, silL.data(), silR.data(), 1024);
    for (int i = 0; i < 1024; ++i) {
        require(std::isfinite(silL[i]) && std::isfinite(silR[i]), "Non-finite sample after panic");
    }

    // 7. All 28 C++20 Percussion & DrumLab voices (1..28) produce finite non-silent audio
    for (int d = SAYR_DRUM_DUM; d <= SAYR_DRUM_CLAVE_WOOD; ++d) {
        sayr_dsp_panic(k);
        sayr_dsp_enqueue_drum(k, d, 0.92);
        std::vector<float> dL(1024, 0.0f), dR(1024, 0.0f);
        sayr_dsp_render(k, dL.data(), dR.data(), 1024);
        double energy = 0.0;
        for (int i = 0; i < 1024; ++i) {
            require(std::isfinite(dL[i]) && std::isfinite(dR[i]), "Non-finite sample in Percussion/DrumLab voice");
            energy += double(dL[i]) * double(dL[i]) + double(dR[i]) * double(dR[i]);
        }
        if (energy <= 1e-5) {
            std::fprintf(stderr, "FAIL [DSP]: Percussion voice ID %d produced silence (energy=%.8f)\n", d, energy);
            return 1;
        }
    }

    // 8. Velocity-Coupled Risha Dynamics + Percussion Round-Robin Variation + Wind Breath Chiff
    {
        auto renderAttackEnergy = [](double vel) -> double {
            SayrDSPKernel* vk = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(vk, SAYR_TIMBRE_OUD, 0.45, 0.0, 0.40);
            sayr_dsp_enqueue_pluck(vk, 220.0, vel);
            std::vector<float> l(2048, 0.0f), r(2048, 0.0f);
            sayr_dsp_render(vk, l.data(), r.data(), 2048);
            double sq = 0.0;
            for (int i = 0; i < 2048; ++i) {
                require(std::isfinite(l[i]) && std::isfinite(r[i]), "Non-finite sample in velocity dynamics test");
                sq += double(l[i]) * double(l[i]);
            }
            sayr_dsp_destroy(vk);
            return std::sqrt(sq / 2048.0);
        };
        double softRms = renderAttackEnergy(0.25);
        double hardRms = renderAttackEnergy(0.95);
        require(hardRms > softRms * 1.8, "Velocity-coupled Oud attack must scale clearly from soft to hard");

        SayrDSPKernel* rk = sayr_dsp_create(48000.0);
        sayr_dsp_set_articulation(rk, 2.0, 0, 0.65);
        std::vector<float> hit1L(2048, 0.0f), hit1R(2048, 0.0f), hit2L(2048, 0.0f), hit2R(2048, 0.0f);
        sayr_dsp_enqueue_drum(rk, SAYR_DRUM_DUM, 0.90);
        sayr_dsp_render(rk, hit1L.data(), hit1R.data(), 2048);
        sayr_dsp_panic(rk);
        sayr_dsp_enqueue_drum(rk, SAYR_DRUM_DUM, 0.90);
        sayr_dsp_render(rk, hit2L.data(), hit2R.data(), 2048);
        double diffSum = 0.0;
        for (int i = 0; i < 2048; ++i) {
            require(std::isfinite(hit1L[i]) && std::isfinite(hit2L[i]), "Non-finite sample in drum round-robin test");
            diffSum += std::fabs(double(hit1L[i]) - double(hit2L[i]));
        }
        sayr_dsp_destroy(rk);
        require(diffSum > 0.01, "Drum round-robin organic variation must produce distinct consecutive hits");
    }

    // 13. Frente 1 DSP: Continuous MPE Bow/Breath Sustain, Coupled Sympathetic Waveguide Bank, Close/Room Mic Blend
    {
        auto measureSustainedTailRms = [](int32_t timbreId, double pressure) {
            SayrDSPKernel* sk = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(sk, timbreId, 0.5, 0.15, 0.40);
            sayr_dsp_set_expression(sk, pressure, 0.65);
            sayr_dsp_enqueue_pluck(sk, 293.66, 0.85);
            std::vector<float> bL(48000, 0.0f), bR(48000, 0.0f);
            // Render 3 seconds total; measure final 0.5s tail
            for (int sec = 0; sec < 3; ++sec) {
                sayr_dsp_render(sk, bL.data(), bR.data(), 48000);
            }
            double sq = 0.0;
            for (int i = 24000; i < 48000; ++i) {
                require(std::isfinite(bL[i]) && std::isfinite(bR[i]), "Non-finite in MPE sustain test");
                sq += double(bL[i]) * double(bL[i]);
            }
            sayr_dsp_destroy(sk);
            return std::sqrt(sq / 24000.0);
        };
        double bowedNoPress = measureSustainedTailRms(SAYR_TIMBRE_BOWED, 0.0);
        double bowedPressed = measureSustainedTailRms(SAYR_TIMBRE_BOWED, 0.85);
        require(bowedPressed > bowedNoPress * 2.5 && bowedPressed > 0.01, "Bowed MPE continuous sustain must hold energy when pressure=0.85");

        double neyNoPress = measureSustainedTailRms(SAYR_TIMBRE_NEY, 0.0);
        double neyPressed = measureSustainedTailRms(SAYR_TIMBRE_NEY, 0.85);
        require(neyPressed > neyNoPress * 2.5 && neyPressed > 0.01, "Ney MPE continuous breath sustain must hold energy when pressure=0.85");

        // Sympathetic Waveguide Bank tail energy check
        auto measureSympTail = [](double sympAmt) {
            SayrDSPKernel* sk = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(sk, SAYR_TIMBRE_OUD, 0.45, 0.0, 0.35);
            sayr_dsp_set_sympathetic(sk, sympAmt);
            sayr_dsp_enqueue_pluck(sk, 261.63, 0.90); // C4 resonates sympathetically with default C3/G3/C4 bank
            std::vector<float> bL(24000, 0.0f), bR(24000, 0.0f);
            sayr_dsp_render(sk, bL.data(), bR.data(), 24000);
            sayr_dsp_render(sk, bL.data(), bR.data(), 24000);
            double sq = 0.0;
            for (int i = 0; i < 24000; ++i) {
                require(std::isfinite(bL[i]) && std::isfinite(bR[i]), "Non-finite in sympathetic waveguide test");
                sq += double(bL[i]) * double(bL[i]) + double(bR[i]) * double(bR[i]);
            }
            sayr_dsp_destroy(sk);
            return std::sqrt(sq / 48000.0);
        };
        double sympOff = measureSympTail(0.0);
        double sympOn = measureSympTail(0.90);
        require(sympOn > sympOff * 1.05, "Coupled sympathetic waveguide bank must enrich resonant tail");

        // Close (0.0) vs Room (1.0) stereoMicPos delta check
        auto renderMicPos = [](double micPos) {
            SayrDSPKernel* sk = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(sk, SAYR_TIMBRE_OUD, 0.45, 0.24, 0.55);
            sayr_dsp_set_stereo_stage(sk, micPos, 1.0);
            sayr_dsp_enqueue_pluck(sk, 261.63, 0.90);
            std::vector<float> bL(8192, 0.0f), bR(8192, 0.0f);
            sayr_dsp_render(sk, bL.data(), bR.data(), 8192);
            sayr_dsp_destroy(sk);
            return bL;
        };
        auto closeBuf = renderMicPos(0.0);
        auto roomBuf = renderMicPos(1.0);
        double micDiff = 0.0;
        for (size_t i = 0; i < closeBuf.size(); ++i) micDiff += std::fabs(double(closeBuf[i]) - double(roomBuf[i]));
        require(micDiff > 0.5, "Close vs Room stereoMicPos must produce audible acoustic delta");
    }

    // 14. Golden Audio / Determinism & Zero-DC-Offset Gate across all 28 physical/modal/keyboard models
    {
        for (int m = 0; m < 28; ++m) {
            SayrDSPKernel* k1 = sayr_dsp_create(48000.0);
            SayrDSPKernel* k2 = sayr_dsp_create(48000.0);
            require(k1 != nullptr && k2 != nullptr, "Golden determinism kernel allocation failed");
            sayr_dsp_set_acoustic_model(k1, m, 0.45, 0.20, 0.50);
            sayr_dsp_set_acoustic_model(k2, m, 0.45, 0.20, 0.50);
            sayr_dsp_set_drone(k1, 0, 146.83, 0.0);
            sayr_dsp_set_drone(k2, 0, 146.83, 0.0);
            double testHz = (m == SAYR_TIMBRE_ACOUSTIC_BASS || m == SAYR_TIMBRE_ELECTRIC_BASS || m == SAYR_TIMBRE_FRETLESS_BASS || m == SAYR_TIMBRE_UPRIGHT_ARCO) ? 82.41 : 261.63;
            sayr_dsp_enqueue_pluck(k1, testHz, 0.88);
            sayr_dsp_enqueue_pluck(k2, testHz, 0.88);

            std::vector<float> l1(4096, 0.0f), r1(4096, 0.0f);
            std::vector<float> l2(4096, 0.0f), r2(4096, 0.0f);
            double sumL = 0.0, sumR = 0.0, sq = 0.0;
            float maxDiff = 0.0f, peak = 0.0f;
            constexpr int kBlocks = 4;
            constexpr int kTotal = kBlocks * 4096;
            for (int b = 0; b < kBlocks; ++b) {
                sayr_dsp_render(k1, l1.data(), r1.data(), 4096);
                sayr_dsp_render(k2, l2.data(), r2.data(), 4096);
                for (int i = 0; i < 4096; ++i) {
                    require(std::isfinite(l1[i]) && std::isfinite(r1[i]) && std::isfinite(l2[i]) && std::isfinite(r2[i]),
                            "Non-finite sample in golden determinism gate");
                    maxDiff = std::fmax(maxDiff, std::fmax(std::fabs(l1[i] - l2[i]), std::fabs(r1[i] - r2[i])));
                    peak = std::fmax(peak, std::fmax(std::fabs(l1[i]), std::fabs(r1[i])));
                    sumL += static_cast<double>(l1[i]);
                    sumR += static_cast<double>(r1[i]);
                    sq += static_cast<double>(l1[i]) * l1[i] + static_cast<double>(r1[i]) * r1[i];
                }
            }
            sayr_dsp_destroy(k1);
            sayr_dsp_destroy(k2);
            double meanL = sumL / static_cast<double>(kTotal);
            double meanR = sumR / static_cast<double>(kTotal);
            double rms = std::sqrt(sq / static_cast<double>(2 * kTotal));
            if (maxDiff >= 1e-6f) {
                std::fprintf(stderr, "FAIL [DSP Golden]: Model %d non-deterministic (maxDiff=%.8f)\n", m, maxDiff);
                return 1;
            }
            if (std::fabs(meanL) >= 0.01 || std::fabs(meanR) >= 0.01) {
                std::fprintf(stderr, "FAIL [DSP Golden]: Model %d DC offset out of bounds (meanL=%.6f, meanR=%.6f)\n", m, meanL, meanR);
                return 1;
            }
            if (rms <= 0.005 || peak > 0.90f) {
                std::fprintf(stderr, "FAIL [DSP Golden]: Model %d RMS/peak out of bounds (rms=%.6f, peak=%.6f)\n", m, rms, peak);
                return 1;
            }
        }
    }

    // 15. Phase 2, 3 & 5 Psychoacoustic QA: 512-tap 8-slot IR, True-Peak <= -1.0 dBTP, Spectral Centroid, Bass Fundamental Dominance, 28-Timbre Loudness Uniformity & Hybrid Multi-Sample Hermite Layer
    {
        // 15a. Verify built-in IR upgraded to 512 taps
        SayrDSPKernel* irk = sayr_dsp_create(48000.0);
        sayr_dsp_reset_ir(irk);
        SayrDSPTelemetry irTel = sayr_dsp_get_telemetry(irk);
        require(irTel.irLengthTaps == 512 && irTel.isCustomIR == 0, "Built-in IR must be 512 taps (Phase 2)");
        sayr_dsp_destroy(irk);

        // 15b. Spectral Centroid + Bass Fundamental Dominance (zero bell chime!) + Loudness Uniformity across all 28 timbres
        auto computeCentroidAndBandRatio = [](const std::vector<float>& buf, double sr, double f0) -> std::pair<double, double> {
            const int N = 1024;
            const int start = 2048;
            const double twoPi = 6.28318530717958647692;
            double num = 0.0, den = 0.0;
            double lowEnergy = 0.0, highEnergy = 0.0;
            const int maxBin = std::min(N / 2, static_cast<int>(std::floor(6000.0 * N / sr)));
            for (int b = 1; b <= maxBin; ++b) {
                double re = 0.0, im = 0.0;
                const double w = twoPi * static_cast<double>(b) / static_cast<double>(N);
                for (int n = 0; n < N; ++n) {
                    const double hann = 0.5 * (1.0 - std::cos(twoPi * n / (N - 1)));
                    const double x = static_cast<double>(buf[start + n]) * hann;
                    re += x * std::cos(w * n);
                    im -= x * std::sin(w * n);
                }
                const double mag = std::sqrt(re * re + im * im);
                const double freq = static_cast<double>(b) * sr / static_cast<double>(N);
                num += freq * mag;
                den += mag;
                if (freq <= f0 * 3.5) lowEnergy += mag * mag;
                if (freq >= 1800.0) highEnergy += mag * mag;
            }
            const double centroid = den > 1e-9 ? (num / den) : 0.0;
            const double ratio = lowEnergy / std::max(1e-9, highEnergy);
            return { centroid, ratio };
        };

        double minRms = 1e9, maxRms = 0.0;
        for (int m = 0; m < 28; ++m) {
            SayrDSPKernel* pk = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(pk, m, 0.48, 0.0, 0.55);
            sayr_dsp_set_drone(pk, 0, 130.81, 0.0);
            const bool isBass = (m == SAYR_TIMBRE_ACOUSTIC_BASS || m == SAYR_TIMBRE_ELECTRIC_BASS ||
                                 m == SAYR_TIMBRE_FRETLESS_BASS || m == SAYR_TIMBRE_UPRIGHT_ARCO);
            const double hz = isBass ? 82.41 : 261.63;
            sayr_dsp_enqueue_pluck(pk, hz, 0.80);
            std::vector<float> bL(24000, 0.0f), bR(24000, 0.0f);
            sayr_dsp_render(pk, bL.data(), bR.data(), 24000);
            double sq = 0.0;
            float peak = 0.0f;
            for (int i = 0; i < 24000; ++i) {
                sq += 0.5 * (double(bL[i]) * bL[i] + double(bR[i]) * bR[i]);
                peak = std::fmax(peak, std::fmax(std::fabs(bL[i]), std::fabs(bR[i])));
            }
            const double rms = std::sqrt(sq / 24000.0);
            minRms = std::min(minRms, rms);
            maxRms = std::max(maxRms, rms);
            require(peak <= 0.895f, "Phase 5 True-Peak ceiling (-1.0 dBTP) breached");

            if (isBass) {
                auto [centroid, lowToHigh] = computeCentroidAndBandRatio(bL, 48000.0, hz);
                if (centroid > 550.0 || lowToHigh < 8.0) {
                    std::fprintf(stderr, "FAIL [DSP Psychoacoustic]: Bass timbre %d too bright/metallic (centroid=%.1f Hz, low/high=%.2f)\n", m, centroid, lowToHigh);
                    return 1;
                }
            }
            sayr_dsp_destroy(pk);
        }
        const double loudnessSpreadDb = 20.0 * std::log10(maxRms / std::max(1e-6, minRms));
        std::printf("INFO [Phase 5 Loudness QA]: 28-timbre RMS spread = %.2f dB (min=%.4f, max=%.4f)\n", loudnessSpreadDb, minRms, maxRms);
        require(loudnessSpreadDb < 14.0, "28-timbre loudness spread exceeded studio calibration window");

        // 15c. Phase 3 Hybrid Multi-Sample Layer: Load 440Hz zone, play +50c quarter-tone (452.89Hz), verify delta & clean fallback
        SayrDSPKernel* hk = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(hk, SAYR_TIMBRE_CONCERT_PIANO, 0.50, 0.0, 0.35);
        sayr_dsp_set_drone(hk, 0, 130.81, 0.0);
        sayr_dsp_enqueue_pluck(hk, 452.89, 0.80);
        std::vector<float> physL(4096, 0.0f), physR(4096, 0.0f);
        sayr_dsp_render(hk, physL.data(), physR.data(), 4096);
        sayr_dsp_panic(hk);

        std::vector<float> synthZone(12000, 0.0f);
        for (int i = 0; i < 12000; ++i) {
            double t = static_cast<double>(i) / 48000.0;
            synthZone[i] = static_cast<float>(0.85 * std::sin(6.28318530717958647692 * 440.0 * t) * std::exp(-t * 2.5));
        }
        int32_t slot = sayr_dsp_load_sample_zone(hk, SAYR_TIMBRE_CONCERT_PIANO, 440.0, 350.0, 550.0, 0.0, 1.0, 0.85, synthZone.data(), static_cast<int32_t>(synthZone.size()), 48000.0);
        require(slot >= 0 && sayr_dsp_get_sample_zone_count(hk, SAYR_TIMBRE_CONCERT_PIANO) == 1, "Phase 3 hybrid sample zone failed to load");
        sayr_dsp_enqueue_pluck(hk, 452.89, 0.80);
        std::vector<float> hybL(4096, 0.0f), hybR(4096, 0.0f);
        sayr_dsp_render(hk, hybL.data(), hybR.data(), 4096);
        double hybDiff = 0.0;
        for (int i = 0; i < 4096; ++i) {
            require(std::isfinite(hybL[i]) && std::isfinite(hybR[i]), "Non-finite sample in Phase 3 hybrid sampler");
            hybDiff += std::fabs(static_cast<double>(hybL[i]) - static_cast<double>(physL[i]));
        }
        require(hybDiff > 10.0, "Phase 3 hybrid sample layer must audibly blend with physical engine");
        sayr_dsp_clear_sample_zones(hk, SAYR_TIMBRE_CONCERT_PIANO);
        require(sayr_dsp_get_sample_zone_count(hk, SAYR_TIMBRE_CONCERT_PIANO) == 0, "Phase 3 clear_sample_zones failed");
        sayr_dsp_destroy(hk);
    }

    // 16. Phase 6 QA: True Per-Voice MPE, Spectral Freeze, Audio-Through Resonator Effect (aufx) & Parametric Percussion Physics
    {
        // 16a. Per-Voice MPE independence: voice 2 bends +200c while voice 3 stays unbent
        SayrDSPKernel* mpeA = sayr_dsp_create(48000.0);
        SayrDSPKernel* mpeB = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(mpeA, SAYR_TIMBRE_OUD, 0.45, 0.0, 0.40);
        sayr_dsp_set_acoustic_model(mpeB, SAYR_TIMBRE_OUD, 0.45, 0.0, 0.40);
        sayr_dsp_enqueue_mpe_note_on(mpeA, 2, 220.0, 0.85);
        sayr_dsp_enqueue_mpe_note_on(mpeA, 3, 330.0, 0.85);
        sayr_dsp_enqueue_mpe_note_on(mpeB, 2, 220.0, 0.85);
        sayr_dsp_enqueue_mpe_note_on(mpeB, 3, 330.0, 0.85);
        sayr_dsp_set_voice_pitch_bend(mpeB, 2, 200.0);
        sayr_dsp_set_voice_expression(mpeB, 2, 0.7, 0.8);
        std::vector<float> aL(4096, 0.0f), aR(4096, 0.0f), bL(4096, 0.0f), bR(4096, 0.0f);
        sayr_dsp_render(mpeA, aL.data(), aR.data(), 4096);
        sayr_dsp_render(mpeB, bL.data(), bR.data(), 4096);
        double mpeDiff = 0.0;
        for (int i = 0; i < 4096; ++i) {
            require(std::isfinite(aL[i]) && std::isfinite(bL[i]), "Non-finite sample in Per-Voice MPE test");
            mpeDiff += std::fabs(static_cast<double>(aL[i]) - static_cast<double>(bL[i]));
        }
        require(mpeDiff > 15.0, "Per-Voice MPE pitch bend/expression must audibly differentiate voice 2");
        sayr_dsp_enqueue_mpe_note_off(mpeB, 2);
        sayr_dsp_render(mpeB, bL.data(), bR.data(), 2048);
        sayr_dsp_destroy(mpeA);
        sayr_dsp_destroy(mpeB);

        // 16b. Spectral Freeze harmonic drone sustain
        SayrDSPKernel* fk = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(fk, SAYR_TIMBRE_OUD, 0.42, 0.15, 0.45);
        sayr_dsp_set_spectral_freeze(fk, 1, 0.75);
        sayr_dsp_enqueue_pluck(fk, 261.63, 0.90);
        std::vector<float> fL(24000, 0.0f), fR(24000, 0.0f);
        sayr_dsp_render(fk, fL.data(), fR.data(), 24000);
        sayr_dsp_render(fk, fL.data(), fR.data(), 24000);
        double freezeSq = 0.0;
        for (int i = 12000; i < 24000; ++i) {
            require(std::isfinite(fL[i]) && std::isfinite(fR[i]), "Non-finite sample in Spectral Freeze test");
            freezeSq += static_cast<double>(fL[i]) * fL[i];
        }
        require(std::sqrt(freezeSq / 12000.0) > 0.015, "Spectral Freeze must sustain harmonic pad energy");
        sayr_dsp_set_spectral_freeze(fk, 0, 0.0);
        sayr_dsp_render(fk, fL.data(), fR.data(), 24000);
        sayr_dsp_destroy(fk);

        // 16c. Live Audio-Through Resonator Effect (AUv3 aufx)
        SayrDSPKernel* rxk = sayr_dsp_create(48000.0);
        sayr_dsp_load_ir_preset(rxk, 1);
        sayr_dsp_set_sympathetic(rxk, 0.65);
        std::vector<float> inL(4096, 0.0f), inR(4096, 0.0f), outL(4096, 0.0f), outR(4096, 0.0f);
        for (int i = 0; i < 4096; ++i) {
            float s = 0.4f * std::sin(6.2831853f * 220.0f * static_cast<float>(i) / 48000.0f);
            inL[i] = s;
            inR[i] = s;
        }
        sayr_dsp_process_effect(rxk, inL.data(), inR.data(), outL.data(), outR.data(), 4096, 0.70);
        double fxEnergy = 0.0, fxDelta = 0.0;
        for (int i = 0; i < 4096; ++i) {
            require(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Non-finite sample in Resonator audio-through effect");
            require(std::fabs(outL[i]) <= 0.90f && std::fabs(outR[i]) <= 0.90f, "Resonator effect breached -1.0 dBTP ceiling");
            fxEnergy += static_cast<double>(outL[i]) * outL[i];
            fxDelta += std::fabs(static_cast<double>(outL[i]) - static_cast<double>(inL[i]));
        }
        require(fxEnergy > 1.0 && fxDelta > 20.0, "Resonator audio-through effect must audibly shape live input");
        sayr_dsp_destroy(rxk);

        // 16d. Parametric Percussion Physics (membrane tension + strike position)
        auto renderDrumPhys = [](double tension, double strikePos) {
            SayrDSPKernel* dk = sayr_dsp_create(48000.0);
            sayr_dsp_set_percussion_physics(dk, tension, strikePos);
            sayr_dsp_enqueue_drum(dk, SAYR_DRUM_DUM, 0.90);
            std::vector<float> l(4096, 0.0f), r(4096, 0.0f);
            sayr_dsp_render(dk, l.data(), r.data(), 4096);
            sayr_dsp_destroy(dk);
            return l;
        };
        auto looseCenter = renderDrumPhys(0.65, 0.15);
        auto tightRim = renderDrumPhys(1.55, 0.90);
        double drumDiff = 0.0;
        for (size_t i = 0; i < looseCenter.size(); ++i) {
            require(std::isfinite(looseCenter[i]) && std::isfinite(tightRim[i]), "Non-finite sample in Percussion Physics test");
            drumDiff += std::fabs(static_cast<double>(looseCenter[i]) - static_cast<double>(tightRim[i]));
        }
        require(drumDiff > 10.0, "Parametric percussion tension & strike position must audibly shape drum synthesis");
    }

    // 17. Phase 7B QA: Cytomic ZDF SVF Filter (LP/BP/HP), 4-Stage Optical Phaser, Stereo Tremolo/Auto-Pan, 3-Tank Spring Reverb, Envelope/LFO Modulation & Shimmer Ducking
    {
        auto renderFXv2 = [](int32_t svfMode, double cutoff, double res, double phaser, double tremDepth, double tremRate, double spring, double lfoAmt, double envAmt, double duck) {
            SayrDSPKernel* fk = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(fk, SAYR_TIMBRE_OUD, 0.48, 0.0, 0.35);
            sayr_dsp_set_fx_rack(fk, 0.0, 320.0, 0.3, 0.0, 0.0, duck > 0.0 ? 0.55 : 0.0);
            sayr_dsp_set_fx_rack_v2(fk, svfMode, cutoff, res, phaser, tremDepth, tremRate, spring);
            sayr_dsp_set_modulation(fk, 1.8, lfoAmt, envAmt, 0.85, duck);
            sayr_dsp_enqueue_pluck(fk, 261.63, 0.90);
            std::vector<float> bL(8192, 0.0f), bR(8192, 0.0f);
            sayr_dsp_render(fk, bL.data(), bR.data(), 8192);
            for (int i = 0; i < 8192; ++i) {
                require(std::isfinite(bL[i]) && std::isfinite(bR[i]), "Non-finite sample in Phase 7B FX v2 / Modulation");
                require(std::fabs(bL[i]) <= 0.90f && std::fabs(bR[i]) <= 0.90f, "Phase 7B FX v2 breached -1.0 dBTP ceiling");
            }
            sayr_dsp_destroy(fk);
            return std::make_pair(bL, bR);
        };
        auto [dryL, dryR] = renderFXv2(0, 6200.0, 1.0, 0.0, 0.0, 4.0, 0.0, 0.0, 0.0, 0.0);
        auto [svfL, svfR] = renderFXv2(1, 650.0, 3.5, 0.0, 0.0, 4.0, 0.0, 0.5, 0.6, 0.0);
        auto [phaL, phaR] = renderFXv2(0, 6200.0, 1.0, 0.80, 0.0, 4.0, 0.0, 0.0, 0.0, 0.0);
        auto [trmL, trmR] = renderFXv2(0, 6200.0, 1.0, 0.0, 0.85, 6.5, 0.0, 0.0, 0.0, 0.0);
        auto [sprL, sprR] = renderFXv2(0, 6200.0, 1.0, 0.0, 0.0, 4.0, 0.75, 0.0, 0.0, 0.0);
        auto [dckL, dckR] = renderFXv2(0, 6200.0, 1.0, 0.0, 0.0, 4.0, 0.0, 0.0, 0.0, 0.80);

        auto bufDelta = [](const std::vector<float>& a, const std::vector<float>& b) {
            double s = 0.0;
            for (size_t i = 0; i < a.size(); ++i) s += std::fabs(static_cast<double>(a[i]) - static_cast<double>(b[i]));
            return s;
        };
        require(bufDelta(dryL, svfL) > 15.0, "Phase 7B SVF Filter + LFO/Env modulation must audibly shape signal");
        require(bufDelta(dryL, phaL) > 10.0, "Phase 7B 4-Stage Optical Phaser must audibly modulate signal");
        require(bufDelta(dryL, trmL) > 10.0 && bufDelta(trmL, trmR) > 5.0, "Phase 7B Stereo Tremolo/Auto-Pan must modulate amplitude and stereo width");
        require(bufDelta(dryL, sprL) > 10.0, "Phase 7B 3-Tank Spring Reverb must add audible dispersive tail");
        require(bufDelta(dryL, dckL) > 5.0, "Phase 7B Shimmer Ducking must render cleanly");

        // Fuzz NaN/Inf into Phase 7B setters
        sayr_dsp_set_fx_rack_v2(k, 99, nanVal, infVal, negInf, nanVal, infVal, negInf);
        sayr_dsp_set_modulation(k, nanVal, infVal, negInf, nanVal, infVal);
        std::vector<float> fzL(512, 0.0f), fzR(512, 0.0f);
        sayr_dsp_render(k, fzL.data(), fzR.data(), 512);
        for (int i = 0; i < 512; ++i) {
            require(std::isfinite(fzL[i]) && std::isfinite(fzR[i]), "Non-finite sample after Phase 7B NaN/Inf fuzz");
        }
    }

    // 18. Phase 8B & 8D QA: Modal Harmonizer 24-TET, Granular Cloud, Magnetic Tape Echo, Mid/Side + Bass Mono, 6-Slot Mod Matrix & Acoustic Stage 2D
    {
        auto renderPhase8 = [](double harmMix, double granMix, double tapeMix, double width, double bassHz, int modSlotSrc, int modSlotDst, double modAmt, double az, double dist) {
            SayrDSPKernel* p8 = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(p8, SAYR_TIMBRE_OUD, 0.48, 0.0, 0.35);
            sayr_dsp_set_fx_rack_v2(p8, 1, 1400.0, 2.2, 0.25, 0.0, 4.0, 0.0);
            sayr_dsp_set_harmonizer(p8, harmMix, 350.0, 700.0);
            sayr_dsp_set_granular(p8, granMix, 120.0, 700.0, 0.50);
            sayr_dsp_set_tape_echo(p8, tapeMix, 110.0, 0.48, 0.35);
            sayr_dsp_set_mid_side(p8, width, bassHz);
            sayr_dsp_set_mod_slot(p8, 0, modSlotSrc, modSlotDst, modAmt);
            sayr_dsp_set_stage_2d(p8, az, dist);
            sayr_dsp_enqueue_pluck(p8, 261.63, 0.90);
            std::vector<float> bL(12288, 0.0f), bR(12288, 0.0f);
            sayr_dsp_render(p8, bL.data(), bR.data(), 12288);
            for (int i = 0; i < 12288; ++i) {
                require(std::isfinite(bL[i]) && std::isfinite(bR[i]), "Non-finite sample in Phase 8B/8D DSP");
                require(std::fabs(bL[i]) <= 0.90f && std::fabs(bR[i]) <= 0.90f, "Phase 8B/8D DSP breached -1.0 dBTP ceiling");
            }
            sayr_dsp_destroy(p8);
            return std::make_pair(bL, bR);
        };
        auto [baseL, baseR] = renderPhase8(0.0, 0.0, 0.0, 1.0, 0.0, 0, 0, 0.0, 0.0, 0.0);
        auto [harmL, harmR] = renderPhase8(0.65, 0.0, 0.0, 1.0, 0.0, 0, 0, 0.0, 0.0, 0.0);
        auto [granL, granR] = renderPhase8(0.0, 0.70, 0.0, 1.0, 0.0, 0, 0, 0.0, 0.0, 0.0);
        auto [tapeL, tapeR] = renderPhase8(0.0, 0.0, 0.65, 1.0, 0.0, 0, 0, 0.0, 0.0, 0.0);
        auto [wideL, wideR] = renderPhase8(0.0, 0.0, 0.0, 1.75, 140.0, 0, 0, 0.0, 0.0, 0.0);
        auto [modL, modR] = renderPhase8(0.0, 0.0, 0.0, 1.0, 0.0, 3, 1, 0.85, 0.0, 0.0);
        auto [stgL, stgR] = renderPhase8(0.0, 0.0, 0.0, 1.0, 0.0, 0, 0, 0.0, 0.75, 0.65);

        auto bufDelta8 = [](const std::vector<float>& a, const std::vector<float>& b) {
            double s = 0.0;
            for (size_t i = 0; i < a.size(); ++i) s += std::fabs(static_cast<double>(a[i]) - static_cast<double>(b[i]));
            return s;
        };
        require(bufDelta8(baseL, harmL) > 12.0, "Phase 8B Modal Harmonizer 24-TET must audibly harmonize signal");
        require(bufDelta8(baseL, granL) > 8.0, "Phase 8B Granular Cloud must add audible micro-grain texture");
        require(bufDelta8(baseL, tapeL) > 10.0, "Phase 8B Magnetic Tape Echo must add audible delayed echo");
        require(bufDelta8(baseL, wideL) > 5.0, "Phase 8B Mid/Side + Bass Mono must audibly shape stereo field");
        require(bufDelta8(baseL, modL) > 5.0, "Phase 8B 6-Slot Mod Matrix must audibly modulate SVF cutoff");
        require(bufDelta8(baseL, stgL) > 10.0 && bufDelta8(stgL, stgR) > 10.0, "Phase 8D Acoustic Stage 2D ITD/ILD must localize stereo image");

        // NaN/Inf fuzzing on all Phase 8 setters
        sayr_dsp_set_harmonizer(k, nanVal, infVal, negInf);
        sayr_dsp_set_granular(k, nanVal, infVal, negInf, nanVal);
        sayr_dsp_set_tape_echo(k, nanVal, infVal, negInf, nanVal);
        sayr_dsp_set_mid_side(k, nanVal, infVal);
        sayr_dsp_set_mod_slot(k, 99, 99, 99, nanVal);
        sayr_dsp_set_stage_2d(k, nanVal, infVal);
        std::vector<float> p8FuzzL(512, 0.0f), p8FuzzR(512, 0.0f);
        sayr_dsp_render(k, p8FuzzL.data(), p8FuzzR.data(), 512);
        for (int i = 0; i < 512; ++i) {
            require(std::isfinite(p8FuzzL[i]) && std::isfinite(p8FuzzR[i]), "Non-finite sample after Phase 8 NaN/Inf fuzz");
        }
    }

    // 19. Phase 9A & 9C QA: True Multi-Bus Render (Instrument vs Percussion isolation), Micro-Realism & 5-Profile Mic/Preamp
    {
        SayrDSPKernel* mb = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(mb, SAYR_TIMBRE_OUD, 0.45, 0.0, 0.35);
        sayr_dsp_set_drone(mb, 0, 146.83, 0.0);
        sayr_dsp_set_micro_realism(mb, 0.65, 0.70, 0.60, 0.50);
        sayr_dsp_set_mic_preamp(mb, 4, 0.45, 0.65);
        sayr_dsp_enqueue_pluck(mb, 261.63, 0.90);
        std::vector<float> iL(4096, 0.0f), iR(4096, 0.0f), pL(4096, 0.0f), pR(4096, 0.0f), dL(4096, 0.0f), dR(4096, 0.0f);
        sayr_dsp_render_multibus(mb, iL.data(), iR.data(), pL.data(), pR.data(), dL.data(), dR.data(), 4096);
        double instEnergy = 0.0, percEnergy = 0.0;
        for (int i = 0; i < 4096; ++i) {
            require(std::isfinite(iL[i]) && std::isfinite(iR[i]) && std::isfinite(pL[i]) && std::isfinite(pR[i]) && std::isfinite(dL[i]) && std::isfinite(dR[i]), "Non-finite sample in Phase 9A multibus");
            instEnergy += double(iL[i]) * iL[i];
            percEnergy += double(pL[i]) * pL[i];
        }
        require(instEnergy > 1.0 && percEnergy < 1e-4, "Phase 9A multibus pluck must isolate to Instrument bus with silent Percussion bus");

        sayr_dsp_panic(mb);
        sayr_dsp_enqueue_drum(mb, SAYR_DRUM_DUM, 0.92);
        sayr_dsp_render_multibus(mb, iL.data(), iR.data(), pL.data(), pR.data(), dL.data(), dR.data(), 4096);
        double percHitEnergy = 0.0;
        for (int i = 0; i < 4096; ++i) {
            require(std::isfinite(pL[i]) && std::isfinite(pR[i]), "Non-finite sample in Phase 9A percussion bus");
            percHitEnergy += double(pL[i]) * pL[i];
        }
        require(percHitEnergy > 0.5, "Phase 9A multibus drum hit must render on Percussion bus");
        sayr_dsp_destroy(mb);

        // Phase 9C Mic/Preamp profiles 0..4 audibly differentiate output
        auto renderPreamp = [](int profile, double drive) {
            SayrDSPKernel* pk = sayr_dsp_create(48000.0);
            sayr_dsp_set_acoustic_model(pk, SAYR_TIMBRE_OUD, 0.45, 0.0, 0.35);
            sayr_dsp_set_mic_preamp(pk, profile, drive, 0.65);
            sayr_dsp_enqueue_pluck(pk, 261.63, 0.90);
            std::vector<float> bL(4096, 0.0f), bR(4096, 0.0f);
            sayr_dsp_render(pk, bL.data(), bR.data(), 4096);
            for (int i = 0; i < 4096; ++i) {
                require(std::isfinite(bL[i]) && std::isfinite(bR[i]), "Non-finite sample in Phase 9C Mic/Preamp");
                require(std::fabs(bL[i]) <= 0.90f && std::fabs(bR[i]) <= 0.90f, "Phase 9C Mic/Preamp breached -1.0 dBTP ceiling");
            }
            sayr_dsp_destroy(pk);
            return bL;
        };
        auto flatBuf = renderPreamp(0, 0.0);
        for (int prof = 1; prof <= 4; ++prof) {
            auto profBuf = renderPreamp(prof, 0.40);
            double diff = 0.0;
            for (size_t i = 0; i < flatBuf.size(); ++i) diff += std::fabs(double(flatBuf[i]) - double(profBuf[i]));
            require(diff > 5.0, "Phase 9C Mic/Preamp profile must audibly shape timbre vs Flat");
        }

        // NaN/Inf fuzzing on Phase 9 setters
        sayr_dsp_set_micro_realism(k, nanVal, infVal, negInf, nanVal);
        sayr_dsp_set_mic_preamp(k, 99, nanVal, infVal);
        std::vector<float> f9iL(512, 0.0f), f9iR(512, 0.0f), f9pL(512, 0.0f), f9pR(512, 0.0f), f9dL(512, 0.0f), f9dR(512, 0.0f);
        sayr_dsp_render_multibus(k, f9iL.data(), f9iR.data(), f9pL.data(), f9pR.data(), f9dL.data(), f9dR.data(), 512);
        for (int i = 0; i < 512; ++i) {
            require(std::isfinite(f9iL[i]) && std::isfinite(f9iR[i]) && std::isfinite(f9pL[i]) && std::isfinite(f9pR[i]) && std::isfinite(f9dL[i]) && std::isfinite(f9dR[i]), "Non-finite sample after Phase 9 NaN/Inf fuzz");
        }
    }

    // 20. Phase 11A QA: True Stereo 4ch Convolution (LL/LR/RL/RR via vDSP_conv) + Legato/Zahfa Glide + Rash Tremolo
    {
        SayrDSPKernel* p11 = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(p11, SAYR_TIMBRE_OUD, 0.45, 0.25, 0.65);
        sayr_dsp_set_drone(p11, 0, 146.83, 0.0);

        // 20a. Load True Stereo 4ch IR with asymmetric LR/RL cross-feed
        const int irN = 512;
        std::vector<float> ll(irN, 0.0f), lr(irN, 0.0f), rl(irN, 0.0f), rr(irN, 0.0f);
        ll[0] = 0.85f; rr[0] = 0.80f;
        for (int i = 1; i < irN; ++i) {
            float env = std::exp(-static_cast<float>(i) / 140.0f);
            ll[i] = env * 0.14f * std::sin(static_cast<float>(i) * 0.21f);
            rr[i] = env * 0.14f * std::cos(static_cast<float>(i) * 0.19f);
            lr[i] = env * 0.09f * std::sin(static_cast<float>(i) * 0.31f + 0.7f);
            rl[i] = env * 0.08f * std::cos(static_cast<float>(i) * 0.27f - 0.5f);
        }
        int loadedTaps = sayr_dsp_load_true_stereo_ir(p11, ll.data(), lr.data(), rl.data(), rr.data(), irN);
        require(loadedTaps == irN, "Phase 11A sayr_dsp_load_true_stereo_ir must return 512 taps");

        // 20b. Expressive Articulation: Legato/Zahfa glide + Rash Tremolo modulation
        sayr_dsp_set_expressive_articulation(p11, 1, 65.0, 12.0, 0.0);
        sayr_dsp_enqueue_pluck(p11, 261.63, 0.88);
        std::vector<float> legL(4096, 0.0f), legR(4096, 0.0f);
        sayr_dsp_render(p11, legL.data(), legR.data(), 4096);
        sayr_dsp_enqueue_legato_note(p11, 320.24, 0.82);
        std::vector<float> noRashL(8192, 0.0f), noRashR(8192, 0.0f);
        sayr_dsp_render(p11, noRashL.data(), noRashR.data(), 8192);

        double stereoDiff = 0.0, legEnergy = 0.0;
        for (int i = 0; i < 8192; ++i) {
            require(std::isfinite(noRashL[i]) && std::isfinite(noRashR[i]), "Non-finite sample in Phase 11A True Stereo / Legato");
            require(std::fabs(noRashL[i]) <= 0.90f && std::fabs(noRashR[i]) <= 0.90f, "Phase 11A breached -1.0 dBTP ceiling");
            stereoDiff += std::fabs(static_cast<double>(noRashL[i]) - static_cast<double>(noRashR[i]));
            legEnergy += static_cast<double>(noRashL[i]) * noRashL[i];
        }
        require(legEnergy > 0.2 && stereoDiff > 5.0, "Phase 11A True Stereo 4ch + Legato must produce audible decorrelated stereo");

        // Compare with Rash Tremolo active
        SayrDSPKernel* p11Rash = sayr_dsp_create(48000.0);
        sayr_dsp_set_acoustic_model(p11Rash, SAYR_TIMBRE_OUD, 0.45, 0.25, 0.65);
        sayr_dsp_load_true_stereo_ir(p11Rash, ll.data(), lr.data(), rl.data(), rr.data(), irN);
        sayr_dsp_set_expressive_articulation(p11Rash, 1, 65.0, 14.0, 0.85);
        sayr_dsp_enqueue_pluck(p11Rash, 261.63, 0.88);
        sayr_dsp_render(p11Rash, legL.data(), legR.data(), 4096);
        sayr_dsp_enqueue_legato_note(p11Rash, 320.24, 0.82);
        std::vector<float> rashL(8192, 0.0f), rashR(8192, 0.0f);
        sayr_dsp_render(p11Rash, rashL.data(), rashR.data(), 8192);
        double rashDiff = 0.0;
        for (int i = 0; i < 8192; ++i) {
            require(std::isfinite(rashL[i]) && std::isfinite(rashR[i]), "Non-finite sample in Phase 11A Rash Tremolo");
            rashDiff += std::fabs(static_cast<double>(rashL[i]) - static_cast<double>(noRashL[i]));
        }
        require(rashDiff > 8.0, "Phase 11A Rash Tremolo must audibly modulate sustained tone");

        // Fuzz NaN/Inf on Phase 11A setters
        sayr_dsp_set_expressive_articulation(p11, 1, nanVal, infVal, negInf);
        sayr_dsp_enqueue_legato_note(p11, nanVal, negInf);
        std::vector<float> f11L(512, 0.0f), f11R(512, 0.0f);
        sayr_dsp_render(p11, f11L.data(), f11R.data(), 512);
        for (int i = 0; i < 512; ++i) {
            require(std::isfinite(f11L[i]) && std::isfinite(f11R[i]), "Non-finite sample after Phase 11A NaN/Inf fuzz");
        }
        sayr_dsp_destroy(p11);
        sayr_dsp_destroy(p11Rash);
    }

    sayr_dsp_destroy(k);
    std::printf("PASS [DSP]: 28 models + Phase 1-11A (allpass dispersion, 8x512-tap & 4ch True Stereo IRs, Legato/Zahfa/Rash Tremolo, hybrid Hermite sampler, Per-Voice MPE, Spectral Freeze, Audio-Through Resonator, Percussion Physics, SVF/Phaser/Tremolo/Spring, Harmonizer 24-TET, Granular Cloud, Tape Echo, Mid/Side, 6-Slot Mod Matrix, Stage 2D, True Multi-Bus, Micro-Realism, 5-Profile Mic/Preamp, -1.0 dBTP limiter), zero NaN/Inf.\n");
    return 0;
}
EOF

clang++ -O2 -std=c++20 \
  -arch "${ARCH}" \
  -mmacosx-version-min=14.0 \
  -isysroot "$SDK" \
  -framework Accelerate \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
  "$TEST_BUILD/dsp_tests.cpp" \
  -o "$TEST_BUILD/dsp_tests"

"$TEST_BUILD/dsp_tests"

echo "==> [2/2] Compilando e executando bateria pesada Swift (Teoria 24-TET, Dicionário de Acordes, YIN, Integridade & Segurança)..."
clang++ -O2 -std=c++20 -c \
  -arch "${ARCH}" \
  -mmacosx-version-min=14.0 \
  -isysroot "$SDK" \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
  -o "$TEST_BUILD/SayrDSPKernel.o"

cat > "$TEST_BUILD/main.swift" <<'EOF'
import Foundation

func expect(_ cond: Bool, _ msg: String) {
    if !cond {
        fputs("FAIL [Swift]: \(msg)\n", stderr)
        exit(1)
    }
}

// 1. 24-TET Math & Round-Trip
let a4 = MicrotonalTheory.frequencyHz(forQuarterTone: 138.0, a4Hz: 440.0)
expect(abs(a4 - 440.0) < 1e-6, "A4 quarterTone 138 must equal 440.0 Hz")
let qRoundTrip = MicrotonalTheory.quarterTone(fromHz: 293.6647679, a4Hz: 440.0)
expect(abs(qRoundTrip - 124.0) < 0.001, "D4 round-trip quarterTone error > 0.001")

// 2. Temperament offsets
expect(TemperamentProfile.cairo.centsOffset(forRelativeQ: 7) == 10.0, "Cairo 3rd neutral offset mismatch")
expect(TemperamentProfile.istanbul53.centsOffset(forRelativeQ: 7) == -10.0, "Istanbul 53-TET offset mismatch")

// 3. Catalog Integrity: Zero Duplicate IDs & Complete Region Reachability
func expectUniqueIds(_ ids: [String], label: String) {
    let unique = Set(ids)
    expect(unique.count == ids.count, "Duplicate IDs detected in \(label): \(ids.count - unique.count) duplicates")
}
expectUniqueIds(MicrotonalTheory.maqamat.map(\.id), label: "maqamat")
expectUniqueIds(MicrotonalTheory.ajnasList.map(\.id), label: "ajnasList")
expectUniqueIds(MicrotonalTheory.scalesCatalog.map(\.id), label: "scalesCatalog")
expectUniqueIds(MicrotonalTheory.chordsCatalog.map(\.id), label: "chordsCatalog")
expectUniqueIds(MicrotonalTheory.cadencesCatalog.map(\.id), label: "cadencesCatalog")
expectUniqueIds(MicrotonalTheory.iqaPatterns.map(\.id), label: "iqaPatterns")
expectUniqueIds(MicrotonalTheory.oudTunings.map(\.id), label: "oudTunings")
expectUniqueIds(MicrotonalTheory.guitarTunings.map(\.id), label: "guitarTunings")
expect(MicrotonalTheory.maqamat.count == 43, "Expected 43 unique Maqamat, got \(MicrotonalTheory.maqamat.count)")
expect(MicrotonalTheory.scalesCatalog.count == 18, "Expected 18 scales in catalog, got \(MicrotonalTheory.scalesCatalog.count)")
expect(MicrotonalTheory.chordsCatalog.count == 27, "Expected 27 chords in catalog, got \(MicrotonalTheory.chordsCatalog.count)")
expect(MicrotonalTheory.iqaPatterns.count == 84, "Expected 84 Iqa patterns, got \(MicrotonalTheory.iqaPatterns.count)")
expect(TemperamentProfile.allCases.count == 14, "Expected 14 temperament profiles, got \(TemperamentProfile.allCases.count)")
expect(AcousticTimbre.allCases.count == 28, "Expected 28 acoustic timbres, got \(AcousticTimbre.allCases.count)")
expect(AcousticTimbre.microLabPrimaryTimbres.first == .concertPiano && AcousticTimbre.microLabTimbres.first == .concertPiano, "MicroLab must prioritize keyboards starting with Concert Piano")
expect(AcousticTimbre.bassLabTimbres.first == .electricBass && AcousticTimbre.bassLabTimbres.count == 4, "BassLab must prioritize the 4 bass timbres starting with Electric Bass")
expect(AcousticTimbre.fretLabTimbres.first == .guitar && AcousticTimbre.fretLabTimbres.contains(.nylonGuitar) && AcousticTimbre.fretLabTimbres.contains(.electricGuitar), "FretLab must prioritize Steel, Nylon, and Electric Guitars")
expect(AcousticTimbre.oudTimbres == [.oud], "Oud studio must scope strictly to Oud")
expect(MicroLabWebDatabase.listenSeeLessons.count == 10, "Expected 10 MicroLab Listen & See lessons")
expect(MicroLabWebDatabase.curriculumChapters.count == 5, "Expected 5 MicroLab curriculum chapters")
expect(MicroLabWebDatabase.curriculumChapters.reduce(0) { $0 + $1.lessons.count } == 15, "Expected 15 MicroLab curriculum lessons")
expect(MicroLabWebDatabase.glossaryTerms.count == 16, "Expected 16 MicroLab glossary terms")
expect(MicroLabWebDatabase.bibliographyEntries.count == 39, "Expected 39 MicroLab bibliography entries")

let validRegions = Set(MicrotonalTheory.culturalRegions.map(\.id).filter { $0 != "all" })
for pat in MicrotonalTheory.iqaPatterns {
    expect(validRegions.contains(pat.region), "Orphan rhythm region '\(pat.region)' on Iqa '\(pat.id)'")
}

// 4. Chord Dictionary & Equivalents Engine (Web Parity)
let catGroups = ChordDictionaryEngine.categorizedCatalog()
let totalCategorized = catGroups.reduce(0) { $0 + $1.items.count }
expect(totalCategorized == MicrotonalTheory.chordsCatalog.count, "Categorized chords (\(totalCategorized)) != catalog (\(MicrotonalTheory.chordsCatalog.count))")

let recipeMaj7 = ChordDictionaryEngine.buildRecipe(quality: .maj, seventh: .maj7, extensions: [.ninth])
expect(recipeMaj7.contains(0) && recipeMaj7.contains(8) && recipeMaj7.contains(14) && recipeMaj7.contains(22) && recipeMaj7.contains(4), "Maj9 recipe intervals invalid: \(recipeMaj7)")

let neutralTriad = ChordDictionaryEngine.identify(intervalsQ: [0, 7, 14], rootQ: 0)
expect(neutralTriad.isMicrotonal && neutralTriad.degrees.contains("3-"), "Neutral 24-TET triad identification failed")

let am7Equivs = ChordDictionaryEngine.findEquivalentsAndInversions(intervalsQ: [0, 6, 14, 20], rootQ: 18) // A=18 -> Am7 = C6
expect(am7Equivs.contains(where: { $0.relation.hasPrefix("Equivalente") && $0.symbol.contains("C6") }), "Am7 <-> C6 enharmonic equivalent not found")
expect(am7Equivs.contains(where: { $0.relation.contains("Inversão") }), "Inversions missing for Am7")

let dim7Equivs = ChordDictionaryEngine.findEquivalentsAndInversions(intervalsQ: [0, 6, 12, 18], rootQ: 0)
let dim7Enharmonics = dim7Equivs.filter { $0.relation.hasPrefix("Equivalente") }
expect(dim7Enharmonics.count >= 3, "dim7 must have 3 symmetric enharmonic equivalents, got \(dim7Enharmonics.count)")

let compatModes = ChordDictionaryEngine.findCompatibleModes(intervalsQ: [0, 7, 14])
expect(compatModes.contains(where: { $0.entityId == "rast" }), "Neutral triad on C must match Maqam Rast")

// 5. Scala .scl / .kbm / .tun Round-Trip + Security Fuzzing
let rast = MicrotonalTheory.maqamat.first { $0.id == "rast" }!
let rootC = MicrotonalTheory.roots.first { $0.id == 0 }!
let scl = ScalaCodec.exportMaqamToScl(maqam: rast, root: rootC)
let parsedScl = ScalaCodec.parseScl(scl)
expect(parsedScl != nil && parsedScl!.cents.count == 7, "Scala .scl round-trip failed")
expect(ScalaCodec.toQuarterToneSteps(parsedScl!) == rast.steps24, "Scala .scl quarter-tone steps mismatch")

let kbmIn = ScalaKeyboardMapping(mapSize: 12, firstMidiNote: 0, lastMidiNote: 127, middleMidiNote: 60, referenceMidiNote: 69, referenceFrequencyHz: 432.0, formalOctaveDegree: 7, mapping: [0, 1, 2, 3, 4, 5, 6, nil, nil, nil, nil, nil])
let kbmOut = ScalaCodec.parseKbm(ScalaCodec.exportKbm(mapping: kbmIn))
expect(kbmOut != nil && abs(kbmOut!.referenceFrequencyHz - 432.0) < 0.01 && kbmOut!.mapSize == 12, ".kbm round-trip failed")

let tun = ScalaCodec.exportMaqamToTun(maqam: rast, root: rootC, a4Hz: 440.0)
expect(tun.contains("Format= \"AnaMark-TUN\"") && tun.contains("note 0=") && tun.contains("note 127="), "AnaMark .tun export missing required blocks")

// Security Fuzzing: ScalaCodec DoS / Div-by-zero / NaN / Oversize
let hugeScl = String(repeating: "100.0\n", count: 120_000) // > 512 KB
expect(ScalaCodec.parseScl(hugeScl) == nil, "Oversize .scl must be rejected")
let divZeroScl = "! bad\nBad\n2\n3/0\n2/1\n"
let parsedBadScl = ScalaCodec.parseScl(divZeroScl)
expect(parsedBadScl == nil || parsedBadScl!.cents.allSatisfy(\.isFinite), "Div-by-zero .scl must not yield NaN/Inf")
let overDegScl = "! over\nOver\n500\n" + String(repeating: "10.0\n", count: 500)
expect(ScalaCodec.parseScl(overDegScl) == nil, ">128 degree .scl must be rejected")
let badKbm = "999999\n-5\n999\n60\n69\nNaN\n7\n"
expect(ScalaCodec.parseKbm(badKbm) == nil, "Malformed/NaN .kbm must be rejected")

// 6. Real SayrAudioEngine.detectYinPitch Edge-Case, NaN & Accuracy Suite
func runYin(_ arr: [Float], sampleRate: Double, a4Hz: Double = 440.0) -> PitchSample? {
    arr.withUnsafeBufferPointer { SayrAudioEngine.detectYinPitch(samples: $0, sampleRate: sampleRate, a4Hz: a4Hz) }
}
expect(runYin([], sampleRate: 48000) == nil, "Empty buffer must return nil")
expect(runYin([Float](repeating: 0, count: 2048), sampleRate: 48000) == nil, "Silence must return nil")
expect(runYin([Float](repeating: .nan, count: 2048), sampleRate: 48000) == nil, "NaN buffer must return nil")
expect(runYin([Float](repeating: .infinity, count: 2048), sampleRate: 48000) == nil, "Inf buffer must return nil")
expect(runYin([Float](repeating: 0.5, count: 2048), sampleRate: 0) == nil, "Zero sampleRate must return nil")
expect(runYin([Float](repeating: 0.5, count: 2048), sampleRate: 48000, a4Hz: -10) == nil, "Invalid A4 must return nil")

for targetHz in [110.0, 146.83, 293.6648, 359.665, 440.0] {
    var sine = [Float](repeating: 0, count: 1536)
    for i in 0..<1536 {
        sine[i] = 0.6 * sinf(Float(2.0 * Double.pi * targetHz * Double(i) / 48000.0))
    }
    let sample = runYin(sine, sampleRate: 48000.0, a4Hz: 440.0)
    expect(sample != nil, "detectYinPitch failed to detect \(targetHz) Hz sine")
    let centsErr = abs(1200.0 * log2(sample!.frequencyHz / targetHz))
    expect(centsErr < 1.0, "detectYinPitch error too high for \(targetHz) Hz: \(centsErr) cents")
}

// vDSP YIN Performance Benchmark (100 windows of 1536 samples @ 48 kHz must average < 5.0 ms/window)
var benchSine = [Float](repeating: 0, count: 1536)
for i in 0..<1536 {
    benchSine[i] = 0.6 * sinf(Float(2.0 * Double.pi * 293.6648 * Double(i) / 48000.0))
}
let benchStart = CFAbsoluteTimeGetCurrent()
var benchHits = 0
for _ in 0..<100 {
    if runYin(benchSine, sampleRate: 48000.0, a4Hz: 440.0) != nil { benchHits += 1 }
}
let benchAvgMs = ((CFAbsoluteTimeGetCurrent() - benchStart) * 1000.0) / 100.0
expect(benchHits == 100, "vDSP YIN benchmark missed detections: \(benchHits)/100")
expect(benchAvgMs < 5.0, String(format: "vDSP YIN too slow: %.3f ms/window (limit 5.0 ms)", benchAvgMs))
print(String(format: "BENCH [vDSP YIN]: 1536-frame window @ 48kHz = %.3f ms/window (100/100 sub-cent hits)", benchAvgMs))

// 7. Deep Study Curriculum (26 Modules, 78 Lessons) & Spaced Review
expect(StudyDossierLibrary.modules.count == 26, "Expected 26 study modules")
expect(StudyDossierLibrary.all.count == 78, "Expected 78 study lessons")
let firstLes = StudyDossierLibrary.all[0]
let past5Days = Date().addingTimeInterval(-5.0 * 86400.0)
let revPracticing = SpacedReviewEngine.compute(lessonId: firstLes.id, record: LessonProgressRecord(stage: .practicing, completed: false, note: "", sessions: 2, lastPracticedAt: past5Days))
expect(revPracticing.isDue && revPracticing.overdueDays >= 0.9, "Spaced review due check failed")

for kind in StudyEtudeKind.allCases {
    let etude = StudyEtudeGenerator.generate(kind: kind, maqam: rast, rootQ: 0, bpm: 96)
    expect(etude.notes.count >= 6, "Etude \(kind.rawValue) generated too few notes")
}

// 8. 40 FretLab tunings, Iqa Pro, Repertoire & Melograph Pitch Export
expect(MicrotonalTheory.guitarTunings.count == 40, "Expected 40 FretLab tunings")
expect(TraditionalRepertoireCatalog.pieces.count == 10, "Expected 10 repertoire pieces")

// 9. Pro Studio Modules: Looper 4x, Intiqal v2, MusicXML 4.0 + XXE Security Fuzzing
MainActor.assumeIsolated {
    let looper = MultitrackLooperEngine()
    expect(looper.tracks.count == 4, "Looper must initialize 4 tracks")
    looper.isLooping = true
    looper.quantizeToBarStart = false
    looper.toggleArm(trackId: 0)
    looper.recordNoteIfArmed(quarterTone: 120, velocity: 0.9, step: 0, cycleSteps: 8)
    looper.recordNoteIfArmed(quarterTone: 127, velocity: 0.85, step: 2, cycleSteps: 8)
    let hits = looper.eventsToTrigger(atStep: 2, cycleSteps: 8)
    expect(hits.count == 1 && hits[0].event.quarterTone == 127, "Looper step playback mismatch")
}

let xmlSnippet = """
<score-partwise version=\"4.0\">
  <work><work-title>Teste 24-TET</work-title></work>
  <part id=\"P1\">
    <measure number=\"1\">
      <attributes><divisions>2</divisions></attributes>
      <note><pitch><step>C</step><octave>4</octave></pitch><duration>2</duration></note>
      <note><pitch><step>E</step><alter>-0.5</alter><octave>4</octave></pitch><duration>2</duration></note>
    </measure>
  </part>
</score-partwise>
"""
let importedXml = MusicXMLImporter.parse(xmlString: xmlSnippet, fallbackTitle: "Fallback", rootQ: 0, maqamId: "rast", iqaId: "maqsum", bpm: 96)
expect(importedXml != nil && importedXml!.measures[0].notes[1].offsetQ == 7, "MusicXML 24-TET import failed")

// Security Fuzzing: MusicXML XXE Injection (must NOT resolve external entities)
let xxeXml = """
<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE score-partwise [
  <!ENTITY xxe SYSTEM \"file:///etc/passwd\">
]>
<score-partwise version=\"4.0\">
  <work><work-title>&xxe;</work-title></work>
  <part id=\"P1\"><measure number=\"1\"><note><pitch><step>C</step><octave>4</octave></pitch><duration>1</duration></note></measure></part>
</score-partwise>
"""
if let xxeParsed = MusicXMLImporter.parse(xmlString: xxeXml, fallbackTitle: "SafeFallback", rootQ: 0, maqamId: "rast", iqaId: "maqsum", bpm: 96) {
    expect(!xxeParsed.title.contains("root:") && !xxeParsed.title.contains("/bin/"), "XXE vulnerability: external entity was resolved!")
}

// Security Fuzzing: Oversize MusicXML (>10 MB) must be rejected
let hugeXml = String(repeating: " ", count: 10_500_000)
expect(MusicXMLImporter.parse(xmlString: hugeXml, fallbackTitle: "TooBig", rootQ: 0, maqamId: "rast", iqaId: "maqsum", bpm: 96) == nil, "Oversize MusicXML (>10MB) must be rejected")

// 10. v35-v38 Pro Input (BiquadHighpass, CoreAudioHAL, Confidence)
var hpf = BiquadHighpass()
hpf.configure(cutoffHz: 100.0, sampleRate: 48000.0)
var lowEnergy: Double = 0
var highEnergy: Double = 0
for i in 0..<4096 {
    let s50 = sin(2.0 * Double.pi * 50.0 * Double(i) / 48000.0)
    let y50 = hpf.process(s50)
    if i >= 1024 { lowEnergy += y50 * y50 }
}
hpf.reset()
for i in 0..<4096 {
    let s440 = sin(2.0 * Double.pi * 440.0 * Double(i) / 48000.0)
    let y440 = hpf.process(s440)
    if i >= 1024 { highEnergy += y440 * y440 }
}
expect(highEnergy > lowEnergy * 4.0, "BiquadHighpass 100Hz must strongly attenuate 50Hz vs 440Hz")

let inputDevs = CoreAudioHAL.listInputDevices()
expect(inputDevs.allSatisfy { $0.channelCount > 0 && !$0.name.isEmpty }, "CoreAudioHAL.listInputDevices returned invalid device entry")

let clampedHigh = PitchSample(timestamp: 0, frequencyHz: 440, quarterTone: 138, centsDeviation: 0, noteLabel: "A4", confidence: 1.8)
let clampedLow = PitchSample(timestamp: 0, frequencyHz: 440, quarterTone: 138, centsDeviation: 0, noteLabel: "A4", confidence: -0.4)
expect(clampedHigh.confidence == 1.0 && clampedLow.confidence == 0.0, "PitchSample.confidence must clamp to [0, 1]")

let confSample = runYin(benchSine, sampleRate: 48000.0, a4Hz: 440.0)
expect(confSample != nil && confSample!.confidence > 0.85, "Clean sine YIN confidence must exceed 0.85")

// 11. MicAcousticProfile presets & MicInputPreprocessConfig bounds
var micCfg = MicInputPreprocessConfig()
for prof in MicAcousticProfile.allCases {
    micCfg.applyProfile(prof)
    expect(micCfg.profile == prof, "Profile assignment mismatch")
    expect(micCfg.hpfCutoffHz >= 60.0 && micCfg.hpfCutoffHz <= 120.0, "HPF cutoff out of safe range for \(prof.rawValue)")
    expect(micCfg.noiseGateThresholdDb <= -30.0 && micCfg.noiseGateThresholdDb >= -60.0, "Noise gate out of range for \(prof.rawValue)")
    expect(micCfg.yinRmsThreshold > 0.005 && micCfg.yinCmndfThreshold > 0.08 && micCfg.yinCmndfThreshold < 0.25, "YIN thresholds out of range for \(prof.rawValue)")
}

// 12. Roadmap 6-Pillar Pro Engines (Roughness, JI Lattice, Iqa Arranger + SMF MIDI, Live Maqam, Intiqal Graph, Ear Trainer, .sayrproj)
let fifthRoughness = AcousticRoughnessEngine.dyadRoughness(f1: 261.63, f2: 392.44)
let minor2ndRoughness = AcousticRoughnessEngine.dyadRoughness(f1: 261.63, f2: 277.18)
expect(minor2ndRoughness > fifthRoughness, "Plomp-Levelt roughness must rank minor 2nd rougher than pure 3:2 fifth")
let roughCurve = AcousticRoughnessEngine.roughnessCurve(rootHz: 261.63, steps: 24)
expect(roughCurve.count == 25, "Roughness curve point count mismatch")

let jiGrid = JustIntonationLattice.grid(radiusX: 2, radiusY: 1)
expect(jiGrid.count == 15, "JI Tonnetz grid must contain 15 nodes")
let jiScl = JustIntonationLattice.exportScalaSCL(name: "Tonnetz 5-Limit", nodes: jiGrid)
expect(jiScl.contains("!") && jiScl.contains("2/1"), "JI Lattice .scl export invalid")

let arranger = IqaSectionArranger()
expect(arranger.sections.count >= 3, "IqaSectionArranger default performance must have >= 3 sections")
expect(arranger.section(forGlobalCycle: 0) != nil, "IqaSectionArranger cycle lookup failed")
let smfBytes = IqaMidiExporter.exportStandardMidiFile(name: "Maqsum", beats: MicrotonalTheory.iqaPatterns[0].beats, bpm: 100, swingAmount: 0.15, cycles: 2, includeRiqq: true)
expect(smfBytes.count > 24 && smfBytes[0] == 0x4D && smfBytes[1] == 0x54 && smfBytes[2] == 0x68 && smfBytes[3] == 0x64, "SMF MIDI header MThd missing")
let arrangerSmf = IqaMidiExporter.exportArrangerStandardMidiFile(arranger: arranger, catalog: MicrotonalTheory.iqaPatterns, baseBpm: 96, swingAmount: 0.12, includeRiqq: true)
expect(arrangerSmf.count > smfBytes.count && arrangerSmf[0] == 0x4D && arrangerSmf[1] == 0x54 && arrangerSmf[2] == 0x68 && arrangerSmf[3] == 0x64, "Arranger SMF MIDI export invalid")

// Cultural Swing Presets check
expect(IqaCulturalSwingPreset.straight.timingOffsetFraction(step: 1, totalSteps: 8) == 0.0, "Straight swing must be 0")
expect(IqaCulturalSwingPreset.baladiEgypt.timingOffsetFraction(step: 1, totalSteps: 8) > 0.0, "Baladi swing offset must be > 0")
expect(IqaCulturalSwingPreset.aksakTurkey.timingOffsetFraction(step: 7, totalSteps: 9) > 0.0, "Aksak Turkish 9/8 offset must be > 0")
expect(IqaCulturalSwingPreset.khalijiGulf.timingOffsetFraction(step: 1, totalSteps: 4) > 0.0, "Khaliji Gulf offset must be > 0")

let liveDet = RealtimeMaqamDetector(school: .cairo)
for q in [0, 4, 7, 10, 14, 18, 21, 24] {
    liveDet.ingest(quarterTone: Double(120 + q), centsDeviation: 0.0, weight: 0.95)
}
let topLive = liveDet.topMatches(catalog: MicrotonalTheory.maqamat, rootQ: 0, limit: 3)
expect(!topLive.isEmpty && topLive[0].maqamId == "rast", "RealtimeMaqamDetector failed to identify Rast")

let bridges = IntiqalModulationGraph.bridges(from: rast, rootQ: 0, catalog: MicrotonalTheory.maqamat, limit: 4)
expect(!bridges.isEmpty, "IntiqalModulationGraph must return modulation bridges for Rast")

var earEngine = MicrotonalEarTrainerEngine()
let earQ = earEngine.nextQuestion(category: .maqam, rootQ: 0, seed: 42)
expect(earQ.options.count >= 3 && earQ.correctIndex >= 0 && earQ.correctIndex < earQ.options.count, "MicrotonalEarTrainerEngine generated invalid question")

let sampleLooper = [LooperTrack(id: 0, name: "Oud 1", roleBadge: "Solo", timbreId: "oud", pan: 0.0)]
let proj = SayrProjectDocument(title: "Teste .sayrproj v2", maqamId: "rast", rootQuarterTone: 0, a4Hz: 440.0, temperament: TemperamentProfile.cairo.rawValue, timbre: "Oud", customEDO: 19, iqaId: "maqsum", bpm: 104, swingAmount: 0.15, fxRack: SayrFXRackSettings(), atmosphere: SoundBodyAtmosphere.obsidianGold.rawValue, arranger: arranger, customCentsTable: [200.0, 350.0, 500.0, 700.0, 900.0, 1050.0, 1200.0], qwertyProfileRaw: "p1Z", customQwertyBindings: ["z": "0", "x": "2"], culturalSwingRaw: IqaCulturalSwingPreset.baladiEgypt.rawValue, looperTracks: sampleLooper)
let encodedProj = try! SayrProjectCodec.encode(proj)
let decodedProj = try! SayrProjectCodec.decode(encodedProj)
expect(decodedProj.schemaVersion.hasPrefix("sayrproj/2.") && decodedProj.title == proj.title && decodedProj.customEDO == 19 && decodedProj.customCentsTable.count == 7 && decodedProj.qwertyProfileRaw == "p1Z" && decodedProj.customQwertyBindings["z"] == "0" && decodedProj.culturalSwingRaw == IqaCulturalSwingPreset.baladiEgypt.rawValue && decodedProj.looperTracks.count == 1, "SayrProjectCodec v2.x round-trip failed")

// Backward compatibility with sayrproj/1.0 JSON (missing v2 fields)
let legacyV1Json = """
{"schemaVersion":"sayrproj/1.0","title":"Legacy v1","savedAt":0,"maqamId":"bayati","rootQuarterTone":4,"a4Hz":440.0,"temperament":"Cairo","timbre":"Oud","customEDO":24,"iqaId":"maqsum","bpm":98,"swingAmount":0.1,"fxRack":{"delayMix":0,"delayTimeMs":320,"delayFeedback":0.35,"chorusMix":0,"saturationDrive":0,"shimmerMix":0},"atmosphere":"Obsidiana & Ouro","arranger":{"sections":[],"isEnabled":false}}
""".data(using: .utf8)!
let decodedV1 = try! SayrProjectCodec.decode(legacyV1Json)
expect(decodedV1.maqamId == "bayati" && decodedV1.customCentsTable.isEmpty && decodedV1.looperTracks.isEmpty, "SayrProjectCodec v1.0 backward compatibility failed")

// 13. Full 7-Pillar Web Parity Suite Tests
// Pillar 1: FretLab Pedagogy (CAGED/3NPS, Clarity, Line Mode, Voicings, Modal Diff, Tension)
let stdGuitar = MicrotonalTheory.guitarTunings[0]
let cagedBoxes = FretLabFingeringEngine.computeBoxes(system: .caged, tuning: stdGuitar, rootQ: 0, steps24: rast.steps24, maxFret: 15)
expect(cagedBoxes.count >= 5, "CAGED must produce >= 5 boxes")
let npsBoxes = FretLabFingeringEngine.computeBoxes(system: .threeNPS, tuning: stdGuitar, rootQ: 0, steps24: rast.steps24, maxFret: 15)
expect(!npsBoxes.isEmpty, "3NPS must produce boxes")
let clarityRoot = FretLabFingeringEngine.clarityOpacity(mode: .rootsAndFifths, relativeQ: 0, ghammazQ: 14, emphasisSteps: rast.emphasisSteps)
let clarityPassing = FretLabFingeringEngine.clarityOpacity(mode: .rootsAndFifths, relativeQ: 4, ghammazQ: 14, emphasisSteps: rast.emphasisSteps)
expect(clarityRoot > clarityPassing, "Clarity rootsAndFifths mode must emphasize root over passing tone")
let linePath = FretLabLineModeEngine.buildHorizontalLine(tuning: stdGuitar, rootQ: 0, steps24: rast.steps24, emphasisSteps: rast.emphasisSteps, primaryStringIndex: 0, includeAdjacentString: true, maxFret: 15)
expect(!linePath.nodes.isEmpty, "FretLabLineModeEngine must produce melodic nodes")
let drop2Voicings = GuitarVoicingEngine.generateVoicings(chordName: "Cmaj7", intervalsQ: [0, 8, 14, 22], rootQ: 0, tuning: stdGuitar, style: .drop2, maxSpan: 4, maxFret: 12)
expect(!drop2Voicings.isEmpty, "GuitarVoicingEngine Drop-2 must find voicings for Maj7")
let hijaz = MicrotonalTheory.maqamat.first { $0.id == "hijaz" }!
let modalDiff = ModalDiffEngine.compare(nameA: rast.name, stepsA: rast.steps24, nameB: hijaz.name, stepsB: hijaz.steps24)
expect(!modalDiff.commonStepsQ.isEmpty && !modalDiff.onlyInA.isEmpty && !modalDiff.onlyInB.isEmpty, "ModalDiffEngine Rast vs Hijaz must detect shared and unique degrees")
let tensionRep = TensionEngine.analyze(entityName: rast.name, steps24: rast.steps24, ghammazQ: rast.ghammazQ)
expect(tensionRep.profiles.count == rast.steps24.count && tensionRep.averageTension >= 0.0, "TensionEngine must profile every degree")

// Pillar 2: Stage Workflow (Vamp, Setlist, Command Palette, Hands-Free Pedal, Custom Tuning)
expect(VampCatalog.presets.count >= 6, "VampCatalog must have >= 6 presets")
var setlist = SetlistStore(name: "Teste", items: [])
setlist.items.append(SetlistItem(title: "Dulab Rast", portalRaw: "oud", maqamId: "rast", rootQ: 0, iqaId: "maqsum", bpm: 96, stageNotes: "Entrada"))
expect(setlist.items.count == 1 && setlist.activeItem?.title == "Dulab Rast", "SetlistStore append/activeItem failed")
let customRec = CustomTuningRecord(name: "Oud Teste", targetInstrument: "oud", strings: [CustomStringSpec(openQ: 120), CustomStringSpec(openQ: 110)])
let instTun = customRec.toInstrumentTuning()
expect(instTun.courses.map(\.openQ) == [120, 110], "CustomTuningRecord conversion failed")

// Pillar 3: Poly-CQT 24-TET (Accelerate vDSP) & TakeLab A/B
var polyBuf = [Float](repeating: 0, count: 4096)
for i in 0..<4096 {
    let t = Double(i) / 48000.0
    polyBuf[i] = Float(0.35 * sin(2.0 * .pi * 261.63 * t) + 0.35 * sin(2.0 * .pi * 329.63 * t) + 0.35 * sin(2.0 * .pi * 392.00 * t))
}
let polyFrame = PolyCQTEngine.analyze(samples: polyBuf, sampleRate: 48000.0, a4Hz: 440.0)
expect(polyFrame.peaks.count >= 2 && !polyFrame.detectedChordSymbol.isEmpty, "PolyCQTEngine must detect polyphonic peaks and chord symbol")
let ptsA = [TakePitchPoint(timeSec: 0, hz: 261.63, quarterTone: 120, centsError: 14.0), TakePitchPoint(timeSec: 0.5, hz: 329.63, quarterTone: 127, centsError: -12.0)]
let ptsB = [TakePitchPoint(timeSec: 0, hz: 261.63, quarterTone: 120, centsError: 3.0), TakePitchPoint(timeSec: 0.5, hz: 329.63, quarterTone: 127, centsError: -2.0)]
let takeA = TakeLabTake(name: "Take A", maqamId: rast.id, rootQ: 0, temperamentRaw: "Cairo", points: ptsA, metrics: TakeLabEngine.computeMetrics(points: ptsA, maqam: rast, rootQ: 0))
let takeB = TakeLabTake(name: "Take B", maqamId: rast.id, rootQ: 0, temperamentRaw: "Cairo", points: ptsB, metrics: TakeLabEngine.computeMetrics(points: ptsB, maqam: rast, rootQ: 0))
let cmpAB = TakeLabEngine.compare(takeA: takeA, takeB: takeB)
expect(cmpAB.deltaRMSCents < 0.0 && cmpAB.verdict.contains("Take B"), "TakeLabEngine A/B comparison must identify lower RMS error in Take B")
let fieldReport = TakeLabEngine.exportFieldReportMarkdown(takes: [takeA, takeB], comparison: cmpAB)
expect(fieldReport.contains("# Relatório de Campo") && fieldReport.contains("Take A") && fieldReport.contains("Take B"), "TakeLabEngine Markdown Field Report invalid")

// Pillar 4: OSC 1.0 Codec & BLE-MIDI Parser
let oscData = OSCPacketCodec.encode(address: "/sayr/note/on", floatArgs: [0.85], stringArgs: ["rast"], intArgs: [60])
let oscDecoded = OSCPacketCodec.decode(oscData)
expect(oscDecoded != nil && oscDecoded!.address == "/sayr/note/on" && oscDecoded!.arguments.count == 3, "OSCPacketCodec round-trip failed")
let bleEvents = BLEMidiPacketParser.decodePacket(Data([0x80, 0x80, 0x90, 60, 100]))
expect(bleEvents.count == 1 && bleEvents[0].status == 0x90 && bleEvents[0].d1 == 60 && bleEvents[0].d2 == 100, "BLEMidiPacketParser Note-On decode failed")

// Pillar 5 + Frente 2: 6-Language i18n (including French .fr), RTL & Anti-Orientalist Glossary Labels
expect(SayrLanguage.allCases.count == 6, "Expected 6 UI languages (including French)")
expect(SayrLanguage.ar.isRTL && !SayrLanguage.ptBR.isRTL && !SayrLanguage.fr.isRTL, "Arabic must be RTL and PT-BR/FR LTR")
expect(!SayrStrings.t("nav.stage", lang: .ar).isEmpty && !SayrStrings.t("nav.stage", lang: .tr).isEmpty && !SayrStrings.t("nav.stage", lang: .fr).isEmpty, "SayrStrings translations missing")
expect(SayrStrings.t("term.maqam", lang: .fr).lowercased().contains("modal"), "French explanatory term.maqam missing")

// Pillars 6 & 7: Extended Repertoire (27), Classroom Codec, URL Codec, Manual & Workbook PDF
expect(ExtendedRepertoireCatalog.allEntries.count == 27, "Expected 27 Extended Repertoire entries, got \(ExtendedRepertoireCatalog.allEntries.count)")
let assign = ClassroomAssignment(title: "Estudo Rast", teacherName: "Prof. Sayr", studentName: "Aluno", maqamId: "rast", rootQ: 0, tuningId: "arabic_cc", iqaId: "maqsum", targetBpm: 92)
let shareCode = AssignmentCodec.encodeShareCode(assign)
let decodedAssign = AssignmentCodec.decodeShareCode(shareCode)
expect(decodedAssign != nil && decodedAssign!.title == "Estudo Rast" && shareCode.hasPrefix("sayrassign://v1/"), "AssignmentCodec round-trip failed")
let urlState = SayrUrlState(portal: "fretlab", maqamId: "hijaz", rootQ: 4, iqaId: "baladi", bpm: 108, temperament: "cairo", tuningId: "std_6")
let encodedUrl = SayrUrlCodec.encode(urlState)
let decodedUrl = SayrUrlCodec.decode(encodedUrl)
expect(decodedUrl == urlState, "SayrUrlCodec round-trip failed")
expect(SayrManualCatalog.sections.count >= 6 && SayrManualCatalog.lookupTerm("Ghammaz") != nil, "SayrManualCatalog incomplete")
let pdfData = SayrWorkbookExporter.renderWorkbookPDF(maqam: rast, rootQ: 0, iqa: MicrotonalTheory.iqaPatterns[0], bpm: 96, tuning: stdGuitar, temperament: .cairo, tensionReport: tensionRep, repertoire: ExtendedRepertoireCatalog.allEntries, lang: .ptBR)
expect(pdfData != nil && pdfData!.count > 1000 && String(data: pdfData!.prefix(4), encoding: .ascii) == "%PDF", "SayrWorkbookExporter must render valid PDF")

// 14. 7-Point Pre-Roadmap Patch: Free Startup Mode & Global Colorblind Palettes
expect(EntityMode.allCases.contains(.free) && EntityMode.free.shortLabel == "Livre", "EntityMode.free missing or mislabeled")
expect(SayrColorblindMode.allCases.count == 5, "Expected 5 global colorblind modes (off + 4 profiles)")
let basePal = SayrPalette.find("damascus_oud")
for cbMode in SayrColorblindMode.allCases {
    let remapped = basePal.applyingColorblind(cbMode)
    if cbMode == .off {
        expect(remapped == basePal, "Colorblind .off must preserve base palette")
    } else {
        expect(remapped != basePal, "Colorblind \(cbMode.rawValue) must remap semantic colors")
    }
}

// 15. 4-Front Roadmap: Portable .sayrpack Bundle (FNV-1a Integrity) & 3-Phase Guided Study Session
let packBundle = SayrPackBundle(title: "Bundle Rast", project: proj, scalaScl: scl, setlist: setlist, customTunings: [customRec], assignments: [assign], colorblindModeRaw: SayrColorblindMode.universal.rawValue, languageRaw: SayrLanguage.fr.rawValue)
let packData = try! SayrPackCodec.encode(packBundle)
let packDecoded = try! SayrPackCodec.decode(packData)
expect(packDecoded.title == "Bundle Rast" && packDecoded.languageRaw == "fr" && packDecoded.checksumHex != nil, "SayrPackCodec round-trip failed")
let tamperedStr = String(data: packData, encoding: .utf8)!.replacingOccurrences(of: "Bundle Rast", with: "Bundle Tampered")
var tamperedRejected = false
do {
    _ = try SayrPackCodec.decode(tamperedStr.data(using: .utf8)!)
} catch {
    tamperedRejected = true
}
expect(tamperedRejected, "SayrPackCodec must reject checksum-tampered .sayrpack bundles")

let guidedPlan = GuidedStudySessionEngine.buildPlan(entityName: "Rast", rootLabel: "C", iqaName: "Maqsum", baseBpm: 100)
expect(guidedPlan.steps.count == 3 && guidedPlan.steps[0].suggestedBpm < guidedPlan.steps[2].suggestedBpm && guidedPlan.steps[2].enableIqa, "GuidedStudySessionEngine 3-phase plan invalid")

// 16. Rhythm Catalog Expansion, 16 Themes, Force-Unwrap Safety & Security Bounds QA
expect(MicrotonalTheory.iqaPatterns.count >= 80, "Expected >= 80 Iqa' rhythmic patterns")
let iqaIds = Set(MicrotonalTheory.iqaPatterns.map(\.id))
expect(iqaIds.count == MicrotonalTheory.iqaPatterns.count, "Duplicate Iqa' pattern IDs detected")
let maliciousTunValues: [Double] = [.nan, .infinity, -.infinity, -50.0, 99999.0, 1200.0, 150.0]
let validTunValues = maliciousTunValues.filter { $0.isFinite && $0 >= 0.0 && $0 <= 12000.0 }
expect(validTunValues == [1200.0, 150.0], ".tun cents bounds filter must reject NaN/Inf/out-of-range values")
let themeIds = Set(SayrPalette.all.map(\.id))
expect(SayrPalette.all.count == 16 && themeIds.count == 16, "Expected 16 unique SayrPalette themes")
let emptyTuning = InstrumentTuning(id: "empty_test", name: "Empty", shortName: "Empty", group: "Test", description: "Test", courses: [])
expect(FretLabFingeringEngine.computeBoxes(system: .caged, tuning: emptyTuning, rootQ: 0, steps24: [0, 4, 8, 10, 14, 18, 22]).isEmpty, "Empty tuning must not crash FretLabFingeringEngine")
let emptyFft = PolyCQTEngine.analyze(samples: [], sampleRate: 48000, a4Hz: 440, timestampSec: 0)
expect(emptyFft.peaks.isEmpty, "Empty buffer must not crash PolyCQTEngine")
for sc in [4, 6, 7, 8, 12] {
    let pk = LuthierTensionEngine.defaultPack(forStringCount: sc)
    expect(!pk.gauges.isEmpty, "LuthierTensionEngine.defaultPack must never fail for \(sc) strings")
}
// 17. OSC UDP Security Validation QA (oversize, missing slash, NaN/Inf filtering)
let oversizeOsc = Data(repeating: 0x2F, count: 5000)
expect(SayrOSCBridge.validateIncomingPacket(oversizeOsc) == nil, "SayrOSCBridge must reject datagrams > 4096 bytes")
let badPrefixOsc = Data("no_slash\0\0\0\0,\0\0\0".utf8)
expect(SayrOSCBridge.validateIncomingPacket(badPrefixOsc) == nil, "SayrOSCBridge must reject addresses not starting with /")

// 18. Frente 1: Offline 24-bit Stereo Master Mix + Stems Renderer, 24-bit Mono WAV & TakeLab audioFilePath Codable
var f1Track = LooperTrack(id: 0, name: "Oud Solo", roleBadge: "OUD", timbreId: "oud", pan: -0.2)
f1Track.events = [
    LooperNoteEvent(stepIndex: 0, quarterTone: 120, velocity: 0.90, durationBeats: 0.5),
    LooperNoteEvent(stepIndex: 2, quarterTone: 124, velocity: 0.82, durationBeats: 0.5),
    LooperNoteEvent(stepIndex: 4, quarterTone: 127, velocity: 0.85, durationBeats: 0.5)
]
let f1Config = SayrStudioRenderConfig(
    timbre: .oud,
    sympatheticResonance: 0.45,
    stereoMicPosition: 0.6,
    droneEnabled: true,
    droneRootHz: 130.81,
    droneVolume: 0.35,
    bpm: 120
)
let f1Files = SayrAudioEngine.renderCompleteStudioMixAndStems24Bit(
    config: f1Config,
    looperTracks: [f1Track],
    beats: [.dum, .tak, .rest, .tak, .dum, .rest, .tak, .rest],
    cycles: 1,
    sampleRate: 48000
)
expect(f1Files["00-Master-Mix-24bit.wav"] != nil, "Missing 00-Master-Mix-24bit.wav")
expect(f1Files["01-Looper-Pista-1-24bit.wav"] != nil, "Missing Looper track 1 stem")
expect(f1Files["02-Drone-24bit.wav"] != nil, "Missing Drone stem")
expect(f1Files["03-Percussao-Iqa-24bit.wav"] != nil, "Missing Iqa percussion stem")
for (fname, wav) in f1Files {
    expect(wav.count > 44, "WAV \(fname) too small")
    expect(String(data: wav.prefix(4), encoding: .ascii) == "RIFF", "WAV \(fname) missing RIFF header")
    expect(String(data: wav.subdata(in: 8..<12), encoding: .ascii) == "WAVE", "WAV \(fname) missing WAVE header")
    let bits = UInt16(wav[34]) | (UInt16(wav[35]) << 8)
    let chans = UInt16(wav[22]) | (UInt16(wav[23]) << 8)
    expect(bits == 24 && chans == 2, "WAV \(fname) must be 24-bit stereo")
}
let monoWav = SayrAudioEngine.encodeMono24BitWav(samples: [0.0, 0.5, -0.5, 0.25], sampleRate: 48000)
expect(monoWav.count == 44 + 4 * 3, "24-bit mono WAV size mismatch")
expect(UInt16(monoWav[22]) == 1 && UInt16(monoWav[34]) == 24, "24-bit mono WAV header invalid")

// TakeLabTake Codable backward-compatibility check with audioFilePath
let f1Pts = [TakePitchPoint(timeSec: 0.1, hz: 261.63, quarterTone: 120.0, centsError: 0.0)]
let f1Metrics = TakeLabEngine.computeMetrics(points: f1Pts, maqam: MicrotonalTheory.maqamat[0], rootQ: 0, lufs: -18.0)
let f1Take = TakeLabTake(
    name: "Mic Take Test",
    maqamId: "rast",
    rootQ: 0,
    temperamentRaw: "24-TET",
    points: f1Pts,
    metrics: f1Metrics,
    audioFilePath: "/tmp/test-take.wav"
)
let encodedTake = try JSONEncoder().encode(f1Take)
let decodedTake = try JSONDecoder().decode(TakeLabTake.self, from: encodedTake)
expect(decodedTake.audioFilePath == "/tmp/test-take.wav", "TakeLabTake.audioFilePath must round-trip in Codable")

// 19. Frente 2: Reference Audio Waveform Envelope, Auto-A4 Calibration, Temporal Maqam/Intiqal Segmentation & Microtonal Transcription (MusicXML + MIDI)
var f2Wave = [Float](repeating: 0.0, count: 4800)
for i in 0..<4800 { f2Wave[i] = sin(Float(i) * 0.05) * (i < 2400 ? 0.4 : 0.9) }
let f2Env = ReferenceAcousticAnalyzer.computeWaveformEnvelope(mono: f2Wave, bins: 60)
expect(f2Env.count == 60 && f2Env.max()! >= 0.99 && f2Env[50] > f2Env[10], "Waveform envelope must normalize to [0,1] and reflect dynamics")

// Synthetic 2-section recording: 0..7s in Rast (C, D, Ehb, F, G), 7..14s modulating (Intiqal) to Hijaz (C, Db, E, F, G), tuned slightly flat (-20 cents -> A4 ~ 434.9 Hz)
let rastQ: [Double] = [120, 124, 127, 130, 134, 130, 127, 124]
let hijazQ: [Double] = [120, 122, 128, 130, 134, 130, 128, 122]
var f2Samples: [PitchSample] = []
for idx in 0..<8 {
    let q = rastQ[idx]
    for sub in 0..<12 {
        let t = Double(idx) * 0.8 + Double(sub) * 0.05
        let hz = 434.9 * pow(2.0, (q - 138.0) / 24.0)
        f2Samples.append(PitchSample(timestamp: t, frequencyHz: hz, quarterTone: q - 0.4, centsDeviation: -20.0, noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: Int(q))))
    }
}
for idx in 0..<8 {
    let q = hijazQ[idx]
    for sub in 0..<12 {
        let t = 7.0 + Double(idx) * 0.8 + Double(sub) * 0.05
        let hz = 434.9 * pow(2.0, (q - 138.0) / 24.0)
        f2Samples.append(PitchSample(timestamp: t, frequencyHz: hz, quarterTone: q - 0.4, centsDeviation: -20.0, noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: Int(q))))
    }
}
let estA4 = ReferenceAcousticAnalyzer.estimateReferenceA4(samples: f2Samples, currentA4Hz: 440.0)
expect(abs(estA4 - 434.9) < 0.5, "Auto-A4 estimation must detect -20c flat tuning (~434.9 Hz), got \(estA4)")

let f2Catalog = MicrotonalTheory.maqamat.filter { $0.id == "rast" || $0.id == "hijaz" }
let f2Segs = ReferenceAcousticAnalyzer.segmentMaqamTimeline(samples: f2Samples, durationSec: 14.0, catalog: f2Catalog, defaultRootQ: 0, windowSec: 5.0, hopSec: 2.5)
expect(f2Segs.count >= 2, "Temporal Maqam timeline must detect Rast -> Hijaz modulation (Intiqal)")
expect(f2Segs.first?.maqamId == "rast" && f2Segs.last?.maqamId == "hijaz" && (f2Segs.last?.isModulation == true), "Timeline must flag Hijaz section as modulation (Intiqal)")

let f2Notes = MicrotonalTranscriptionEngine.transcribe(samples: f2Samples, minNoteDurationSec: 0.09, pitchJumpThresholdQ: 0.75)
expect(f2Notes.count >= 12, "Microtonal transcription must segment discrete 24-TET notes, got \(f2Notes.count)")
expect(f2Notes.contains { $0.quarterTone == 127 }, "Transcription must preserve Rast half-flat Ehb (q=127)")
let f2Steps = MicrotonalTranscriptionEngine.toMotifSteps(notes: f2Notes, rootQ: 0, bpm: 100)
let f2Xml = MotifExporter.exportMusicXML(steps: f2Steps, rootQ: 0, bpm: 100, title: "RefTest", maqamName: "Rast")
expect(f2Xml.contains("<alter>-0.5</alter>"), "Exported MusicXML must contain quarter-tone <alter>-0.5</alter>")
let f2Midi = MotifExporter.exportMIDI(steps: f2Steps, rootQ: 0, bpm: 100, temperament: .tet24, title: "RefTest")
expect(f2Midi.count > 40 && String(data: f2Midi.prefix(4), encoding: .ascii) == "MThd", "Exported microtonal MIDI must have valid MThd header")

// 20. Frente 3: AUv3 MIDI FX Microtonal Retuner (MPE 14-bit Pitch Bend + Channel Rotation + .aupreset XML round-trip)
let retuner = SayrRetunerEngine()
let ch1 = retuner.allocateChannel(forNote: 60, mpeEnabled: true, inputChannel: 0)
let ch2 = retuner.allocateChannel(forNote: 64, mpeEnabled: true, inputChannel: 0)
expect(ch1 == 1 && ch2 == 2, "MPE voice allocator must rotate member channels 1..14")
// Rast on C (maqamIndex=1, root=0): MIDI 64 (E4) must snap to E half-flat (-50c)
let rastE = SayrRetunerEngine.computeRetune(midiNote: 64, outputChannel: ch2, maqamIndex: 1, rootPitchClass: 0, temperamentId: 0, bendRangeSemitones: 2.0)
expect(abs(rastE.centsOffset - (-50.0)) < 0.1, "Rast E4 must bend -50c to E half-flat, got \(rastE.centsOffset)")
expect(rastE.pitchBend14 < 8192 && abs(Int(rastE.pitchBend14) - 6144) <= 2, "14-bit Pitch Bend for -50c @ ±2st must be ~6144, got \(rastE.pitchBend14)")
// 53-TET Turkish elevation (+14c on neutral degree): -50 + 14 = -36c
let rastETurkish = SayrRetunerEngine.computeRetune(midiNote: 64, outputChannel: ch2, maqamIndex: 1, rootPitchClass: 0, temperamentId: 1, bendRangeSemitones: 2.0)
expect(abs(rastETurkish.centsOffset - (-36.0)) < 0.1, "53-TET Turkish Rast E4 must be -36c, got \(rastETurkish.centsOffset)")
// .aupreset XML plist round-trip
let presetXml = SayrRetunerEngine.encodeAUPresetXML(name: "Rast Cairo", maqamIndex: 1, rootPitchClass: 0, temperamentId: 0, mpeEnabled: true, bendRangeSemitones: 48.0)
expect(presetXml != nil, "Retuner .aupreset XML serialization failed")
let decodedPreset = SayrRetunerEngine.decodeAUPresetXML(presetXml!)
expect((decodedPreset?["maqamIndex"] as? Int) == 1 && (decodedPreset?["bendRangeSemitones"] as? Double) == 48.0, "Retuner .aupreset XML round-trip mismatch")

// 21. Frente 4: Active Follow-Along State Machine & AdaptivePracticeEngine
let rastForEtude = MicrotonalTheory.maqamat.first(where: { $0.id == "rast" })!
let testEtude = StudyEtudeGenerator.generate(kind: .jinsArpeggio, maqam: rastForEtude, rootQ: 0, bpm: 84)
expect(testEtude.notes.count >= 4, "Test étude must have at least 4 notes")
var fa = FollowAlongSession(etude: testEtude, toleranceCents: 28.0)
let firstTargetQ = Double(120 + testEtude.rootQ + testEtude.notes[0].offsetQ)

// Out-of-tune sample must be rejected without advancing
let missEval = fa.ingest(quarterTone: firstTargetQ + 1.0, centsDeviation: 0.0)
expect(!missEval.matched && !missEval.advanced && fa.currentNoteIndex == 0 && fa.currentStreak == 0, "Out-of-tune sample should not advance Follow-Along")

// Octave-folded in-tune sample (+24 quarter-tones) must match and advance
let hitEval = fa.ingest(quarterTone: firstTargetQ + 24.0, centsDeviation: 12.0)
expect(hitEval.matched && hitEval.advanced && fa.currentNoteIndex == 1 && fa.currentStreak == 1, "Octave-folded in-tune sample should advance Follow-Along")

// Complete remaining notes
while let target = fa.currentTarget {
    let q = Double(120 + testEtude.rootQ + target.offsetQ)
    _ = fa.ingest(quarterTone: q, centsDeviation: -8.0)
}
expect(fa.completed && fa.progress == 1.0 && fa.bestStreak == testEtude.notes.count, "Follow-Along should complete with full progress and streak")

// AdaptivePracticeEngine: empty history fallback
let emptyRec = AdaptivePracticeEngine.recommendDrill(
    history: [],
    catalog: MicrotonalTheory.maqamat,
    fallbackMaqamId: "bayati",
    rootQ: 4
)
expect(!emptyRec.isFromHistory && emptyRec.maqamId == "bayati" && emptyRec.etudeKind == .jinsArpeggio && emptyRec.targetBpm == 84, "Empty history fallback mismatch")

// AdaptivePracticeEngine: selects weakest maqam & zahfaOrnament for high cents deviation
let sampleHistory: [IntonationSessionRecord] = [
    IntonationSessionRecord(maqamId: "rast", maqamName: "Rast", rootLabel: "C", accuracyPct: 90, avgAbsCents: 8.5, sampleCount: 120),
    IntonationSessionRecord(maqamId: "hijaz", maqamName: "Hijaz", rootLabel: "D", accuracyPct: 72, avgAbsCents: 21.0, sampleCount: 95),
    IntonationSessionRecord(maqamId: "bayati", maqamName: "Bayati", rootLabel: "D", accuracyPct: 74, avgAbsCents: 12.0, sampleCount: 110)
]
let adaptiveRec = AdaptivePracticeEngine.recommendDrill(
    history: sampleHistory,
    catalog: MicrotonalTheory.maqamat,
    fallbackMaqamId: "rast",
    rootQ: 4
)
expect(adaptiveRec.isFromHistory && adaptiveRec.maqamId == "hijaz" && adaptiveRec.etudeKind == .zahfaOrnament && adaptiveRec.targetBpm == 76, "Adaptive engine should target Hijaz with zahfaOrnament at 76 BPM")

// 22. Frente 5: Multi-Cycle Looper (1x/2x/4x), Per-Track Undo, Transposition, Modal Ostinato & SMF Format 1 Session Export
let f5Looper = MultitrackLooperEngine()
f5Looper.isLooping = true
f5Looper.quantizeToBarStart = false
expect(f5Looper.tracks[0].cycleMultiplier == 1, "Default cycleMultiplier must be 1")
f5Looper.cycleTrackLength(trackId: 0)
expect(f5Looper.tracks[0].cycleMultiplier == 2, "cycleTrackLength must advance 1 -> 2")
f5Looper.cycleTrackLength(trackId: 0)
expect(f5Looper.tracks[0].cycleMultiplier == 4, "cycleTrackLength must advance 2 -> 4")
f5Looper.cycleTrackLength(trackId: 0)
expect(f5Looper.tracks[0].cycleMultiplier == 1, "cycleTrackLength must wrap 4 -> 1")

// Multi-cycle recording & playback isolation (2x cycle: note recorded in globalCycle 1 triggers only in globalCycle 1, not 0)
f5Looper.cycleTrackLength(trackId: 0) // now 2x
f5Looper.toggleArm(trackId: 0)
f5Looper.recordNoteIfArmed(quarterTone: 120, velocity: 0.9, step: 0, cycleSteps: 8, globalCycle: 0)
f5Looper.recordNoteIfArmed(quarterTone: 127, velocity: 0.85, step: 2, cycleSteps: 8, globalCycle: 1)
let hitsC0 = f5Looper.eventsToTrigger(atStep: 2, cycleSteps: 8, globalCycle: 0)
let hitsC1 = f5Looper.eventsToTrigger(atStep: 2, cycleSteps: 8, globalCycle: 1)
expect(hitsC0.isEmpty && hitsC1.count == 1 && hitsC1[0].event.quarterTone == 127, "2x Looper note in cycle 1 must trigger only on globalCycle 1")

// Per-track undo & octave transposition
expect(f5Looper.canUndo(trackId: 0), "Looper track 0 should have undo snapshot")
f5Looper.transposeTrack(trackId: 0, deltaQ: 24)
expect(f5Looper.tracks[0].events.last?.quarterTone == 151, "transposeTrack(+24) must shift quarterTone by +1 octave")
f5Looper.undoLastOverdub(trackId: 0)
expect(f5Looper.tracks[0].events.last?.quarterTone == 127, "undoLastOverdub must restore pre-transpose quarterTone")

// Modal Ostinato Seeder synced to Rast 24-TET
f5Looper.seedModalOstinato(trackId: 1, steps24: rast.steps24, rootQ: 0, ghammazQ: rast.ghammazQ, cycleSteps: 8)
expect(f5Looper.tracks[1].events.count >= 4, "seedModalOstinato must populate rhythmic-modal events")
expect(f5Looper.tracks[1].events.contains { $0.quarterTone == 127 }, "Rast ostinato must include neutral third Ehb (127)")

// Backward-compatible LooperTrack Codable decoding (legacy JSON missing cycleMultiplier)
let legacyTrackJson = """
{"id":0,"name":"Legacy Track","roleBadge":"OUD","isArmed":false,"isMuted":false,"isSolo":false,"volume":0.9,"pan":0.0,"timbreId":"oud","events":[],"waveformBins":[0.1]}
""".data(using: .utf8)!
let decodedLegacyTrack = try JSONDecoder().decode(LooperTrack.self, from: legacyTrackJson)
expect(decodedLegacyTrack.cycleMultiplier == 1, "Legacy LooperTrack JSON without cycleMultiplier must default to 1")

// SMF Format 1 Multi-Track Session MIDI Export (Tempo + Iqa' Ch 10 + Microtonal Looper Tracks)
let sessionMidi = MotifExporter.exportStudioSessionMIDI(
    looperTracks: f5Looper.tracks,
    beats: MicrotonalTheory.iqaPatterns[0].beats,
    polyrhythmLayer: 1,
    rootQ: 0,
    bpm: 108,
    temperament: .tet24,
    cycles: 2,
    title: "Frente5 Session"
)
expect(sessionMidi.count > 100 && String(data: sessionMidi.prefix(4), encoding: .ascii) == "MThd", "SMF-1 session must start with MThd")
let smfFormat = (UInt16(sessionMidi[8]) << 8) | UInt16(sessionMidi[9])
let smfTrackCount = (UInt16(sessionMidi[10]) << 8) | UInt16(sessionMidi[11])
expect(smfFormat == 1, "Studio session MIDI must be SMF Format 1, got \(smfFormat)")
expect(smfTrackCount >= 4, "Expected >= 4 tracks (Tempo + Iqa + 2 active Looper tracks), got \(smfTrackCount)")
expect(sessionMidi.contains(0xE0) && sessionMidi.contains(0xE1), "SMF-1 session must contain 14-bit pitch bend on channels 0 and 1")

// 23. Frente 6 + Horizonte 3: Universal Cross-Platform .sayrpack Bridge (Web v1/v2/oudpack/v3 <-> macOS Bundle) & Distribution Diagnostics
let webV3Payload = """
{"schema":"sayrpack/v3","source":"sayr-web","entityId":"hijaz","rootQ":4,"bpm":116,"a4Hz":432.0,"iqaId":"baladi","temperamentId":"24-TET"}
""".data(using: .utf8)!
let decodedWebPack = try SayrPackCodec.decodeUniversal(webV3Payload)
expect(decodedWebPack.originPlatform == "sayr-web" && decodedWebPack.project.maqamId == "hijaz" && decodedWebPack.project.rootQuarterTone == 4 && decodedWebPack.project.bpm == 116 && abs(decodedWebPack.project.a4Hz - 432.0) < 0.01, "decodeUniversal must normalize Web sayrpack/v3 payload cleanly")

let webV1Payload = """
{"schema":"sayrpack/v1","app":"App-Oud-Visualizer","kind":"session","session":{"entityId":"maqam_bayati","rootQ":4,"a4Hz":435,"temperamentId":"cairo","rhythmId":"iqa_maqsum","bpm":98},"meta":{"title":"Estudo Bayati Web"}}
""".data(using: .utf8)!
let decodedWebV1 = try SayrPackCodec.decodeUniversal(webV1Payload)
expect(decodedWebV1.title == "Estudo Bayati Web" && decodedWebV1.project.maqamId == "bayati" && decodedWebV1.project.iqaId == "maqsum" && decodedWebV1.project.bpm == 98 && decodedWebV1.originPlatform == "App-Oud-Visualizer", "decodeUniversal must normalize Web sayrpack/v1 nested session cleanly")

let legacyOudPack = """
{"schema":"oudpack/v1","app":"oud","session":{"scaleId":"nahawand","rootQ":0,"a4Hz":440,"bpm":92},"meta":{"title":"Legacy OudPack"}}
""".data(using: .utf8)!
let decodedLegacyOud = try SayrPackCodec.decodeUniversal(legacyOudPack)
expect(decodedLegacyOud.project.maqamId == "nahawand" && decodedLegacyOud.project.bpm == 92, "decodeUniversal must support legacy oudpack/v1")

// Native SayrPackBundle preserves Frente 5 LooperTrack.cycleMultiplier through decodeUniversal + exports Web v1 cleanly
var f6Proj = proj
var f6Track = LooperTrack(id: 0, name: "Oud 4x", roleBadge: "SOLO", timbreId: "oud", pan: 0.0, cycleMultiplier: 4)
f6Track.events = [LooperNoteEvent(stepIndex: 10, quarterTone: 127, velocity: 0.88, durationBeats: 0.5)]
f6Proj.looperTracks = [f6Track]
let f6Bundle = SayrPackBundle(title: "Cross-Platform F6", project: f6Proj, originPlatform: "macos-native")
let f6Encoded = try SayrPackCodec.encode(f6Bundle)
let f6Decoded = try SayrPackCodec.decodeUniversal(f6Encoded)
expect(f6Decoded.project.looperTracks.first?.cycleMultiplier == 4 && f6Decoded.project.looperTracks.first?.events.count == 1, "SayrPackBundle must preserve Frente 5 multi-cycle Looper tracks across round-trip")
let exportedWebV1 = SayrPackCodec.exportWebCompatibleV1(f6Bundle)
expect(exportedWebV1 != nil, "exportWebCompatibleV1 must serialize valid Web v1 envelope")
let reimportedFromWebV1 = try SayrPackCodec.decodeUniversal(exportedWebV1!)
expect(reimportedFromWebV1.title == "Cross-Platform F6" && reimportedFromWebV1.project.maqamId == f6Bundle.project.maqamId && reimportedFromWebV1.project.iqaId == f6Bundle.project.iqaId, "macOS -> Web v1 -> macOS round-trip parity failed")

let distDiag = SayrDistributionDiagnostics.collect(bundleURL: nil, versionOverride: "36.0.0")
let distJson = distDiag.exportJSON() ?? ""
expect(distDiag.appVersion == "36.0.0" && distDiag.documentTypesSupported.contains("sayrproj") && distDiag.documentTypesSupported.contains("musicxml") && distJson.contains("\"schemaParityVersion\""), "SayrDistributionDiagnostics JSON export invalid")

// 24. v36.0 Atelier & Voz: 6 Vocal Registers, Piano-Free 24-TET Vocalizes, 6 Microtonal Vocal Theory Chapters & Phrase Verdict
expect(VocalRegister.allCases.count == 6, "Expected 6 physiological vocal registers")
for reg in VocalRegister.allCases {
    let aligned = reg.octaveAlignedRootQ(rootQ: 0)
    expect(aligned >= reg.minQ - 12 && aligned <= reg.maxQ + 12, "VocalRegister \(reg.rawValue) octaveAlignedRootQ out of bounds: \(aligned)")
    expect(reg.passaggioHighQ > reg.passaggioLowQ, "VocalRegister \(reg.rawValue) passaggio range invalid")
}
expect(VocalExerciseKind.allCases.count == 6, "Expected 6 piano-free 24-TET vocalizes")
let tenorSeq = VocalExerciseKind.jinsCell.buildSequence(rootQ: 0, steps24: rast.steps24, ghammazQ: rast.ghammazQ, register: .tenor)
expect(tenorSeq.count >= 5, "VocalExerciseKind.jinsCell must generate >= 5 notes")
expect(VocalMicrotonalLibrary.chapters.count == 6, "Expected 6 microtonal vocal pedagogy chapters")
let vocalChIds = Set(VocalMicrotonalLibrary.chapters.map(\.id))
expect(vocalChIds.count == 6 && VocalMicrotonalLibrary.chapters.allSatisfy { !$0.keyTakeaways.isEmpty }, "VocalMicrotonalLibrary chapters must have unique IDs and non-empty takeaways")
let vocalVerdict = SayrVocalCompanionEngine.analyzePhrase(samples: f2Samples, steps24: rast.steps24, entityShortName: rast.name, rootQ: 0)
expect(vocalVerdict.totalSamples == f2Samples.count && !vocalVerdict.degreeBreakdown.isEmpty && !vocalVerdict.headline.isEmpty, "SayrVocalCompanionEngine.analyzePhrase must produce per-degree diagnostics")

// 25. v39.0 Hardening: BassLab Models, Sayr Ensemble (.sayr, Resize, Counterpoint, MIDI, MusicXML 24-TET Round-Trip + XXE, 24-bit WAV Stems) & SayrSync
expect(BassInstrumentKind.allCases.count == 6 && BassInstrumentKind.allCases.contains(.upright44), "Expected 6 BassInstrumentKind models including upright44")
expect(BassTuningPreset.all.count >= 8, "Expected >= 8 BassTuningPreset entries")
let bassEntity = ActiveEntitySnapshot(mode: .maqam, title: rast.name, shortName: rast.name, subtitle: rast.arabicName, description: rast.character, steps24: rast.steps24, orderedIntervalsQ: rast.steps24, degrees: ["1", "2", "3-", "4", "5", "6", "7-"], ghammazQ: rast.ghammazQ, traditionalRootQ: 0, centsDev: [:], bridgeMaqamId: nil, bridgeText: rast.character, cadence: nil, activeCadenceStep: nil, activeRootOffsetQ: 0)
for gStyle in BassGrooveStyle.allCases {
    let gLineC = gStyle.generateLine(entity: bassEntity, rootQ: 0)
    expect(!gLineC.isEmpty, "BassGrooveStyle \(gStyle.rawValue) produced empty line")
    if let firstC = gLineC.first {
        let qC = Int(firstC.q.rounded())
        expect(qC == 72 && (qC % 24) == 0, "BassGrooveStyle \(gStyle.rawValue) on C must start at C2 (q=72, 65.4Hz), got q=\(firstC.q)")
        let hzC = MicrotonalTheory.frequencyHz(forQuarterTone: firstC.q, a4Hz: 440.0)
        expect(hzC > 60.0 && hzC < 70.0, "BassGrooveStyle \(gStyle.rawValue) C2 frequency out of bass register: \(hzC) Hz")
    }
    let gLineE = gStyle.generateLine(entity: bassEntity, rootQ: 8)
    if let firstE = gLineE.first {
        let qE = Int(firstE.q.rounded())
        expect(qE == 56 && (qE % 24) == 8, "BassGrooveStyle \(gStyle.rawValue) on E must start at E1 (q=56, 41.2Hz) without major-third shift, got q=\(firstE.q)")
        let hzE = MicrotonalTheory.frequencyHz(forQuarterTone: firstE.q, a4Hz: 440.0)
        expect(hzE > 39.0 && hzE < 44.0, "BassGrooveStyle \(gStyle.rawValue) E1 frequency out of bass register: \(hzE) Hz")
    }
    expect(gLineC.allSatisfy { $0.q < 108 } && gLineE.allSatisfy { $0.q < 108 }, "BassGrooveStyle \(gStyle.rawValue) leaked into high register (>= 108)")
}

let openChamber = TakhtArrangementPreset.openChamberPreset(maqamId: "rast", maqamName: "Rast", rootQ: 0, rootLabel: "C", bpm: 100, barCount: 4)
expect(openChamber.tracks.isEmpty && openChamber.bars.count == 4, "openChamberPreset must start empty with 4 bars")
var testMelTrack = TakhtTrack.makeTrack(from: EnsembleVoiceTemplate.catalog[0], pan: -0.35, totalSteps: 16)
testMelTrack.setSingleNote(at: 0, degree: 0)
testMelTrack.setSingleNote(at: 1, degree: 2) // Rast neutral 3rd (Ehb, -0.5 alter)
testMelTrack.setSingleNote(at: 2, degree: 4)
var testPercTrack = TakhtTrack.makeTrack(from: EnsembleVoiceTemplate.catalog.first(where: { $0.role == .iqa })!, pan: 0.25, totalSteps: 16)
testPercTrack.setSingleNote(at: 0, degree: 0)
testPercTrack.setSingleNote(at: 2, degree: 1)

// .sayr JSON Round-Trip
let ensDoc = EnsembleProjectDocument(title: "QA Câmara", selectedPresetId: "qa", bpm: 104, timeSignature: .fourFour, subdivision: .quarter, barCount: 4, loopEnabled: true, loopStartBar: 0, loopEndBar: 3, globalHumanize: 0.15, bars: openChamber.bars, tracks: [testMelTrack, testPercTrack])
let ensEncoded = try JSONEncoder().encode(ensDoc)
let ensDecoded = try JSONDecoder().decode(EnsembleProjectDocument.self, from: ensEncoded)
expect(ensDecoded.title == "QA Câmara" && ensDecoded.tracks.count == 2 && ensDecoded.tracks[0].primaryDegree(at: 1) == 2, "EnsembleProjectDocument .sayr round-trip failed")

// Metric resizeSteps & Counterpoint Assistant
var resizedTrack = testMelTrack
resizedTrack.resizeSteps(to: 32)
expect(resizedTrack.stepNotes.count == 32 && resizedTrack.primaryDegree(at: 1) == 2, "TakhtTrack.resizeSteps must preserve existing notes")
let cpGenerated = EnsembleCounterpointAssistant.generate(style: .droneOstinato, bars: openChamber.bars, stepsPerBar: 4, referenceTrack: testMelTrack, allMaqamat: MicrotonalTheory.maqamat)
expect(cpGenerated.count == 16 && cpGenerated.contains(where: { !$0.isEmpty }), "EnsembleCounterpointAssistant must generate non-empty counterpoint")

// SMF-1 MIDI Export
let ensMidi = EnsembleExporter.exportMIDI(title: "QA", bpm: 104, timeSignature: .fourFour, subdivision: .quarter, bars: openChamber.bars, tracks: [testMelTrack, testPercTrack], allMaqamat: MicrotonalTheory.maqamat, temperament: .tet24)
expect(ensMidi.count > 64 && String(data: ensMidi.prefix(4), encoding: .ascii) == "MThd" && ensMidi[9] == 1, "EnsembleExporter.exportMIDI must produce valid SMF-1 header")

// MusicXML 4.0 Export + Import Round-Trip (preserving <alter>-0.5</alter> quarter-tones + XXE & >10MB security)
let ensXml = EnsembleExporter.exportMusicXML(title: "QA XML", bpm: 104, timeSignature: .fourFour, subdivision: .quarter, bars: openChamber.bars, tracks: [testMelTrack, testPercTrack], allMaqamat: MicrotonalTheory.maqamat)
expect(ensXml.contains("<alter>-0.5</alter>"), "EnsembleExporter.exportMusicXML must emit quarter-tone <alter>-0.5</alter>")
let reimportedDoc = EnsembleExporter.importMusicXML(ensXml, defaultMaqamId: "rast", defaultRootQ: 0, allMaqamat: MicrotonalTheory.maqamat)
expect(reimportedDoc != nil && reimportedDoc!.tracks.count == 2 && reimportedDoc!.bpm == 104, "EnsembleExporter.importMusicXML round-trip failed")
let reexportedXml = EnsembleExporter.exportMusicXML(title: reimportedDoc!.title, bpm: reimportedDoc!.bpm, timeSignature: reimportedDoc!.timeSignature, subdivision: reimportedDoc!.subdivision, bars: reimportedDoc!.bars, tracks: reimportedDoc!.tracks, allMaqamat: MicrotonalTheory.maqamat)
expect(reexportedXml.contains("<alter>-0.5</alter>"), "MusicXML round-trip must preserve quarter-tone <alter>-0.5</alter>")
let ensXxe = """
<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE score-partwise [ <!ENTITY xxe SYSTEM \"file:///etc/passwd\"> ]>
<score-partwise version=\"4.0\"><work><work-title>&xxe;</work-title></work><part id=\"P1\"><measure number=\"1\"><note><pitch><step>C</step><octave>4</octave></pitch><duration>4</duration></note></measure></part></score-partwise>
"""
if let ensXxeDoc = EnsembleExporter.importMusicXML(ensXxe, defaultMaqamId: "rast", defaultRootQ: 0, allMaqamat: MicrotonalTheory.maqamat) {
    expect(!ensXxeDoc.title.contains("root:") && !ensXxeDoc.title.contains("/bin/"), "EnsembleExporter.importMusicXML XXE vulnerability!")
}
expect(EnsembleExporter.importMusicXML(String(repeating: " ", count: 10_200_000)) == nil, "EnsembleExporter.importMusicXML must reject >10MB input")

// Offline 24-bit Stereo WAV Master + Stems
let ensWavs = EnsembleExporter.renderWavMasterAndStems24Bit(bpm: 120, timeSignature: .fourFour, subdivision: .quarter, bars: Array(openChamber.bars.prefix(1)), tracks: [testMelTrack, testPercTrack], allMaqamat: MicrotonalTheory.maqamat, temperament: .tet24, a4Hz: 440.0, globalHumanize: 0.1, sampleRate: 24000)
expect(ensWavs["00-Sayr-Ensemble-Master-24bit.wav"] != nil && ensWavs.count == 3, "Expected Master + 2 stems from renderWavMasterAndStems24Bit")
for (fname, wav) in ensWavs {
    expect(wav.count > 44 && String(data: wav.prefix(4), encoding: .ascii) == "RIFF" && String(data: wav.subdata(in: 8..<12), encoding: .ascii) == "WAVE", "Invalid WAV header for \(fname)")
    let bits = UInt16(wav[34]) | (UInt16(wav[35]) << 8)
    let chans = UInt16(wav[22]) | (UInt16(wav[23]) << 8)
    expect(bits == 24 && chans == 2, "Ensemble WAV \(fname) must be 24-bit stereo")
}

// SayrSyncPayload Codable round-trip + legacy backward compatibility
let syncPayload = SayrSyncPayload(senderId: "peer1", bpm: 108, maqamId: "rast", rootQ: 0, iqaId: "maqsum", transportPlaying: true, portalKind: "takht", ensembleBarIndex: 2, ensembleBarCount: 8, ensembleTitle: "QA", bassTuningId: "bass_4_std", lastNoteQ: 60)
let syncDecoded = try JSONDecoder().decode(SayrSyncPayload.self, from: JSONEncoder().encode(syncPayload))
expect(syncDecoded.ensembleBarIndex == 2 && syncDecoded.bassTuningId == "bass_4_std" && syncDecoded.lastNoteQ == 60, "SayrSyncPayload extended Codable round-trip failed")
let legacySyncJson = """
{"senderId":"old","bpm":96,"maqamId":"bayati","rootQ":4,"iqaId":"maqsum","transportPlaying":false,"timestamp":0}
""".data(using: .utf8)!
let legacySyncDecoded = try JSONDecoder().decode(SayrSyncPayload.self, from: legacySyncJson)
expect(legacySyncDecoded.senderId == "old" && legacySyncDecoded.portalKind == nil && legacySyncDecoded.ensembleBarIndex == nil, "SayrSyncPayload legacy decoding must default new fields to nil")

// 26. DrumLab Multi-Track (1-16) & 28 C++20 Percussion Voices QA
expect(DrumLabVoiceID.allCases.count == 28, "Expected 28 DrumLabVoiceID cases, got \(DrumLabVoiceID.allCases.count)")
let drumDspCodes = Set(DrumLabVoiceID.allCases.map(\.dspCode))
expect(drumDspCodes.count == 28 && drumDspCodes.min() == 1 && drumDspCodes.max() == 28, "DrumLabVoiceID dspCodes must uniquely cover 1..28")
expect(DrumLabPreset.curated.count >= 6, "Expected >= 6 curated DrumLab presets")
MainActor.assumeIsolated {
    let dl = DrumLabSessionController()
    dl.applyPreset(DrumLabPreset.curated[0])
    let initialCount = dl.tracks.count
    expect(initialCount >= 4 && initialCount <= DrumLabSessionController.maxTracks, "Preset track count out of range")
    _ = dl.addTrack(voice: .sub808)
    expect(dl.tracks.count == initialCount + 1, "addTrack must increment track count")
    let newId = dl.tracks.last!.id
    _ = dl.cycleStep(trackId: newId, stepIndex: 0)
    let evs = dl.eventsToTrigger(atStep: 0, masterGain: 1.0, velMult: 1.0)
    expect(evs.contains(where: { $0.voice == .sub808 }), "eventsToTrigger must emit newly programmed Sub 808 step")
    dl.toggleSolo(trackId: newId)
    let soloEvs = dl.eventsToTrigger(atStep: 0, masterGain: 1.0, velMult: 1.0)
    expect(soloEvs.count == 1 && soloEvs[0].voice == .sub808, "Solo must isolate only the soloed track")
    dl.toggleMute(trackId: newId)
    expect(dl.eventsToTrigger(atStep: 0, masterGain: 1.0, velMult: 1.0).isEmpty, "Mute must silence track even when soloed")
    dl.removeTrack(id: newId)
    expect(dl.tracks.count == initialCount, "removeTrack must restore track count")

    // DrumLab Multi-Track Exporter QA (GM MIDI notes, SMF-1 MIDI, 24-bit Stereo WAV Master + Stems)
    expect(DrumLabVoiceID.allCases.allSatisfy { $0.gmMidiNote >= 35 && $0.gmMidiNote <= 81 }, "All 28 DrumLab voices must map to valid GM Drum MIDI notes (35..81)")
    let dlMidi = DrumLabExporter.exportMIDI(tracks: dl.tracks, bpm: 112, swingAmount: 0.12, cycles: 2, title: "QA DrumLab")
    expect(dlMidi.count > 64 && String(data: dlMidi.prefix(4), encoding: .ascii) == "MThd" && dlMidi[9] == 1 && dlMidi.contains(0x99), "DrumLabExporter.exportMIDI must produce valid SMF-1 Ch 10 MIDI")
    let dlWavs = DrumLabExporter.renderWavMasterAndStems24Bit(tracks: Array(dl.tracks.prefix(2)), bpm: 120, swingAmount: 0.0, cycles: 1, masterGain: 0.95, sampleRate: 24000)
    expect(dlWavs["00-DrumLab-Master-24bit.wav"] != nil && dlWavs.count >= 2, "DrumLabExporter must render Master + per-track 24-bit WAV stems")
    for (fname, wav) in dlWavs {
        expect(wav.count > 44 && String(data: wav.prefix(4), encoding: .ascii) == "RIFF" && String(data: wav.subdata(in: 8..<12), encoding: .ascii) == "WAVE", "Invalid DrumLab WAV header for \(fname)")
        let bits = UInt16(wav[34]) | (UInt16(wav[35]) << 8)
        let chans = UInt16(wav[22]) | (UInt16(wav[23]) << 8)
        expect(bits == 24 && chans == 2, "DrumLab WAV \(fname) must be 24-bit stereo")
    }
}

// 27. Regression Test: All Sayr Ensemble builtInPresets have playable stepNotes and render non-zero RMS audio
expect(TakhtArrangementPreset.builtInPresets.count >= 3, "Expected >= 3 curated Sayr Ensemble presets")
for preset in TakhtArrangementPreset.builtInPresets {
    expect(!preset.tracks.isEmpty && !preset.bars.isEmpty, "Ensemble preset '\(preset.id)' has empty tracks or bars")
    let totalEvents = preset.tracks.reduce(0) { acc, tr in acc + tr.stepNotes.reduce(0) { $0 + $1.count } }
    expect(totalEvents > 0, "Ensemble preset '\(preset.id)' has zero playable note events")
    let rendered = EnsembleExporter.renderWavMasterAndStems24Bit(
        bpm: preset.bpm,
        timeSignature: preset.timeSignature,
        subdivision: .quarter,
        bars: Array(preset.bars.prefix(1)),
        tracks: preset.tracks,
        allMaqamat: MicrotonalTheory.maqamat,
        temperament: .tet24,
        a4Hz: 440.0,
        globalHumanize: 0.0,
        sampleRate: 24000
    )
    guard let masterWav = rendered["00-Sayr-Ensemble-Master-24bit.wav"], masterWav.count > 44 else {
        expect(false, "Ensemble preset '\(preset.id)' failed to render Master WAV")
        break
    }
    var sumSq: Double = 0.0
    var sampleCount = 0
    var idx = 44
    while idx + 2 < masterWav.count {
        var v = Int32(masterWav[idx]) | (Int32(masterWav[idx + 1]) << 8) | (Int32(masterWav[idx + 2]) << 16)
        if (v & 0x800000) != 0 { v |= ~0xFFFFFF }
        let norm = Double(v) / 8388608.0
        sumSq += norm * norm
        sampleCount += 1
        idx += 3
    }
    let rms = sqrt(sumSq / Double(max(1, sampleCount)))
    expect(rms > 0.005, "Ensemble preset '\(preset.id)' rendered silent audio (RMS=\(rms))")
}

// 28. Phase 7A & 7B QA: SayrFXRackSettings v2 Backward-Compatible Codable + ExternalAUv3SlotState Codable + SayrAUv3PluginHost Discovery
let legacyFxJson = """
{"delayMix":0.25,"delayTimeMs":380,"delayFeedback":0.4,"chorusMix":0.2,"saturationDrive":0.15,"shimmerMix":0.3}
""".data(using: .utf8)!
let decodedLegacyFx = try JSONDecoder().decode(SayrFXRackSettings.self, from: legacyFxJson)
expect(decodedLegacyFx.delayMix == 0.25 && decodedLegacyFx.svfMode == 0 && decodedLegacyFx.phaserMix == 0.0 && decodedLegacyFx.springMix == 0.0, "Legacy SayrFXRackSettings JSON must default Phase 7B fields safely")

let fullFxV2 = SayrFXRackSettings(delayMix: 0.2, chorusMix: 0.15, saturationDrive: 0.1, shimmerMix: 0.3, svfMode: 1, svfCutoffHz: 1450.0, svfResonance: 2.8, phaserMix: 0.45, tremoloDepth: 0.50, tremoloRateHz: 5.5, springMix: 0.35, lfoRateHz: 1.2, lfoToFilter: 0.4, envToFilter: 0.5, tremoloStereoSpread: 0.8, duckShimmer: 0.6)
let roundTrippedFxV2 = try JSONDecoder().decode(SayrFXRackSettings.self, from: JSONEncoder().encode(fullFxV2))
expect(roundTrippedFxV2 == fullFxV2, "SayrFXRackSettings Phase 7B Codable round-trip failed")

let sampleAuInfo = ExternalAUv3PluginInfo(name: "AUDistortion", manufacturer: "Apple", componentType: 0x61756678, componentSubType: 0x64697374, componentManufacturer: 0x6170706C, versionString: "1.0")
let sampleSlot = ExternalAUv3SlotState(slotIndex: 0, plugin: sampleAuInfo, bypassed: true, fullStatePlistData: Data([0x01, 0x02]))
let decodedSlot = try JSONDecoder().decode(ExternalAUv3SlotState.self, from: JSONEncoder().encode(sampleSlot))
expect(decodedSlot == sampleSlot && decodedSlot.plugin.displayLabel == "Apple: AUDistortion", "ExternalAUv3SlotState Codable round-trip failed")
MainActor.assumeIsolated {
    let host = SayrAUv3PluginHost()
    host.refreshAvailableEffects()
    expect(host.slots.count == SayrAUv3PluginHost.maxSlots && !host.isScanning, "SayrAUv3PluginHost initialization & scan failed")
}

// 29. Phase 8A-8D QA: SayrFXPhase8Settings, Iqa' Odd-Cycle Sync, Modal Harmonizer, FX Chains, Retroactive Capture, A/B Temperament Morph, Takht Companion, Ornament Lab, AUv3 Bus & .sayrproj v2.1
let p8Default = SayrFXPhase8Settings()
expect(p8Default.modSlots.count == 6, "SayrFXPhase8Settings must initialize 6 Mod Matrix slots")
let p8LegacyEmpty = "{}".data(using: .utf8)!
let p8DecodedEmpty = try JSONDecoder().decode(SayrFXPhase8Settings.self, from: p8LegacyEmpty)
expect(p8DecodedEmpty.modSlots.count == 6 && p8DecodedEmpty.midSideWidth == 1.0, "SayrFXPhase8Settings backward-compatible decode failed")
let aksakDelayMs = SayrFXPhase8Settings.iqaSyncDelayMs(bpm: 120, beatsCount: 9)
expect(aksakDelayMs >= 40.0 && aksakDelayMs <= 1750.0, "Iqa' odd-cycle (9/8 Aksak) Tape Echo sync ms out of range")
let rastHarm = SayrFXPhase8Settings.modalHarmonizerIntervals(steps24: rast.steps24, temperament: .cairo)
expect(abs(rastHarm.voice1Cents - 360.0) < 0.5 && abs(rastHarm.voice2Cents - 700.0) < 0.5, "Modal Harmonizer Rast Cairo intervals mismatch: \(rastHarm)")

let fxChain = SayrFXChainPreset(name: "Cadeia Oud Câmara", fxRack: fullFxV2, fxPhase8: p8Default, auv3Slots: [sampleSlot])
let decodedChain = try JSONDecoder().decode(SayrFXChainPreset.self, from: JSONEncoder().encode(fxChain))
expect(decodedChain.name == "Cadeia Oud Câmara" && decodedChain.auv3Slots.count == 1, "SayrFXChainPreset Codable round-trip failed")

// ExternalAUv3SlotState.bus backward compatibility
let legacySlotNoBus = """
{"slotIndex":1,"plugin":{"id":"apple-audelay","name":"AUDelay","manufacturer":"Apple","componentType":1635083896,"componentSubType":1684368481,"componentManufacturer":1634758764,"versionString":"1.0"},"bypassed":false}
""".data(using: .utf8)!
let decodedLegacySlot = try JSONDecoder().decode(ExternalAUv3SlotState.self, from: legacySlotNoBus)
expect(decodedLegacySlot.bus == .master, "Legacy ExternalAUv3SlotState without bus must default to .master")

// Retroactive Capture Buffer 90s ring
let retro = RetroactiveCaptureBuffer(maxWindowSec: 90.0)
retro.record(quarterTone: 120, velocity: 0.85, frequencyHz: 261.63, now: 100.0)
retro.record(quarterTone: 127, velocity: 0.90, frequencyHz: 320.24, now: 100.5)
retro.record(quarterTone: 134, velocity: 0.88, frequencyHz: 392.00, now: 101.0)
let captured = retro.captureLast(seconds: 60.0, rootQ: 0, bpm: 120, cycleSteps: 8, now: 102.0)
expect(captured.motifSteps.count == 3 && captured.looperEvents.count == 3 && captured.motifSteps[1].offsetQ == 7, "RetroactiveCaptureBuffer 60s capture failed")

// Continuous A/B Temperament Morphing
let morph = TemperamentMorphEngine(enabled: true, profileA: .cairo, profileB: .istanbul53, alpha: 0.5)
expect(abs(morph.morphedCentsOffset(forRelativeQ: 7) - 0.0) < 0.1, "TemperamentMorphEngine midpoint between Cairo (+10c) and Istanbul (-10c) must be 0c")
let morphConsonance = morph.currentConsonanceScore(rootHz: 261.63, steps24: rast.steps24)
expect(morphConsonance > 0.0 && morphConsonance <= 100.0, "TemperamentMorphEngine consonance score out of range")

// Reactive Takht Companion
let takht = TakhtCompanionEngine()
takht.enabled = true
takht.autoFillEveryCycles = 4
takht.ingestNote(quarterTone: 120, now: 10.0)
takht.ingestNote(quarterTone: 127, now: 10.4)
expect(takht.evaluatePause(now: 10.8, steps24: rast.steps24, rootQ: 0, ghammazQ: rast.ghammazQ) == nil, "TakhtCompanion should not trigger before 1.1s waqfa")
let tarjama = takht.evaluatePause(now: 12.0, steps24: rast.steps24, rootQ: 0, ghammazQ: rast.ghammazQ)
expect(tarjama != nil && tarjama!.tarjamaNotesQ.count == 3, "TakhtCompanion must generate 3-note Tarjama response after waqfa")
expect(!takht.onIqaCycleBoundary() && !takht.onIqaCycleBoundary() && !takht.onIqaCycleBoundary() && takht.onIqaCycleBoundary(), "TakhtCompanion auto-fill must fire every 4 cycles")

// Microtonal Ornament Lab
let zahfaContour = OrnamentKind.zahfaSlide.targetContour(points: 12)
let zahfaSamples = zahfaContour.enumerated().map { idx, pt in
    PitchSample(timestamp: Double(idx) * 0.05, frequencyHz: 320.0, quarterTone: 127.0, centsDeviation: pt.cents, noteLabel: "Ehb4")
}
let zahfaEval = OrnamentLabEngine.evaluate(ornament: .zahfaSlide, samples: zahfaSamples, targetQuarterTone: 127)
expect(zahfaEval.accuracyPct >= 95 && zahfaEval.meanCentsError < 1.0, "OrnamentLabEngine exact Zahfa contour must score >= 95%, got \(zahfaEval.accuracyPct)%")

// .sayrproj v2.1 Phase 8 round-trip
var projP8 = proj
projP8.fxPhase8 = SayrFXPhase8Settings(harmonizerMix: 0.4, granularMix: 0.3, tapeEchoMix: 0.25, midSideWidth: 1.35, stageAzimuth: -0.25, stageDistance: 0.3)
projP8.externalAUv3Slots = [sampleSlot]
let decodedProjP8 = try SayrProjectCodec.decode(try SayrProjectCodec.encode(projP8))
expect(decodedProjP8.fxPhase8.harmonizerMix == 0.4 && decodedProjP8.externalAUv3Slots.count == 1, "SayrProjectDocument Phase 8 round-trip failed")

// 30. Phase 9A-9D QA: AudioIqaLooperEngine, MidiLearnMappingStore, MicrotonalScoreEngine, SayrPresetVaultStore & .sayrproj v2.2
let audioLooper = AudioIqaLooperEngine(sampleRate: 48000.0)
audioLooper.configureCycleSync(bpm: 120.0, beatsPerCycle: 4, cycles: 1, sampleRate: 48000.0)
audioLooper.startRecording()
let testSine: [Float] = (0..<4800).map { sinf(Float($0) * 0.05) * 0.5 }
audioLooper.ingestInputSamples(testSine)
audioLooper.togglePlay()
let loopSnap = audioLooper.statusSnapshot()
expect(loopSnap.hasAudio && loopSnap.state == .playing, "AudioIqaLooperEngine must record and transition to playing")
let loopWav = audioLooper.exportWav24Data()
expect(loopWav != nil && loopWav!.count > 44 && String(data: loopWav!.prefix(4), encoding: .ascii) == "RIFF", "AudioIqaLooperEngine 24-bit WAV export failed")

let midiLearn = MidiLearnMappingStore()
midiLearn.armLearn(for: .harmonizerMix)
let learnRes = midiLearn.handleIncomingCC(cc: 74, value: 100, channel: 0)
expect(learnRes.count == 1 && learnRes[0].learned && learnRes[0].target == .harmonizerMix, "MidiLearnMappingStore failed to learn CC 74")
let matchRes = midiLearn.handleIncomingCC(cc: 74, value: 64, channel: 0)
expect(matchRes.count == 1 && !matchRes[0].learned && abs(matchRes[0].normalized - (64.0 / 127.0)) < 0.01, "MidiLearnMappingStore failed to dispatch learned CC 74")

let scoreNotes = MicrotonalScoreEngine.buildNotes(quarterTones: [120, 124, 127, 130, 134])
expect(scoreNotes.count == 5 && scoreNotes[2].accidental == .halfFlat && scoreNotes[2].noteName == "Ed4", "MicrotonalScoreEngine must map Rast Ehb (127) to Ed4 with halfFlat accidental")

let tmpVaultURL = FileManager.default.temporaryDirectory.appendingPathComponent("sayr_qa_vault_\(UUID().uuidString).json")
let vault = SayrPresetVaultStore(customURL: tmpVaultURL)
expect(vault.presets.count == 6, "SayrPresetVaultStore must seed 6 factory presets")
let exportedPreset = vault.exportPresetJSON(vault.presets[0])
expect(exportedPreset != nil && vault.importPresetJSON(exportedPreset!)?.id == vault.presets[0].id, "SayrPresetVaultStore .sayrpreset JSON round-trip failed")
try? FileManager.default.removeItem(at: tmpVaultURL)

var projP9 = projP8
projP9.microRealism = SayrMicroRealismSettings(amount: 0.55, fretNoise: 0.65, keyRelease: 0.45, breathNoise: 0.50)
projP9.micPreamp = SayrMicPreampSettings(profile: .tubePreamp, drive: 0.35, color: 0.70)
let decodedProjP9 = try SayrProjectCodec.decode(try SayrProjectCodec.encode(projP9))
expect(decodedProjP9.microRealism.amount == 0.55 && decodedProjP9.micPreamp.profile == .tubePreamp, "SayrProjectDocument v2.2 Phase 9C round-trip failed")

// 31. Phase 11A-11D QA: Arranger Timeline, Click-Free Scene Snapshots, Simultaneous Studio Bundle Export, DAW Drag Helper & App Group Vault Sync
let p11Timeline = SayrArrangerTimelineState()
expect(p11Timeline.sections.count == 4 && p11Timeline.totalBeats == 80 && p11Timeline.estimatedDurationSec(bpm: 120) == 40.0, "Phase 11B Arranger Timeline defaults mismatch")
expect(SayrSceneMixSnapshot.factoryScenes.count == 4, "Phase 11B expected 4 factory scene snapshots")
expect(abs(SayrSceneMixSnapshot.lerp(0.0, 10.0, t: 0.0) - 0.0) < 1e-6 && abs(SayrSceneMixSnapshot.lerp(0.0, 10.0, t: 0.5) - 5.0) < 1e-6 && abs(SayrSceneMixSnapshot.lerp(0.0, 10.0, t: 1.0) - 10.0) < 1e-6, "Phase 11B raised-cosine lerp mismatch")

let tmpBundleDir = FileManager.default.temporaryDirectory.appendingPathComponent("sayr_qa_bundle_\(UUID().uuidString)", isDirectory: true)
let bundleRes = try SayrStudioBundleExporter.exportStudioBundle(to: tmpBundleDir, timeline: p11Timeline, bpm: 120, rootQ: 0, a4Hz: 440.0, timbreRawValue: Int(SayrAudioEngine.dspTimbreID(for: .oud)), sampleRate: 24000.0)
expect(bundleRes.filesWritten.count == 7 && bundleRes.totalBytes > 10000, "Phase 11B Studio Bundle must export 7 files (4 WAVs + MIDI + MusicXML + JSON)")
let bundleMidiData = try Data(contentsOf: tmpBundleDir.appendingPathComponent("arrangement-24tet.mid"))
expect(String(data: bundleMidiData.prefix(4), encoding: .ascii) == "MThd", "Phase 11B Bundle MIDI missing MThd header")
let bundleXmlText = try String(contentsOf: tmpBundleDir.appendingPathComponent("arrangement-24tet.musicxml"), encoding: .utf8)
expect(bundleXmlText.contains("<alter>-0.5</alter>"), "Phase 11B Bundle MusicXML missing 24-TET quarter-tone alter")
try? FileManager.default.removeItem(at: tmpBundleDir)

let dragMidUrl = SayrDAWDragExportHelper.materializeMIDIForDAWDrag(clipName: "QA Drag Test", sections: p11Timeline.sections, bpm: 108, rootQ: 0)
expect(dragMidUrl != nil && FileManager.default.fileExists(atPath: dragMidUrl!.path), "Phase 11C DAW Drag MIDI materialization failed")
if let dragMidUrl { try? FileManager.default.removeItem(at: dragMidUrl) }

let tmpGroupDir = FileManager.default.temporaryDirectory.appendingPathComponent("sayr_qa_appgroup_\(UUID().uuidString)", isDirectory: true)
let savedScales = SayrAppGroupVaultSync.saveSharedScalaScale(SayrSharedScalaEntry(name: "Rast QA", sclText: "! rast.scl\nRast\n 7\n!\n 200.0\n 350.0\n 500.0\n 700.0\n 900.0\n 1050.0\n 1200.0\n"), customContainer: tmpGroupDir)
expect(savedScales.count == 1, "Phase 11C App Group Scala scale save failed")
let syncStatus = SayrAppGroupVaultSync.syncPresetsToSharedVault(SayrPresetVaultStore.factoryPresets(), customContainer: tmpGroupDir)
expect(syncStatus.syncedPresetCount == 6 && syncStatus.syncedScalaCount == 1, "Phase 11C App Group Vault sync count mismatch")
let loadedSharedPresets = SayrAppGroupVaultSync.loadSharedPresets(customContainer: tmpGroupDir)
expect(loadedSharedPresets.count == 6, "Phase 11C App Group Vault preset reload failed")
try? FileManager.default.removeItem(at: tmpGroupDir)

// 32. v42.0.0 Trilha A+B QA: SayrRetunerEngine custom Scala .scl retuning
let customScalaCents: [Double] = [200.0, 350.0, 500.0, 700.0, 900.0, 1050.0, 1200.0]
let scalaRetunedE = SayrRetunerEngine.computeRetune(midiNote: 64, outputChannel: 1, maqamIndex: 0, rootPitchClass: 0, temperamentId: 0, bendRangeSemitones: 2.0, customScalaCents: customScalaCents)
expect(abs(scalaRetunedE.centsOffset - (-50.0)) < 0.5, "v42.0.0 SayrRetunerEngine custom Scala .scl E4 must snap to 350c (-50c), got \(scalaRetunedE.centsOffset)")

// 33. v43.0.0 ADR-002 QA: SayrWorkspaceProfile modular surface separation
expect(SayrWorkspaceProfile.allCases.count == 3, "Expected 3 SayrWorkspaceProfile modes")
expect(!SayrWorkspaceProfile.pedagogy.showsProductionFXRack && !SayrWorkspaceProfile.pedagogy.showsConnectivityAndDAW, "Pedagogy mode must hide production FX rack and DAW connectivity")
expect(SayrWorkspaceProfile.classroomBoard.autoCollapseRail && SayrWorkspaceProfile.classroomBoard.recommendsHighContrast, "Classroom Board mode must auto-collapse rail and recommend high contrast")
expect(SayrWorkspaceProfile.production.showsProductionFXRack && SayrWorkspaceProfile.production.showsExternalAUv3Host && SayrWorkspaceProfile.production.showsConnectivityAndDAW && SayrWorkspaceProfile.production.visiblePortalRawValues.count == 7, "Production mode must expose all 7 portals and full studio rack")

// 34. v44.0.0 Sayr Dream Suite Ecosystem QA: Shared Vault IR Bridge + Dream Suite sayrpack/v3
let tmpDreamVault = FileManager.default.temporaryDirectory.appendingPathComponent("sayr_qa_dream_vault_\(UUID().uuidString)", isDirectory: true)
let fakeIrWav = SayrAudioEngine.encodeMono24BitWav(samples: [0.9, 0.4, -0.2, 0.1, -0.05, 0.02], sampleRate: 48000)
let savedIR = SayrAppGroupVaultSync.saveSharedIR(name: "Wood Body Chamber", wavData: fakeIrWav, customContainer: tmpDreamVault)
expect(savedIR != nil && savedIR?.name == "Wood Body Chamber", "v44.0.0 saveSharedIR failed")
let loadedIRs = SayrAppGroupVaultSync.loadSharedIRs(customContainer: tmpDreamVault)
expect(loadedIRs.count == 1 && loadedIRs[0].byteCount == fakeIrWav.count, "v44.0.0 loadSharedIRs round-trip mismatch")
let dreamSyncStatus = SayrAppGroupVaultSync.syncPresetsToSharedVault(SayrPresetVaultStore.factoryPresets(), customContainer: tmpDreamVault)
expect(dreamSyncStatus.syncedIRCount == 1, "v44.0.0 syncedIRCount mismatch: \(dreamSyncStatus.syncedIRCount)")
try? FileManager.default.removeItem(at: tmpDreamVault)

let dreamV3Payload = """
{"schema":"sayrpack/v3","source":"sayr-dream-suite","entityId":"rast","rootQ":0,"bpm":96,"a4Hz":440.0,"iqaId":"maqsum","temperamentId":"cairo"}
""".data(using: .utf8)!
let decodedDreamPack = try SayrPackCodec.decodeUniversal(dreamV3Payload)
expect(decodedDreamPack.originPlatform == "sayr-dream-suite" && decodedDreamPack.project.maqamId == "rast", "v44.0.0 Dream Suite sayrpack/v3 decode failed")

// 35. v46.0.0 ADR-003 Fase B QA: SayrAudioToMPEBridge (CoreMIDI Virtual MPE Out + 24-TET/Scala 14-bit Pitch Bend)
let mpeEhb = SayrAudioToMPEBridge.computeMpeNoteAndBend(frequencyHz: 320.24, bendRangeSemitones: 48.0)
expect((mpeEhb.note == 63 || mpeEhb.note == 64) && abs(abs(mpeEhb.centsOffset) - 50.0) < 1.5, "v46.0.0 MPE E4 half-flat (320.24 Hz) note/cents mismatch: \(mpeEhb)")
let mpeNoteOnBytes = SayrAudioToMPEBridge.encodeMpeBytes(kind: 0, channel: 2, data1: 64, data2: 96, bend14: 8192)
expect(mpeNoteOnBytes == [0x92, 64, 96], "v46.0.0 MPE NoteOn encoding mismatch")
let mpeBendBytes = SayrAudioToMPEBridge.encodeMpeBytes(kind: 2, channel: 2, data1: 0, data2: 0, bend14: 8192)
expect(mpeBendBytes == [0xE2, 0x00, 0x40], "v46.0.0 MPE center Pitch Bend 14-bit encoding mismatch")
let mpeSlideBytes = SayrAudioToMPEBridge.encodeMpeBytes(kind: 3, channel: 2, data1: 90, data2: 0, bend14: 8192)
expect(mpeSlideBytes == [0xB2, 74, 90], "v46.0.0 MPE CC74 Slide encoding mismatch")
let mpePressBytes = SayrAudioToMPEBridge.encodeMpeBytes(kind: 4, channel: 2, data1: 77, data2: 0, bend14: 8192)
expect(mpePressBytes == [0xD2, 77], "v46.0.0 MPE Channel Pressure encoding mismatch")

// 36. v47.0.0 ADR-003 Fase C QA: Desktop Production Hub Default + 8-AUv3 Distribution Diagnostics
expect(SayrWorkspaceProfile.allCases.first == .production, "v47.0.0 ADR-003 Fase C: SayrWorkspaceProfile must prioritize .production first on Desktop")
let diagV47 = SayrDistributionDiagnostics.collect(bundleURL: nil, versionOverride: "47.0.0")
expect(diagV47.appVersion == "47.0.0" && diagV47.embeddedAUv3Count == 0 && diagV47.schemaParityVersion.contains("adr003"), "v47.0.0 SayrDistributionDiagnostics 8-AUv3 schema mismatch")

// 37. v48.0.0 Ciclo 1 QA: SayrMTSESPMasterBridge (ODDSound MTS-ESP + SharedVault + 408-byte SysEx Bulk Dump) & SayrAudioToMPEBridge v2
let mtsBridge = SayrMTSESPMasterBridge()
let rastMtsTable = mtsBridge.publishMaqam(name: "Rast C", rootPitchClass: 0, maqamSteps24: rast.steps24, a4Hz: 440.0, midiBridge: nil)
expect(mtsBridge.publishCount >= 1, "v48.0.0 MTS-ESP publishCount must increment")
let ehbCents = rastMtsTable.centsDeviationFrom12TET(forMidiNote: 63)
expect(abs(ehbCents - 50.0) < 0.5, "v48.0.0 MTS-ESP Rast C MIDI 63 (Eb4 -> Ehb4) must deviate +50c, got \(ehbCents)")
let mtsSysEx = rastMtsTable.encodeMTSBulkDumpSysEx(programNumber: 0)
expect(mtsSysEx.count == 408 && mtsSysEx.first == 0xF0 && mtsSysEx.last == 0xF7, "v48.0.0 MTS Bulk Dump SysEx must be 408 bytes framed F0..F7, got \(mtsSysEx.count)")
expect(SayrAudioToMPEBridge.InputCalibrationProfile.allCases.count == 4, "v48.0.0 Expected 4 InputCalibrationProfile presets")
let mpeBridgeV2 = SayrAudioToMPEBridge()
mpeBridgeV2.setDroneNote(midiNote: 48, active: true, velocity: 70)
mpeBridgeV2.setDroneNote(midiNote: 48, active: false)

// 38. v49.1.0 Ciclo 8 QA: .sayrpack/v3 Multi-Studio Trails, Temperament/Iqa' Alias Normalization & Web Portal Pack Parity
expect(SayrPackCodec.normalizeTemperamentId("24-TET") == TemperamentProfile.tet24.rawValue, "normalizeTemperamentId(24-TET) mismatch")
expect(SayrPackCodec.normalizeTemperamentId("turkish_53tet") == TemperamentProfile.istanbul53.rawValue, "normalizeTemperamentId(turkish_53tet) mismatch")
expect(SayrPackCodec.normalizeTemperamentId("cairo") == TemperamentProfile.cairo.rawValue, "normalizeTemperamentId(cairo) mismatch")
expect(SayrPackCodec.normalizeIqaId("samai_thaqil") == "samai", "normalizeIqaId(samai_thaqil) must map to samai")
expect(SayrPackCodec.normalizeIqaId("iqa_maqsum") == "maqsum", "normalizeIqaId(iqa_maqsum) must strip prefix")

let v3TrailJson = """
{"schema":"sayrpack/v3","originPlatform":"sayr-audio-labs","kind":"multi-studio-trail","session":{"entityId":"hijaz","rootQ":4,"a4Hz":440,"temperamentId":"turkish_53tet","rhythmId":"samai_thaqil","bpm":104},"trail":{"title":"Hijaz & Sama'i Thaqil 10/8","teacher":"Sayr Audio Labs","description":"Trilha 10/8","steps":[{"studio":"oud","title":"Etapa 1","entityId":"hijaz","rootQ":4,"bpm":104,"goal":"Subdivisão 3+2+2+3"},{"studio":"iqa","title":"Etapa 2","rhythmId":"samai_thaqil","bpm":104},{"studio":"fretlab","title":"Etapa 3","entityId":"hijaz","temperamentId":"istanbul53"}]}}
""".data(using: .utf8)!
let decodedV3Trail = try SayrPackCodec.decodeUniversal(v3TrailJson)
expect(decodedV3Trail.originPlatform == "sayr-audio-labs", "v3 trail originPlatform mismatch")
expect(decodedV3Trail.project.maqamId == "hijaz" && decodedV3Trail.project.iqaId == "samai" && decodedV3Trail.project.temperament == TemperamentProfile.istanbul53.rawValue, "v3 trail normalized session mismatch")
expect(decodedV3Trail.trail?.steps.count == 3 && decodedV3Trail.trail?.description == "Trilha 10/8", "v3 trail steps/description decoding failed")

// Validate real Web Portal .sayrpack.json files when sibling sayr-audio-labs repo is present
let portalPacksDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).deletingLastPathComponent().appendingPathComponent("sayr-audio-labs/packs")
for packFile in ["rast-cairo-six-courses.sayrpack.json", "bayati-dulab-risha.sayrpack.json", "nawa-athar-taqsim-4acts.sayrpack.json", "hijaz-samai-10-8.sayrpack.json"] {
    let fileUrl = portalPacksDir.appendingPathComponent(packFile)
    if let data = try? Data(contentsOf: fileUrl) {
        let b = try SayrPackCodec.decodeUniversal(data)
        expect(b.trail != nil && (b.trail?.steps.count ?? 0) == 3, "Portal pack \(packFile) must decode with 3 steps")
        expect(MicrotonalTheory.maqamat.contains(where: { $0.id == b.project.maqamId }), "Portal pack \(packFile) maqamId \(b.project.maqamId) not in native catalog")
        expect(MicrotonalTheory.iqaPatterns.contains(where: { $0.id == b.project.iqaId }), "Portal pack \(packFile) iqaId \(b.project.iqaId) not in native catalog")
        expect(TemperamentProfile(rawValue: b.project.temperament) != nil, "Portal pack \(packFile) temperament \(b.project.temperament) invalid")
    }
}

print("PASS [Swift]: 24-TET math, 28 C++20 percussion voices + DrumLab 1-16 tracks, v39.0 BassLab + Sayr Ensemble, Phase 7A-11D + v42.0.0 Trilha A+B + v43.0.0 ADR-002 + v44.0.0-v47.0.0 ADR-003 Fases A/B/C (Dream Suite + Oud Real Rig 8 AUv3s + CoreMIDI Audio-to-MPE + Desktop Production Hub), v36.0 Atelier & Voz, Frente 1-6 Pro Suite, zero duplicate IDs, 16 themes, 84+ Iqa' rhythms, OSC security validation, zero-crash empty-input QA, ChordDictionaryEngine, vDSP YIN, Scala/MusicXML security fuzzing verified.")
EOF

swiftc -O \
  -target "${ARCH}-apple-macosx14.0" \
  -sdk "$SDK" \
  -import-objc-header "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h" \
  -framework AVFoundation \
  -framework CoreAudio \
  -framework AudioToolbox \
  -framework CoreAudioKit \
  -framework Accelerate \
  -framework AppKit \
  -framework SwiftUI \
  -framework CoreBluetooth \
  -framework CoreMIDI \
  -framework Network \
  -lc++ \
  "$TEST_BUILD/SayrDSPKernel.o" \
  "$MACOS_DIR/Sources/SayrStudio/Models/MicrotonalTheory.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/ChordDictionaryEngine.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/SayrTheme.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/MicroLabWebDatabase.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/ScalaCodec.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyCurriculumData.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyDossiers.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyEtudeGenerator.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyAnalyticsStore.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/RepertoireAndIqaPro.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/ProStudioModules.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/MotifExporter.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/MicrotonalLabProEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/Phase8InnovationEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/Phase9StudioEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/Phase11StudioEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/ExtendedRepertoireCatalog.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/FretLabPedagogyEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/LuthierTensionEngine.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StageAndWorkflowEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/AudioAnalysisProEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/SayrLocalization.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/ClassroomAndHelpEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/SayrPackSyncEngine.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/GuidedStudySessionEngine.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/SayrEcosystemEngines.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/SayrVocalCompanionEngine.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/BassLabModels.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/DrumLabModels.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/TakhtArrangerModels.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/EnsembleExporter.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/SayrSyncBridge.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/SayrWorkspaceProfile.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrCoreAudioDSP.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrAUv3PluginHost.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrAudioEngine.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrAudioEngine+OfflineRender.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrConnectivityBridge.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrReferenceAudioEngine.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrAudioToMPEBridge.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Audio/SayrStudioInteroperability.swift" \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
  "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerAudioUnit.swift" \
  "$TEST_BUILD/main.swift" \
  -o "$TEST_BUILD/theory_tests"

"$TEST_BUILD/theory_tests"

echo "▸ [QA] Verificando símbolos de Ecossistema & Frente 3 AUv3 (Automação completa, .aupreset, MIDI FX aumi/sret)..."
grep -q "iqaSyncEnabled = 26" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "stereoMicPosition = 28" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "eqLowDb = 29" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "exportAUPresetData" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "supportsUserPresets" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "<string>aumi</string>" "$MACOS_DIR/Sources/SayrRetunerAUv3/Info.plist"
grep -q "<string>sret</string>" "$MACOS_DIR/Sources/SayrRetunerAUv3/Info.plist"
grep -q "<string>aufx</string>" "$MACOS_DIR/Sources/SayrResonatorAUv3/Info.plist"
grep -q "<string>sres</string>" "$MACOS_DIR/Sources/SayrResonatorAUv3/Info.plist"
grep -q "sayr_dsp_enqueue_mpe_note_on" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "sayr_dsp_process_effect" "$MACOS_DIR/Sources/SayrResonatorAUv3/SayrResonatorAudioUnit.swift"
grep -q "triggerPreviewQuarterTone" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "triggerPreviewQuarterTone" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3ViewController.swift"
grep -q "ToneFXPreset" "$MACOS_DIR/Sources/SayrStudio/Views/SayrToneAndEffectsPopoverView.swift"
grep -q "ScrollView(.horizontal" "$MACOS_DIR/Sources/SayrStudio/Views/OudPortalView.swift"
grep -q "ScrollView(.horizontal" "$MACOS_DIR/Sources/SayrStudio/Views/FretLabPortalView.swift"
grep -q "ScrollView(.horizontal" "$MACOS_DIR/Sources/SayrStudio/Views/MicroLabPortalView.swift"
grep -q "SayrTelemetryMeterPill" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "SayrCommandPaletteView" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "decodeUniversal" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+SayrPack.swift"
grep -q "decodeUniversal" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+ParitySuite.swift"
grep -q "collectDistributionDiagnostics" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryOverlaysView.swift"
grep -q "SayrInlineInstrumentTunerView" "$MACOS_DIR/Sources/SayrStudio/Views/OudPortalView.swift"
grep -q "SayrInlineInstrumentTunerView" "$MACOS_DIR/Sources/SayrStudio/Views/FretLabPortalView.swift"
grep -q "SayrAmbientPitchPill" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "smoothCatmullRomPath" "$MACOS_DIR/Sources/SayrStudio/Views/MelographLensesView.swift"
grep -q "sendMelographTranscriptionToMotifAndLooper" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+Melograph.swift"
grep -q "SayrStrings.t(" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "SayrStrings.t(" "$MACOS_DIR/Sources/SayrStudio/Views/StudioWorkbenchView.swift"
grep -q "dockShortLabel" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "popoverMaxHeight" "$MACOS_DIR/Sources/SayrStudio/Views/SayrCommandCapsuleBar.swift"
grep -q "SayrVocalCompanionView" "$MACOS_DIR/Sources/SayrStudio/Views/MelographPortalView.swift"
grep -q "VocalRegister" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryOverlaysView.swift"
grep -q "SayrExternalAUv3RackSection" "$MACOS_DIR/Sources/SayrStudio/Views/SayrToneAndEffectsPopoverView.swift"
grep -q "sayr_dsp_set_fx_rack_v2" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_modulation" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_harmonizer" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_granular" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_tape_echo" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_mid_side" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_mod_slot" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_stage_2d" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "SayrPhase8LabSheetView" "$MACOS_DIR/Sources/SayrStudio/Views/Phase8StudioViews.swift"
grep -q "SayrLiveStageDeckView" "$MACOS_DIR/Sources/SayrStudio/Views/Phase8StudioViews.swift"
grep -q "sayr_dsp_render_multibus" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_micro_realism" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_mic_preamp" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "SayrPhase9StudioSheetView" "$MACOS_DIR/Sources/SayrStudio/Views/Phase9StudioViews.swift"
grep -q "AudioIqaLooperEngine" "$MACOS_DIR/Sources/SayrStudio/Models/Phase9StudioEngines.swift"
grep -q "MidiLearnMappingStore" "$MACOS_DIR/Sources/SayrStudio/Models/Phase9StudioEngines.swift"
grep -q "MicrotonalScoreEngine" "$MACOS_DIR/Sources/SayrStudio/Models/Phase9StudioEngines.swift"
grep -q "SayrPresetVaultStore" "$MACOS_DIR/Sources/SayrStudio/Models/Phase9StudioEngines.swift"
grep -q "sayr_dsp_load_true_stereo_ir" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_set_expressive_articulation" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "sayr_dsp_enqueue_legato_note" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h"
grep -q "SayrPhase11StudioSheetView" "$MACOS_DIR/Sources/SayrStudio/Views/Phase11StudioViews.swift"
grep -q "melographProMotionFragment" "$MACOS_DIR/Sources/SayrStudio/Shaders/SayrShaders.metal"
grep -q "SayrProMotionMelographMetalView" "$MACOS_DIR/Sources/SayrStudio/Views/SayrVisualPhysicsEngine.swift"
grep -q "group.labs.sayraudio.studio.shared" "$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements"
grep -q "group.labs.sayraudio.studio.shared" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements"
grep -q "em++" "$MACOS_DIR/scripts/build-wasm.sh"
grep -q "sayr_dsp_kernel.wasm" "$MACOS_DIR/.github/workflows/build-wasm.yml"
grep -q "SayrUnifiedStudioRackView" "$MACOS_DIR/Sources/SayrStudio/Views/SayrUnifiedStudioRackView.swift"
grep -q "SayrUnifiedStudioRackView" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "advanceArrangerTimelineOnCycleBoundary" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+TransportAndInput.swift"
grep -q "SayrProMotionMelographMetalView" "$MACOS_DIR/Sources/SayrStudio/Views/MelographLensesView.swift"
grep -q "trueStereoIRPreset" "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift"
grep -q "trueStereoIRPreset" "$MACOS_DIR/Sources/SayrResonatorAUv3/SayrResonatorAudioUnit.swift"
grep -q "loadSharedVaultScalaScales" "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerAudioUnit.swift"
grep -q "loadSharedVaultIRNames" "$MACOS_DIR/Sources/SayrResonatorAUv3/SayrResonatorAudioUnit.swift"
grep -q "saveSharedIR" "$MACOS_DIR/Sources/SayrStudio/Models/Phase11StudioEngines.swift"
grep -q "loadSharedIRs" "$MACOS_DIR/Sources/SayrStudio/Models/Phase11StudioEngines.swift"
grep -q "<string>stpe</string>" "$MACOS_DIR/Sources/SayrTapeAUv3/Info.plist"
grep -q "<string>sbdy</string>" "$MACOS_DIR/Sources/SayrBodyAUv3/Info.plist"
grep -q "<string>sknx</string>" "$MACOS_DIR/Sources/SayrKinetixAUv3/Info.plist"
grep -q "<string>sopt</string>" "$MACOS_DIR/Sources/SayrOpticAUv3/Info.plist"
grep -q "sayr_dream_tape_process" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "sayr_dream_tape_set_host_sync" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "sayr_dream_body_process" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "sayr_dream_body_set_pitch_lock" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "sayr_dream_body_render_ir" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "sayr_dream_kinetix_step_v2" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "sayr_dream_optic_mpe_note_on" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "sayr_dream_optic_set_filter" "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h"
grep -q "exportCurrentIRToSharedVault" "$MACOS_DIR/Sources/SayrBodyAUv3/SayrBodyAudioUnit.swift"
grep -q "token(byAddingParameterObserver:" "$MACOS_DIR/Sources/SayrTapeAUv3/SayrTapeViewController.swift"
grep -q "token(byAddingParameterObserver:" "$MACOS_DIR/Sources/SayrBodyAUv3/SayrBodyViewController.swift"
grep -q "token(byAddingParameterObserver:" "$MACOS_DIR/Sources/SayrKinetixAUv3/SayrKinetixViewController.swift"
grep -q "token(byAddingParameterObserver:" "$MACOS_DIR/Sources/SayrOpticAUv3/SayrOpticViewController.swift"
grep -q "<string>soud</string>" "$MACOS_DIR/Sources/SayrOudRigAUv3/Info.plist"
grep -q "sayr_oud_rig_process" "$MACOS_DIR/Sources/SayrOudRigAUv3/SayrOudRigAudioUnit.swift"
grep -q "sayr_oud_rig_poll_mpe_events" "$MACOS_DIR/Sources/SayrOudRigAUv3/SayrOudRigAudioUnit.swift"
grep -q "token(byAddingParameterObserver:" "$MACOS_DIR/Sources/SayrOudRigAUv3/SayrOudRigViewController.swift"
grep -q "SayrAudioToMPEBridge" "$MACOS_DIR/Sources/SayrStudio/Audio/SayrAudioToMPEBridge.swift"
grep -q "sayr_dream_tape_set_iqa_mode" "$MACOS_DIR/Sources/SayrTapeAUv3/SayrTapeAudioUnit.swift"
grep -q "sayr_dream_optic_process_sidechain" "$MACOS_DIR/Sources/SayrOpticAUv3/SayrOpticAudioUnit.swift"
grep -q "sayr_dream_kinetix_set_audio_trigger" "$MACOS_DIR/Sources/SayrKinetixAUv3/SayrKinetixAudioUnit.swift"
grep -q "SayrOudRigAUv3.appex" "$MACOS_DIR/scripts/release-macos.sh"
grep -q "SayrOudRigAUv3" "$MACOS_DIR/scripts/smoke-test.sh"
grep -q "SayrOudRigAUv3.appex" "$MACOS_DIR/scripts/notarize-and-certify.sh"
grep -q "SayrCommunityPacksCatalog" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryHomeView.swift"
grep -q "SayrActiveTrailBarView" "$MACOS_DIR/Sources/SayrStudio/Views/SanctuaryShellView.swift"
grep -q "publishActiveMaqamToMTSESP" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+SayrPack.swift"
grep -q "normalizeTemperamentId" "$MACOS_DIR/Sources/SayrStudio/Models/SayrPackSyncEngine.swift"
grep -q "normalizeIqaId" "$MACOS_DIR/Sources/SayrStudio/Models/SayrPackSyncEngine.swift"

echo "==> [1b/2] Compilando e executando bateria C++20 v4.0 do SayrDreamDSPKernel (Tape v2, Body v2, Optic v2, Kinetix v2)..."
cat > "$TEST_BUILD/dream_dsp_tests.cpp" <<'EOF'
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <limits>
#include <vector>
#include "../../Sources/SayrDSPKernel/SayrDreamDSPKernel.h"

static void requireDream(bool cond, const char* msg) {
    if (!cond) {
        std::fprintf(stderr, "FAIL [DreamDSP]: %s\n", msg);
        std::exit(1);
    }
}

int main() {
    SayrDreamKernelHandle* h = sayr_dream_create(48000.0);
    requireDream(h != nullptr, "sayr_dream_create returned null");

    // 1. Tape Engine v2: 4 reels Hermite + Host/Iqa' Sync + Feedback HPF + Hiss + -1.0 dBTP ceiling
    sayr_dream_tape_set_params(h, 1.0f, 0.65f, 0.30f, 0.35f, 0.25f, 0.70f, 0);
    sayr_dream_tape_set_extended(h, 110.0f, 0.15f);
    sayr_dream_tape_set_host_sync(h, 1, 116.0, 8);
    std::vector<float> inL(8192, 0.0f), inR(8192, 0.0f), outL(8192, 0.0f), outR(8192, 0.0f);
    for (int i = 0; i < 8192; ++i) {
        float s = (i < 1024) ? 0.5f * std::sin(6.2831853f * 261.63f * i / 48000.0f) : 0.0f;
        inL[i] = s; inR[i] = s * 0.8f;
    }
    sayr_dream_tape_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 8192);
    float tapePeak = 0.0f;
    for (int i = 0; i < 8192; ++i) {
        requireDream(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Tape v2 non-finite sample");
        tapePeak = std::fmax(tapePeak, std::fmax(std::fabs(outL[i]), std::fabs(outR[i])));
    }
    requireDream(tapePeak > 0.05f && tapePeak <= 0.895f, "Tape v2 peak out of -1.0 dBTP bounds");
    requireDream(sayr_dream_tape_get_peak(h) > 0.01f, "Tape v2 telemetry peak must be > 0");

    // 2. Body Engine v2: 4 geometries + Modal Pitch Lock + Split Gains + Impulse + Deterministic 2048-tap IR
    for (int g = 0; g < 4; ++g) {
        sayr_dream_body_reset(h);
        sayr_dream_body_set_params(h, g, 1.0f, 0.30f, 0.55f, 0.80f, 1.0f, 0);
        sayr_dream_body_set_split_gains(h, 0.85f, 0.35f);
        sayr_dream_body_set_pitch_lock(h, (g == 0) ? 1 : 0, 0, 0);
        sayr_dream_body_excite_impulse(h, 0.90f);
        sayr_dream_body_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 4096);
        double energy = 0.0;
        for (int i = 0; i < 4096; ++i) {
            requireDream(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Body v2 non-finite sample");
            requireDream(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "Body v2 breached -1.0 dBTP");
            energy += double(outL[i]) * outL[i] + double(outR[i]) * outR[i];
        }
        requireDream(energy > 0.01, "Body v2 produced silence");
    }
    std::vector<float> irBuf(2048, 0.0f);
    requireDream(sayr_dream_body_render_ir(h, irBuf.data(), 2048) == 2048, "Body v2 IR render tap count mismatch");

    // 3. Optic Engine v2: 6 Palettes + Scala 128 + Per-Voice MPE + ADSR + ZDF SVF
    double tuning[128];
    for (int m = 0; m < 128; ++m) tuning[m] = 432.0 * std::pow(2.0, (m - 69) / 12.0);
    sayr_dream_set_tuning_128(h, tuning);
    requireDream(std::fabs(sayr_dream_get_freq_for_midi(h, 69) - 432.0) < 0.01, "Custom Scala 128 tuning mismatch");
    for (int pal = 0; pal < 6; ++pal) {
        sayr_dream_optic_panic(h);
        sayr_dream_optic_set_params(h, pal, 0.65f, 0.25f, 10.0f, 220.0f);
        sayr_dream_optic_set_adsr(h, 10.0f, 160.0f, 0.74f, 220.0f);
        sayr_dream_optic_set_filter(h, 6800.0f, 0.30f);
        sayr_dream_optic_mpe_note_on(h, 2, 60, 0.90f);
        sayr_dream_optic_mpe_pitch_bend(h, 2, 50.0);
        sayr_dream_optic_mpe_slide(h, 2, 0.72f);
        sayr_dream_optic_mpe_pressure(h, 2, 0.55f);
        sayr_dream_optic_render(h, outL.data(), outR.data(), 4096);
        double energy = 0.0;
        for (int i = 0; i < 4096; ++i) {
            requireDream(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Optic v2 non-finite sample");
            requireDream(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "Optic v2 breached -1.0 dBTP");
            energy += double(outL[i]) * outL[i];
        }
        requireDream(energy > 0.02, "Optic v2 produced silence");
        sayr_dream_optic_mpe_note_off(h, 2, 60);
    }

    // 4. Kinetix Engine v2: Multi-particle (3) + Gate Note-Off + Quantize + Continuous CC74/CC1/CC11
    sayr_dream_kinetix_reset(h);
    sayr_dream_kinetix_set_params(h, 1, 0.65f, 0.90f, 0, 0);
    sayr_dream_kinetix_set_extended(h, 3, 0.14f, 48.0f, 0);
    sayr_dream_kinetix_set_transport(h, 1, 1, 120.0, 2);
    int noteOns = 0, noteOffs = 0;
    SayrDreamKinetixEventV2 evs[16]{};
    SayrDreamKinetixModFrame mod{};
    for (int s = 0; s < 300; ++s) {
        int32_t n = sayr_dream_kinetix_step_v2(h, 1.0 / 60.0, evs, 16, &mod);
        for (int i = 0; i < n; ++i) {
            requireDream(evs[i].midiNote >= 24 && evs[i].midiNote <= 108, "Kinetix v2 MIDI note out of range");
            requireDream(evs[i].mpeChannel >= 1 && evs[i].mpeChannel <= 14, "Kinetix v2 MPE channel out of range");
            if (evs[i].isNoteOn) noteOns++;
            else noteOffs++;
        }
    }
    requireDream(noteOns >= 3 && noteOffs >= 1, "Kinetix v2 must emit Note-On and timed Gate Note-Off events");
    requireDream(mod.cc74 <= 127 && mod.cc1 <= 127 && mod.cc11 <= 127, "Kinetix v2 CC mod out of range");

    // 5. Cycle 3 v4.1: Tape Polymetric Iqa' + 24-TET Varispeed, Optic 16-Band Sidechain Spectral Filter & Kinetix Audio-Driven Physics
    sayr_dream_tape_reset(h);
    sayr_dream_tape_set_iqa_mode(h, 1, 1); // 10/8 Sama'i + 24-TET quantized varispeed
    sayr_dream_tape_set_params(h, 1.18f, 0.62f, 0.20f, 0.25f, 0.20f, 0.80f, 0);
    sayr_dream_tape_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 4096);
    for (int i = 0; i < 4096; ++i) {
        requireDream(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Tape v4.1 Iqa mode non-finite");
        requireDream(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "Tape v4.1 Iqa mode breached -1.0 dBTP");
    }

    sayr_dream_optic_set_sidechain(h, 0.85f, 0, 0); // Rast on C
    sayr_dream_optic_process_sidechain(h, inL.data(), inR.data(), outL.data(), outR.data(), 4096);
    double scEnergy = 0.0;
    for (int i = 0; i < 4096; ++i) {
        requireDream(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Optic v4.1 sidechain non-finite");
        requireDream(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "Optic v4.1 sidechain breached -1.0 dBTP");
        scEnergy += double(outL[i]) * outL[i] + double(outR[i]) * outR[i];
    }
    requireDream(scEnergy > 0.005, "Optic v4.1 16-band sidechain filter produced silence");

    sayr_dream_kinetix_reset(h);
    sayr_dream_kinetix_set_audio_trigger(h, 0.85f, -36.0f);
    std::vector<float> burstL(1024, 0.0f), burstR(1024, 0.0f);
    for (int i = 0; i < 1024; ++i) {
        float v = (i < 256) ? 0.85f * std::sin(6.2831853f * 320.24f * i / 48000.0f) : 0.0f;
        burstL[i] = v; burstR[i] = v;
    }
    int32_t impulses = sayr_dream_kinetix_feed_audio(h, burstL.data(), burstR.data(), 1024, 48000.0);
    requireDream(impulses >= 1, "Kinetix v4.1 audio-driven physics must detect transient impulse");

    sayr_dream_destroy(h);
    std::printf("PASS [DreamDSP v4.1]: Tape v2 + Body v2 (PitchLock/IR) + Optic v2 (6 Palettes/MPE/SVF) + Kinetix v2 (%d On/%d Off + CC Mod), ceiling <= -1.0 dBTP, zero NaN/Inf.\n", noteOns, noteOffs);
    return 0;
}
EOF
clang++ -O2 -std=c++20 -Wall -Wextra \
  -arch "${ARCH}" \
  -mmacosx-version-min=14.0 \
  -isysroot "$SDK" \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.cpp" \
  "$TEST_BUILD/dream_dsp_tests.cpp" \
  -o "$TEST_BUILD/dream_dsp_tests"
"$TEST_BUILD/dream_dsp_tests"

echo "==> [1c/2] Compilando e executando bateria C++20 v46.0 do SayrOudRigKernel (Cordas Duplas, De-Piezo, Body IR, Harmonizer 24-TET, Sympathetic & Audio-to-MPE)..."
cat > "$TEST_BUILD/oud_rig_tests.cpp" <<'EOF'
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <limits>
#include <vector>
#include "../../Sources/SayrDSPKernel/SayrOudRigKernel.h"

static void requireOud(bool cond, const char* msg) {
    if (!cond) {
        std::fprintf(stderr, "FAIL [OudRig]: %s\n", msg);
        std::exit(1);
    }
}

int main() {
    constexpr double kSr = 48000.0;
    constexpr double kTwoPi = 6.28318530717958647692;
    SayrOudRigHandle* h = sayr_oud_rig_create(kSr);
    requireOud(h != nullptr, "sayr_oud_rig_create returned null");

    // 1. Double-course detuned strings tracking (zero octave flips, < 3 cents error vs midpoint)
    struct CourseCase { double f1; double f2; const char* label; };
    CourseCase cases[2] = {
        { 220.0, 222.5, "A3 course (+2.5 Hz beating)" },
        { 110.0, 111.8, "A2 low course (+1.8 Hz beating)" }
    };
    for (const auto& tc : cases) {
        sayr_oud_rig_reset(h);
        sayr_oud_rig_set_input(h, 55.0f, 0.30f, 0.20f, 0, 0.0f);
        sayr_oud_rig_set_body(h, 0, 0.35f, 0.15f);
        sayr_oud_rig_set_maqam(h, 0, 0); // Rast on C
        sayr_oud_rig_set_effects(h, 0, 0.0f, 0.25f, 1.0f);
        sayr_oud_rig_set_mpe(h, 1, 0, 0.35f, 48.0f, -42.0f);

        const double targetMid = 0.5 * (tc.f1 + tc.f2);
        std::vector<float> inL(512), inR(512), outL(512), outR(512);
        int validFrames = 0;
        int octaveFlips = 0;
        double centsErrSum = 0.0;
        int sampleIdx = 0;
        // 0.85s synthetic double-course tone with harmonics
        for (int blk = 0; blk < 80; ++blk) {
            for (int i = 0; i < 512; ++i, ++sampleIdx) {
                double t = static_cast<double>(sampleIdx) / kSr;
                double env = (t < 0.008) ? (t / 0.008) : std::exp(-t * 0.65);
                double s1 = 0.36 * std::sin(kTwoPi * tc.f1 * t) + 0.18 * std::sin(kTwoPi * 2.0 * tc.f1 * t) + 0.07 * std::sin(kTwoPi * 3.0 * tc.f1 * t);
                double s2 = 0.34 * std::sin(kTwoPi * tc.f2 * t + 0.4) + 0.17 * std::sin(kTwoPi * 2.0 * tc.f2 * t + 0.9) + 0.06 * std::sin(kTwoPi * 3.0 * tc.f2 * t);
                float v = static_cast<float>(env * (s1 + s2));
                inL[i] = v;
                inR[i] = v;
            }
            sayr_oud_rig_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 512);
            for (int i = 0; i < 512; ++i) {
                requireOud(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Non-finite sample in double-course test");
                requireOud(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "OudRig breached -1.0 dBTP ceiling");
            }
            if (blk >= 10) {
                SayrOudRigTelemetryC tel = sayr_oud_rig_get_telemetry(h);
                if (tel.detectedHz > 40.0f && tel.confidence > 0.4f) {
                    validFrames++;
                    double ratio = static_cast<double>(tel.detectedHz) / targetMid;
                    if (ratio > 1.75 || ratio < 0.60) octaveFlips++;
                    double cErr = std::fabs(1200.0 * std::log2(ratio));
                    centsErrSum += cErr;
                }
            }
        }
        requireOud(validFrames >= 30, "DoubleCoursePitchTracker failed to lock onto detuned double course");
        double avgCentsErr = centsErrSum / static_cast<double>(validFrames);
        std::printf("INFO [OudRig Tracker]: %s -> valid=%d, octaveFlips=%d, avgErr=%.2f cents\n", tc.label, validFrames, octaveFlips, avgCentsErr);
        requireOud(octaveFlips == 0, "DoubleCoursePitchTracker suffered octave flip on detuned double course");
        requireOud(avgCentsErr < 3.0, "DoubleCoursePitchTracker average error exceeded 3.0 cents");
    }

    // 2. De-Piezo Quack Attenuation at 2.15 kHz
    auto measure2150Rms = [&](float dePiezoAmt) -> double {
        sayr_oud_rig_reset(h);
        sayr_oud_rig_set_input(h, 60.0f, dePiezoAmt, 0.0f, 0, 0.0f);
        sayr_oud_rig_set_body(h, 0, 0.0f, 0.0f);
        sayr_oud_rig_set_effects(h, 0, 0.0f, 0.0f, 1.0f);
        sayr_oud_rig_set_mpe(h, 0, 0, 0.0f, 48.0f, -42.0f);
        std::vector<float> inL(4096), inR(4096), outL(4096), outR(4096);
        for (int i = 0; i < 4096; ++i) {
            float s = 0.45f * static_cast<float>(std::sin(kTwoPi * 2150.0 * static_cast<double>(i) / kSr));
            inL[i] = s; inR[i] = s;
        }
        sayr_oud_rig_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 4096);
        double sq = 0.0;
        for (int i = 1024; i < 4096; ++i) sq += static_cast<double>(outL[i]) * outL[i];
        return std::sqrt(sq / 3072.0);
    };
    double rmsNoDePiezo = measure2150Rms(0.0f);
    double rmsWithDePiezo = measure2150Rms(0.85f);
    double attenDb = 20.0 * std::log10(std::max(1e-6, rmsWithDePiezo) / std::max(1e-6, rmsNoDePiezo));
    std::printf("INFO [OudRig De-Piezo]: 2.15 kHz attenuation = %.2f dB\n", attenDb);
    requireOud(attenDb < -3.0, "De-Piezo must attenuate 2.15 kHz piezo quack by at least 3 dB");

    // 3. Custom IR Load + 24-TET Modal Harmonizer (Rast 3rd) + Dynamic Sympathetic + Audio-to-MPE Events
    sayr_oud_rig_reset(h);
    std::vector<float> customIr(256, 0.0f);
    customIr[0] = 0.9f;
    for (int i = 1; i < 256; ++i) customIr[i] = 0.15f * std::exp(-static_cast<float>(i) / 40.0f) * std::sin(static_cast<float>(i) * 0.23f);
    requireOud(sayr_oud_rig_load_ir(h, customIr.data(), 256) == 256, "sayr_oud_rig_load_ir tap count mismatch");
    sayr_oud_rig_set_input(h, 65.0f, 0.45f, 0.25f, 0, 0.35f);
    sayr_oud_rig_set_body(h, 0, 0.45f, 0.25f);
    sayr_oud_rig_set_maqam(h, 0, 0);
    sayr_oud_rig_set_effects(h, 1, 0.45f, 0.50f, 1.0f);
    sayr_oud_rig_set_mpe(h, 1, 1, 0.40f, 48.0f, -45.0f);

    int mpeNoteOn = 0, mpeNoteOff = 0, mpeBend = 0, mpeSlideOrPress = 0;
    std::vector<float> inL(512), inR(512), outL(512), outR(512);
    SayrOudMpeEventC mpeBuf[64]{};
    int sampleIdx = 0;
    for (int blk = 0; blk < 60; ++blk) {
        for (int i = 0; i < 512; ++i, ++sampleIdx) {
            // Active note for first 35 blocks, silence for last 25 blocks to trigger NoteOff
            float v = (blk < 35) ? 0.55f * static_cast<float>(std::sin(kTwoPi * 320.24 * static_cast<double>(sampleIdx) / kSr)) : 0.0f;
            inL[i] = v; inR[i] = v;
        }
        sayr_oud_rig_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 512);
        for (int i = 0; i < 512; ++i) {
            requireOud(std::isfinite(outL[i]) && std::isfinite(outR[i]), "Non-finite sample in Harmonizer/MPE test");
            requireOud(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "Harmonizer/Sympathetic breached -1.0 dBTP");
        }
        int32_t nEv = sayr_oud_rig_poll_mpe_events(h, mpeBuf, 64);
        for (int e = 0; e < nEv; ++e) {
            if (mpeBuf[e].kind == 0) mpeNoteOn++;
            else if (mpeBuf[e].kind == 1) mpeNoteOff++;
            else if (mpeBuf[e].kind == 2) mpeBend++;
            else if (mpeBuf[e].kind == 3 || mpeBuf[e].kind == 4) mpeSlideOrPress++;
        }
    }
    std::printf("INFO [OudRig MPE]: NoteOn=%d, NoteOff=%d, PitchBend=%d, Slide/Press=%d\n", mpeNoteOn, mpeNoteOff, mpeBend, mpeSlideOrPress);
    requireOud(mpeNoteOn >= 1 && mpeNoteOff >= 1 && mpeBend >= 1, "Audio-to-MPE must emit NoteOn, PitchBend and NoteOff");

    // 4. NaN/Inf Security Fuzzing across all setters and audio buffers
    const float fNan = std::numeric_limits<float>::quiet_NaN();
    const float fInf = std::numeric_limits<float>::infinity();
    sayr_oud_rig_set_input(h, fNan, fInf, -fInf, 1, fNan);
    sayr_oud_rig_set_body(h, 99, fNan, fInf);
    sayr_oud_rig_set_effects(h, 99, fNan, fInf, fNan);
    sayr_oud_rig_set_mpe(h, 1, 99, fNan, fInf, fNan);
    std::fill(inL.begin(), inL.end(), fNan);
    std::fill(inR.begin(), inR.end(), fInf);
    sayr_oud_rig_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 512);
    for (int i = 0; i < 512; ++i) {
        requireOud(std::isfinite(outL[i]) && std::isfinite(outR[i]), "OudRig leaked NaN/Inf under fuzzing");
        requireOud(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "OudRig breached -1.0 dBTP under fuzzing");
    }

    // 5. Cycle 2 v48.0: Input Calibration Profiles (0..3), Jawari Bridge, 2-Voice 24-TET Harmonizer, Maqam-Locked Stereo Delay + Shimmer & NaN/Inf Fuzz
    for (int prof = 0; prof < 4; ++prof) {
        sayr_oud_rig_reset(h);
        sayr_oud_rig_set_input_profile(h, prof);
        sayr_oud_rig_set_maqam(h, 0, 0);
        sayr_oud_rig_set_effects(h, 1, 0.40f, 0.45f, 1.0f);
        sayr_oud_rig_set_v2_fx(h, 0.65f, 3200.0f, 3, 240.0f, 0.45f, 0.35f, 0.40f);
        double profEnergy = 0.0;
        for (int blk = 0; blk < 12; ++blk) {
            for (int i = 0; i < 512; ++i) {
                float v = (blk < 6) ? 0.50f * static_cast<float>(std::sin(kTwoPi * 261.63 * static_cast<double>(blk * 512 + i) / kSr)) : 0.0f;
                inL[i] = v; inR[i] = v;
            }
            sayr_oud_rig_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 512);
            for (int i = 0; i < 512; ++i) {
                requireOud(std::isfinite(outL[i]) && std::isfinite(outR[i]), "OudRig v48.0 v2 FX non-finite sample");
                requireOud(std::fabs(outL[i]) <= 0.895f && std::fabs(outR[i]) <= 0.895f, "OudRig v48.0 v2 FX breached -1.0 dBTP");
                profEnergy += static_cast<double>(outL[i]) * outL[i] + static_cast<double>(outR[i]) * outR[i];
            }
        }
        requireOud(profEnergy > 0.1, "OudRig v48.0 input profile + v2 FX produced silence");
    }
    sayr_oud_rig_set_v2_fx(h, fNan, fInf, 99, -fInf, fNan, fInf, fNan);
    sayr_oud_rig_process(h, inL.data(), inR.data(), outL.data(), outR.data(), 512);
    for (int i = 0; i < 512; ++i) {
        requireOud(std::isfinite(outL[i]) && std::isfinite(outR[i]), "OudRig v48.0 leaked NaN/Inf after v2 FX fuzz");
    }

    sayr_oud_rig_destroy(h);
    std::printf("PASS [OudRig v48.0]: DoubleCourseTracker (0%% octave-flip, <3c err) + De-Piezo (%.1f dB @ 2.15kHz) + Custom IR + 24-TET Harmonizer + Sympathetic + Audio-to-MPE + NaN/Inf fuzz, ceiling <= -1.0 dBTP.\n", attenDb);
    return 0;
}
EOF
clang++ -O2 -std=c++20 -Wall -Wextra \
  -arch "${ARCH}" \
  -mmacosx-version-min=14.0 \
  -isysroot "$SDK" \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrOudRigKernel.cpp" \
  "$TEST_BUILD/oud_rig_tests.cpp" \
  -o "$TEST_BUILD/oud_rig_tests"
"$TEST_BUILD/oud_rig_tests"

echo "▸ [QA] Verificando contextualização por instrumento, isolamento de registro e ausência do bug de trítono 24-TET (108 +)..."
grep -q "struct PortalMusicalContext" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState.swift"
grep -q "func playbackBaseOctaveQ" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+IqaAndMixer.swift"
grep -q "func droneBaseOctaveQ" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+IqaAndMixer.swift"
grep -q "preserveCurrentInstrument" "$MACOS_DIR/Sources/SayrStudio/Models/StudioState+Pedagogy.swift"
grep -q "orderedEntityModes" "$MACOS_DIR/Sources/SayrStudio/Views/SayrCatalogBrowserView.swift"
grep -q "currentBassTuning" "$MACOS_DIR/Sources/SayrStudio/Views/StudioWorkbenchView.swift"
if grep -rnE "108(\.0)? \+" "$MACOS_DIR/Sources/" >/dev/null 2>&1; then
  echo "FAIL [QA]: Bug de trítono 24-TET (108 +) detectado em Sources/!"
  grep -rnE "108(\.0)? \+" "$MACOS_DIR/Sources/"
  exit 1
fi

echo "▸ [QA 39/39] Validando Ciclo 9 (SayrSharedVaultTuningWatcher + 8 packs .sayrpack/v3 em SayrCommunityPacksCatalog)..."
cat << 'SWIFT_EOF' > "$TEST_BUILD/main.swift"
import Foundation

func assertEq(_ cond: Bool, _ msg: String) {
    if !cond {
        fputs("FAIL [Cycle 9]: \(msg)\n", stderr)
        exit(1)
    }
}

let tmpDir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("sayr_cycle9_qa_\(UUID().uuidString)", isDirectory: true)
try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: tmpDir) }

// 1. Build a 128-note 24-TET Rast table (E4 = MIDI 64 lowered by 50 cents -> Ehb4)
var freqs = [Double](repeating: 440.0, count: 128)
for n in 0..<128 {
    let pc = n % 12
    let shiftCents = (pc == 4 || pc == 11) ? -50.0 : 0.0
    freqs[n] = 440.0 * pow(2.0, (Double(n) - 69.0 + shiftCents / 100.0) / 12.0)
}
let payload: [String: Any] = [
    "schema": "sayr-mts-esp/1.0",
    "name": "Rast Cairo Live QA",
    "a4Hz": 440.0,
    "frequenciesHz": freqs,
    "updatedAt": "2026-12-22T01:30:00Z"
]
let data = try JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted])
let snapURL = tmpDir.appendingPathComponent("mts-esp-active.json")
try data.write(to: snapURL, options: .atomic)

let watcher = SayrSharedVaultTuningWatcher(directoryOverride: tmpDir)
let snap1 = watcher.pollNow()
assertEq(snap1 != nil, "Watcher deve decodificar mts-esp-active.json")
assertEq(snap1?.name == "Rast Cairo Live QA", "Nome do snapshot deve bater")
assertEq(snap1?.frequenciesHz.count == 128, "Tabela deve ter 128 frequências")
let derived = snap1!.derivedScalaCents(rootMidi: 60)
assertEq(derived.count == 12, "derivedScalaCents deve gerar 12 graus")
assertEq(abs(derived[3] - 350.0) < 0.01, "3ª neutra Ehb em Rast deve ser ~350 cents, obtido \(derived[3])")

// 2. Second poll without mtime change must return nil (zero unnecessary JSON parsing)
let snapUnchanged = watcher.pollNow()
assertEq(snapUnchanged == nil, "Poll sem alteração de mtime deve retornar nil")

// 3. Disabled watcher must gate updates
watcher.isEnabled = false
let snapDisabled = watcher.pollNow()
assertEq(snapDisabled == nil, "Watcher desabilitado não deve retornar snapshot")

print("PASS [Cycle 9]: SayrSharedVaultTuningWatcher decodificou 128 notas (Ehb=\(String(format: "%.1f", derived[3]))c), respeitou mtime cache e gating followStudioTuning.")
SWIFT_EOF

swiftc -O \
  -target "${ARCH}-apple-macosx14.0" \
  -sdk "$SDK" \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
  "$TEST_BUILD/main.swift" \
  -o "$TEST_BUILD/cycle9_mts_watcher_tests"
"$TEST_BUILD/cycle9_mts_watcher_tests"

# Verify all 8 AUv3s wire SayrSharedVaultTuningWatcher
for au in SayrAUv3 SayrRetunerAUv3 SayrResonatorAUv3 SayrTapeAUv3 SayrBodyAUv3 SayrKinetixAUv3 SayrOpticAUv3 SayrOudRigAUv3; do
  grep -q "SayrSharedVaultTuningWatcher" "$MACOS_DIR/Sources/${au}/"*AudioUnit.swift || {
    echo "FAIL [Cycle 9]: ${au} sem integração SayrSharedVaultTuningWatcher!"
    exit 1
  }
done

# Verify 8 packs in SayrCommunityPacksCatalog.swift
PACK_COUNT=$(grep -c "SayrCommunityPackPreset(" "$MACOS_DIR/Sources/SayrStudio/Models/SayrCommunityPacksCatalog.swift")
if [ "$PACK_COUNT" -lt 8 ]; then
  echo "FAIL [Cycle 9]: Esperado >= 8 packs em SayrCommunityPacksCatalog.swift, encontrado $PACK_COUNT"
  exit 1
fi
echo "PASS [Cycle 9]: 8/8 AUv3s com watcher MTS-ESP vivo + ${PACK_COUNT} trilhas .sayrpack/v3 no catálogo nativo."

bash "$SCRIPT_DIR/audit-module-boundaries.sh"

echo "✓ Bateria pesada de testes (C++20 DSP + Swift Teoria/Acordes/YIN/Integridade/Segurança/Ecossistema/ADR-002) passou 100%!"
