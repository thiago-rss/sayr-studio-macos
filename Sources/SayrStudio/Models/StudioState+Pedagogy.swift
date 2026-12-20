import AppKit
import CoreAudio
import Foundation
import SwiftUI

// MARK: - StudioState Pedagogy, Dossiers, Repertoire & Follow-Along

extension StudioState {

    // MARK: - Palette, Architecture, Temperament & Dossiers

    public func selectPalette(_ id: String) {
        let target = SayrPalette.find(id)
        paletteId = target.id
        architecture = target.defaultArch
        syncSystemAppearance()
        persistPrefs()
        whisper("Tema: \(target.fullTitle)")
    }

    public func syncSystemAppearance() {
        guard let app = NSApp else { return }
        let target = NSAppearance(named: palette.isLight ? .aqua : .darkAqua)
        if app.appearance != target {
            app.appearance = target
        }
        for window in app.windows where window.appearance != target {
            window.appearance = target
        }
    }

    public func selectArchitecture(_ arch: SayrArchitecture) {
        architecture = arch
        persistPrefs()
        whisper("Arquitetura: \(arch.label)")
    }

    public func selectTemperament(_ profile: TemperamentProfile) {
        temperament = profile
        syncSympatheticScale()
        persistPrefs()
        whisper("Temperamento: \(profile.name)")
    }

    public func cyclePalette() {
        let all = SayrPalette.all
        if let idx = all.firstIndex(where: { $0.id == paletteId }) {
            let next = all[(idx + 1) % all.count]
            selectPalette(next.id)
        }
    }

    public func selectColorblindMode(_ mode: SayrColorblindMode) {
        colorblindMode = mode
        persistPrefs()
        whisper(mode == .off ? "Modo daltônico desligado" : "Modo daltônico ativo: \(mode.label)")
    }

    public func toggleColorblindMode() {
        selectColorblindMode(colorblindMode.isEnabled ? .off : .universal)
    }

    public func applyDossier(_ dossier: StudyDossier, playPreview: Bool = true, keepDrawerOpen: Bool = false, preserveCurrentInstrument: Bool = true) {
        let keepActiveStudio = preserveCurrentInstrument && !inSanctuary && isInstrumentPortal(activePortal)
        if !keepActiveStudio {
            let targetPortal = PortalKind(rawValue: dossier.portal) ?? .oud
            if activePortal != targetPortal {
                if !inSanctuary && isInstrumentPortal(activePortal) {
                    captureCurrentPortalContext(for: activePortal)
                }
                activePortal = targetPortal
                if isInstrumentPortal(targetPortal) {
                    lastInstrumentPortal = targetPortal
                }
            }
        }
        inSanctuary = false
        switch dossier.entityMode.lowercased() {
        case "jins":
            entityMode = .jins
            selectedJinsId = dossier.entityId
            maqamId = dossier.maqamId
        case "scale":
            entityMode = .scale
            selectedScaleId = dossier.entityId
            maqamId = dossier.maqamId
        case "chord":
            entityMode = .chord
            selectedChordId = dossier.entityId
            maqamId = dossier.maqamId
        case "cadence":
            entityMode = .cadence
            selectedCadenceId = dossier.entityId
            activeCadenceStepIndex = 0
            maqamId = dossier.maqamId
        default:
            entityMode = .maqam
            maqamId = dossier.maqamId
        }
        rootQ = dossier.rootQ
        bpm = dossier.bpm
        if activePortal == .oud {
            oudTuningId = dossier.oudTuningId
        }
        selectIqa(dossier.iqaId)
        captureCurrentPortalContext(for: activePortal)
        coerceTimbreForActivePortal(silent: true)
        activeLessonValidationId = dossier.id
        lessonValidatedDegrees.removeAll()
        if !keepDrawerOpen {
            studyDrawerOpen = false
        }
        clearChordHighlight()
        syncDrone()
        syncSympatheticScale()
        rescheduleTransportIfRunning()
        analytics.recordLessonPractice(dossier.id, avgCents: nil, addMinutes: 2)
        whisper("Lição #\(dossier.number) aplicada em \(activePortal.shortTitle): \(dossier.title)")
        if playPreview {
            playSayrPreview()
        }
    }

    public func modulateTo(_ targetMaqamId: String) {
        guard let m = allMaqamat.first(where: { $0.id == targetMaqamId }) else { return }
        entityMode = .maqam
        maqamId = m.id
        clearChordHighlight()
        if smartDroneFollowModulation && droneEnabled {
            rootQ = m.traditionalRootQ
            syncDrone()
            whisper("Intiqal → \(m.name) · Drone 3:2 ajustado para \(currentRoot.label)")
        } else {
            whisper("Modulação → Maqam \(m.name)")
        }
        persistPrefs()
        playSayrPreview()
    }

    public func selectCadenceStep(_ index: Int, play: Bool = true) {
        let cad = currentCadence
        guard index >= 0 && index < cad.steps.count else { return }
        activeCadenceStepIndex = index
        let step = cad.steps[index]
        if let ch = MicrotonalTheory.chordsCatalog.first(where: { $0.id == step.chordId }) {
            let offsets = ch.intervalsQ.map { $0 + step.offsetQ }
            if play {
                let voicing = ModalChord(id: ch.id, degreeRoman: step.roman, name: ch.name, quality: ch.name, relSteps24: offsets.map { $0 % 24 }, voicingOffsets: offsets)
                playChordArpeggio(voicing)
            }
        }
    }

    public func playActiveCadence() {
        previewTask?.cancel()
        let cad = currentCadence
        let baseQ = playbackBaseOctaveQ(isChord: true) + rootQ
        previewTask = Task {
            for (idx, step) in cad.steps.enumerated() {
                if Task.isCancelled { return }
                await MainActor.run { self.activeCadenceStepIndex = idx }
                let ch = MicrotonalTheory.chordsCatalog.first { $0.id == step.chordId } ?? MicrotonalTheory.chordsCatalog[0]
                for (nIdx, iv) in ch.intervalsQ.enumerated() {
                    if Task.isCancelled { return }
                    let q = baseQ + step.offsetQ + iv
                    await MainActor.run {
                        self.playNote(quarterTone: q, velocity: 0.84 - Double(nIdx) * 0.04, recordToMotif: false)
                        self.activeStaffPitchQ = q
                        let pc = ((q % 24) + 24) % 24
                        self.oudLastPluckedPitchClassQ = pc
                        self.fretLastPluckedPitchClass = (pc / 2) % 12
                    }
                    try? await Task.sleep(nanoseconds: 72_000_000)
                }
                try? await Task.sleep(nanoseconds: 620_000_000)
            }
            await MainActor.run { self.activeStaffPitchQ = nil }
        }
    }

    public func playSayrPreview() {
        if entityMode == .free {
            whisper("Modo Livre ativo — selecione um Maqam ou Escala para ouvir o fraseado")
            return
        }
        if entityMode == .cadence {
            playActiveCadence()
            return
        }
        previewTask?.cancel()
        playingPhraseId = nil
        activePhraseStepIndex = -1
        let entity = activeEntity
        let baseQ = playbackBaseOctaveQ(isChord: entity.mode == .chord) + rootQ
        let ordered = entity.orderedIntervalsQ
        let sequence: [Int]
        if entity.mode == .chord {
            sequence = ordered + ordered.reversed().dropFirst()
        } else {
            sequence = ordered + ordered.reversed().dropFirst()
        }
        previewTask = Task {
            for (idx, offset) in sequence.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + offset
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: idx == 0 || offset == 24 ? 0.90 : 0.74, recordToMotif: false)
                    self.activeStaffPitchQ = q
                    let pc = ((q % 24) + 24) % 24
                    self.oudLastPluckedPitchClassQ = pc
                    self.fretLastPluckedPitchClass = (pc / 2) % 12
                }
                let delayNs: UInt64 = entity.mode == .chord ? 110_000_000 : ((idx == ordered.count - 1) ? 320_000_000 : 195_000_000)
                try? await Task.sleep(nanoseconds: delayNs)
            }
            await MainActor.run { self.activeStaffPitchQ = nil }
        }
    }

    public func playSayrPhrase(_ phrase: SayrPhrase) {
        previewTask?.cancel()
        playingPhraseId = phrase.id
        activePhraseStepIndex = 0
        let baseQ = playbackBaseOctaveQ() + rootQ
        whisper("Fraseado: \(phrase.title)")
        previewTask = Task {
            for (idx, step) in phrase.steps.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + step.intervalQ
                await MainActor.run {
                    self.activePhraseStepIndex = idx
                    self.playNote(quarterTone: q, velocity: step.accent ? 0.92 : 0.74, recordToMotif: false)
                    self.activeStaffPitchQ = q
                    let pc = ((q % 24) + 24) % 24
                    self.oudLastPluckedPitchClassQ = pc
                    self.fretLastPluckedPitchClass = (pc / 2) % 12
                }
                let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
                let ns = UInt64((Double(max(120, step.durMs)) / spd) * 1_000_000)
                try? await Task.sleep(nanoseconds: ns)
            }
            await MainActor.run {
                self.playingPhraseId = nil
                self.activePhraseStepIndex = -1
                self.activeStaffPitchQ = nil
            }
        }
    }

    // MARK: - Modal Chord Builder & Arpeggio Playback

    public func selectAndPlayChord(_ chord: ModalChord) {
        if highlightedChordId == chord.id {
            playChordArpeggio(chord)
            return
        }
        highlightedChordId = chord.id
        highlightedChordSteps = Set(chord.relSteps24)
        playChordArpeggio(chord)
    }

    public func clearChordHighlight() {
        highlightedChordId = nil
        highlightedChordSteps = []
    }

    public func playChordArpeggio(_ chord: ModalChord) {
        playChordArpeggio(intervalsQ: chord.voicingOffsets, rootQ: rootQ)
    }

    public func playChordArpeggio(intervalsQ: [Int], rootQ customRootQ: Int? = nil) {
        let notes = intervalsQ.isEmpty ? [0] : intervalsQ
        previewTask?.cancel()
        let targetRoot = customRootQ ?? rootQ
        let baseQ = playbackBaseOctaveQ(rootQ: targetRoot, isChord: true) + targetRoot
        previewTask = Task {
            for (i, off) in notes.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + off
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: max(0.35, 0.82 - Double(i) * 0.05), recordToMotif: false)
                    self.activeStaffPitchQ = q
                }
                try? await Task.sleep(nanoseconds: 95_000_000)
            }
        }
    }

    public func playChordStrum(intervalsQ: [Int], rootQ customRootQ: Int? = nil) {
        let notes = intervalsQ.isEmpty ? [0] : intervalsQ
        previewTask?.cancel()
        let targetRoot = customRootQ ?? rootQ
        let baseQ = playbackBaseOctaveQ(rootQ: targetRoot, isChord: true) + targetRoot
        previewTask = Task {
            for (i, off) in notes.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + off
                await MainActor.run {
                    self.playNote(quarterTone: q, velocity: max(0.38, 0.84 - Double(i) * 0.04), recordToMotif: false)
                    self.activeStaffPitchQ = q
                }
                try? await Task.sleep(nanoseconds: 24_000_000)
            }
        }
    }

    public func applyChordFromDictionary(intervalsQ: [Int], name: String, catalogId: String? = nil) {
        let norm = ChordDictionaryEngine.normalizeIntervals(intervalsQ)
        if let cid = catalogId, MicrotonalTheory.chordsCatalog.contains(where: { $0.id == cid }) {
            selectedChordId = cid
            entityMode = .chord
        }
        highlightedChordId = catalogId ?? "custom_dict"
        highlightedChordSteps = Set(norm)
        persistPrefs()
        playChordArpeggio(intervalsQ: intervalsQ, rootQ: rootQ)
        whisper("Acorde destacado: \(name)")
    }

    // MARK: - Playable Dulab & Taqsim Repertoire

    public func playRepertoirePhrase(_ phrase: RepertoirePhrase) {
        previewTask?.cancel()
        maqamId = phrase.maqamId
        rootQ = phrase.rootQ
        bpm = phrase.bpm
        selectIqa(phrase.iqaId)
        clearChordHighlight()
        playingPhraseId = phrase.id
        activePhraseStepIndex = 0
        whisper("Tocando: \(phrase.title)")

        let baseQ = playbackBaseOctaveQ(rootQ: phrase.rootQ) + phrase.rootQ
        let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
        let beatSec = (60.0 / Double(max(40, phrase.bpm))) / spd
        previewTask = Task {
            for (idx, item) in phrase.notes.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + item.offsetQ
                await MainActor.run {
                    self.activePhraseStepIndex = idx
                    self.activeStaffPitchQ = q
                    self.playNote(quarterTone: q, velocity: idx == 0 ? 0.90 : 0.78, recordToMotif: false)
                    let pc = ((q % 24) + 24) % 24
                    self.oudLastPluckedPitchClassQ = pc
                    self.fretLastPluckedPitchClass = (pc / 2) % 12
                }
                let ns = UInt64(max(0.12, item.beats * beatSec) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: ns)
            }
            await MainActor.run {
                self.playingPhraseId = nil
                self.activePhraseStepIndex = -1
                self.activeStaffPitchQ = nil
            }
        }
    }

    // MARK: - Interactive 24-TET Ear Trainer

    public func nextEarQuestion() {
        earFeedback = nil
        let baseQ = playbackBaseOctaveQ() + rootQ
        if earTrainerMode == "maqam" {
            let pool = Array(MicrotonalTheory.maqamat.prefix(10))
            let chosen = pool.shuffled().prefix(4)
            guard let target = chosen.first else { return }
            let options = chosen.shuffled().map { (id: $0.id, label: $0.name) }
            let notes = target.steps24.map { baseQ + $0 } + [baseQ + 24]
            earQuestion = EarTrainerQuestion(
                mode: "maqam",
                promptTitle: "Qual Maqam está soando em \(currentRoot.label)?",
                correctId: target.id,
                correctLabel: target.name,
                options: options,
                notesQ: notes
            )
        } else {
            let intervals: [(id: String, label: String, q: Int)] = [
                ("b2", "2ª Menor (100¢)", 2),
                ("2n", "2ª Neutra (150¢)", 3),
                ("2m", "2ª Maior (200¢)", 4),
                ("b3", "3ª Menor (300¢)", 6),
                ("3n", "3ª Neutra (350¢)", 7),
                ("3m", "3ª Maior (400¢)", 8),
                ("4j", "4ª Justa (500¢)", 10),
                ("5j", "5ª Justa · Dominante (700¢)", 14)
            ]
            let chosen = intervals.shuffled().prefix(4)
            guard let target = chosen.first else { return }
            let options = chosen.shuffled().map { (id: $0.id, label: $0.label) }
            earQuestion = EarTrainerQuestion(
                mode: "interval",
                promptTitle: "Qual intervalo 24-TET a partir de \(currentRoot.label)?",
                correctId: target.id,
                correctLabel: target.label,
                options: options,
                notesQ: [baseQ, baseQ + target.q]
            )
        }
        replayEarQuestion()
    }

    public func replayEarQuestion() {
        guard let q = earQuestion else {
            nextEarQuestion()
            return
        }
        previewTask?.cancel()
        previewTask = Task {
            for (idx, noteQ) in q.notesQ.enumerated() {
                if Task.isCancelled { return }
                await MainActor.run {
                    self.playNote(quarterTone: noteQ, velocity: idx == 0 ? 0.9 : 0.78, recordToMotif: false)
                }
                let ns: UInt64 = q.mode == "interval" ? 420_000_000 : 210_000_000
                try? await Task.sleep(nanoseconds: ns)
            }
        }
    }

    public func submitEarAnswer(_ optionId: String) {
        guard let q = earQuestion else { return }
        earTotal += 1
        if optionId == q.correctId {
            earScore += 1
            earStreak += 1
            earFeedback = "Correto! \(q.correctLabel) · Sequência: \(earStreak)"
        } else {
            earStreak = 0
            earFeedback = "Quase! A resposta era \(q.correctLabel)."
        }
    }

    // MARK: - Frente 4: Active Follow-Along, Adaptive Drill & Dossier Audition

    public func startEtudeFollowAlong(_ etude: StudyEtude) {
        previewTask?.cancel()
        activeEtude = etude
        followAlongSession = FollowAlongSession(etude: etude)
        followAlongActive = true
        if let first = etude.notes.first {
            activeStaffPitchQ = playbackBaseOctaveQ(rootQ: etude.rootQ) + etude.rootQ + first.offsetQ
        }
        if !micListening {
            toggleMic()
        }
        whisper("Follow-Along ativo: \(etude.title) — toque \(etude.notes.first?.noteLabel ?? "a tônica")")
    }

    public func stopEtudeFollowAlong() {
        followAlongActive = false
        whisper("Follow-Along pausado")
    }

    public func adaptiveDrillRecommendation() -> AdaptiveDrillRecommendation {
        AdaptivePracticeEngine.recommendDrill(
            history: analytics.intonationSessions,
            catalog: allMaqamat,
            fallbackMaqamId: maqamId,
            rootQ: rootQ
        )
    }

    public func launchAdaptiveDrill() {
        let rec = adaptiveDrillRecommendation()
        entityMode = .maqam
        maqamId = rec.maqamId
        rootQ = rec.rootQ
        bpm = rec.targetBpm
        syncDrone()
        syncSympatheticScale()
        rescheduleTransportIfRunning()
        let maqam = allMaqamat.first(where: { $0.id == rec.maqamId }) ?? currentMaqam
        let etude = StudyEtudeGenerator.generate(
            kind: rec.etudeKind,
            maqam: maqam,
            rootQ: rec.rootQ,
            bpm: rec.targetBpm
        )
        startEtudeFollowAlong(etude)
    }

    public func auditionDossierTonic(_ dossier: StudyDossier) {
        previewTask?.cancel()
        let baseQ = playbackBaseOctaveQ(rootQ: dossier.rootQ) + dossier.rootQ
        whisper("Audição da Tônica (Qarar) · \(dossier.title)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            self.activeStaffPitchQ = baseQ
            self.playNote(quarterTone: baseQ, velocity: 0.90, recordToMotif: false)
            try? await Task.sleep(nanoseconds: 520_000_000)
            if Task.isCancelled { return }
            self.activeStaffPitchQ = baseQ + 24
            self.playNote(quarterTone: baseQ + 24, velocity: 0.72, recordToMotif: false)
            try? await Task.sleep(nanoseconds: 520_000_000)
            if Task.isCancelled { return }
            self.activeStaffPitchQ = baseQ
            self.playNote(quarterTone: baseQ, velocity: 0.86, recordToMotif: false)
        }
    }

    public func auditionDossierLowerJins(_ dossier: StudyDossier) {
        previewTask?.cancel()
        let maqam = allMaqamat.first(where: { $0.id == dossier.maqamId }) ?? currentMaqam
        let lowerSteps = Array(maqam.steps24.prefix(5))
        let contour = lowerSteps + lowerSteps.dropLast().reversed()
        let baseQ = playbackBaseOctaveQ(rootQ: dossier.rootQ) + dossier.rootQ
        whisper("Audição do Jins Inferior · \(maqam.name)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, stepQ) in contour.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + stepQ
                self.activeStaffPitchQ = q
                self.playNote(quarterTone: q, velocity: idx == 0 || idx == contour.count - 1 ? 0.90 : 0.78, recordToMotif: false)
                try? await Task.sleep(nanoseconds: 340_000_000)
            }
        }
    }

    public func auditionDossierSayr(_ dossier: StudyDossier) {
        previewTask?.cancel()
        let maqam = allMaqamat.first(where: { $0.id == dossier.maqamId }) ?? currentMaqam
        let steps = maqam.steps24
        guard !steps.isEmpty else { return }
        var contour: [Int] = []
        let lower = Array(steps.prefix(4))
        contour.append(contentsOf: lower)
        if steps.count > 4 {
            contour.append(contentsOf: steps.dropFirst(4))
        }
        contour.append(24)
        contour.append(contentsOf: steps.reversed())
        let baseQ = playbackBaseOctaveQ(rootQ: dossier.rootQ) + dossier.rootQ
        let stepNs = UInt64(max(0.18, 60.0 / Double(max(60, dossier.bpm)) * 0.65) * 1_000_000_000)
        whisper("Audição da Trajetória Sayr · \(maqam.name)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, stepQ) in contour.enumerated() {
                if Task.isCancelled { return }
                let q = baseQ + stepQ
                self.activeStaffPitchQ = q
                self.playNote(quarterTone: q, velocity: idx == 0 || idx == contour.count - 1 ? 0.92 : 0.78, recordToMotif: false)
                try? await Task.sleep(nanoseconds: stepNs)
            }
        }
    }

    public func loadEtudeIntoMotif(_ etude: StudyEtude) {
        activeEtude = etude
        motifSteps = etude.notes.map { note in
            MotifStep(offsetQ: note.offsetQ, beats: note.beats, velocity: note.isAccent ? 0.92 : 0.76)
        }
        whisper("Étude carregado no Motif Studio (\(motifSteps.count) notas)")
    }

    public func exportEtudeMusicXmlPanel(_ etude: StudyEtude) {
        let steps = etude.notes.map { note in
            MotifStep(offsetQ: note.offsetQ, beats: note.beats, velocity: note.isAccent ? 0.92 : 0.76)
        }
        let xml = MotifExporter.exportMusicXML(
            steps: steps,
            rootQ: etude.rootQ,
            bpm: etude.bpm,
            title: etude.title,
            maqamName: etude.maqamName
        )
        let panel = NSSavePanel()
        let slug = etude.kind.rawValue
        panel.nameFieldStringValue = "sayr-etude-\(slug)-\(etude.bpm)bpm.musicxml"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? xml.write(to: url, atomically: true, encoding: .utf8)
            whisper("Étude MusicXML 4.0 salvo: \(url.lastPathComponent)")
        }
    }

    public func exportStudentBackupPanel() {
        guard let data = analytics.exportBackupJSON() else {
            whisper("Falha ao serializar backup da Academia")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-academia-backup.json"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Backup portátil salvo: \(url.lastPathComponent)")
        }
    }

    public func importStudentBackupPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url,
           let data = StudioState.readBoundedData(from: url, maxBytes: 4 * 1024 * 1024),
           analytics.importBackupJSON(data) {
            whisper("Progresso da Academia restaurado de \(url.lastPathComponent)")
        } else {
            whisper("Arquivo de backup inválido, grande demais (>4 MB) ou cancelado")
        }
    }

    public func exportStudentReportPDFPanel() {
        guard let pdf = StudySheetExporter.renderStudentReportPDF(
            journal: analytics.journal,
            lessonProgress: analytics.lessonProgress,
            lessons: StudyDossierLibrary.all,
            intonationSessions: analytics.intonationSessions,
            rhythmSessions: analytics.rhythmSessions
        ) else {
            whisper("Falha ao gerar boletim PDF")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-boletim-academia.pdf"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? pdf.write(to: url, options: .atomic)
            whisper("Boletim PDF vetorial salvo: \(url.lastPathComponent)")
        }
    }

    public func importKbmPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url,
           let raw = StudioState.readBoundedString(from: url, maxBytes: 512 * 1024),
           let parsed = ScalaCodec.parseKbm(raw) {
            kbmMapping = parsed
            a4Hz = max(415, min(446, parsed.referenceFrequencyHz))
            syncDrone()
            whisper(".kbm importado: A4=\(String(format: "%.1fHz", a4Hz)) · \(parsed.mapSize) teclas")
        } else {
            whisper("Arquivo .kbm inválido, grande demais (>512 KB) ou cancelado")
        }
    }

    // MARK: - v26.0 Traditional Repertoire Loop A–B & v28.0 MPE / 24-bit WAV

    public var allRepertoirePieces: [RepertoirePiece] {
        importedRepertoirePieces + TraditionalRepertoireCatalog.pieces
    }

    public var selectedRepertoirePiece: RepertoirePiece {
        allRepertoirePieces.first { $0.id == selectedRepertoireId } ?? TraditionalRepertoireCatalog.pieces[0]
    }

    public func loadRepertoirePiece(_ piece: RepertoirePiece) {
        selectedRepertoireId = piece.id
        repertoireLoopStart = 1
        repertoireLoopEnd = max(1, piece.measures.count)
        repertoireActiveMeasure = 1
        entityMode = .maqam
        maqamId = piece.maqamId
        rootQ = piece.rootQ
        bpm = piece.bpm
        selectIqa(piece.iqaId)
        syncDrone()
        whisper("Repertório carregado: \(piece.title) (\(piece.form))")
    }

    public func importMusicXmlRepertoirePanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Importar Partitura MusicXML 4.0 (.musicxml / .xml)"
        if panel.runModal() == .OK, let url = panel.url,
           let raw = StudioState.readBoundedString(from: url, maxBytes: 10 * 1024 * 1024),
           let parsed = MusicXMLImporter.parse(xmlString: raw, fallbackTitle: url.deletingPathExtension().lastPathComponent, rootQ: rootQ, maqamId: maqamId, iqaId: iqaId, bpm: bpm) {
            importedRepertoirePieces.insert(parsed, at: 0)
            loadRepertoirePiece(parsed)
            whisper("MusicXML 4.0 importado: \(parsed.title) (\(parsed.measures.count) compassos)")
        } else {
            whisper("Importação MusicXML cancelada, inválida ou >10 MB")
        }
    }

    public func runIntiqalTimelineAnalysis() {
        let src = offlineAnalysis?.samples ?? pitchHistory
        guard src.count >= 6 else {
            intiqalReport = nil
            whisper("Grave ou importe um áudio no Melograph para segmentar o Sayr")
            return
        }
        let report = MaqamIntiqalAnalyzer.analyze(samples: src, rootQ: rootQ, catalog: allMaqamat)
        intiqalReport = report
        whisper("Análise Sayr/Intiqal: \(report.segments.count) trechos · \(report.modulationCount) modulação(ões)")
    }

    public func exportLooperStemsWav24Panel() {
        let nonEmpty = looper.tracks.filter { !$0.events.isEmpty }
        guard !nonEmpty.isEmpty else {
            whisper("Grave ao menos 1 pista no Looper antes de exportar stems")
            return
        }
        let panel = NSOpenPanel()
        panel.title = "Escolher Pasta para Stems 24-bit WAV do Looper"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Exportar Stems 24-bit"
        guard panel.runModal() == .OK, let dirURL = panel.url else { return }
        var written = 0
        for tr in nonEmpty {
            let seq = tr.events.sorted { $0.stepIndex < $1.stepIndex }.map { (quarterTone: $0.quarterTone, durationBeats: $0.durationBeats, velocity: $0.velocity * tr.volume) }
            let timbre = AcousticTimbre(rawValue: tr.timbreId) ?? acousticTimbre
            if let wav = SayrAudioEngine.renderSequenceWav24Bit(notes: seq, bpm: bpm, rootQ: rootQ, a4Hz: a4Hz, temperament: temperament, timbre: timbre, includeDrone: false) {
                let safeName = "looper-pista-\(tr.id + 1)-24bit.wav"
                if (try? wav.write(to: dirURL.appendingPathComponent(safeName), options: .atomic)) != nil { written += 1 }
            }
        }
        whisper("\(written) stem(s) 24-bit WAV do Looper exportados em \(dirURL.lastPathComponent)/")
    }

    public func playRepertoireLoop() {
        stopRepertoireLoop()
        let piece = selectedRepertoirePiece
        let lo = max(1, min(repertoireLoopStart, piece.measures.count))
        let hi = max(lo, min(repertoireLoopEnd, piece.measures.count))
        let measures = piece.measures.filter { $0.id >= lo && $0.id <= hi }
        guard !measures.isEmpty else { return }
        repertoirePlaying = true
        let baseQ = playbackBaseOctaveQ(rootQ: piece.rootQ) + piece.rootQ
        let spd = max(0.5, min(1.0, self.practiceSpeedFactor))
        let beatSec = (60.0 / Double(max(44, bpm))) / spd
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.repertoirePlaying {
                for m in measures {
                    if Task.isCancelled || !self.repertoirePlaying { break }
                    self.repertoireActiveMeasure = m.id
                    for note in m.notes {
                        if Task.isCancelled || !self.repertoirePlaying { break }
                        let q = baseQ + note.offsetQ
                        self.playNote(quarterTone: q, velocity: note.velocity, recordToMotif: false)
                        self.activeStaffPitchQ = q
                        let pc = ((q % 24) + 24) % 24
                        self.oudLastPluckedPitchClassQ = pc
                        self.fretLastPluckedPitchClass = (pc / 2) % 12
                        let ns = UInt64(max(0.08, note.durationBeats * beatSec) * 1_000_000_000)
                        try? await Task.sleep(nanoseconds: ns)
                    }
                }
            }
            self.repertoirePlaying = false
            self.activeStaffPitchQ = nil
        }
    }

    public func stopRepertoireLoop() {
        repertoirePlaying = false
        previewTask?.cancel()
        activeStaffPitchQ = nil
    }

    public func setMidiMpeRange(_ semitones: Int) {
        midiMpeRangeSemitones = semitones
        midi.pitchBendRangeCents = Double(semitones) * 100.0
        whisper("MIDI MPE Pitch Bend: ±\(semitones) semitons")
    }

    public func exportRepertoireWav24Panel() {
        let piece = selectedRepertoirePiece
        let baseQ = playbackBaseOctaveQ(rootQ: piece.rootQ) + piece.rootQ
        let notes: [(quarterTone: Int, durationBeats: Double, velocity: Double)] = piece.measures.flatMap { m in
            m.notes.map { n in
                (quarterTone: baseQ + n.offsetQ, durationBeats: n.durationBeats, velocity: n.velocity)
            }
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(piece.id)-24bit.wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            if let data = SayrAudioEngine.renderSequenceWav24Bit(
                notes: notes,
                bpm: bpm,
                rootQ: piece.rootQ,
                a4Hz: a4Hz,
                temperament: temperament,
                timbre: acousticTimbre,
                includeDrone: droneEnabled
            ) {
                try? data.write(to: url, options: .atomic)
                whisper("WAV 24-bit Estéreo exportado: \(url.lastPathComponent)")
            } else {
                whisper("Falha ao renderizar WAV 24-bit")
            }
        }
    }

    public func exportActiveSequenceWav24Panel() {
        let baseQ = playbackBaseOctaveQ() + rootQ
        let sourceNotes: [(quarterTone: Int, durationBeats: Double, velocity: Double)]
        if !motifSteps.isEmpty {
            sourceNotes = motifSteps.map { s in
                (quarterTone: baseQ + s.offsetQ, durationBeats: s.beats, velocity: s.velocity)
            }
        } else {
            let seq = activeEntity.orderedIntervalsQ
            sourceNotes = seq.map { off in
                (quarterTone: baseQ + off, durationBeats: 0.75, velocity: 0.85)
            }
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-\(maqamId)-\(bpm)bpm-24bit.wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            if let data = SayrAudioEngine.renderSequenceWav24Bit(
                notes: sourceNotes,
                bpm: bpm,
                rootQ: rootQ,
                a4Hz: a4Hz,
                temperament: temperament,
                timbre: acousticTimbre,
                includeDrone: droneEnabled
            ) {
                try? data.write(to: url, options: .atomic)
                whisper("WAV 24-bit Estéreo salvo: \(url.lastPathComponent)")
            } else {
                whisper("Falha ao renderizar WAV 24-bit")
            }
        }
    }

    public func panicStopAll() {
        repertoirePlaying = false
        previewTask?.cancel()
        cancelPendingAudioWork()
        playingPhraseId = nil
        activePhraseStepIndex = -1
        activeStaffPitchQ = nil
        stopTransport()
        droneEnabled = false
        audio.panicStopAll()
        whisper("Áudio silenciado")
    }

}
