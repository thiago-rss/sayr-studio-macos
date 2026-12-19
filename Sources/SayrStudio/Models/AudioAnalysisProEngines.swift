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

// MARK: - Frente 2: Reference Audio Acoustic Analyzer (Waveform + Auto-A4 + Temporal Maqam/Intiqal Timeline)

public struct MaqamTimelineSegment: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let startSec: Double
    public let endSec: Double
    public let maqamId: String
    public let maqamName: String
    public let rootQ: Int
    public let rootLabel: String
    public let confidence: Double
    public let isModulation: Bool

    public init(
        id: UUID = UUID(),
        startSec: Double,
        endSec: Double,
        maqamId: String,
        maqamName: String,
        rootQ: Int,
        rootLabel: String,
        confidence: Double,
        isModulation: Bool
    ) {
        self.id = id
        self.startSec = startSec
        self.endSec = endSec
        self.maqamId = maqamId
        self.maqamName = maqamName
        self.rootQ = rootQ
        self.rootLabel = rootLabel
        self.confidence = confidence
        self.isModulation = isModulation
    }
}

public struct TranscribedMicrotonalNote: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let startSec: Double
    public let durationSec: Double
    public let quarterTone: Int
    public let medianCentsError: Double
    public let noteLabel: String
    public let velocity: Double

    public init(
        id: UUID = UUID(),
        startSec: Double,
        durationSec: Double,
        quarterTone: Int,
        medianCentsError: Double,
        noteLabel: String,
        velocity: Double = 0.85
    ) {
        self.id = id
        self.startSec = startSec
        self.durationSec = durationSec
        self.quarterTone = quarterTone
        self.medianCentsError = medianCentsError
        self.noteLabel = noteLabel
        self.velocity = velocity
    }
}

public enum ReferenceAcousticAnalyzer {
    /// Downsamples a mono PCM track into a normalized [0, 1] amplitude envelope for fast Canvas rendering.
    public static func computeWaveformEnvelope(mono: [Float], bins: Int = 240) -> [Float] {
        guard !mono.isEmpty, bins > 0 else { return [] }
        let count = mono.count
        var env = [Float](repeating: 0.0, count: bins)
        var globalMax: Float = 1e-6
        let step = Double(count) / Double(bins)
        for b in 0..<bins {
            let sIdx = min(count - 1, Int(Double(b) * step))
            let eIdx = max(sIdx + 1, min(count, Int(Double(b + 1) * step)))
            var sumSq: Float = 0.0
            var peak: Float = 0.0
            for i in sIdx..<eIdx {
                let v = abs(mono[i])
                if v > peak { peak = v }
                sumSq += v * v
            }
            let rms = sqrt(sumSq / Float(max(1, eIdx - sIdx)))
            let blended = rms * 0.65 + peak * 0.35
            env[b] = blended
            if blended > globalMax { globalMax = blended }
        }
        let inv = 1.0 / globalMax
        for b in 0..<bins {
            env[b] = min(1.0, max(0.0, env[b] * inv))
        }
        return env
    }

    /// Estimates the true A4 reference frequency of a recording from its voiced pitch frames.
    public static func estimateReferenceA4(samples: [PitchSample], currentA4Hz: Double = 440.0) -> Double {
        guard samples.count >= 6 else { return currentA4Hz }
        let sorted = samples.map(\.centsDeviation).sorted()
        let medianCents = sorted[sorted.count / 2]
        let proposed = currentA4Hz * pow(2.0, medianCents / 1200.0)
        return max(415.0, min(446.0, (proposed * 10.0).rounded() / 10.0))
    }

    /// Segments a full-track F0 curve into temporal Maqam / Sayr / Intiqal (modulation) regions.
    public static func segmentMaqamTimeline(
        samples: [PitchSample],
        durationSec: Double,
        catalog: [MaqamDefinition],
        defaultRootQ: Int = 0,
        windowSec: Double = 6.0,
        hopSec: Double = 3.0
    ) -> [MaqamTimelineSegment] {
        guard !samples.isEmpty, !catalog.isEmpty else { return [] }
        let totalDur = max(durationSec, (samples.last?.timestamp ?? 0.0) + 0.1)
        let win = max(2.0, min(windowSec, totalDur))
        let hop = max(1.0, min(hopSec, win))

        struct RawWindow {
            let startSec: Double
            let endSec: Double
            let maqam: MaqamDefinition
            let rootQ: Int
            let confidence: Double
        }

        var windows: [RawWindow] = []
        var cursor = 0.0
        while cursor < totalDur {
            let endT = min(totalDur, cursor + win)
            let slice = samples.filter { $0.timestamp >= cursor && $0.timestamp <= endT }
            if slice.count >= 5 {
                // Build 24-TET pitch-class histogram for this window
                var hist = [Int](repeating: 0, count: 24)
                for s in slice {
                    let q = ((Int(s.quarterTone.rounded()) % 24) + 24) % 24
                    hist[q] += 1
                }
                let totalVotes = Double(slice.count)

                // Candidate tonics: defaultRootQ plus top 2 most frequent pitch classes in the window
                var candidateRoots: [Int] = [((defaultRootQ % 24) + 24) % 24]
                let topPCs = hist.enumerated().sorted { $0.element > $1.element }.prefix(2).map(\.offset)
                for pc in topPCs where !candidateRoots.contains(pc) {
                    candidateRoots.append(pc)
                }

                var bestMaqam = catalog[0]
                var bestRoot = candidateRoots[0]
                var bestScore = -1.0

                for rQ in candidateRoots {
                    for m in catalog {
                        let scalePCs = Set(m.steps24.map { ((rQ + $0) % 24 + 24) % 24 })
                        var inScaleVotes = 0
                        var distinctMatched = 0
                        for pc in scalePCs {
                            if hist[pc] > 0 {
                                inScaleVotes += hist[pc]
                                distinctMatched += 1
                            }
                        }
                        let adherence = Double(inScaleVotes) / max(1.0, totalVotes)
                        let coverage = Double(distinctMatched) / Double(max(1, scalePCs.count))
                        let tonicBonus = Double(hist[rQ]) / max(1.0, totalVotes) * 0.12
                        let score = adherence * 0.72 + coverage * 0.28 + tonicBonus
                        if score > bestScore {
                            bestScore = score
                            bestMaqam = m
                            bestRoot = rQ
                        }
                    }
                }
                windows.append(RawWindow(
                    startSec: cursor,
                    endSec: endT,
                    maqam: bestMaqam,
                    rootQ: bestRoot,
                    confidence: min(1.0, max(0.0, bestScore))
                ))
            }
            if endT >= totalDur { break }
            cursor += hop
        }

        guard !windows.isEmpty else { return [] }

        // Merge contiguous windows sharing the same Maqam + Root
        var merged: [MaqamTimelineSegment] = []
        var curStart = windows[0].startSec
        var curEnd = windows[0].endSec
        var curMaqam = windows[0].maqam
        var curRoot = windows[0].rootQ
        var confSum = windows[0].confidence
        var confCount = 1

        func flushCurrent() {
            let avgConf = confSum / Double(max(1, confCount))
            let isMod = !merged.isEmpty
            merged.append(MaqamTimelineSegment(
                startSec: curStart,
                endSec: curEnd,
                maqamId: curMaqam.id,
                maqamName: curMaqam.name,
                rootQ: curRoot,
                rootLabel: MicrotonalTheory.pitchClassLabel(forQuarterTone: curRoot),
                confidence: avgConf,
                isModulation: isMod
            ))
        }

        for w in windows.dropFirst() {
            if w.maqam.id == curMaqam.id && w.rootQ == curRoot {
                curEnd = max(curEnd, w.endSec)
                confSum += w.confidence
                confCount += 1
            } else {
                flushCurrent()
                curStart = w.startSec
                curEnd = w.endSec
                curMaqam = w.maqam
                curRoot = w.rootQ
                confSum = w.confidence
                confCount = 1
            }
        }
        flushCurrent()
        return merged
    }
}

// MARK: - Frente 2: Assisted Microtonal Transcription Engine (F0 -> Discrete 24-TET Notes -> MusicXML / MIDI)

public enum MicrotonalTranscriptionEngine {
    /// Segments a continuous F0 contour into clean discrete 24-TET microtonal note events.
    public static func transcribe(
        samples: [PitchSample],
        minNoteDurationSec: Double = 0.09,
        pitchJumpThresholdQ: Double = 0.75,
        silenceGapSec: Double = 0.14
    ) -> [TranscribedMicrotonalNote] {
        guard samples.count >= 2 else { return [] }
        let ordered = samples.sorted { $0.timestamp < $1.timestamp }

        // 3-frame median smoothing of quarter-tone pitch to suppress transient vibrato/octave glitches
        var smoothedQ = [Double](repeating: 0.0, count: ordered.count)
        for i in 0..<ordered.count {
            let a = ordered[max(0, i - 1)].quarterTone
            let b = ordered[i].quarterTone
            let c = ordered[min(ordered.count - 1, i + 1)].quarterTone
            let sorted3 = [a, b, c].sorted()
            smoothedQ[i] = sorted3[1]
        }

        var notes: [TranscribedMicrotonalNote] = []
        var segStartIdx = 0
        var anchorQ = smoothedQ[0]

        func emitSegment(from sIdx: Int, to eIdx: Int) {
            guard eIdx >= sIdx else { return }
            let t0 = ordered[sIdx].timestamp
            let t1 = ordered[eIdx].timestamp
            let dur = max(0.032, (t1 - t0) + 0.032)
            guard dur >= minNoteDurationSec else { return }

            let qVals = (sIdx...eIdx).map { smoothedQ[$0] }.sorted()
            let medQ = qVals[qVals.count / 2]
            let quantQ = Int(medQ.rounded())
            let cVals = (sIdx...eIdx).map { ordered[$0].centsDeviation }.sorted()
            let medCents = cVals[cVals.count / 2]
            let label = MicrotonalTheory.noteLabel(forQuarterTone: quantQ)
            notes.append(TranscribedMicrotonalNote(
                startSec: t0,
                durationSec: dur,
                quarterTone: quantQ,
                medianCentsError: medCents,
                noteLabel: label,
                velocity: 0.84
            ))
        }

        for i in 1..<ordered.count {
            let dt = ordered[i].timestamp - ordered[i - 1].timestamp
            let dq = abs(smoothedQ[i] - anchorQ)
            if dt > silenceGapSec || dq >= pitchJumpThresholdQ {
                emitSegment(from: segStartIdx, to: i - 1)
                segStartIdx = i
                anchorQ = smoothedQ[i]
            } else {
                // Gently track slight pitch drift within sustained note
                anchorQ = anchorQ * 0.85 + smoothedQ[i] * 0.15
            }
        }
        emitSegment(from: segStartIdx, to: ordered.count - 1)
        return notes
    }

    /// Quantizes transcribed microtonal notes into musical MotifSteps for MusicXML 4.0 and Microtonal MIDI export.
    public static func toMotifSteps(notes: [TranscribedMicrotonalNote], rootQ: Int, bpm: Int) -> [MotifStep] {
        guard !notes.isEmpty else { return [] }
        let beatSec = 60.0 / Double(max(40, min(220, bpm)))
        let baseQ = 120 + rootQ
        let allowedBeats: [Double] = [0.25, 0.5, 0.75, 1.0, 1.5, 2.0, 3.0, 4.0]
        return notes.map { n in
            let rawBeats = max(0.20, n.durationSec / beatSec)
            let snapped = allowedBeats.min(by: { abs($0 - rawBeats) < abs($1 - rawBeats) }) ?? 1.0
            return MotifStep(
                offsetQ: n.quarterTone - baseQ,
                beats: snapped,
                velocity: n.velocity
            )
        }
    }
}
