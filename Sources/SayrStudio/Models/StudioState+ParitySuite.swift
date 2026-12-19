import AppKit
import Foundation
import SwiftUI

// MARK: - StudioState Full Web Parity Suite (Pillars 1–7)

extension StudioState {

    private static let parityLangKey = "labs.sayraudio.studio.lang.v1"
    private static let paritySetlistKey = "labs.sayraudio.studio.setlist.v1"
    private static let parityCustomTuningsKey = "labs.sayraudio.studio.customTunings.v1"
    private static let parityHandsFreeKey = "labs.sayraudio.studio.handsFree.v1"
    private static let parityVaultKey = "labs.sayraudio.studio.vault.v1"

    public func loadParitySuitePrefs() {
        if let rawLang = UserDefaults.standard.string(forKey: Self.parityLangKey),
           let lang = SayrLanguage(rawValue: rawLang) {
            appLanguage = lang
        }
        if let data = UserDefaults.standard.data(forKey: Self.paritySetlistKey),
           let decoded = try? JSONDecoder().decode(SetlistStore.self, from: data) {
            setlistStore = decoded
        }
        if let data = UserDefaults.standard.data(forKey: Self.parityCustomTuningsKey),
           let decoded = try? JSONDecoder().decode([CustomTuningRecord].self, from: data) {
            customTunings = decoded
        }
        if let data = UserDefaults.standard.data(forKey: Self.parityHandsFreeKey),
           let decoded = try? JSONDecoder().decode(HandsFreePedalConfig.self, from: data) {
            handsFreeConfig = decoded
        }
        if let data = UserDefaults.standard.data(forKey: Self.parityVaultKey),
           let decoded = try? JSONDecoder().decode([SayrVaultPack].self, from: data),
           !decoded.isEmpty {
            vaultPacks = decoded
        }
    }

    public func persistParitySuitePrefs() {
        UserDefaults.standard.set(appLanguage.rawValue, forKey: Self.parityLangKey)
        if let data = try? JSONEncoder().encode(setlistStore) {
            UserDefaults.standard.set(data, forKey: Self.paritySetlistKey)
        }
        if let data = try? JSONEncoder().encode(customTunings) {
            UserDefaults.standard.set(data, forKey: Self.parityCustomTuningsKey)
        }
        if let data = try? JSONEncoder().encode(handsFreeConfig) {
            UserDefaults.standard.set(data, forKey: Self.parityHandsFreeKey)
        }
        if let data = try? JSONEncoder().encode(vaultPacks) {
            UserDefaults.standard.set(data, forKey: Self.parityVaultKey)
        }
    }

    // MARK: - Pillar 5: Localization Helper

    public func t(_ key: String) -> String {
        SayrStrings.t(key, lang: appLanguage)
    }

    public func setAppLanguage(_ lang: SayrLanguage) {
        appLanguage = lang
        persistParitySuitePrefs()
        whisper("Idioma: \(lang.displayName)")
    }

    // MARK: - Pillar 1: FretLab Pedagogy (CAGED / 3NPS / Line Mode / Voicings / Modal Diff / Tension)

    public var currentFretBoxes: [FingeringBox] {
        FretLabFingeringEngine.computeBoxes(
            system: fretFingeringSystem,
            tuning: currentGuitarTuning,
            rootQ: rootQ,
            steps24: activeEntity.steps24,
            emphasisSteps: currentMaqam.emphasisSteps,
            maxFret: fretCount
        )
    }

    public var activeFretBox: FingeringBox? {
        let boxes = currentFretBoxes
        guard !boxes.isEmpty else { return nil }
        let idx = max(0, min(boxes.count - 1, fretSelectedBoxIndex))
        return boxes[idx]
    }

    public var currentFretLinePath: LineModePath? {
        guard fretLineModeEnabled else { return nil }
        return FretLabLineModeEngine.buildHorizontalLine(
            tuning: currentGuitarTuning,
            rootQ: rootQ,
            steps24: activeEntity.steps24,
            emphasisSteps: currentMaqam.emphasisSteps,
            primaryStringIndex: fretLineStringIndex,
            includeAdjacentString: fretLineIncludeAdjacent,
            maxFret: fretCount
        )
    }

    public var currentGuitarVoicings: [GuitarChordVoicing] {
        let intervals: [Int]
        let chordTitle: String
        if entityMode == .chord {
            intervals = currentChord.intervalsQ
            chordTitle = currentChord.name
        } else {
            let steps = activeEntity.steps24
            let triad: [Int] = [0, steps.count > 2 ? steps[2] : 6, steps.count > 4 ? steps[4] : 14, steps.count > 6 ? steps[6] : 20]
            intervals = triad
            chordTitle = "\(currentRoot.label) \(currentMaqam.name) Modal"
        }
        return GuitarVoicingEngine.generateVoicings(
            chordName: chordTitle,
            intervalsQ: intervals,
            rootQ: rootQ,
            tuning: currentGuitarTuning,
            style: fretVoicingStyle,
            maxSpan: 4,
            maxFret: min(17, fretCount)
        )
    }

    public var activeGuitarVoicing: GuitarChordVoicing? {
        let list = currentGuitarVoicings
        guard fretSelectedVoicingIndex >= 0 && fretSelectedVoicingIndex < list.count else { return nil }
        return list[fretSelectedVoicingIndex]
    }

    public var currentModalDiffReport: ModalDiffReport {
        let target = allMaqamat.first(where: { $0.id == fretModalDiffTargetId }) ?? MicrotonalTheory.maqamat[min(2, MicrotonalTheory.maqamat.count - 1)]
        return ModalDiffEngine.compare(
            nameA: activeEntity.shortName,
            stepsA: activeEntity.steps24,
            nameB: target.name,
            stepsB: target.steps24
        )
    }

    public var currentTensionReport: TensionReport {
        TensionEngine.analyze(
            entityName: activeEntity.title,
            steps24: activeEntity.steps24,
            ghammazQ: activeEntity.ghammazQ
        )
    }

    public func auditionGuitarVoicing(_ voicing: GuitarChordVoicing) {
        let sorted = voicing.quarterTones.sorted()
        Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, q) in sorted.enumerated() {
                self.playNote(quarterTone: q, velocity: max(0.45, 0.86 - Double(idx) * 0.05), recordToMotif: false)
                try? await Task.sleep(nanoseconds: 55_000_000)
            }
        }
        whisper("Voicing \(voicing.style.rawValue): \(voicing.tabSignature)")
    }

    public func auditionFretLinePath() {
        guard let line = currentFretLinePath else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            for node in line.nodes.prefix(12) {
                self.triggerGuitarPluck(stringIndex: node.stringIndex, fret: node.fret, quarterTone: node.quarterTone, velocity: node.isRoot ? 0.92 : 0.78)
                try? await Task.sleep(nanoseconds: 190_000_000)
            }
        }
        whisper("Modo Linha: \(line.title)")
    }

    // MARK: - Pillar 2: Vamp Player, Setlist, Hands-Free Pedal & Custom Tuning Builder

    public var currentVampPreset: VampPreset {
        VampCatalog.presets.first(where: { $0.id == vampPresetId }) ?? VampCatalog.presets[0]
    }

    public func toggleVampPlayback() {
        if vampPlaying {
            stopVampPlayback()
        } else {
            startVampPlayback()
        }
    }

    public func startVampPlayback() {
        stopVampPlayback()
        let preset = currentVampPreset
        guard !preset.events.isEmpty else { return }
        vampPlaying = true
        vampActiveEventIndex = 0
        let baseQ = 96 + rootQ
        whisper("Vamp ativo: \(preset.title) (\(bpm) BPM)")

        vampTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.vampPlaying {
                let events = self.currentVampPreset.events
                for (idx, ev) in events.enumerated() {
                    if Task.isCancelled || !self.vampPlaying { break }
                    self.vampActiveEventIndex = idx
                    for (nIdx, iv) in ev.intervalsQ.enumerated() {
                        let q = baseQ + ev.rootOffsetQ + iv
                        self.playNote(quarterTone: q, velocity: max(0.42, 0.78 - Double(nIdx) * 0.06), recordToMotif: false)
                    }
                    let beatSec = 60.0 / Double(max(44, self.bpm))
                    let totalNs = UInt64(max(0.25, ev.beats * beatSec) * 1_000_000_000)
                    try? await Task.sleep(nanoseconds: totalNs)
                }
            }
            self.vampPlaying = false
        }
    }

    public func stopVampPlayback() {
        vampPlaying = false
        vampTask?.cancel()
        vampTask = nil
    }

    public func applySetlistItem(at index: Int) {
        guard index >= 0 && index < setlistStore.items.count else { return }
        setlistStore.activeIndex = index
        let item = setlistStore.items[index]
        if let p = PortalKind(rawValue: item.portalRaw) {
            activePortal = p
            inSanctuary = false
        }
        if allMaqamat.contains(where: { $0.id == item.maqamId }) {
            maqamId = item.maqamId
        }
        rootQ = max(0, min(22, item.rootQ))
        bpm = max(40, min(220, item.bpm))
        selectIqa(item.iqaId)
        if let tm = AcousticTimbre(rawValue: item.timbreRaw) {
            acousticTimbre = tm
        }
        if allOudTunings.contains(where: { $0.id == item.tuningId }) {
            oudTuningId = item.tuningId
        } else if allGuitarTunings.contains(where: { $0.id == item.tuningId }) {
            guitarTuningId = item.tuningId
        }
        syncAcousticModel()
        syncDrone()
        rescheduleTransportIfRunning()
        persistParitySuitePrefs()
        whisper("Setlist [\(index + 1)/\(setlistStore.items.count)]: \(item.title)")
    }

    public func addCurrentStateToSetlist(title: String, stageNotes: String = "") {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = cleanTitle.isEmpty ? "\(currentMaqam.name) · \(currentRoot.label) (\(bpm) BPM)" : cleanTitle
        let tuning = activePortal == .fretlab ? guitarTuningId : oudTuningId
        let item = SetlistItem(
            title: finalTitle,
            portalRaw: activePortal.rawValue,
            maqamId: maqamId,
            rootQ: rootQ,
            tuningId: tuning,
            iqaId: iqaId,
            bpm: bpm,
            timbreRaw: acousticTimbre.rawValue,
            stageNotes: stageNotes
        )
        setlistStore.items.append(item)
        persistParitySuitePrefs()
        whisper("Adicionado ao Setlist: \(finalTitle)")
    }

    public func removeSetlistItem(at index: Int) {
        guard index >= 0 && index < setlistStore.items.count else { return }
        let removed = setlistStore.items.remove(at: index)
        if setlistStore.activeIndex >= setlistStore.items.count {
            setlistStore.activeIndex = max(0, setlistStore.items.count - 1)
        }
        persistParitySuitePrefs()
        whisper("Removido do Setlist: \(removed.title)")
    }

    public func triggerHandsFreeAction(_ action: HandsFreeAction) {
        switch action {
        case .nextSetlistItem:
            if !setlistStore.items.isEmpty {
                let next = (setlistStore.activeIndex + 1) % setlistStore.items.count
                applySetlistItem(at: next)
            }
        case .prevSetlistItem:
            if !setlistStore.items.isEmpty {
                let prev = (setlistStore.activeIndex - 1 + setlistStore.items.count) % setlistStore.items.count
                applySetlistItem(at: prev)
            }
        case .toggleDrone:
            toggleDrone()
        case .toggleIqa:
            toggleTransport()
        case .toggleVamp:
            toggleVampPlayback()
        case .toggleLooperRecord:
            let targetTrack = looper.tracks.first(where: { $0.isArmed })?.id ?? 0
            looper.toggleArm(trackId: targetTrack)
            if !looper.isLooping { looper.isLooping = true }
            whisper("Looper Pista \(targetTrack + 1): \(looper.tracks[targetTrack].isArmed ? "ARMADA" : "DESARMADA")")
        case .captureTake:
            captureCurrentTakeToTakeLab()
        case .tapTempo:
            tapTempo()
        }
    }

    public func saveCustomTuning(name: String, targetInstrument: String, strings: [CustomStringSpec]) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = clean.isEmpty ? "Afinação Custom \(customTunings.count + 1)" : clean
        let record = CustomTuningRecord(name: finalName, targetInstrument: targetInstrument, strings: strings)
        customTunings.insert(record, at: 0)
        if targetInstrument == "oud" {
            oudTuningId = record.id
        } else {
            guitarTuningId = record.id
        }
        persistParitySuitePrefs()
        persistPrefs()
        whisper("Afinação personalizada ativa: \(finalName)")
    }

    public func deleteCustomTuning(_ id: String) {
        customTunings.removeAll { $0.id == id }
        if oudTuningId == id { oudTuningId = MicrotonalTheory.oudTunings[0].id }
        if guitarTuningId == id { guitarTuningId = MicrotonalTheory.guitarTunings[0].id }
        persistParitySuitePrefs()
        persistPrefs()
        whisper("Afinação personalizada removida")
    }

    // MARK: - Pillar 3: Poly-CQT Snapshot & TakeLab A/B Comparison

    public func runPolyCQTSnapshot() {
        let wave = audio.copyWaveform(count: 128)
        // Synthesize a 4096-sample analysis buffer from live waveform or active chord/pitch history
        var buf = [Float](repeating: 0, count: 4096)
        let sr = 44100.0
        let peakWave = wave.map { abs($0) }.max() ?? 0
        if peakWave > 0.015 {
            for i in 0..<4096 {
                buf[i] = wave[i % wave.count]
            }
        } else {
            let recentQs: [Double]
            if !pitchHistory.isEmpty {
                recentQs = Array(pitchHistory.suffix(4).map(\.quarterTone))
            } else {
                let steps = activeEntity.steps24
                let base = 108.0 + Double(rootQ)
                recentQs = [base, base + Double(steps.count > 2 ? steps[2] : 7), base + Double(activeEntity.ghammazQ)]
            }
            for i in 0..<4096 {
                let t = Double(i) / sr
                var s = 0.0
                for q in recentQs {
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: q, rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                    s += sin(2.0 * .pi * hz * t) / Double(max(1, recentQs.count))
                }
                buf[i] = Float(s * 0.6)
            }
        }
        let frame = PolyCQTEngine.analyze(samples: buf, sampleRate: sr, a4Hz: a4Hz, timestampSec: Date().timeIntervalSince1970)
        polyCqtFrame = frame
        whisper("Poly-CQT: \(frame.detectedChordSymbol) (\(frame.peaks.count) parciais)")
    }

    public func captureCurrentTakeToTakeLab(customName: String = "") {
        let src = offlineAnalysis?.samples ?? pitchHistory
        guard !src.isEmpty else {
            whisper("Toque ou grave notas no Melograph antes de capturar um Take")
            return
        }
        let t0 = src.first?.timestamp ?? 0
        let pts = src.map { s in
            TakePitchPoint(timeSec: max(0, s.timestamp - t0), hz: s.frequencyHz, quarterTone: s.quarterTone, centsError: s.centsDeviation)
        }
        let metrics = TakeLabEngine.computeMetrics(points: pts, maqam: currentMaqam, rootQ: rootQ, lufs: Double(dspLufsMomentary))
        let name = customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Take #\(takeLabTakes.count + 1) · \(currentMaqam.name)"
            : customName
        let take = TakeLabTake(name: name, maqamId: maqamId, rootQ: rootQ, temperamentRaw: temperament.name, points: pts, metrics: metrics)
        takeLabTakes.insert(take, at: 0)
        if takeLabCompareAId == nil {
            takeLabCompareAId = take.id
        } else {
            takeLabCompareBId = take.id
            recomputeTakeLabComparison()
        }
        whisper("TakeLab capturado: \(name) (Estabilidade \(metrics.stabilityScore)%)")
    }

    public func recomputeTakeLabComparison() {
        guard let idA = takeLabCompareAId,
              let idB = takeLabCompareBId,
              let a = takeLabTakes.first(where: { $0.id == idA }),
              let b = takeLabTakes.first(where: { $0.id == idB }) else {
            takeLabComparison = nil
            return
        }
        takeLabComparison = TakeLabEngine.compare(takeA: a, takeB: b)
    }

    public func exportTakeLabFieldReportPanel() {
        guard !takeLabTakes.isEmpty else {
            whisper("Capture ao menos um Take no TakeLab antes de exportar")
            return
        }
        let md = TakeLabEngine.exportFieldReportMarkdown(takes: takeLabTakes, comparison: takeLabComparison)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-field-report-\(maqamId).md"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? md.write(to: url, atomically: true, encoding: .utf8)
            whisper("Relatório de Campo salvo: \(url.lastPathComponent)")
        }
    }

    /// Frente 1: Direct Microphone Audio Recording attached to TakeLab (24-bit mono WAV, zero RT allocations)
    public func toggleMicTakeRecording() {
        if isMicTakeRecording {
            isMicTakeRecording = false
            guard let captured = audio.stopMicAudioRecording() else {
                whisper("Nenhum áudio capturado do microfone")
                return
            }
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let takesDir = appSupport.appendingPathComponent("SayrStudio/Takes", isDirectory: true)
            try? FileManager.default.createDirectory(at: takesDir, withIntermediateDirectories: true)
            let takeId = UUID()
            let fileURL = takesDir.appendingPathComponent("take-\(takeId.uuidString.lowercased()).wav")
            do {
                try captured.wavData.write(to: fileURL, options: .atomic)
            } catch {
                whisper("Erro ao salvar WAV do microfone: \(error.localizedDescription)")
                return
            }

            let src = pitchHistory
            let t0 = src.first?.timestamp ?? 0
            let pts = src.map { s in
                TakePitchPoint(timeSec: max(0, s.timestamp - t0), hz: s.frequencyHz, quarterTone: s.quarterTone, centsError: s.centsDeviation)
            }
            let metrics = TakeLabEngine.computeMetrics(points: pts, maqam: currentMaqam, rootQ: rootQ, lufs: Double(dspLufsMomentary))
            let durStr = String(format: "%.1fs", captured.durationSec)
            let name = "Mic Take #\(takeLabTakes.count + 1) · \(currentMaqam.name) (\(durStr))"
            let take = TakeLabTake(
                id: takeId,
                name: name,
                maqamId: maqamId,
                rootQ: rootQ,
                temperamentRaw: temperament.name,
                points: pts,
                metrics: metrics,
                audioFilePath: fileURL.path
            )
            takeLabTakes.insert(take, at: 0)
            if takeLabCompareAId == nil {
                takeLabCompareAId = take.id
            } else {
                takeLabCompareBId = take.id
                recomputeTakeLabComparison()
            }
            whisper("Gravação Mic salva (24-bit WAV, \(durStr)) em TakeLab")
        } else {
            if !micListening {
                toggleMic()
            }
            pitchHistory.removeAll()
            audio.startMicAudioRecording()
            isMicTakeRecording = true
            whisper("Gravando áudio do microfone (24-bit WAV) sincronizado ao Melograph...")
        }
    }

    public func playOrStopTakeLabAudio(_ take: TakeLabTake) {
        if playingTakeLabId == take.id {
            audio.stopTakeAudio()
            playingTakeLabId = nil
            return
        }
        guard let path = take.audioFilePath else {
            whisper("Este take não possui arquivo de áudio WAV anexado")
            return
        }
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else {
            whisper("Arquivo WAV do take não encontrado no disco")
            return
        }
        playingTakeLabId = take.id
        let ok = audio.playTakeAudio(url: url) { [weak self] in
            Task { @MainActor [weak self] in
                if self?.playingTakeLabId == take.id {
                    self?.playingTakeLabId = nil
                }
            }
        }
        if !ok {
            playingTakeLabId = nil
            whisper("Não foi possível reproduzir o áudio deste take")
        }
    }

    public func exportTakeLabAudioWavPanel(_ take: TakeLabTake) {
        guard let path = take.audioFilePath, FileManager.default.fileExists(atPath: path) else {
            whisper("Take sem áudio WAV gravado para exportar")
            return
        }
        let srcURL = URL(fileURLWithPath: path)
        let panel = NSSavePanel()
        let slug = StudioState.safeFilenameSlug(take.name, fallback: "take")
        panel.nameFieldStringValue = "sayr-\(slug).wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let destURL = panel.url {
            do {
                if FileManager.default.fileExists(atPath: destURL.path) {
                    try FileManager.default.removeItem(at: destURL)
                }
                try FileManager.default.copyItem(at: srcURL, to: destURL)
                whisper("Áudio WAV 24-bit exportado: \(destURL.lastPathComponent)")
            } catch {
                whisper("Erro ao exportar WAV: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Pillar 4: Native OSC (UDP) & BLE-MIDI Wiring

    public func wireConnectivityBridges() {
        oscBridge.onReceiveOSC = { [weak self] address, args in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch address {
                case "/sayr/note":
                    if let first = args.first, let q = Int(first) {
                        self.playNote(quarterTone: q, velocity: 0.85, recordToMotif: false)
                    }
                case "/sayr/maqam":
                    if let target = args.first {
                        self.modulateTo(target)
                    }
                case "/sayr/bpm":
                    if let first = args.first, let newBpm = Int(first) {
                        self.bpm = max(40, min(220, newBpm))
                        self.rescheduleTransportIfRunning()
                    }
                case "/sayr/drone":
                    self.toggleDrone()
                case "/sayr/transport":
                    self.toggleTransport()
                default:
                    break
                }
            }
        }

        bleMidi.onReceiveMidiMessage = { [weak self] status, d1, d2 in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let cmd = status & 0xF0
                if cmd == 0x90 && d2 > 0 {
                    let q = (Int(d1) - 60) * 2 + 120
                    let vel = Double(d2) / 127.0
                    self.playNote(quarterTone: q, velocity: vel)
                } else if cmd == 0xB0 {
                    if d1 == 64 {
                        self.setMicroLabSustain(d2 >= 64)
                    }
                    if self.handsFreeConfig.isEnabled && d2 >= 64,
                       let act = self.handsFreeConfig.action(forMidiCC: Int(d1)) {
                        self.triggerHandsFreeAction(act)
                    }
                }
            }
        }
    }

    public func broadcastStateOverOSC() {
        oscBridge.send(address: "/sayr/state", floats: [Float(a4Hz)], ints: [Int32(rootQ), Int32(bpm)], strings: [maqamId, iqaId])
        whisper("Estado enviado via OSC para \(oscBridge.remoteHost):\(oscBridge.remotePort)")
    }

    // MARK: - Pillar 6 & 7: Classroom, Pack Vault, URL Deep Links, Workbook PDF & Extended Repertoire

    public func createAssignmentFromCurrentState(title: String, teacher: String, student: String, instructions: String) -> ClassroomAssignment {
        let a = ClassroomAssignment(
            title: title.isEmpty ? "Estudo: \(currentMaqam.name) em \(currentRoot.label)" : title,
            teacherName: teacher.isEmpty ? "Prof. Sayr" : teacher,
            studentName: student.isEmpty ? "Estudante" : student,
            maqamId: maqamId,
            rootQ: rootQ,
            tuningId: activePortal == .fretlab ? guitarTuningId : oudTuningId,
            iqaId: iqaId,
            targetBpm: bpm,
            instructions: instructions.isEmpty ? "Pratique o Sayr ascendente e descendente mantendo estabilidade ≥ 85% no Melograph." : instructions,
            targetStabilityPercent: 85
        )
        activeAssignment = a
        return a
    }

    public func copyAssignmentShareCode() {
        let assign = activeAssignment ?? createAssignmentFromCurrentState(title: "", teacher: "", student: "", instructions: "")
        let code = AssignmentCodec.encodeShareCode(assign)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(code, forType: .string)
        whisper("Código .sayrassign copiado para a Área de Transferência")
    }

    public func importAssignmentCode(_ code: String) -> Bool {
        guard let decoded = AssignmentCodec.decodeShareCode(code) else {
            whisper("Código de tarefa inválido")
            return false
        }
        activeAssignment = decoded
        if allMaqamat.contains(where: { $0.id == decoded.maqamId }) { maqamId = decoded.maqamId }
        rootQ = max(0, min(22, decoded.rootQ))
        bpm = max(40, min(220, decoded.targetBpm))
        selectIqa(decoded.iqaId)
        syncDrone()
        rescheduleTransportIfRunning()
        whisper("Tarefa carregada: \(decoded.title)")
        return true
    }

    public func submitCurrentPerformanceToAssignment() {
        guard var assign = activeAssignment else { return }
        assign.submittedStabilityPercent = melographOverallStability
        assign.submittedAdherencePercent = takeLabTakes.first?.metrics.maqamAdherencePercent ?? Double(melographOverallStability)
        assign.isCompleted = melographOverallStability >= assign.targetStabilityPercent
        activeAssignment = assign
        whisper("Desempenho registrado na tarefa (\(melographOverallStability)%)")
    }

    public func saveCurrentToVault(title: String, kind: SayrVaultPackKind, notes: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let pack = SayrVaultPack(
            title: clean.isEmpty ? "\(currentMaqam.name) · \(currentIqa.name)" : clean,
            kind: kind,
            author: "Você",
            maqamId: maqamId,
            rootQ: rootQ,
            iqaId: iqaId,
            bpm: bpm,
            notes: notes
        )
        vaultPacks.insert(pack, at: 0)
        persistParitySuitePrefs()
        whisper("Pacote salvo no Vault: \(pack.title)")
    }

    public func applyVaultPack(_ pack: SayrVaultPack) {
        if allMaqamat.contains(where: { $0.id == pack.maqamId }) { maqamId = pack.maqamId }
        rootQ = max(0, min(22, pack.rootQ))
        bpm = max(40, min(220, pack.bpm))
        selectIqa(pack.iqaId)
        syncDrone()
        rescheduleTransportIfRunning()
        whisper("Vault aplicado: \(pack.title)")
    }

    public func currentShareableURLString() -> String {
        let st = SayrUrlState(
            portal: activePortal.rawValue,
            maqamId: maqamId,
            rootQ: rootQ,
            iqaId: iqaId,
            bpm: bpm,
            temperament: temperament.rawValue,
            tuningId: activePortal == .fretlab ? guitarTuningId : oudTuningId
        )
        return SayrUrlCodec.encode(st)
    }

    public func copyShareableURLToClipboard() {
        let urlStr = currentShareableURLString()
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(urlStr, forType: .string)
        whisper("Link sayr:// copiado para a Área de Transferência")
    }

    public func handleIncomingURL(_ url: URL) {
        let str = url.absoluteString
        if str.lowercased().hasPrefix("sayrassign://") {
            _ = importAssignmentCode(str)
            classroomVaultSheetOpen = true
            return
        }
        if let decoded = SayrUrlCodec.decode(str) {
            if let p = PortalKind(rawValue: decoded.portal) {
                activePortal = p
                inSanctuary = false
            }
            if allMaqamat.contains(where: { $0.id == decoded.maqamId }) {
                maqamId = decoded.maqamId
            }
            rootQ = max(0, min(22, decoded.rootQ))
            bpm = max(40, min(220, decoded.bpm))
            selectIqa(decoded.iqaId)
            if let temp = TemperamentProfile(rawValue: decoded.temperament) {
                temperament = temp
            }
            syncDrone()
            rescheduleTransportIfRunning()
            whisper("Deep-link sayr:// aplicado: \(currentMaqam.name)")
        }
    }

    public func exportWorkbookPDFPanel() {
        let related = ExtendedRepertoireCatalog.allEntries.filter { $0.maqamId == maqamId }
        let repList = related.isEmpty ? Array(ExtendedRepertoireCatalog.allEntries.prefix(3)) : related
        let tuning = activePortal == .fretlab ? currentGuitarTuning : currentOudTuning
        guard let data = SayrWorkbookExporter.renderWorkbookPDF(
            maqam: currentMaqam,
            rootQ: rootQ,
            iqa: currentIqa,
            bpm: bpm,
            tuning: tuning,
            temperament: temperament,
            tensionReport: currentTensionReport,
            repertoire: repList,
            lang: appLanguage
        ) else {
            whisper("Erro ao gerar Caderno de Estudo PDF")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-workbook-\(currentMaqam.id)-\(currentRoot.label.lowercased()).pdf"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Caderno de Estudo (2 págs) salvo: \(url.lastPathComponent)")
        }
    }

    public func playExtendedRepertoire(_ entry: ExtendedRepertoireEntry) {
        if allMaqamat.contains(where: { $0.id == entry.maqamId }) {
            maqamId = entry.maqamId
        }
        rootQ = entry.rootQ
        bpm = entry.bpm
        selectIqa(entry.iqaId)
        syncDrone()
        let baseQ = 120 + entry.rootQ
        let spd = max(0.5, min(1.0, practiceSpeedFactor))
        let beatSec = (60.0 / Double(max(44, entry.bpm))) / spd
        whisper("Repertório: \(entry.titlePt) (\(entry.category))")
        Task { @MainActor [weak self] in
            guard let self else { return }
            for step in entry.steps {
                let q = baseQ + step.intervalQ
                self.playNote(quarterTone: q, velocity: step.accent ? 0.92 : 0.76, recordToMotif: false)
                self.activeStaffPitchQ = q
                let ns = UInt64(max(0.10, step.beats * beatSec) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: ns)
            }
            self.activeStaffPitchQ = nil
        }
    }

    // MARK: - Frente 3: Portable .sayrpack Bundle (sayrpack/1.0 Web <-> macOS Sync with FNV-1a Integrity)

    public func exportSayrPackBundlePanel() {
        let stringBindings = Dictionary(uniqueKeysWithValues: microLabCustomQwertyBindings.map { (String($0.key), $0.value) })
        let project = SayrProjectDocument(
            schemaVersion: "sayrproj/2.0",
            title: "Sayr \(currentMaqam.name) · \(currentRoot.label)",
            maqamId: maqamId,
            rootQuarterTone: rootQ,
            a4Hz: a4Hz,
            temperament: temperament.rawValue,
            timbre: acousticTimbre.rawValue,
            customEDO: customEdoDivisions,
            iqaId: iqaId,
            bpm: bpm,
            swingAmount: iqaSwingAmount,
            fxRack: fxRack,
            atmosphere: soundBodyAtmosphere.rawValue,
            scalaSclContent: useCustomCentsMode ? ScalaCodec.exportCustomCentsToScl(name: "Sayr \(customEdoDivisions)-EDO", cents: customCentsTable) : nil,
            arranger: iqaArranger,
            customCentsTable: customCentsTable,
            qwertyProfileRaw: microLabQwertyProfile.rawValue,
            customQwertyBindings: stringBindings,
            culturalSwingRaw: iqaCulturalSwing.rawValue,
            looperTracks: looper.tracks
        )
        let bundle = SayrPackBundle(
            title: "Sayr Pack · \(currentMaqam.name) (\(currentRoot.label))",
            project: project,
            scalaScl: project.scalaSclContent,
            setlist: setlistStore,
            customTunings: customTunings,
            assignments: activeAssignment.map { [$0] } ?? [],
            colorblindModeRaw: colorblindMode.rawValue,
            languageRaw: appLanguage.rawValue
        )
        guard let data = try? SayrPackCodec.encode(bundle) else {
            whisper("Falha ao gerar pacote .sayrpack portátil")
            return
        }
        let panel = NSSavePanel()
        panel.title = "Exportar Pacote Portátil .sayrpack (Web ↔ macOS)"
        panel.nameFieldStringValue = "sayr-bundle-\(maqamId)-\(bpm)bpm.sayrpack"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Pacote .sayrpack (FNV-1a) exportado: \(url.lastPathComponent)")
        }
    }

    public func importSayrPackBundlePanel() {
        let panel = NSOpenPanel()
        panel.title = "Importar Pacote Portátil .sayrpack (Web ↔ macOS)"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url,
              let data = StudioState.readBoundedData(from: url, maxBytes: SayrPackCodec.maxBundleBytes) else {
            return
        }
        do {
            let bundle = try SayrPackCodec.decode(data)
            let doc = bundle.project
            if allMaqamat.contains(where: { $0.id == doc.maqamId }) { maqamId = doc.maqamId }
            entityMode = .maqam
            rootQ = max(0, min(22, doc.rootQuarterTone))
            a4Hz = max(415, min(446, doc.a4Hz))
            if let t = TemperamentProfile(rawValue: doc.temperament) { temperament = t }
            if let tm = AcousticTimbre(rawValue: doc.timbre) { acousticTimbre = tm }
            customEdoDivisions = doc.customEDO
            if !doc.customCentsTable.isEmpty {
                customCentsTable = doc.customCentsTable
                useCustomCentsMode = true
            }
            if MicrotonalTheory.iqaPatterns.contains(where: { $0.id == doc.iqaId }) { selectIqa(doc.iqaId) }
            bpm = max(40, min(220, doc.bpm))
            iqaSwingAmount = doc.swingAmount
            fxRack = doc.fxRack
            if let sl = bundle.setlist { setlistStore = sl }
            if !bundle.customTunings.isEmpty { customTunings = bundle.customTunings }
            if let assign = bundle.assignments.first { activeAssignment = assign }
            if let cbRaw = bundle.colorblindModeRaw, let cb = SayrColorblindMode(rawValue: cbRaw) { colorblindMode = cb }
            if let langRaw = bundle.languageRaw, let lang = SayrLanguage(rawValue: langRaw) { appLanguage = lang }
            syncAcousticModel()
            syncFXRack()
            syncDrone()
            rescheduleTransportIfRunning()
            persistPrefs()
            persistParitySuitePrefs()
            whisper("Pacote .sayrpack verificado e aplicado: \(bundle.title)")
        } catch {
            whisper(error.localizedDescription)
        }
    }
}
