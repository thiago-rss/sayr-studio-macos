import Foundation
import SwiftUI
import AppKit
import UniformTypeIdentifiers

extension StudioState {
    // MARK: - MicroLab Sustain, QWERTY Profiles & Custom Key-Rebinding

    var microLabQwertyCustomKey: String { "labs.sayraudio.microlab.qwerty.custom.v1" }
    var microLabQwertyProfileKey: String { "labs.sayraudio.microlab.qwerty.profile.v1" }

    public func setMicroLabSustain(_ enabled: Bool) {
        microLabSustainEnabled = enabled
        audio.setSustain(enabled)
        whisper(enabled ? "Sustain ativado (Pedal DSP)" : "Sustain liberado")
    }

    // MARK: - v42.0 Roadmap Pillars 1–6 Pro Actions

    public func noteOff(frequencyHz: Double) {
        audio.noteOff(frequencyHz: frequencyHz)
    }

    public func syncFXRack() {
        audio.setFXRack(
            delayMix: fxRack.delayMix,
            delayTimeMs: fxRack.delayTimeMs,
            delayFeedback: fxRack.delayFeedback,
            chorusMix: fxRack.chorusMix,
            saturationDrive: fxRack.saturationDrive,
            shimmerMix: fxRack.shimmerMix
        )
        audio.setFXRackV2(
            svfMode: fxRack.svfMode,
            svfCutoffHz: fxRack.svfCutoffHz,
            svfResonance: fxRack.svfResonance,
            phaserMix: fxRack.phaserMix,
            tremoloDepth: fxRack.tremoloDepth,
            tremoloRateHz: fxRack.tremoloRateHz,
            springMix: fxRack.springMix
        )
        audio.setModulation(
            lfoRateHz: fxRack.lfoRateHz,
            lfoToFilter: fxRack.lfoToFilter,
            envToFilter: fxRack.envToFilter,
            tremoloStereoSpread: fxRack.tremoloStereoSpread,
            duckShimmer: fxRack.duckShimmer
        )
        let tapeMs: Double
        if fxPhase8.tapeEchoSyncToIqa {
            tapeMs = SayrFXPhase8Settings.iqaSyncDelayMs(
                bpm: bpm,
                beatsCount: max(4, activeIqaBeats.count),
                subdivision: 0.5
            )
        } else {
            tapeMs = fxPhase8.tapeEchoTimeMs
        }
        audio.setHarmonizer(
            mix: fxPhase8.harmonizerMix,
            voice1Cents: fxPhase8.harmonizerVoice1Cents,
            voice2Cents: fxPhase8.harmonizerVoice2Cents
        )
        audio.setGranular(
            mix: fxPhase8.granularMix,
            grainMs: fxPhase8.granularGrainMs,
            pitchCents: fxPhase8.granularPitchCents,
            spray: fxPhase8.granularSpray
        )
        audio.setTapeEcho(
            mix: fxPhase8.tapeEchoMix,
            timeMs: tapeMs,
            feedback: fxPhase8.tapeEchoFeedback,
            wowFlutter: fxPhase8.tapeEchoWowFlutter
        )
        audio.setMidSide(
            width: fxPhase8.midSideWidth,
            bassMonoHz: fxPhase8.bassMonoHz
        )
        for idx in 0..<min(6, fxPhase8.modSlots.count) {
            let slot = fxPhase8.modSlots[idx]
            audio.setModSlot(
                index: idx,
                sourceId: slot.sourceId,
                destId: slot.destId,
                amount: slot.amount
            )
        }
        audio.setStage2D(azimuth: fxPhase8.stageAzimuth, distance: fxPhase8.stageDistance)
        audio.setMicroRealism(
            amount: microRealism.amount,
            fretNoise: microRealism.fretNoise,
            keyRelease: microRealism.keyRelease,
            breathNoise: microRealism.breathNoise
        )
        audio.setMicPreamp(
            profileId: micPreamp.profile.rawValue,
            drive: micPreamp.drive,
            color: micPreamp.color
        )
    }

    // MARK: - Phase 7A, 8A & 9A: Native AUv3 External Effects (Per-Bus) & Instrument Host Actions

    public func refreshExternalAUv3Effects() {
        auv3Host.refreshAvailableEffects()
        whisper(auv3Host.lastStatus)
    }

    public func refreshExternalAUv3Instruments() {
        auv3Host.refreshAvailableEffects()
        whisper(auv3Host.lastStatus)
    }

    public func loadExternalAUv3(_ info: ExternalAUv3PluginInfo, intoSlot slot: Int, bus: AUv3InsertBus = .master) {
        auv3Host.loadPlugin(info, intoSlot: slot, bus: bus) { [weak self] _ in
            guard let self else { return }
            self.audio.setInsertAudioUnitsByBus(self.auv3Host.activeAudioUnitsByBus())
            if !self.auv3Host.lastStatus.isEmpty {
                self.whisper(self.auv3Host.lastStatus)
            }
        }
    }

    public func setExternalAUv3Bus(slot: Int, bus: AUv3InsertBus) {
        auv3Host.setSlotBus(slot: slot, bus: bus) { [weak self] _ in
            guard let self else { return }
            self.audio.setInsertAudioUnitsByBus(self.auv3Host.activeAudioUnitsByBus())
        }
        if !auv3Host.lastStatus.isEmpty { whisper(auv3Host.lastStatus) }
    }

    public func toggleExternalAUv3Bypass(slot: Int) {
        auv3Host.toggleBypass(slot: slot)
        if !auv3Host.lastStatus.isEmpty { whisper(auv3Host.lastStatus) }
    }

    public func openExternalAUv3UI(slot: Int) {
        auv3Host.openPluginUI(slot: slot)
    }

    public func removeExternalAUv3(slot: Int) {
        auv3Host.removePlugin(slot: slot) { [weak self] _ in
            guard let self else { return }
            self.audio.setInsertAudioUnitsByBus(self.auv3Host.activeAudioUnitsByBus())
            if !self.auv3Host.lastStatus.isEmpty {
                self.whisper(self.auv3Host.lastStatus)
            }
        }
    }

    public func loadExternalAUv3Instrument(_ info: ExternalAUv3PluginInfo) {
        auv3Host.loadExternalInstrument(info) { [weak self] unit in
            self?.audio.setExternalInstrumentUnit(unit)
            if let status = self?.auv3Host.lastStatus, !status.isEmpty {
                self?.whisper(status)
            }
        }
    }

    public func unloadExternalAUv3Instrument() {
        auv3Host.unloadExternalInstrument { [weak self] _ in
            self?.audio.setExternalInstrumentUnit(nil)
            if let status = self?.auv3Host.lastStatus, !status.isEmpty {
                self?.whisper(status)
            }
        }
    }

    public func toggleExternalAUv3InstrumentBypass() {
        auv3Host.toggleExternalInstrumentBypass()
        if !auv3Host.lastStatus.isEmpty { whisper(auv3Host.lastStatus) }
    }

    public func openExternalAUv3InstrumentUI() {
        auv3Host.openExternalInstrumentUI()
    }

    // MARK: - Phase 8B, 8C & 8D: Microtonal FX, Chains, Retroactive Capture, Stage 2D, Takht & Ornaments

    public func syncHarmonizerToActiveMaqam() {
        let iv = SayrFXPhase8Settings.modalHarmonizerIntervals(
            steps24: activeEntity.steps24,
            temperament: temperament
        )
        fxPhase8.harmonizerVoice1Cents = iv.voice1Cents
        fxPhase8.harmonizerVoice2Cents = iv.voice2Cents
        syncFXRack()
        whisper(String(format: "Harmonizer travado em %@ (%+.0f¢ / %+.0f¢)", activeEntity.title, iv.voice1Cents, iv.voice2Cents))
    }

    public func syncTapeEchoToActiveIqa() {
        let ms = SayrFXPhase8Settings.iqaSyncDelayMs(
            bpm: bpm,
            beatsCount: max(4, activeIqaBeats.count),
            subdivision: 0.5
        )
        fxPhase8.tapeEchoTimeMs = ms
        syncFXRack()
        whisper(String(format: "Tape Echo sincronizado com %@ (%.0f ms)", currentIqa.name, ms))
    }

    public func saveCurrentFXChain(name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = clean.isEmpty ? "Cadeia \(savedFXChains.count + 1)" : clean
        let preset = SayrFXChainPreset(
            name: title,
            fxRack: fxRack,
            fxPhase8: fxPhase8,
            auv3Slots: auv3Host.exportSlotStates()
        )
        savedFXChains.insert(preset, at: 0)
        if savedFXChains.count > 24 { savedFXChains.removeLast() }
        whisper("Cadeia de FX salva: \(title)")
    }

    public func applyFXChain(_ preset: SayrFXChainPreset) {
        fxRack = preset.fxRack
        fxPhase8 = preset.fxPhase8
        syncFXRack()
        if !preset.auv3Slots.isEmpty {
            auv3Host.restoreSlotStates(preset.auv3Slots) { [weak self] _ in
                guard let self else { return }
                self.audio.setInsertAudioUnitsByBus(self.auv3Host.activeAudioUnitsByBus())
            }
        }
        whisper("Cadeia de FX aplicada: \(preset.name)")
    }

    public func captureRetroactiveLastMinute(seconds: TimeInterval = 60.0) {
        let result = retroactiveBuffer.captureLast(
            seconds: seconds,
            rootQ: rootQ,
            bpm: bpm,
            cycleSteps: max(4, activeIqaBeats.count)
        )
        guard !result.motifSteps.isEmpty else {
            whisper("Buffer retroativo vazio nos últimos \(Int(seconds))s — toque algumas notas primeiro")
            return
        }
        motifSteps = result.motifSteps
        if !looper.tracks.isEmpty {
            let idx = looper.tracks.firstIndex(where: { $0.isArmed }) ?? 0
            looper.tracks[idx].events = result.looperEvents
        }
        whisper("Captura retroativa: \(result.motifSteps.count) notas enviadas ao Motivo e Looper")
    }

    public func applyStage2DPosition(_ pos: Stage2DPosition) {
        if let idx = stage2DPositions.firstIndex(where: { $0.id == pos.id }) {
            stage2DPositions[idx] = pos
        }
        if pos.id == "oud" {
            fxPhase8.stageAzimuth = pos.azimuth
            fxPhase8.stageDistance = pos.distance
            syncFXRack()
        }
    }

    public func evaluateCurrentOrnamentFromMelograph() {
        let recent = Array(pitchHistory.suffix(48))
        let targetQ = playbackBaseOctaveQ() + rootQ + (activeEntity.steps24.dropFirst().first ?? 3)
        let res = OrnamentLabEngine.evaluate(ornament: selectedOrnamentKind, samples: recent, targetQuarterTone: targetQ)
        lastOrnamentResult = res
        whisper("\(res.ornament.rawValue): \(res.accuracyPct)% — \(res.verdict)")
    }

    public func triggerTakhtCompanionCheck() {
        guard takhtCompanionEnabled else { return }
        takhtCompanion.enabled = true
        let ghammaz = activeEntity.ghammazQ >= 0 ? activeEntity.ghammazQ : 14
        if let resp = takhtCompanion.evaluatePause(steps24: activeEntity.steps24, rootQ: rootQ, ghammazQ: ghammaz) {
            whisper("Takht Companion: \(resp.description)")
            for (i, q) in resp.tarjamaNotesQ.enumerated() {
                scheduleAudioWork(after: Double(i) * 0.19) { [weak self] in
                    self?.playNote(quarterTone: q, velocity: 0.62, recordToMotif: false)
                }
            }
        }
    }

    public func triggerBendir(velocity: Double = 0.88) {
        lastDrumHitAt = Date().timeIntervalSinceReferenceDate
        lastDrumHitKind = .dum
        audio.triggerBendir(velocity: velocity)
    }

    public func triggerDarbukaSlap(velocity: Double = 0.90) {
        lastDrumHitAt = Date().timeIntervalSinceReferenceDate
        lastDrumHitKind = .tak
        audio.triggerDarbukaSlap(velocity: velocity)
    }

    public func triggerDaf(velocity: Double = 0.85) {
        lastDrumHitAt = Date().timeIntervalSinceReferenceDate
        lastDrumHitKind = .ka
        audio.triggerDaf(velocity: velocity)
    }

    public func setSoundBodyAtmosphere(_ atm: SoundBodyAtmosphere) {
        soundBodyAtmosphere = atm
        whisper("Atmosfera do Corpo: \(atm.rawValue)")
    }

    public func setRegionalIntonationSchool(_ school: RegionalIntonationSchool) {
        regionalIntonationSchool = school
        realtimeMaqamDetector.school = school
        realtimeMaqamMatches = realtimeMaqamDetector.topMatches(catalog: allMaqamat, rootQ: rootQ, limit: 3)
        whisper("Escola de Entonação: \(school.rawValue)")
    }

    public func resetRealtimeMaqamDetector() {
        realtimeMaqamDetector.reset()
        realtimeMaqamMatches = []
        whisper("Detector de Maqam reiniciado")
    }

    public func currentIntiqalBridges() -> [IntiqalBridge] {
        IntiqalModulationGraph.bridges(from: currentMaqam, rootQ: rootQ, catalog: allMaqamat, limit: 5)
    }

    public func playIntiqalBridge(_ bridge: IntiqalBridge) {
        previewTask?.cancel()
        whisper("Ponte Intiqal → \(bridge.targetName) (\(bridge.pivotLabel))")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, q) in bridge.bridgeSequenceQ.enumerated() {
                if Task.isCancelled { return }
                self.playNote(quarterTone: q, velocity: idx == 2 ? 0.94 : 0.78, recordToMotif: false)
                try? await Task.sleep(nanoseconds: 240_000_000)
            }
        }
    }

    public func startProEarDrill(category: EarDrillCategory) {
        proEarFeedback = nil
        _ = proEarTrainer.nextQuestion(category: category, rootQ: rootQ)
        replayProEarDrill()
    }

    public func replayProEarDrill() {
        guard let q = proEarTrainer.currentQuestion else { return }
        previewTask?.cancel()
        if q.category == .iqa, let targetIqa = q.iqaId,
           let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == targetIqa }) {
            previewTask = Task { @MainActor [weak self] in
                guard let self else { return }
                for beat in pat.beats {
                    if Task.isCancelled { return }
                    if beat != .rest { self.audio.triggerDrum(beat, velocity: 0.88) }
                    try? await Task.sleep(nanoseconds: 240_000_000)
                }
            }
            return
        }
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, noteQ) in q.notesQ.enumerated() {
                if Task.isCancelled { return }
                let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(noteQ), rootQ: self.rootQ, temperament: self.temperament, a4Hz: self.a4Hz)
                let shiftedHz = (idx == 1 && abs(q.centsShift) > 0.1) ? baseHz * pow(2.0, q.centsShift / 1200.0) : baseHz
                self.audio.playPluck(frequencyHz: shiftedHz, velocity: 0.86)
                try? await Task.sleep(nanoseconds: q.category == .fineCents ? 460_000_000 : 240_000_000)
            }
        }
    }

    public func answerProEarDrill(optionIndex: Int) {
        guard let q = proEarTrainer.currentQuestion else { return }
        let ok = proEarTrainer.submitAnswer(optionIndex: optionIndex)
        let ans = q.options[min(q.correctIndex, max(0, q.options.count - 1))]
        proEarFeedback = ok ? "Correto! \(ans) · Sequência: \(proEarTrainer.streak)" : "Quase — era \(ans)."
    }

    public func exportIqaSmfMidiPanel() {
        let data = IqaMidiExporter.exportStandardMidiFile(
            name: "Sayr Iqa - \(currentIqa.name)",
            beats: activeIqaBeats,
            bpm: bpm,
            swingAmount: iqaSwingAmount,
            cycles: 4,
            includeRiqq: iqaPolyrhythmLayer > 0
        )
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-iqa-\(currentIqa.id)-\(bpm)bpm.mid"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            writeFileWithFeedback(data, to: url, successMessage: "MIDI Padrão SMF (.mid) salvo: \(url.lastPathComponent)")
        }
    }

    public func exportArrangerIqaMidiPanel() {
        let data = IqaMidiExporter.exportArrangerStandardMidiFile(
            arranger: iqaArranger,
            catalog: MicrotonalTheory.iqaPatterns,
            baseBpm: bpm,
            swingAmount: iqaSwingAmount,
            includeRiqq: iqaPolyrhythmLayer > 0
        )
        let panel = NSSavePanel()
        panel.title = "Exportar Arranjo Multi-Seção Iqa' (.mid)"
        panel.nameFieldStringValue = "sayr-arranjo-\(iqaId)-\(bpm)bpm.mid"
        panel.allowedContentTypes = [.midi]
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Arranjo SMF (.mid) salvo: \(url.lastPathComponent)")
        }
    }

    public func exportSayrProjectPanel() {
        let stringBindings = Dictionary(uniqueKeysWithValues: microLabCustomQwertyBindings.map { (String($0.key), $0.value) })
        let doc = SayrProjectDocument(
            schemaVersion: "sayrproj/2.2",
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
            looperTracks: looper.tracks,
            fxPhase8: fxPhase8,
            externalAUv3Slots: auv3Host.exportSlotStates(),
            microRealism: microRealism,
            micPreamp: micPreamp
        )
        guard let data = try? SayrProjectCodec.encode(doc) else {
            whisper("Falha ao serializar projeto .sayrproj")
            return
        }
        let panel = NSSavePanel()
        panel.title = "Salvar Projeto Unificado (.sayrproj v2.2)"
        panel.nameFieldStringValue = "sayr-\(maqamId)-\(iqaId).sayrproj"
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url, options: .atomic)
            whisper("Projeto .sayrproj v2.2 salvo: \(url.lastPathComponent)")
        }
    }

    public func importSayrProjectPanel() {
        let panel = NSOpenPanel()
        panel.title = "Abrir Projeto Unificado (.sayrproj)"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url,
           let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? Int, size <= 10_485_760,
           let data = try? Data(contentsOf: url),
           let doc = try? SayrProjectCodec.decode(data) {
            maqamId = doc.maqamId
            rootQ = doc.rootQuarterTone
            a4Hz = doc.a4Hz
            if let t = TemperamentProfile(rawValue: doc.temperament) { temperament = t }
            if let tm = AcousticTimbre(rawValue: doc.timbre) { acousticTimbre = tm }
            customEdoDivisions = doc.customEDO
            if !doc.customCentsTable.isEmpty {
                customCentsTable = doc.customCentsTable
                useCustomCentsMode = true
            }
            iqaId = doc.iqaId
            bpm = doc.bpm
            iqaSwingAmount = doc.swingAmount
            fxRack = doc.fxRack
            fxPhase8 = doc.fxPhase8
            microRealism = doc.microRealism
            micPreamp = doc.micPreamp
            if let atm = SoundBodyAtmosphere(rawValue: doc.atmosphere) { soundBodyAtmosphere = atm }
            if let sw = IqaCulturalSwingPreset(rawValue: doc.culturalSwingRaw) { iqaCulturalSwing = sw }
            if let qp = MicroLabQwertyProfile(rawValue: doc.qwertyProfileRaw) { microLabQwertyProfile = qp }
            if !doc.customQwertyBindings.isEmpty {
                var parsed: [Int: String] = [:]
                for (k, v) in doc.customQwertyBindings {
                    if let ik = Int(k) { parsed[ik] = v }
                }
                microLabCustomQwertyBindings = parsed
            }
            if !doc.looperTracks.isEmpty {
                looper.tracks = doc.looperTracks
            }
            iqaArranger = doc.arranger
            syncAcousticModel()
            syncFXRack()
            syncDrone()
            if !doc.externalAUv3Slots.isEmpty {
                auv3Host.restoreSlotStates(doc.externalAUv3Slots) { [weak self] _ in
                    guard let self else { return }
                    self.audio.setInsertAudioUnitsByBus(self.auv3Host.activeAudioUnitsByBus())
                }
            }
            whisper("Projeto .sayrproj carregado: \(doc.title)")
        }
    }

    public func toggleMicroLabSustain() {
        setMicroLabSustain(!microLabSustainEnabled)
    }

    public func setMicroLabQwertyProfile(_ profile: MicroLabQwertyProfile) {
        microLabQwertyProfile = profile
        UserDefaults.standard.set(profile.rawValue, forKey: microLabQwertyProfileKey)
        whisper("Layout QWERTY: \(profile.shortLabel)")
    }

    public func setCustomQwertyBinding(step: Int, key: String) {
        let clean = key.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard let ch = clean.first else { return }
        let keyStr = String(ch)
        // Remove any previous step bound to the same physical key
        for (existingStep, existingKey) in microLabCustomQwertyBindings where existingKey == keyStr {
            microLabCustomQwertyBindings.removeValue(forKey: existingStep)
        }
        microLabCustomQwertyBindings[step] = keyStr
        if microLabQwertyProfile != .custom {
            microLabQwertyProfile = .custom
            UserDefaults.standard.set(MicroLabQwertyProfile.custom.rawValue, forKey: microLabQwertyProfileKey)
        }
        persistMicroLabQwertyCustomBindings()
        whisper("Tecla '\(keyStr.uppercased())' atribuída ao passo \(step + 1)")
    }

    public func clearCustomQwertyBinding(step: Int) {
        microLabCustomQwertyBindings.removeValue(forKey: step)
        persistMicroLabQwertyCustomBindings()
    }

    public func clonePresetToCustomQwertyBindings(_ map: [Int: String]) {
        microLabCustomQwertyBindings = map
        microLabQwertyProfile = .custom
        UserDefaults.standard.set(MicroLabQwertyProfile.custom.rawValue, forKey: microLabQwertyProfileKey)
        persistMicroLabQwertyCustomBindings()
        whisper("Preset clonado para mapa personalizado (\(map.count) teclas)")
    }

    public func resetCustomQwertyBindings() {
        microLabCustomQwertyBindings.removeAll()
        persistMicroLabQwertyCustomBindings()
        whisper("Mapa QWERTY personalizado restaurado")
    }

    func persistMicroLabQwertyCustomBindings() {
        var encoded: [String: String] = [:]
        for (k, v) in microLabCustomQwertyBindings {
            encoded[String(k)] = v
        }
        if let data = try? JSONEncoder().encode(encoded) {
            UserDefaults.standard.set(data, forKey: microLabQwertyCustomKey)
        }
    }

    func loadMicroLabQwertyCustomBindings() {
        if let raw = UserDefaults.standard.string(forKey: microLabQwertyProfileKey),
           let prof = MicroLabQwertyProfile(rawValue: raw) {
            microLabQwertyProfile = prof
        }
        if let data = UserDefaults.standard.data(forKey: microLabQwertyCustomKey),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            var map: [Int: String] = [:]
            for (k, v) in decoded {
                if let idx = Int(k), !v.isEmpty { map[idx] = v }
            }
            microLabCustomQwertyBindings = map
        }
    }

    public func applyMicroLabListenSeeLesson(_ lesson: MicroLabListenSeeLesson) {
        if let temp = TemperamentProfile(rawValue: lesson.temperamentRaw) {
            selectTemperament(temp)
        }
        rootQ = (lesson.rootPc * 2) % 24
        if let edo = lesson.edo {
            customEdoDivisions = edo
        }
        syncDrone()
        previewTask?.cancel()
        let midis = lesson.demoMidis
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for (idx, m) in midis.enumerated() {
                if Task.isCancelled { return }
                let q = (m - 60) * 2 + 120
                self.playNote(quarterTone: q, velocity: idx == 0 ? 0.90 : 0.80, recordToMotif: false)
                try? await Task.sleep(nanoseconds: 240_000_000)
            }
        }
        whisper("Lição Ouvir & Ver: \(lesson.title)")
    }

    // MARK: - v35.0 Paridade & Incrementos Nativos macOS

    public func openIqaStudioFromOverlay() {
        enterPortal(.iqa)
        whisper("Iqa' Studio aberto · \(currentIqa.name) · \(bpm) BPM")
    }

    public func playZahfaSlideDrill() {
        let baseQ = playbackBaseOctaveQ() + rootQ
        let steps = activeEntity.steps24
        let targetOffset = steps.first(where: { $0 % 2 != 0 }) ?? (steps.count > 2 ? steps[2] : 3)
        let startQ = baseQ + max(0, targetOffset - 1)
        let endQ = baseQ + targetOffset
        playNote(quarterTone: startQ, velocity: 0.78, recordToMotif: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { [weak self] in
            self?.playNote(quarterTone: endQ, velocity: 0.92, recordToMotif: false)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { [weak self] in
            self?.playNote(quarterTone: baseQ, velocity: 0.84, recordToMotif: false)
        }
        whisper("Exercício Zahfa: deslizamento microtonal → grau característico")
    }

    public func playRecordedRiff() {
        guard !riffRecorderNotes.isEmpty else {
            whisper("Nenhum riff gravado ainda — ative Gravar Riff e toque no braço")
            return
        }
        let stepSec = 60.0 / Double(max(40, bpm)) * 0.5
        for (i, note) in riffRecorderNotes.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * stepSec) { [weak self] in
                guard let self else { return }
                self.playNote(quarterTone: self.playbackBaseOctaveQ() + self.rootQ + note.offsetQ, velocity: note.velocity, recordToMotif: false)
            }
        }
        whisper("Reproduzindo riff gravado (\(riffRecorderNotes.count) notas)")
    }

    public func clearRecordedRiff() {
        riffRecorderNotes.removeAll()
        whisper("Riff gravado limpo")
    }

    public func importDroppedTuningFile(url: URL) {
        let ext = url.pathExtension.lowercased()
        guard ext == "scl" || ext == "tun" else {
            whisper("Formato não suportado: arraste arquivos .scl (Scala) ou .tun (AnaMark)")
            return
        }
        guard let raw = Self.readBoundedString(from: url, maxBytes: 512 * 1024) else {
            whisper("Não foi possível ler o arquivo de afinação")
            return
        }
        let name = url.deletingPathExtension().lastPathComponent
        if ext == "scl" {
            applyImportedScala(raw: raw, filename: name)
            enterPortal(.microlab)
            return
        }
        var cents: [Double] = []
        for lineRaw in raw.components(separatedBy: .newlines) {
            let line = lineRaw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("note ") && line.contains("=") {
                let rhs = line.components(separatedBy: "=").last?.trimmingCharacters(in: .whitespaces) ?? ""
                if let c = Double(rhs), c.isFinite, c >= 0.0, c <= 12000.0 { cents.append(c) }
            }
        }
        guard !cents.isEmpty else {
            whisper("Nenhuma altura válida encontrada em \(url.lastPathComponent)")
            return
        }
        var steps: [Int] = [0]
        for c in cents.prefix(24) {
            let q = ((Int((c / 50.0).rounded()) % 24) + 24) % 24
            if q > 0 && !steps.contains(q) { steps.append(q) }
        }
        steps.sort()
        let custom = MaqamDefinition(
            id: "custom_scala",
            name: "TUN: \(name)",
            arabicName: "سلم",
            ajnas: "\(steps.count) graus (.tun)",
            character: "Importado via Drag & Drop (.tun)",
            steps24: steps,
            emphasisSteps: Set(steps.filter { $0 % 2 != 0 })
        )
        customScalaMaqam = custom
        maqamId = custom.id
        customCentsTable = [0.0] + cents
        enterPortal(.microlab)
        whisper("Afinação .tun carregada: \(name) (\(steps.count) graus)")
    }

    public func makeDraggableIqaMidiURL() -> URL? {
        let data = IqaMidiExporter.exportStandardMidiFile(
            name: "Sayr Iqa - \(currentIqa.name)",
            beats: activeIqaBeats,
            bpm: bpm,
            swingAmount: iqaSwingAmount,
            cycles: 4,
            includeRiqq: iqaPolyrhythmLayer > 0
        )
        let safeName = Self.safeFilenameSlug(currentIqa.id, fallback: "iqa")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Sayr_\(safeName)_\(bpm)bpm.mid")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public func makeDraggableRiffMidiURL() -> URL? {
        guard !riffRecorderNotes.isEmpty else { return nil }
        let data = MotifExporter.exportMIDI(
            steps: riffRecorderNotes,
            rootQ: rootQ,
            bpm: bpm,
            temperament: temperament,
            title: "Sayr Riff - \(currentMaqam.name)"
        )
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Sayr_Riff_\(bpm)bpm.mid")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    public func syncSharedPresetVault() {
        let fm = FileManager.default
        guard let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }
        let dir = appSupport.appendingPathComponent("SayrStudio", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let vaultURL = dir.appendingPathComponent("SharedVault.json")
        struct SharedVaultSnapshot: Codable {
            let updatedAt: Double
            let maqamId: String
            let rootQ: Int
            let bpm: Int
            let a4Hz: Double
            let iqaId: String
            let percussionKitId: String
            let drumLabCoupled: Bool
            let temperamentId: String
        }
        let snap = SharedVaultSnapshot(
            updatedAt: Date().timeIntervalSince1970,
            maqamId: maqamId,
            rootQ: rootQ,
            bpm: bpm,
            a4Hz: a4Hz,
            iqaId: iqaId,
            percussionKitId: percussionKit.rawValue,
            drumLabCoupled: drumLabCoupled,
            temperamentId: temperament.rawValue
        )
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: vaultURL, options: .atomic)
            whisper("Preset Vault sincronizado (Standalone ↔ AUv3)")
        }
    }

    public func setIqaDrumMixMode(_ mode: IqaDrumMixMode) {
        iqaDrumMixMode = mode
        drumLabCoupled = (mode == .both || mode == .drumLabOnly)
        persistPrefs()
    }

    // MARK: - Cancelamento Atômico de Ornamentos & Arpejos

    public func scheduleAudioWork(after delay: TimeInterval, _ action: @escaping () -> Void) {
        let item = DispatchWorkItem(block: action)
        pendingAudioWorkItems.append(item)
        if pendingAudioWorkItems.count > 64 {
            pendingAudioWorkItems.removeFirst(pendingAudioWorkItems.count - 64)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.0, delay), execute: item)
    }

    public func cancelPendingAudioWork() {
        for item in pendingAudioWorkItems { item.cancel() }
        pendingAudioWorkItems.removeAll()
    }

    // MARK: - Undo / Redo Melódico (Oud, FretLab, MicroLab, Melograph)

    func currentMelodicSnapshot() -> MelodicEditSnapshot {
        MelodicEditSnapshot(
            maqamId: maqamId,
            rootQ: rootQ,
            temperament: temperament,
            oudTuningId: oudTuningId,
            fretTuningId: guitarTuningId,
            customCentsTable: customCentsTable,
            iqaId: iqaId,
            bpm: bpm
        )
    }

    public func pushMelodicUndoSnapshot() {
        let snap = currentMelodicSnapshot()
        if melodicUndoStack.last == snap { return }
        melodicUndoStack.append(snap)
        if melodicUndoStack.count > 40 { melodicUndoStack.removeFirst() }
        melodicRedoStack.removeAll()
        canUndoMelodic = !melodicUndoStack.isEmpty
        canRedoMelodic = false
    }

    public func undoMelodicEdit() {
        guard let prev = melodicUndoStack.popLast() else { return }
        melodicRedoStack.append(currentMelodicSnapshot())
        applyMelodicSnapshot(prev)
        canUndoMelodic = !melodicUndoStack.isEmpty
        canRedoMelodic = !melodicRedoStack.isEmpty
        whisper("Alteração desfeita")
    }

    public func redoMelodicEdit() {
        guard let next = melodicRedoStack.popLast() else { return }
        melodicUndoStack.append(currentMelodicSnapshot())
        applyMelodicSnapshot(next)
        canUndoMelodic = !melodicUndoStack.isEmpty
        canRedoMelodic = !melodicRedoStack.isEmpty
        whisper("Alteração refeita")
    }

    func applyMelodicSnapshot(_ snap: MelodicEditSnapshot) {
        maqamId = snap.maqamId
        rootQ = snap.rootQ
        temperament = snap.temperament
        oudTuningId = snap.oudTuningId
        guitarTuningId = snap.fretTuningId
        customCentsTable = snap.customCentsTable
        iqaId = snap.iqaId
        bpm = snap.bpm
        persistPrefs()
    }

    // MARK: - Safe File I/O with User Feedback

    @discardableResult
    public func writeFileWithFeedback(_ data: Data, to url: URL, successMessage: String) -> Bool {
        do {
            try data.write(to: url, options: .atomic)
            whisper(successMessage)
            return true
        } catch {
            whisper("Erro ao salvar \(url.lastPathComponent): \(error.localizedDescription)")
            return false
        }
    }

    @discardableResult
    public func writeTextWithFeedback(_ text: String, to url: URL, successMessage: String) -> Bool {
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            whisper(successMessage)
            return true
        } catch {
            whisper("Erro ao salvar \(url.lastPathComponent): \(error.localizedDescription)")
            return false
        }
    }

    // MARK: - Taqsim Arc Coach Session Control

    public func startTaqsimSession(duration: TaqsimDurationPreset) {
        let bp = TaqsimArcBlueprint.build(for: activeEntity, maqamId: maqamId, rootQ: rootQ, catalog: allMaqamat)
        let session = TaqsimArcSession(blueprint: bp, durationPreset: duration)
        taqsimSession = session
        taqsimSnapshot = session.start()
        whisper("Taqsim Arc iniciado em \(bp.entityName) (\(duration.label))")
    }

    public func selectTaqsimAct(_ act: TaqsimActID) {
        guard let session = taqsimSession else { return }
        taqsimSnapshot = session.setAct(act)
    }

    public func advanceTaqsimAct() {
        guard let session = taqsimSession else { return }
        taqsimSnapshot = session.nextAct()
    }

    public func finishTaqsimSession() {
        guard let session = taqsimSession else { return }
        taqsimSnapshot = session.finish()
        if let snap = taqsimSnapshot {
            whisper("Taqsim concluído · Precisão \(snap.accuracyPct)% (±\(String(format: "%.1f", snap.meanAbsCents))¢)")
        }
    }

    public func applyTaqsimModulation(maqamId targetId: String, name: String) {
        pushMelodicUndoSnapshot()
        entityMode = .maqam
        let cleanId = targetId.replacingOccurrences(of: "maqam_", with: "")
        if allMaqamat.contains(where: { $0.id == targetId }) {
            maqamId = targetId
        } else if allMaqamat.contains(where: { $0.id == cleanId }) {
            maqamId = cleanId
        }
        if let session = taqsimSession {
            taqsimSnapshot = session.recordModulation(name: name)
        }
        whisper("Intiqal aplicado: \(name)")
    }

    // MARK: - SayrSync Local Bonjour Session & Transport Bridge

    public func toggleSayrSync() {
        sayrSyncEnabled.toggle()
        if sayrSyncEnabled {
            syncBridge.onPeerCountChanged = { [weak self] count in
                Task { @MainActor in
                    self?.sayrSyncPeers = count
                }
            }
            syncBridge.onRemoteSync = { [weak self] payload in
                Task { @MainActor in
                    guard let self, self.sayrSyncEnabled else { return }
                    if self.bpm != payload.bpm { self.bpm = max(40, min(240, payload.bpm)) }
                    if self.rootQ != payload.rootQ { self.rootQ = payload.rootQ }
                    if self.allMaqamat.contains(where: { $0.id == payload.maqamId }) && self.maqamId != payload.maqamId {
                        self.maqamId = payload.maqamId
                    }
                    if MicrotonalTheory.iqaPatterns.contains(where: { $0.id == payload.iqaId }) && self.iqaId != payload.iqaId {
                        self.iqaId = payload.iqaId
                    }
                }
            }
            syncBridge.start()
            broadcastSayrSync()
            whisper("SayrSync LAN ativo (Bonjour _sayrsync._udp)")
        } else {
            syncBridge.stop()
            sayrSyncPeers = 0
            whisper("SayrSync LAN pausado")
        }
    }

    public func broadcastSayrSync() {
        guard sayrSyncEnabled else { return }
        let payload = SayrSyncPayload(
            senderId: syncBridge.peerId,
            bpm: bpm,
            maqamId: maqamId,
            rootQ: rootQ,
            iqaId: iqaId,
            transportPlaying: transportRunning
        )
        syncBridge.broadcast(payload)
    }

    // MARK: - FretLab Modal Etude Generator (Voice-Leading / CAGED / 3NPS)

    public func playFretLabEtude() {
        let entity = activeEntity
        let intervals = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10, 14, 18, 21] : entity.orderedIntervalsQ
        let baseQ = 96 + rootQ // C3 + tônica
        // Estudo idiomático de 8 notas em terças e condução de voz ascendente/descendente
        var seq: [Int] = []
        for idx in 0..<min(4, intervals.count) {
            seq.append(baseQ + intervals[idx])
            let thirdIdx = (idx + 2) % intervals.count
            seq.append(baseQ + intervals[thirdIdx])
        }
        seq.append(baseQ + 24)
        seq.append(baseQ)

        audio.updateAcousticModel(timbre: .guitar, rishaPosition: 0.56, roomAmbience: roomAmbience, irMix: 0.45)
        let stepDelay = 60.0 / Double(max(60, bpm)) * 0.5
        for (i, q) in seq.enumerated() {
            let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.audio.playPluck(frequencyHz: hz, velocity: (i == 0 || i == seq.count - 1) ? 0.90 : 0.78)
                self.lastPlayedLabel = MicrotonalTheory.noteLabel(forQuarterTone: q)
                self.lastPlayedHz = hz
            }
            pendingAudioWorkItems.append(work)
            DispatchQueue.main.asyncAfter(deadline: .now() + stepDelay * Double(i), execute: work)
        }
        whisper("Estudo FretLab em \(entity.title) (\(seq.count) notas · \(bpm) BPM)")
    }

}
