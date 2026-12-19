import AppKit
import CoreAudio
import Foundation
import SwiftUI

// MARK: - StudioState Melograph, Offline YIN, Reference Audio & Intiqal

extension StudioState {

    // MARK: - Melograph Offline Audio Analysis

    public func importAudioForMelographPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Analisar Áudio Offline no Melograph (.wav, .mp3, .m4a)"
        if panel.runModal() == .OK, let url = panel.url {
            whisper("Analisando curva YIN de \(url.lastPathComponent)...")
            let refA4 = a4Hz
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let result = SayrAudioEngine.analyzeAudioFile(url: url, a4Hz: refA4)
                DispatchQueue.main.async {
                    guard let self else { return }
                    if let result, !result.samples.isEmpty {
                        self.offlineAnalysis = result
                        self.melographZoom = 1.0
                        self.melographScroll = 0.0
                        self.melographCursorSec = 0.0
                        self.whisper("Análise concluída: \(result.samples.count) quadros (\(String(format: "%.1fs", result.durationSec)))")
                    } else {
                        self.whisper("Não foi possível extrair entonação do áudio selecionado")
                    }
                }
            }
        }
    }

    public func analyzeLatestTakeInMelograph() {
        guard let take = lastTake else {
            whisper("Grave um take primeiro para analisar no Melograph")
            return
        }
        let refA4 = a4Hz
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = SayrAudioEngine.analyzeRecordedTake(take, a4Hz: refA4)
            DispatchQueue.main.async {
                guard let self else { return }
                if let result, !result.samples.isEmpty {
                    self.offlineAnalysis = result
                    self.melographZoom = 1.0
                    self.melographScroll = 0.0
                    self.melographCursorSec = 0.0
                    self.whisper("Take analisado: \(result.samples.count) quadros")
                } else {
                    self.whisper("Take sem sinal tonal detectável")
                }
            }
        }
    }

    public func clearOfflineMelograph() {
        offlineAnalysis = nil
        melographZoom = 1.0
        melographScroll = 0.0
    }

    public func autoCalibrateA4FromOffline() {
        guard let off = offlineAnalysis, off.samples.count >= 6 else {
            whisper("Importe ou grave um áudio primeiro para auto-calibrar A4")
            return
        }
        let sorted = off.samples.map(\.centsDeviation).sorted()
        let medianCents = sorted[sorted.count / 2]
        let proposed = a4Hz * pow(2.0, medianCents / 1200.0)
        let newA4 = max(415.0, min(446.0, round(proposed * 10.0) / 10.0))
        a4Hz = newA4
        let recalculated: [PitchSample] = off.samples.map { s in
            let q = 138.0 + 24.0 * log2(max(20.0, s.frequencyHz) / newA4)
            let nearest = round(q)
            let cents = (q - nearest) * 50.0
            let label = MicrotonalTheory.noteLabel(forQuarterTone: Int(nearest))
            return PitchSample(timestamp: s.timestamp, frequencyHz: s.frequencyHz, quarterTone: q, centsDeviation: cents, noteLabel: label)
        }
        let mods = ReferenceAcousticAnalyzer.segmentMaqamTimeline(
            samples: recalculated,
            durationSec: off.durationSec,
            catalog: allMaqamat,
            defaultRootQ: rootQ
        )
        let notes = MicrotonalTranscriptionEngine.transcribe(samples: recalculated)
        offlineAnalysis = OfflinePitchAnalysis(
            fileName: off.fileName,
            durationSec: off.durationSec,
            samples: recalculated,
            waveformEnvelope: off.waveformEnvelope,
            estimatedA4Hz: newA4,
            detectedModulations: mods,
            transcribedNotes: notes
        )
        syncDrone()
        whisper("A4 auto-calibrado para \(String(format: "%.1f Hz", newA4)) (desvio mediano \(String(format: "%+.1f¢", medianCents)))")
    }

    public func appendPitchSample(_ sample: PitchSample) {
        lastPlayedLabel = sample.noteLabel
        lastPlayedHz = sample.frequencyHz
        if activeLessonValidationId != nil {
            let relQ = ((Int(round(sample.quarterTone)) - rootQ) % 24 + 24) % 24
            if activeEntity.steps24.contains(relQ) && abs(sample.centsDeviation) <= 22.0 {
                lessonValidatedDegrees.insert(relQ)
            }
        }
        if followAlongActive, var session = followAlongSession, !session.completed {
            let eval = session.ingest(quarterTone: sample.quarterTone, centsDeviation: sample.centsDeviation)
            followAlongSession = session
            activeStaffPitchQ = Int(round(sample.quarterTone))
            if eval.completed {
                followAlongActive = false
                analytics.recordLessonPractice(selectedDossierId, avgCents: abs(eval.deltaCents), addMinutes: 3)
                whisper("Follow-Along concluído! Precisão \(eval.accuracyPct)% · Sequência \(session.bestStreak)")
            }
        }
        if let tq = taqsimSession, taqsimSnapshot?.status == .running {
            taqsimSnapshot = tq.feedNote(absQ: sample.quarterTone, relQ: nil, cents: sample.centsDeviation, label: sample.noteLabel)
        }
        guard !melographFrozen else { return }
        pitchHistory.append(sample)
        if pitchHistory.count > 180 {
            pitchHistory.removeFirst(pitchHistory.count - 180)
        }
        realtimeMaqamDetector.ingest(quarterTone: sample.quarterTone, centsDeviation: sample.centsDeviation, weight: max(0.25, sample.confidence))
        let now = Date().timeIntervalSinceReferenceDate
        if now - lastIntonationStatsAt >= 0.20 {
            lastIntonationStatsAt = now
            recomputeIntonationStats()
            realtimeMaqamMatches = realtimeMaqamDetector.topMatches(catalog: allMaqamat, rootQ: rootQ, limit: 3)
            if smartCompanionEnabled, let top = realtimeMaqamMatches.first, top.confidence >= 0.72 {
                smartCompanionSuggestedMaqam = "\(top.name) (\(Int(round(top.confidence * 100)))%)"
                if top.confidence >= 0.86 && top.maqamId != maqamId && (now - lastCompanionAutoSwitchAt >= 3.5) {
                    lastCompanionAutoSwitchAt = now
                    pushMelodicUndoSnapshot()
                    entityMode = .maqam
                    maqamId = top.maqamId
                    whisper("Auto-Jins: modulação detectada → \(top.name)")
                }
            }
        }
    }

    public func recomputeIntonationStats() {
        let samples = offlineAnalysis?.samples ?? pitchHistory
        guard !samples.isEmpty else {
            degreeIntonationStats = []
            melographOverallStability = 100
            activeLiveJinsLabel = ""
            activeLiveJinsSteps = []
            return
        }
        let allowed = Set(activeEntity.steps24)
        var buckets: [Int: (hits: Int, absSum: Double, signedSum: Double)] = [:]
        for s in samples {
            let rel = ((Int(round(s.quarterTone)) - rootQ) % 24 + 24) % 24
            guard allowed.contains(rel) else { continue }
            let cur = buckets[rel] ?? (0, 0.0, 0.0)
            buckets[rel] = (cur.hits + 1, cur.absSum + abs(s.centsDeviation), cur.signedSum + s.centsDeviation)
        }
        let stats: [DegreeIntonationStat] = activeEntity.steps24.compactMap { rel in
            guard let b = buckets[rel], b.hits > 0 else { return nil }
            let label = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ + rel)
            return DegreeIntonationStat(
                id: rel,
                relativeQ: rel,
                noteLabel: label,
                hits: b.hits,
                avgAbsCents: b.absSum / Double(b.hits),
                signedMeanCents: b.signedSum / Double(b.hits)
            )
        }
        degreeIntonationStats = stats
        if stats.isEmpty {
            melographOverallStability = 100
        } else {
            let sum = stats.reduce(0) { $0 + $1.accuracyPercent }
            melographOverallStability = sum / stats.count
        }

        // Live Jins / Sayr region detection on recent 16 samples
        let recent = Array(samples.suffix(16))
        if recent.count >= 4 {
            let relSet = Set(recent.map { ((Int(round($0.quarterTone)) - rootQ) % 24 + 24) % 24 })
            let ghammaz = activeEntity.ghammazQ
            let lowerHits = recent.filter { (((Int(round($0.quarterTone)) - rootQ) % 24 + 24) % 24) <= ghammaz }.count
            let isUpperRegister = Double(lowerHits) / Double(recent.count) < 0.42
            let offsetBase = isUpperRegister ? ghammaz : 0
            var bestJins: JinsDefinition? = nil
            var bestScore = 0.0
            for j in MicrotonalTheory.ajnasList {
                let jSteps = Set(j.intervalsQ.map { ((($0 + offsetBase) % 24) + 24) % 24 })
                let hits = relSet.intersection(jSteps).count
                let score = Double(hits) / Double(max(1, jSteps.count))
                if score > bestScore && hits >= 2 {
                    bestScore = score
                    bestJins = j
                }
            }
            if let bj = bestJins, bestScore >= 0.45 {
                let regTag = isUpperRegister ? "Superior" : "Base"
                activeLiveJinsLabel = "\(bj.name) · \(regTag)"
                activeLiveJinsSteps = Set(bj.intervalsQ.map { ((($0 + offsetBase) % 24) + 24) % 24 })
            } else {
                activeLiveJinsLabel = isUpperRegister ? "Registro Superior (Ghammaz)" : "Jins Base (Qarar)"
                activeLiveJinsSteps = []
            }
        }
    }

    public func exportMelographCSVPanel() {
        let src = offlineAnalysis?.samples ?? pitchHistory
        guard !src.isEmpty else {
            whisper("Sem amostras no Melograph para exportar")
            return
        }
        let t0 = src.first?.timestamp ?? 0.0
        let tuples = src.map { s in
            (timeSec: max(0.0, s.timestamp - t0), hz: s.frequencyHz, quarterTone: s.quarterTone, cents: s.centsDeviation, note: s.noteLabel)
        }
        let csv = MelographPitchExporter.exportCSV(samples: tuples, maqamName: activeEntity.title, temperamentName: temperament.name)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-melograph-\(maqamId).csv"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            writeTextWithFeedback(csv, to: url, successMessage: "Curva Melograph CSV salva (\(tuples.count) pontos)")
        }
    }

    public func exportMelographJSONPanel() {
        let src = offlineAnalysis?.samples ?? pitchHistory
        guard !src.isEmpty else {
            whisper("Sem amostras no Melograph para exportar")
            return
        }
        let t0 = src.first?.timestamp ?? 0.0
        let tuples = src.map { s in
            (timeSec: max(0.0, s.timestamp - t0), hz: s.frequencyHz, quarterTone: s.quarterTone, cents: s.centsDeviation, note: s.noteLabel)
        }
        let json = MelographPitchExporter.exportJSON(samples: tuples, maqamName: activeEntity.title, temperamentName: temperament.name, overallScore: melographOverallStability)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-melograph-\(maqamId).json"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            writeTextWithFeedback(json, to: url, successMessage: "Curva Melograph JSON salva (\(tuples.count) pontos)")
        }
    }

    // MARK: - Ecossistema: iCloud Sync, Áudio de Referência & Loopback

    public func syncToiCloud() {
        let completed = analytics.lessonProgress.filter { $0.value.completed }.map { $0.key }.sorted()
        let snap = SayrCloudSyncEngine.CloudSyncSnapshot(
            updatedAt: Date().timeIntervalSince1970,
            maqamId: maqamId,
            rootQ: rootQ,
            bpm: bpm,
            iqaId: iqaId,
            themeId: paletteId,
            completedLessonIds: completed
        )
        let msg = SayrCloudSyncEngine.shared.pushSnapshot(snap)
        cloudSyncStatus = msg
        whisper(msg)
    }

    public func pullFromiCloud() {
        guard let snap = SayrCloudSyncEngine.shared.pullSnapshot() else {
            whisper("Nenhum snapshot iCloud encontrado")
            return
        }
        pushMelodicUndoSnapshot()
        maqamId = snap.maqamId
        rootQ = snap.rootQ
        bpm = snap.bpm
        selectIqa(snap.iqaId)
        let restoredPalette = SayrPalette.find(snap.themeId)
        paletteId = restoredPalette.id
        architecture = restoredPalette.defaultArch
        syncSystemAppearance()
        persistPrefs()
        whisper("Sessão restaurada do iCloud (\(snap.maqamId) · \(snap.bpm) BPM)")
    }

    public func loadReferenceAudioPanel() {
        let panel = NSOpenPanel()
        panel.title = "Abrir Áudio de Referência para Estudo Lento"
        panel.allowedContentTypes = [.wav, .mp3, .mpeg4Audio, .aiff]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            let currentA4 = self.a4Hz
            referenceAudio.onAnalysisFrame = { [weak self] monoSamples, sr in
                let sample = monoSamples.withUnsafeBufferPointer { buf in
                    SayrAudioEngine.detectYinPitch(samples: buf, sampleRate: sr, a4Hz: currentA4)
                }
                if let s = sample {
                    Task { @MainActor [weak self] in
                        self?.appendPitchSample(s)
                    }
                }
            }
            referenceAudio.loadAudioFile(url: url)
            referenceAudio.isPrecomputingAnalysis = true
            let catalogSnap = allMaqamat
            let rootSnap = rootQ
            whisper("Carregado \(url.lastPathComponent) — pré-computando forma de onda, F0 e linha de Maqam/Intiqal...")
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let analysis = SayrAudioEngine.analyzeAudioFile(
                    url: url,
                    a4Hz: currentA4,
                    catalog: catalogSnap,
                    defaultRootQ: rootSnap
                )
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.referenceAudio.isPrecomputingAnalysis = false
                    if let analysis {
                        self.offlineAnalysis = analysis
                        self.melographZoom = 1.0
                        self.melographScroll = 0.0
                        self.melographCursorSec = 0.0
                        let segCount = analysis.detectedModulations.count
                        let noteCount = analysis.transcribedNotes.count
                        self.whisper("Análise pronta: \(segCount) seção(ões) modal(is) · \(noteCount) notas · A4 est. \(String(format: "%.1f Hz", analysis.estimatedA4Hz))")
                    }
                }
            }
        }
    }

    /// Frente 2: Seek reference audio playback and sync Melograph cursor.
    public func seekReferenceAudio(toSec sec: Double) {
        referenceAudio.seek(toSec: sec)
        melographCursorSec = sec
    }

    /// Frente 2: Export assisted microtonal transcription (MusicXML 4.0 with quarter-tone <alter>).
    public func exportOfflineTranscriptionMusicXMLPanel() {
        let notes: [TranscribedMicrotonalNote]
        let title: String
        if let off = offlineAnalysis, !off.transcribedNotes.isEmpty {
            notes = off.transcribedNotes
            title = off.fileName
        } else {
            let liveNotes = MicrotonalTranscriptionEngine.transcribe(samples: pitchHistory)
            guard !liveNotes.isEmpty else {
                whisper("Analise um áudio ou grave uma frase no Melograph antes de transcrever para MusicXML")
                return
            }
            notes = liveNotes
            title = "Transcricao-\(currentMaqam.name)"
        }
        let steps = MicrotonalTranscriptionEngine.toMotifSteps(notes: notes, rootQ: rootQ, bpm: bpm)
        let xml = MotifExporter.exportMusicXML(
            steps: steps,
            rootQ: rootQ,
            bpm: bpm,
            title: title,
            maqamName: currentMaqam.name
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-transcricao-\(StudioState.safeFilenameSlug(title, fallback: "melograph")).musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            whisper("Transcrição MusicXML 4.0 (\(steps.count) notas 24-TET) salva: \(url.lastPathComponent)")
        }
    }

    /// Frente 2: Export assisted microtonal transcription as Standard MIDI (.mid) with ±2st Pitch Bend.
    public func exportOfflineTranscriptionMidiPanel() {
        let notes: [TranscribedMicrotonalNote]
        let title: String
        if let off = offlineAnalysis, !off.transcribedNotes.isEmpty {
            notes = off.transcribedNotes
            title = off.fileName
        } else {
            let liveNotes = MicrotonalTranscriptionEngine.transcribe(samples: pitchHistory)
            guard !liveNotes.isEmpty else {
                whisper("Analise um áudio ou grave uma frase no Melograph antes de transcrever para MIDI")
                return
            }
            notes = liveNotes
            title = "Transcricao-\(currentMaqam.name)"
        }
        let steps = MicrotonalTranscriptionEngine.toMotifSteps(notes: notes, rootQ: rootQ, bpm: bpm)
        let midi = MotifExporter.exportMIDI(
            steps: steps,
            rootQ: rootQ,
            bpm: bpm,
            temperament: temperament,
            title: title
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-transcricao-\(StudioState.safeFilenameSlug(title, fallback: "melograph")).mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? midi.write(to: url, options: .atomic)
            whisper("Transcrição MIDI Microtonal (\(steps.count) notas) salva: \(url.lastPathComponent)")
        }
    }

    /// Exporta contorno de pitch do Melograph como SVG vetorial via NSSavePanel,
    /// com faixa vertical dinâmica ajustada às notas realmente registradas.
    public func exportMelographSVGPanel() {
        let samples = offlineAnalysis?.samples ?? pitchHistory
        guard !samples.isEmpty else {
            whisper("Nenhuma amostra de pitch disponível para exportar SVG")
            return
        }
        let title = offlineAnalysis?.fileName ?? activeEntity.shortName
        let minQ = (samples.map(\.quarterTone).min() ?? 96.0) - 2.0
        let maxQ = max(minQ + 12.0, (samples.map(\.quarterTone).max() ?? 144.0) + 2.0)
        let spanQ = max(1.0, maxQ - minQ)
        let n = max(1, samples.count - 1)
        var polyPts: [String] = []
        polyPts.reserveCapacity(samples.count)
        for (idx, smp) in samples.enumerated() {
            let x = Double(idx) / Double(n) * 760.0 + 20.0
            let normY = max(0.0, min(1.0, (smp.quarterTone - minQ) / spanQ))
            let y = 264.0 - normY * 224.0
            polyPts.append(String(format: "%.1f,%.1f", x, y))
        }
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 300">
          <rect width="800" height="300" fill="#141210"/>
          <text x="20" y="26" fill="#d8b46c" font-family="monospace" font-size="12">Sayr Melograph · \(title) (\(samples.count) amostras · A4=\(Int(a4Hz))Hz)</text>
          <polyline fill="none" stroke="#e4c27a" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" points="\(polyPts.joined(separator: " "))"/>
        </svg>
        """
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-melograph-\(StudioState.safeFilenameSlug(title, fallback: "contorno")).svg"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? svg.write(to: url, atomically: true, encoding: .utf8)
            whisper("Contorno vetorial SVG salvo: \(url.lastPathComponent)")
        }
    }

    /// Ponte criativa Melograph -> Motif Studio & Looper 4x:
    /// Converte a frase transcrita (offline ou ao vivo) em Motif 24-TET e popula a pista 1 do Looper.
    public func sendMelographTranscriptionToMotifAndLooper() {
        let notes: [TranscribedMicrotonalNote]
        if let off = offlineAnalysis, !off.transcribedNotes.isEmpty {
            notes = off.transcribedNotes
        } else {
            notes = MicrotonalTranscriptionEngine.transcribe(samples: pitchHistory)
        }
        guard !notes.isEmpty else {
            whisper("Grave uma frase ou analise um áudio no Melograph antes de enviar para o Motif/Looper")
            return
        }
        let steps = MicrotonalTranscriptionEngine.toMotifSteps(notes: notes, rootQ: rootQ, bpm: bpm)
        motifSteps = Array(steps.prefix(32))

        // Também injeta como eventos na Pista 1 do Looper sincronizado ao ciclo ativo
        let cycleSteps = max(1, currentIqa.beats.count)
        let totalSteps = cycleSteps * max(1, looper.tracks.first?.cycleMultiplier ?? 1)
        if !looper.tracks.isEmpty {
            var newEvents: [LooperNoteEvent] = []
            for (idx, note) in notes.prefix(totalSteps).enumerated() {
                newEvents.append(LooperNoteEvent(
                    stepIndex: idx % totalSteps,
                    quarterTone: note.quarterTone,
                    velocity: 0.86,
                    durationBeats: max(0.25, min(2.0, note.durationSec * (Double(bpm) / 60.0)))
                ))
            }
            looper.tracks[0].events = newEvents
        }
        workbenchOpen = true
        activeWorkbenchTab = .motif
        whisper("Transcrição enviada: \(motifSteps.count) notas no Motif Studio e Pista 1 do Looper")
    }

    // MARK: - Fase 2/3: Companion Vocal 24-TET (Substituto Microtonal do Piano)

    public func playVocalExercise() {
        let seq = vocalExerciseKind.buildSequence(rootQ: rootQ, entity: activeEntity, register: vocalRegister)
        guard !seq.isEmpty else { return }
        let stepDur = vocalExerciseKind.stepDurationSec
        let startNote = MicrotonalTheory.noteLabel(forQuarterTone: seq[0])
        whisper("Vocalize \(vocalExerciseKind.shortLabel) · \(vocalRegister.label) (a partir de \(startNote))")

        for (idx, absQ) in seq.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * stepDur) { [weak self] in
                guard let self else { return }
                self.playNote(quarterTone: absQ, velocity: 0.78, recordToMotif: false)
            }
        }

        if vocalExerciseKind == .callAndResponse {
            let listenDelay = Double(seq.count) * stepDur + 0.35
            DispatchQueue.main.asyncAfter(deadline: .now() + listenDelay) { [weak self] in
                guard let self else { return }
                if !self.micListening {
                    self.toggleMic()
                }
                self.whisper("Sua vez — repita a frase no microfone (\(self.vocalRegister.label))")
            }
        }
    }

}

public extension VocalExerciseKind {
    func buildSequence(rootQ: Int, entity: ActiveEntitySnapshot, register: VocalRegister) -> [Int] {
        buildSequence(rootQ: rootQ, steps24: entity.orderedIntervalsQ, ghammazQ: entity.ghammazQ, register: register)
    }
}

public extension SayrVocalCompanionEngine {
    static func analyzePhrase(
        samples: [PitchSample],
        entity: ActiveEntitySnapshot,
        rootQ: Int
    ) -> PhraseIntonationVerdict {
        analyzePhrase(samples: samples, steps24: entity.steps24, entityShortName: entity.shortName, rootQ: rootQ)
    }
}
