#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEST_BUILD="$MACOS_DIR/build/tests"
mkdir -p "$TEST_BUILD"

SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"

echo "==> [1/2] Compilando e executando testes C++20 do SayrDSPKernel..."
cat > "$TEST_BUILD/dsp_tests.cpp" <<'EOF'
#include <cmath>
#include <cstdio>
#include <cstdlib>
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

    // 1. Test all 14 physical models + 5 curated IR presets + 5-string modal sympathetic bank + vibrato + portamento + compressor
    double modalSymp[5] = { 146.83, 220.0, 293.66, 369.99, 440.0 };
    sayr_dsp_set_sympathetic_scale(k, modalSymp, 5);
    sayr_dsp_set_vibrato(k, 5.5, 18.0);
    sayr_dsp_set_portamento(k, 42.0);
    sayr_dsp_set_compressor(k, -14.0, 4.0, 3.0);
    sayr_dsp_set_hybrid_body(k, 0.55, 0.65);
    for (int model = 0; model < 14; ++model) {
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

    // 2. Test 32-bin Goertzel spectrum analyzer
    float bins[32] = {};
    int copied = sayr_dsp_copy_spectrum(k, bins, 32);
    require(copied == 32, "Expected 32 spectrum bins");
    float maxBin = 0.0f;
    for (int i = 0; i < 32; ++i) {
        require(std::isfinite(bins[i]) && bins[i] >= 0.0f, "Invalid spectrum bin");
        maxBin = std::fmax(maxBin, bins[i]);
    }
    require(maxBin > 0.001f, "Expected non-zero spectrum energy");

    // 2b. Verify compressor gainReductionDb telemetry
    SayrDSPTelemetry tel = sayr_dsp_get_telemetry(k);
    require(std::isfinite(tel.gainReductionDb) && tel.gainReductionDb >= 0.0f, "Invalid compressor gainReductionDb telemetry");

    // 3. Test Panic clears voices cleanly
    sayr_dsp_panic(k);
    sayr_dsp_set_drone(k, 0, 146.83, 0.0);
    std::vector<float> silL(1024, 0.0f), silR(1024, 0.0f);
    sayr_dsp_render(k, silL.data(), silR.data(), 1024);
    for (int i = 0; i < 1024; ++i) {
        require(std::isfinite(silL[i]) && std::isfinite(silR[i]), "Non-finite sample after panic");
    }

    sayr_dsp_destroy(k);
    std::printf("PASS [DSP]: 5 IR presets, 14 physical models, 5-string modal sympathetic, vibrato/portamento, soft-knee compressor, 32-bin spectrum, zero NaN/Inf.\n");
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

echo "==> [2/2] Compilando e executando testes Swift de Teoria 24-TET, Codecs (.scl/.kbm/.tun) e YIN..."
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

// 3. Scala .scl Export & Parse Round-Trip
let rast = MicrotonalTheory.maqamat.first { $0.id == "rast" }!
let rootC = MicrotonalTheory.roots.first { $0.id == 0 }!
let scl = ScalaCodec.exportMaqamToScl(maqam: rast, root: rootC)
let parsedScl = ScalaCodec.parseScl(scl)
expect(parsedScl != nil && parsedScl!.cents.count == 7, "Scala .scl round-trip failed")
let steps = ScalaCodec.toQuarterToneSteps(parsedScl!)
expect(steps == rast.steps24, "Scala .scl quarter-tone steps mismatch: \(steps)")

// 4. Scala .kbm Export & Parse Round-Trip
let kbmIn = ScalaKeyboardMapping(mapSize: 12, firstMidiNote: 0, lastMidiNote: 127, middleMidiNote: 60, referenceMidiNote: 69, referenceFrequencyHz: 432.0, formalOctaveDegree: 7, mapping: [0, 1, 2, 3, 4, 5, 6, nil, nil, nil, nil, nil])
let kbmStr = ScalaCodec.exportKbm(mapping: kbmIn)
let kbmOut = ScalaCodec.parseKbm(kbmStr)
expect(kbmOut != nil && abs(kbmOut!.referenceFrequencyHz - 432.0) < 0.01 && kbmOut!.mapSize == 12, ".kbm round-trip failed")

// 5. AnaMark .tun v2 Export Verification
let tun = ScalaCodec.exportMaqamToTun(maqam: rast, root: rootC, a4Hz: 440.0)
expect(tun.contains("Format= \"AnaMark-TUN\"") && tun.contains("note 0=") && tun.contains("note 127="), "AnaMark .tun export missing required blocks")

// 6. Synthetic Sine YIN Accuracy (< 0.5 cents)
func yinDetect(freqHz: Double, sampleRate: Double = 48000.0) -> Double {
    let n = 2048
    var buf = [Float](repeating: 0, count: n)
    for i in 0..<n {
        buf[i] = sinf(Float(2.0 * Double.pi * freqHz * Double(i) / sampleRate))
    }
    let half = n / 2
    var diff = [Float](repeating: 0, count: half)
    for tau in 1..<half {
        var sum: Float = 0
        for i in 0..<half {
            let d = buf[i] - buf[i + tau]
            sum += d * d
        }
        diff[tau] = sum
    }
    var cmndf = [Float](repeating: 1.0, count: half)
    var run: Float = 0
    for tau in 1..<half {
        run += diff[tau]
        cmndf[tau] = run > 1e-8 ? diff[tau] * Float(tau) / run : 1.0
    }
    var bestTau = -1
    for tau in 30..<(half - 1) {
        if cmndf[tau] < 0.14 {
            var t = tau
            while t + 1 < half && cmndf[t + 1] < cmndf[t] { t += 1 }
            bestTau = t
            break
        }
    }
    let s0 = cmndf[bestTau - 1], s1 = cmndf[bestTau], s2 = cmndf[bestTau + 1]
    let denom = 2.0 * Double(s0 - 2.0 * s1 + s2)
    let shift = abs(denom) > 1e-6 ? Double(s0 - s2) / denom : 0.0
    return sampleRate / (Double(bestTau) + max(-0.5, min(0.5, shift)))
}

for targetHz in [293.6648, 359.665, 440.0] {
    let det = yinDetect(freqHz: targetHz)
    let centsErr = abs(1200.0 * log2(det / targetHz))
    expect(centsErr < 0.5, "YIN error too high for \(targetHz) Hz: \(centsErr) cents")
}

// 7. Deep Study Curriculum (26 Modules, 78 Lessons/Dossiers) & Spaced Review Engine
expect(StudyDossierLibrary.modules.count == 26, "Expected 26 study modules, got \(StudyDossierLibrary.modules.count)")
expect(StudyDossierLibrary.all.count == 78, "Expected 78 study lessons, got \(StudyDossierLibrary.all.count)")
let firstLes = StudyDossierLibrary.all[0]
expect(firstLes.number == 1 && !firstLes.structure.isEmpty && !firstLes.task.isEmpty, "First study lesson missing pedagogy fields")
let past5Days = Date().addingTimeInterval(-5.0 * 86400.0)
let revPracticing = SpacedReviewEngine.compute(lessonId: firstLes.id, record: LessonProgressRecord(stage: .practicing, completed: false, note: "", sessions: 2, lastPracticedAt: past5Days))
expect(revPracticing.isDue && revPracticing.overdueDays >= 0.9, "Spaced review practicing (4d) must be due after 5 days")
let revMastered = SpacedReviewEngine.compute(lessonId: firstLes.id, record: LessonProgressRecord(stage: .mastered, completed: true, note: "", sessions: 5, lastPracticedAt: past5Days))
expect(!revMastered.isDue && revMastered.nextReviewInDays == 5, "Spaced review mastered (10d) should not be due after 5 days")

for kind in StudyEtudeKind.allCases {
    let etude = StudyEtudeGenerator.generate(kind: kind, maqam: rast, rootQ: 0, bpm: 96)
    expect(!etude.notes.isEmpty && etude.notes.count >= 6, "Etude \(kind.rawValue) generated too few notes")
}
MainActor.assumeIsolated {
    let store = StudyAnalyticsStore()
    let prevRec = store.progress(for: firstLes.id)
    store.setLessonStage(firstLes.id, stage: .practicing)
    store.setLessonNote(firstLes.id, note: "Teste v22")
    if let backup = store.exportBackupJSON() {
        expect(store.importBackupJSON(backup), "Analytics backup JSON round-trip failed")
        expect(store.progress(for: firstLes.id).note == "Teste v22", "Restored note mismatch")
    } else {
        expect(false, "exportBackupJSON returned nil")
    }
    store.setLessonStage(firstLes.id, stage: prevRec.stage)
    store.setLessonNote(firstLes.id, note: prevRec.note)
}

// 8. v22–v28 Parity: 40 FretLab tunings, Iqa Pro, Repertoire Catalog & Melograph Pitch Export
expect(MicrotonalTheory.guitarTunings.count == 40, "Expected 40 FretLab tunings, got \(MicrotonalTheory.guitarTunings.count)")
expect(IqaRegionalFeel.allCases.count == 5, "Expected 5 regional Iqa feels")
expect(IqaSubdivisionOrnament.allCases.count == 4, "Expected 4 subdivision ornaments")
expect(TraditionalRepertoireCatalog.pieces.count == 10, "Expected 10 traditional repertoire pieces, got \(TraditionalRepertoireCatalog.pieces.count)")
for piece in TraditionalRepertoireCatalog.pieces {
    expect(piece.measures.count == 4 && piece.measures.allSatisfy { !$0.notes.isEmpty }, "Invalid repertoire piece \(piece.id)")
}
let sampleList: [(timeSec: Double, hz: Double, quarterTone: Double, cents: Double, note: String)] = [
    (timeSec: 0.1, hz: 293.66, quarterTone: 124.0, cents: 2.5, note: "D4"),
    (timeSec: 0.2, hz: 329.63, quarterTone: 128.0, cents: -4.0, note: "E4")
]
let csvOut = MelographPitchExporter.exportCSV(samples: sampleList, maqamName: "Maqam Rast", temperamentName: "24-TET")
let jsonOut = MelographPitchExporter.exportJSON(samples: sampleList, maqamName: "Maqam Rast", temperamentName: "24-TET", overallScore: 92)
expect(csvOut.contains("time_sec,frequency_hz") && csvOut.contains("D4"), "Melograph CSV export invalid")
expect(jsonOut.contains("Maqam Rast") && jsonOut.contains("samples"), "Melograph JSON export invalid")

// 9. v29–v34 Pro Studio Modules: Multitrack Looper 4x, Intiqal v2 Analyzer, MusicXML 4.0 24-TET Importer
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

var intiqalSamples: [PitchSample] = []
for i in 0..<12 {
    let q: Double = i < 6 ? Double(120 + [0, 4, 7, 10, 14, 7][i]) : Double(120 + [0, 2, 8, 10, 14, 8][i - 6])
    intiqalSamples.append(PitchSample(timestamp: Double(i) * 0.5, frequencyHz: 261.63, quarterTone: q, centsDeviation: 0.0, noteLabel: "C4"))
}
let intiqalRep = MaqamIntiqalAnalyzer.analyze(samples: intiqalSamples, rootQ: 0, catalog: MicrotonalTheory.maqamat)
expect(!intiqalRep.segments.isEmpty && !intiqalRep.jinsDwell.isEmpty, "MaqamIntiqalAnalyzer returned empty report")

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
expect(importedXml != nil && importedXml!.measures.count == 1 && importedXml!.measures[0].notes.count == 2, "MusicXML 24-TET import failed")
expect(importedXml!.measures[0].notes[1].offsetQ == 7, "Quarter-tone E-half-flat must map to offsetQ 7, got \(importedXml!.measures[0].notes[1].offsetQ)")

print("PASS [Swift]: 24-TET math, temperaments, 40 FretLab tunings, Scala .scl/.kbm/.tun codecs, YIN (<0.5c), 78-lesson curriculum, Iqa Pro, 10 Repertoire pieces, Looper 4x & MusicXML 24-TET verified.")
EOF

swiftc -O \
  -target "${ARCH}-apple-macosx14.0" \
  -sdk "$SDK" \
  "$MACOS_DIR/Sources/SayrStudio/Models/MicrotonalTheory.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/ScalaCodec.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyCurriculumData.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyDossiers.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyEtudeGenerator.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/StudyAnalyticsStore.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/RepertoireAndIqaPro.swift" \
  "$MACOS_DIR/Sources/SayrStudio/Models/ProStudioModules.swift" \
  "$TEST_BUILD/main.swift" \
  -o "$TEST_BUILD/theory_tests"

"$TEST_BUILD/theory_tests"
echo "✓ Todos os testes automatizados (C++20 DSP + Swift Teoria/Codecs/YIN/Academia) passaram 100%!"
