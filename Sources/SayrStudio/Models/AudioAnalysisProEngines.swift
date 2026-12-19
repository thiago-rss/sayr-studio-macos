import Foundation
import Accelerate

// MARK: - Pillar 3: Poly-CQT Polyphonic Pitch/Chord Engine, TakeLab Multi-Take Comparator & Field Report

public struct PolyPitchPeak: Identifiable, Hashable, Codable, Sendable {
    public let id: Int
    public let frequencyHz: Double
    public let quarterTone: Double
    public let noteLabel: String
    public let centsDeviation: Double
    public let magnitudeDB: Double
}

public struct PolyChordFrame: Hashable, Codable, Sendable {
    public let timestampSec: Double
    public let peaks: [PolyPitchPeak]
    public let detectedChordSymbol: String
    public let detectedChordName: String
    public let confidence: Double
}

public enum PolyCQTEngine {
    /// Performs a real FFT (Accelerate vDSP) and maps spectral energy onto a logarithmic 24-TET Constant-Q grid
    /// (55 Hz .. 1760 Hz, 120 quarter-tone bins) to extract up to 5 simultaneous pitches and identify the chord/dyad.
    public static func analyze(
        samples: [Float],
        sampleRate: Double = 48000.0,
        a4Hz: Double = 440.0,
        timestampSec: Double = 0.0,
        maxPeaks: Int = 5
    ) -> PolyChordFrame {
        let n = 4096
        guard samples.count >= 512 else {
            return PolyChordFrame(timestampSec: timestampSec, peaks: [], detectedChordSymbol: "—", detectedChordName: "Silêncio", confidence: 0)
        }

        // Prepare zero-padded Hann-windowed buffer of length 4096
        var padded = [Float](repeating: 0, count: n)
        let copyCount = min(samples.count, n)
        var window = [Float](repeating: 0, count: copyCount)
        vDSP_hann_window(&window, vDSP_Length(copyCount), Int32(vDSP_HANN_NORM))
        vDSP_vmul(samples, 1, window, 1, &padded, 1, vDSP_Length(copyCount))

        let log2n = vDSP_Length(12) // 2^12 = 4096
        guard let fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2)) else {
            return PolyChordFrame(timestampSec: timestampSec, peaks: [], detectedChordSymbol: "—", detectedChordName: "Erro FFT", confidence: 0)
        }
        defer { vDSP_destroy_fftsetup(fftSetup) }

        let halfN = n / 2
        var realp = [Float](repeating: 0, count: halfN)
        var imagp = [Float](repeating: 0, count: halfN)
        var mags = [Float](repeating: 0, count: halfN)

        realp.withUnsafeMutableBufferPointer { rBuf in
            imagp.withUnsafeMutableBufferPointer { iBuf in
                guard let rBase = rBuf.baseAddress, let iBase = iBuf.baseAddress else { return }
                var split = DSPSplitComplex(realp: rBase, imagp: iBase)
                padded.withUnsafeBytes { rawBytes in
                    guard let complexPtr = rawBytes.bindMemory(to: DSPComplex.self).baseAddress else { return }
                    vDSP_ctoz(complexPtr, 2, &split, 1, vDSP_Length(halfN))
                }
                vDSP_fft_zrip(fftSetup, &split, 1, log2n, FFTDirection(kFFTDirection_Forward))
                vDSP_zvmags(&split, 1, &mags, 1, vDSP_Length(halfN))
            }
        }

        // Convert squared magnitudes to amplitude
        var amps = [Float](repeating: 0, count: halfN)
        var count32 = Int32(halfN)
        vvsqrtf(&amps, &mags, &count32)

        // Evaluate 120 Constant-Q quarter-tone bins from A1 (q=66, 55 Hz) to A6 (q=186, 1760 Hz)
        let qMin = 66
        let qMax = 186
        let binHz = sampleRate / Double(n)
        var cqtEnergy = [Double](repeating: 0, count: qMax - qMin + 1)

        for q in qMin...qMax {
            let f0 = a4Hz * pow(2.0, Double(q - 138) / 24.0)
            let centerBin = f0 / binHz
            let bwBins = max(1.0, (f0 * 0.0145) / binHz) // ~25 cents Q-bandwidth
            let bStart = max(1, Int(floor(centerBin - bwBins)))
            let bEnd = min(halfN - 1, Int(ceil(centerBin + bwBins)))
            var sum = 0.0
            for b in bStart...bEnd {
                sum += Double(amps[b])
            }
            // Harmonic Product Reinforcement (H2 + H3 soft weighting to suppress octave errors)
            let h2Bin = min(halfN - 1, Int(round(centerBin * 2.0)))
            let h3Bin = min(halfN - 1, Int(round(centerBin * 3.0)))
            let reinforced = sum + 0.35 * Double(amps[h2Bin]) + 0.20 * Double(amps[h3Bin])
            cqtEnergy[q - qMin] = reinforced
        }

        let maxEnergy = cqtEnergy.max() ?? 0.0
        guard maxEnergy > 1e-4 else {
            return PolyChordFrame(timestampSec: timestampSec, peaks: [], detectedChordSymbol: "—", detectedChordName: "Sem sinal", confidence: 0)
        }

        // Local maxima extraction with minimum separation of 2 quarter-tones (1 semitone)
        var candidates: [(q: Int, energy: Double)] = []
        for idx in 1..<(cqtEnergy.count - 1) {
            let e = cqtEnergy[idx]
            if e > cqtEnergy[idx - 1] && e >= cqtEnergy[idx + 1] && e >= maxEnergy * 0.22 {
                candidates.append((qMin + idx, e))
            }
        }
        candidates.sort { $0.energy > $1.energy }

        var selected: [(q: Int, energy: Double)] = []
        for c in candidates {
            if selected.allSatisfy({ abs($0.q - c.q) >= 2 }) {
                selected.append(c)
                if selected.count >= maxPeaks { break }
            }
        }
        selected.sort { $0.q < $1.q }

        let peaks: [PolyPitchPeak] = selected.enumerated().map { idx, item in
            let qIdx = item.q - qMin
            // Parabolic interpolation in quarter-tone space for sub-50c precision
            let left = qIdx > 0 ? cqtEnergy[qIdx - 1] : item.energy
            let right = qIdx < cqtEnergy.count - 1 ? cqtEnergy[qIdx + 1] : item.energy
            let denom = left - 2.0 * item.energy + right
            let frac = abs(denom) > 1e-9 ? max(-0.5, min(0.5, 0.5 * (left - right) / denom)) : 0.0
            let exactQ = Double(item.q) + frac
            let hz = a4Hz * pow(2.0, (exactQ - 138.0) / 24.0)
            let db = 20.0 * log10(max(1e-6, item.energy / maxEnergy))
            return PolyPitchPeak(
                id: idx,
                frequencyHz: hz,
                quarterTone: exactQ,
                noteLabel: MicrotonalTheory.noteLabel(forQuarterTone: item.q),
                centsDeviation: frac * 50.0,
                magnitudeDB: db
            )
        }

        if peaks.isEmpty {
            return PolyChordFrame(timestampSec: timestampSec, peaks: [], detectedChordSymbol: "—", detectedChordName: "Sem altura definida", confidence: 0)
        }
        if peaks.count == 1 {
            let p = peaks[0]
            return PolyChordFrame(timestampSec: timestampSec, peaks: peaks, detectedChordSymbol: p.noteLabel, detectedChordName: "Nota Isolada (\(p.noteLabel))", confidence: 0.92)
        }

        // Identify chord using bass note as root candidate
        let bassQ = Int(round(peaks[0].quarterTone))
        let rootPC = ((bassQ % 24) + 24) % 24
        let relIntervals = peaks.map { ((Int(round($0.quarterTone)) - bassQ) % 24 + 24) % 24 }
        let chordId = ChordDictionaryEngine.identify(intervalsQ: relIntervals, rootQ: rootPC)
        let conf = min(0.99, 0.55 + 0.12 * Double(peaks.count))
        return PolyChordFrame(
            timestampSec: timestampSec,
            peaks: peaks,
            detectedChordSymbol: chordId.symbol,
            detectedChordName: chordId.name,
            confidence: conf
        )
    }
}

// MARK: - TakeLab Multi-Take Comparator & Field Report

public struct TakePitchPoint: Hashable, Codable, Sendable {
    public let timeSec: Double
    public let hz: Double
    public let quarterTone: Double
    public let centsError: Double
}

public struct TakeMetrics: Hashable, Codable, Sendable {
    public let durationSec: Double
    public let pitchCount: Int
    public let rmsCentsError: Double
    public let maqamAdherencePercent: Double
    public let stabilityScore: Int // 0..100
    public let estimatedLUFS: Double
}

public struct TakeLabTake: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public let createdAt: Date
    public let maqamId: String
    public let rootQ: Int
    public let temperamentRaw: String
    public let points: [TakePitchPoint]
    public let metrics: TakeMetrics
    public var audioFilePath: String?

    public init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        maqamId: String,
        rootQ: Int,
        temperamentRaw: String,
        points: [TakePitchPoint],
        metrics: TakeMetrics,
        audioFilePath: String? = nil
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.maqamId = maqamId
        self.rootQ = rootQ
        self.temperamentRaw = temperamentRaw
        self.points = points
        self.metrics = metrics
        self.audioFilePath = audioFilePath
    }
}

public struct TakeComparisonResult: Hashable, Sendable {
    public let takeA: TakeLabTake
    public let takeB: TakeLabTake
    public let deltaRMSCents: Double // negative means B improved over A
    public let deltaAdherence: Double // positive means B improved over A
    public let deltaStability: Int
    public let winnerLabel: String
    public let verdict: String
}

public enum TakeLabEngine {
    public static func computeMetrics(
        points: [TakePitchPoint],
        maqam: MaqamDefinition,
        rootQ: Int,
        lufs: Double = -18.0
    ) -> TakeMetrics {
        guard !points.isEmpty else {
            return TakeMetrics(durationSec: 0, pitchCount: 0, rmsCentsError: 0, maqamAdherencePercent: 0, stabilityScore: 0, estimatedLUFS: lufs)
        }
        let dur = max(0.1, (points.last?.timeSec ?? 0) - (points.first?.timeSec ?? 0))
        let sqSum = points.reduce(0.0) { $0 + $1.centsError * $1.centsError }
        let rms = sqrt(sqSum / Double(points.count))
        let inScaleCount = points.filter { pt in
            let relQ = ((Int(round(pt.quarterTone)) - rootQ) % 24 + 24) % 24
            return maqam.contains(quarterToneFromRoot: relQ)
        }.count
        let adherence = Double(inScaleCount) / Double(points.count) * 100.0
        let stability = max(0, min(100, Int(round((1.0 - rms / 45.0) * 100.0))))
        return TakeMetrics(
            durationSec: dur,
            pitchCount: points.count,
            rmsCentsError: rms,
            maqamAdherencePercent: adherence,
            stabilityScore: stability,
            estimatedLUFS: lufs
        )
    }

    public static func compare(takeA: TakeLabTake, takeB: TakeLabTake) -> TakeComparisonResult {
        let dRMS = takeB.metrics.rmsCentsError - takeA.metrics.rmsCentsError
        let dAdh = takeB.metrics.maqamAdherencePercent - takeA.metrics.maqamAdherencePercent
        let dStab = takeB.metrics.stabilityScore - takeA.metrics.stabilityScore
        let scoreA = Double(takeA.metrics.stabilityScore) * 0.6 + takeA.metrics.maqamAdherencePercent * 0.4
        let scoreB = Double(takeB.metrics.stabilityScore) * 0.6 + takeB.metrics.maqamAdherencePercent * 0.4
        let winner = abs(scoreA - scoreB) < 1.5 ? "Empate Técnico" : (scoreB > scoreA ? takeB.name : takeA.name)
        let verdict = String(
            format: "Vencedor: %@ | Δ RMS: %+.1f¢ | Δ Aderência Modal: %+.1f%% | Δ Estabilidade: %+d pts",
            winner, dRMS, dAdh, dStab
        )
        return TakeComparisonResult(
            takeA: takeA,
            takeB: takeB,
            deltaRMSCents: dRMS,
            deltaAdherence: dAdh,
            deltaStability: dStab,
            winnerLabel: winner,
            verdict: verdict
        )
    }

    public static func exportFieldReportMarkdown(takes: [TakeLabTake], comparison: TakeComparisonResult?) -> String {
        var lines: [String] = [
            "# Relatório de Campo — Sayr Studio TakeLab",
            "Data: \(ISO8601DateFormatter().string(from: Date()))",
            "Total de Takes Analisados: \(takes.count)",
            ""
        ]
        for (idx, t) in takes.enumerated() {
            lines.append("## Take \(idx + 1): \(t.name)")
            lines.append("- Maqam: \(t.maqamId) (Tônica: \(MicrotonalTheory.pitchClassLabel(forQuarterTone: t.rootQ)))")
            lines.append("- Temperamento: \(t.temperamentRaw)")
            lines.append(String(format: "- Duração: %.2fs | Amostras: %d", t.metrics.durationSec, t.metrics.pitchCount))
            lines.append(String(format: "- Erro RMS de Afinação: %.1f¢ | Estabilidade: %d%%", t.metrics.rmsCentsError, t.metrics.stabilityScore))
            lines.append(String(format: "- Aderência ao Maqam: %.1f%% | LUFS: %.1f", t.metrics.maqamAdherencePercent, t.metrics.estimatedLUFS))
            lines.append("")
        }
        if let comp = comparison {
            lines.append("## Comparação A/B (\(comp.takeA.name) vs \(comp.takeB.name))")
            lines.append(comp.verdict)
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
