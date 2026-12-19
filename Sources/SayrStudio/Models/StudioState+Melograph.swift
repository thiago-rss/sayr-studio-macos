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
            try? csv.write(to: url, atomically: true, encoding: .utf8)
            whisper("Curva Melograph CSV salva (\(tuples.count) pontos)")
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
            try? json.write(to: url, atomically: true, encoding: .utf8)
            whisper("Curva Melograph JSON salva (\(tuples.count) pontos)")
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
        paletteId = snap.themeId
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

}
