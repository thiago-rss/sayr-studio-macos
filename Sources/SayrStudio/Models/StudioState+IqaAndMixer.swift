import Foundation
import SwiftUI
import AppKit
import CoreAudio
import UniformTypeIdentifiers

extension StudioState {
    // MARK: - Iqa' (Asl vs Muzakhraf + A->B Sequencer + Per-Piece Mixer)

    public func selectIqa(_ id: String) {
        iqaId = id
        iqaActiveSlotB = false
        if let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == id }) {
            activeIqaBeats = iqaOrnamented ? ornamentedBeats(from: pat.beats) : pat.beats
            currentIqaStep = 0
        }
        persistPrefs()
    }

    public func toggleIqaOrnamented() {
        iqaOrnamented.toggle()
        let base = (iqaSequencerAB && iqaActiveSlotB) ? secondaryIqa.beats : currentIqa.beats
        activeIqaBeats = iqaOrnamented ? ornamentedBeats(from: base) : base
        whisper(iqaOrnamented ? "Variação: Ornamentado" : "Variação: Base")
    }

    func ornamentedBeats(from base: [IqaBeatKind]) -> [IqaBeatKind] {
        var out = base
        for i in 0..<out.count {
            if out[i] == .rest {
                if i % 2 == 1 {
                    out[i] = .ka
                } else if i > 0 && out[i - 1] == .dum {
                    out[i] = .ka
                }
            }
        }
        return out
    }

    public func cycleIqaBeat(at index: Int) {
        guard index >= 0 && index < activeIqaBeats.count else { return }
        activeIqaBeats[index] = activeIqaBeats[index].next
        if activeIqaBeats[index] != .rest {
            lastDrumHitAt = Date().timeIntervalSinceReferenceDate
            lastDrumHitKind = activeIqaBeats[index]
            audio.triggerDrum(activeIqaBeats[index])
            ensemble.captureIncomingDrum(kind: activeIqaBeats[index], velocity: 0.90, state: self)
        }
    }

    public func resetIqaPattern() {
        iqaOrnamented = false
        iqaActiveSlotB = false
        activeIqaBeats = currentIqa.beats
        whisper("Padrão \(currentIqa.name) restaurado (Base)")
    }

    public func whisper(_ message: String) {
        whisperTask?.cancel()
        whisperMessage = message
        whisperTask = Task {
            try? await Task.sleep(nanoseconds: 2_300_000_000)
            if !Task.isCancelled {
                whisperMessage = nil
            }
        }
    }

    /// Lista os timbres permitidos conforme a hierarquia funcional de cada estúdio:
    /// - Oud: apenas Oud
    /// - FretLab: violões e guitarras no topo, seguidos por cordas trastejadas
    /// - BassLab: baixos elétricos, fretless e acústicos
    /// - MicroLab: teclas no topo, seguidas por referências acústicas secundárias
    /// - Demais (Melograph, Iqa', Ensemble): catálogo completo
    public func allowedTimbres(for portal: PortalKind) -> [AcousticTimbre] {
        switch portal {
        case .oud: return AcousticTimbre.oudTimbres
        case .fretlab: return AcousticTimbre.fretLabTimbres
        case .basslab: return AcousticTimbre.bassLabTimbres
        case .microlab: return AcousticTimbre.microLabTimbres
        case .melograph, .iqa, .takht: return AcousticTimbre.allCases
        }
    }

    /// Família primária de timbres ao entrar em cada estúdio (garante que MicroLab abra em Teclas, BassLab em Baixo, FretLab em Violão/Guitarra, Oud em Oud).
    public func primaryTimbres(for portal: PortalKind) -> [AcousticTimbre] {
        switch portal {
        case .microlab: return AcousticTimbre.microLabPrimaryTimbres
        default: return allowedTimbres(for: portal)
        }
    }

    public var allowedTimbresForCurrentPortal: [AcousticTimbre] {
        guard !inSanctuary else { return AcousticTimbre.allCases }
        return allowedTimbres(for: activePortal)
    }

    public func coerceTimbreForActivePortal(silent: Bool = false) {
        guard !inSanctuary else { return }
        let primary = primaryTimbres(for: activePortal)
        if !primary.contains(acousticTimbre), let fallback = primary.first {
            acousticTimbre = fallback
            syncAcousticModel()
            if !silent {
                whisper("Timbre ajustado para \(fallback.shortName)")
            }
        }
    }

    public func setOudClarityMode(_ mode: OudClarityMode) {
        oudClarityMode = mode
        switch mode {
        case .free:
            entityMode = .free
        case .position:
            if entityMode == .free { entityMode = .maqam }
            if oudPositionMode == .fullNeck { oudPositionMode = .firstPos }
        case .firstOctave:
            if entityMode == .free { entityMode = .maqam }
        case .fullNeck:
            if entityMode == .free { entityMode = .maqam }
            oudPositionMode = .fullNeck
        }
        persistPrefs()
    }

    public func setOudPositionMode(_ pos: OudPositionMode) {
        oudPositionMode = pos
        if entityMode == .free { entityMode = .maqam }
        oudClarityMode = (pos == .fullNeck) ? .fullNeck : .position
        persistPrefs()
        whisper("Oud · \(pos.shortTitle)")
    }

    public func toggleOudMasterGuides() {
        if showNeckGuides {
            showNeckGuides = false
        } else {
            showNeckGuides = true
            if !showOudToneGuides && !showOudSemitoneGuides && !showOudQuarterToneGuides {
                showOudToneGuides = true
                showOudSemitoneGuides = true
            }
        }
        persistPrefs()
    }

    public func toggleOudGuideKind(_ kind: String) {
        switch kind {
        case "tone":
            if !showNeckGuides {
                showNeckGuides = true
                showOudToneGuides = true
            } else {
                showOudToneGuides.toggle()
            }
        case "semitone":
            if !showNeckGuides {
                showNeckGuides = true
                showOudSemitoneGuides = true
            } else {
                showOudSemitoneGuides.toggle()
            }
        case "quarter":
            if !showNeckGuides {
                showNeckGuides = true
                showOudQuarterToneGuides = true
            } else {
                showOudQuarterToneGuides.toggle()
            }
        default:
            break
        }
        if !showOudToneGuides && !showOudSemitoneGuides && !showOudQuarterToneGuides {
            showNeckGuides = false
        }
        persistPrefs()
    }

    public func playOudPositionSequence(_ pos: OudPositionMode) {
        let entity = activeEntity
        guard entity.mode != .free, !entity.steps24.isEmpty else {
            whisper("Selecione um Maqam ou Escala para tocar a posição")
            return
        }
        let range = pos.rangeQ(boxAnchorQ: oudBoxAnchorQ)
        let tuning = currentOudTuning
        let scaleSet = Set(entity.steps24)
        var found: [(course: Int, stepQ: Int, absQ: Int)] = []
        for c in (0..<tuning.openQuarterTones.count).reversed() {
            let openQ = tuning.openQuarterTones[c]
            for q in range {
                let absQ = openQ + q
                let relQ = ((absQ - rootQ) % 24 + 24) % 24
                if scaleSet.contains(relQ) {
                    found.append((c, q, absQ))
                }
            }
        }
        var seenPitch = Set<Int>()
        let ordered = found.sorted { $0.absQ == $1.absQ ? $0.stepQ < $1.stepQ : $0.absQ < $1.absQ }.filter { item in
            if seenPitch.contains(item.absQ) { return false }
            seenPitch.insert(item.absQ)
            return true
        }
        guard !ordered.isEmpty else { return }
        previewTask?.cancel()
        whisper("Tocando \(pos.shortTitle) (\(ordered.count) notas)")
        previewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for item in ordered {
                if Task.isCancelled { return }
                self.triggerOudPluck(courseIndex: item.course, stepQ: item.stepQ, quarterTone: item.absQ, velocity: 0.84)
                try? await Task.sleep(nanoseconds: 210_000_000)
            }
        }
    }

    public func setFretDisplayClarityMode(_ mode: FretDisplayClarityMode) {
        fretDisplayClarityMode = mode
        switch mode {
        case .free:
            entityMode = .free
        case .position, .firstOctave, .fullNeck:
            if entityMode == .free { entityMode = .maqam }
        }
        persistPrefs()
    }

    public func shiftFretWindow(delta: Int) {
        let maxStart = max(0, fretCount - fretWindowSpan)
        fretWindowStart = max(0, min(maxStart, fretWindowStart + delta))
        if fretDisplayClarityMode != .position {
            fretDisplayClarityMode = .position
        }
        if entityMode == .free { entityMode = .maqam }
        persistPrefs()
    }

    public func applyFretPositionFilter(_ filter: Int) {
        fretPositionFilter = filter
        switch filter {
        case 1: fretWindowStart = 0; fretWindowSpan = 4; fretDisplayClarityMode = .position
        case 2: fretWindowStart = 4; fretWindowSpan = 4; fretDisplayClarityMode = .position
        case 3: fretWindowStart = 7; fretWindowSpan = 4; fretDisplayClarityMode = .position
        case 4: fretWindowStart = 10; fretWindowSpan = 5; fretDisplayClarityMode = .position
        case 5: fretWindowStart = 14; fretWindowSpan = 5; fretDisplayClarityMode = .position
        case 6: fretWindowStart = 19; fretWindowSpan = 5; fretDisplayClarityMode = .position
        default: fretDisplayClarityMode = .fullNeck
        }
        if entityMode == .free && filter != 0 { entityMode = .maqam }
        persistPrefs()
    }

    public func isInstrumentPortal(_ portal: PortalKind) -> Bool {
        switch portal {
        case .oud, .fretlab, .basslab, .microlab: return true
        case .melograph, .iqa, .takht: return false
        }
    }

    public func effectiveInstrumentPortal(for portal: PortalKind? = nil) -> PortalKind {
        let target = portal ?? activePortal
        return isInstrumentPortal(target) ? target : lastInstrumentPortal
    }

    /// Oitava base em 24-TET (múltiplo exato de 24: C1=48, C2=72, C3=96, C4=120) adequada ao registro físico de cada instrumento.
    public func playbackBaseOctaveQ(for portal: PortalKind? = nil, rootQ customRootQ: Int? = nil, isChord: Bool = false) -> Int {
        let normRoot = (((customRootQ ?? rootQ) % 24) + 24) % 24
        switch effectiveInstrumentPortal(for: portal) {
        case .basslab:
            // E1–B1 (56–70, 41.2–61.7 Hz) e C2–Eb2 (72–78, 65.4–77.8 Hz)
            return normRoot >= 8 ? 48 : 72
        case .fretlab:
            // Violão/Guitarra: acordes em E2–Eb3 (72/96), escalas/melodias em C3 (96)
            return isChord ? (normRoot >= 8 ? 72 : 96) : 96
        case .microlab:
            return isChord ? max(72, microOctaveBaseQ - 24) : microOctaveBaseQ
        case .oud, .melograph, .iqa, .takht:
            // Oud: acordes em C3 (96, corrigindo 108 que era F#3) e melodias em C4 (120)
            return isChord ? 96 : 120
        }
    }

    /// Oitava base do Drone 3:2 e cordas simpáticas de acordo com a tessitura do instrumento ativo.
    public func droneBaseOctaveQ(for portal: PortalKind? = nil, rootQ customRootQ: Int? = nil) -> Int {
        let normRoot = (((customRootQ ?? rootQ) % 24) + 24) % 24
        switch effectiveInstrumentPortal(for: portal) {
        case .basslab:
            return normRoot >= 8 ? 48 : 72
        case .fretlab:
            return normRoot >= 8 ? 72 : 96
        case .microlab:
            return max(72, microOctaveBaseQ - 24)
        case .oud, .melograph, .iqa, .takht:
            return 96
        }
    }

    public var currentBassTuning: BassTuningPreset {
        BassTuningPreset.find(bassTuningId)
    }

    public func seedMissingPortalContexts() {
        for portal in [PortalKind.oud, .fretlab, .basslab, .microlab] {
            if portalContexts[portal] == nil {
                portalContexts[portal] = PortalMusicalContext.idiomaticDefault(for: portal)
            }
        }
    }

    public func captureCurrentPortalContext(for portal: PortalKind? = nil) {
        let target = portal ?? activePortal
        guard isInstrumentPortal(target) else { return }
        portalContexts[target] = PortalMusicalContext(
            entityMode: entityMode,
            maqamId: maqamId == "custom_scala" ? "rast" : maqamId,
            selectedJinsId: selectedJinsId,
            selectedScaleId: selectedScaleId,
            selectedChordId: selectedChordId,
            selectedCadenceId: selectedCadenceId,
            activeCadenceStepIndex: activeCadenceStepIndex,
            rootQ: rootQ,
            temperament: temperament,
            showIntiqalOverlay: showIntiqalOverlay,
            intiqalTargetMaqamId: intiqalTargetMaqamId
        )
    }

    public func restorePortalContext(for portal: PortalKind) {
        guard isInstrumentPortal(portal) else { return }
        seedMissingPortalContexts()
        let ctx = portalContexts[portal] ?? PortalMusicalContext.idiomaticDefault(for: portal)
        entityMode = ctx.entityMode
        if allMaqamat.contains(where: { $0.id == ctx.maqamId }) { maqamId = ctx.maqamId }
        selectedJinsId = ctx.selectedJinsId
        selectedScaleId = ctx.selectedScaleId
        selectedChordId = ctx.selectedChordId
        selectedCadenceId = ctx.selectedCadenceId
        activeCadenceStepIndex = ctx.activeCadenceStepIndex
        rootQ = max(0, min(22, ctx.rootQ))
        temperament = ctx.temperament
        showIntiqalOverlay = ctx.showIntiqalOverlay
        intiqalTargetMaqamId = ctx.intiqalTargetMaqamId
        lastInstrumentPortal = portal
    }

    public func enterPortal(_ portal: PortalKind) {
        let previous = activePortal
        if !inSanctuary && isInstrumentPortal(previous) {
            captureCurrentPortalContext(for: previous)
        }
        activePortal = portal
        inSanctuary = false
        if isInstrumentPortal(portal) {
            if previous != portal || portalContexts[portal] != nil {
                restorePortalContext(for: portal)
            }
            lastInstrumentPortal = portal
        }
        if mirrorOpen && mirrorPortal == portal {
            mirrorPortal = portal == .melograph ? .iqa : .melograph
        }
        clearChordHighlight()
        coerceTimbreForActivePortal(silent: true)
        syncDrone()
        syncSympatheticScale()
        persistPrefs()
    }

    public func showSanctuary() {
        if !inSanctuary && isInstrumentPortal(activePortal) {
            captureCurrentPortalContext(for: activePortal)
        }
        inSanctuary = true
    }

    public func launchRitual(_ ritual: MirrorRitual) {
        let previous = activePortal
        if !inSanctuary && isInstrumentPortal(previous) {
            captureCurrentPortalContext(for: previous)
        }
        activePortal = ritual.primary
        mirrorPortal = ritual.mirror
        mirrorOpen = true
        inSanctuary = false
        if isInstrumentPortal(ritual.primary) {
            restorePortalContext(for: ritual.primary)
            lastInstrumentPortal = ritual.primary
        }
        clearChordHighlight()
        coerceTimbreForActivePortal(silent: true)
        syncDrone()
        syncSympatheticScale()
        whisper("Tela dividida ativa: \(ritual.title)")
    }

    public func toggleMirror() {
        if inSanctuary { inSanctuary = false }
        mirrorOpen.toggle()
        if mirrorOpen && mirrorPortal == activePortal {
            mirrorPortal = activePortal == .melograph ? .iqa : .melograph
        }
    }

    public func playNote(quarterTone q: Int, velocity: Double = 0.85, recordToMotif: Bool = true) {
        let hz: Double
        let centsDev: Double
        if temperamentMorph.enabled {
            hz = temperamentMorph.morphedFrequencyHz(forQuarterTone: Double(q), rootQ: rootQ, a4Hz: a4Hz)
            centsDev = temperamentMorph.morphedCentsOffset(forRelativeQ: q - rootQ)
        } else {
            hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
            centsDev = temperament.centsOffset(forRelativeQ: q - rootQ)
        }
        let nowRef = Date().timeIntervalSinceReferenceDate
        let isLegato = expressiveArticulation.legatoMode && (nowRef - lastNotePlayedAt) < 0.45
        lastNotePlayedAt = nowRef
        if isLegato {
            audio.playLegatoNote(frequencyHz: hz, velocity: velocity)
        } else {
            audio.playPluck(frequencyHz: hz, velocity: velocity)
        }
        if auv3Host.externalInstrumentInfo != nil {
            auv3Host.sendMicrotonalNote(quarterTone: Double(q) + centsDev / 50.0, velocity: velocity)
        }
        if midiVirtualOutEnabled {
            let qOffset = Double(q) + centsDev / 50.0
            midi.sendMicrotonalNote(quarterTone: qOffset, velocity: velocity)
        }
        let label = MicrotonalTheory.noteLabel(forQuarterTone: q)
        lastPlayedLabel = label
        lastPlayedHz = hz
        let baseRefQ = playbackBaseOctaveQ() + rootQ
        if recordToMotif {
            retroactiveBuffer.record(quarterTone: q, velocity: velocity, frequencyHz: hz)
            if takhtCompanionEnabled {
                takhtCompanion.enabled = true
                takhtCompanion.ingestNote(quarterTone: q)
            }
        }
        if recordToMotif && motifRecording {
            let relQ = q - baseRefQ
            motifSteps.append(MotifStep(offsetQ: relQ, beats: motifStepDuration, velocity: velocity))
            if motifSteps.count > 64 { motifSteps.removeFirst() }
        }
        if recordToMotif && riffRecorderActive {
            let relQ = q - baseRefQ
            riffRecorderNotes.append(MotifStep(offsetQ: relQ, beats: 0.5, velocity: velocity))
            if riffRecorderNotes.count > 64 { riffRecorderNotes.removeFirst() }
        }
        if rishaTremoloEnabled && velocity >= 0.45 {
            let subVel = velocity * 0.58
            scheduleAudioWork(after: 0.085) { [weak self] in
                self?.audio.playPluck(frequencyHz: hz, velocity: subVel)
            }
            scheduleAudioWork(after: 0.17) { [weak self] in
                self?.audio.playPluck(frequencyHz: hz, velocity: subVel * 0.72)
            }
        }
        if recordToMotif {
            looper.recordNoteIfArmed(quarterTone: q, velocity: velocity, step: currentIqaStep, cycleSteps: max(4, activeIqaBeats.count), globalCycle: iqaCycleCounter)
            ensemble.captureIncomingNote(
                quarterTone: q,
                velocity: velocity,
                centsDeviation: centsDev,
                state: self
            )
        }
        let sample = PitchSample(
            timestamp: Date().timeIntervalSince1970,
            frequencyHz: hz,
            quarterTone: Double(q),
            centsDeviation: centsDev,
            noteLabel: label
        )
        appendPitchSample(sample)
    }

    public func playCustomCents(_ cents: Double, baseOctaveQ: Int? = nil) {
        let baseQ = Double(baseOctaveQ ?? microOctaveBaseQ) + Double(rootQ)
        let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: baseQ, a4Hz: a4Hz)
        let hz = baseHz * pow(2.0, cents / 1200.0)
        audio.playPluck(frequencyHz: hz, velocity: 0.86)
        lastPlayedLabel = String(format: "%.1f¢", cents)
        lastPlayedHz = hz
    }

    // MARK: - SayrDSP Core Phase 3 (IR Loader, Master EQ, Mini-Mixer, Per-Drum Mix)

    public func syncAcousticModel() {
        audio.updateAcousticModel(timbre: acousticTimbre, rishaPosition: rishaPosition, roomAmbience: roomAmbience, irMix: irMix)
        audio.updateSympatheticResonance(sympatheticResonance)
        audio.updateDroneTimbre(droneTimbre)
        audio.updateArticulation(courseDetuneCents: courseDetuneCents, exciter: exciterProfile, humanize: rhythmHumanize)
        audio.updateStereoStage(micPosition: stereoMicPosition, stereoWidth: stereoWidth)
        audio.updateVibrato(rateHz: vibratoRateHz, depthCents: vibratoDepthCents)
        audio.updatePortamento(glideMs: portamentoGlideMs)
        audio.updateCompressor(thresholdDb: compThresholdDb, ratio: compRatio, makeupDb: compMakeupDb)
        audio.updateHybridBody(pickAttack: hybridPickAttack, bodyResonance: hybridBodyResonance)
        syncSympatheticScale()
        persistPrefs()
    }

    public func syncSympatheticScale() {
        let steps = activeEntity.steps24
        let baseQ = droneBaseOctaveQ() + rootQ
        let picks: [Int]
        if steps.isEmpty {
            picks = [0, 7, 14, 24, 38]
        } else {
            let gham = activeEntity.ghammazQ >= 0 ? activeEntity.ghammazQ : 14
            picks = [0, steps.count > 2 ? steps[2] : 7, gham, 24, 24 + gham]
        }
        let freqs = picks.map { off in
            MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ + off), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
        }
        audio.updateSympatheticScale(frequenciesHz: freqs)
    }

    public func applyAcousticPreset(_ presetId: String) {
        switch presetId {
        case "oud_warm":
            eqLowDb = 2.8; eqMidDb = 1.2; eqHighDb = -1.8
            roomAmbience = 0.28; sympatheticResonance = 0.42
            whisper("Preset Acústico: Oud Quente")
        case "qanun_bright":
            eqLowDb = -1.5; eqMidDb = 1.6; eqHighDb = 3.5
            roomAmbience = 0.22; sympatheticResonance = 0.36
            whisper("Preset Acústico: Brilho Qanun")
        case "intimate_room":
            eqLowDb = 1.2; eqMidDb = 0.5; eqHighDb = -0.8
            roomAmbience = 0.52; sympatheticResonance = 0.55
            whisper("Preset Acústico: Sala Íntima")
        default:
            eqLowDb = 0.0; eqMidDb = 0.0; eqHighDb = 0.0
            roomAmbience = 0.24; sympatheticResonance = 0.32
            whisper("Preset Acústico: Flat (Neutro)")
        }
        syncAcousticModel()
        syncMixerAndEQ()
    }

    public func syncMixerAndEQ() {
        audio.updateMixer(instrumentGain: instrumentGain, droneGain: droneBusGain, percussionGain: percussionGain)
        audio.updateMasterEQ(lowDb: eqLowDb, midDb: eqMidDb, highDb: eqHighDb)
        persistPrefs()
    }

    public func syncDrumMix() {
        audio.updateDrumMix(dum: dumGain, tak: takGain, ka: kaGain, riqq: riqqGain)
        persistPrefs()
    }

    public func selectIRPreset(_ id: Int, name: String) {
        selectedIRPresetId = id
        let taps = audio.loadIRPreset(id)
        customIRTaps = taps
        customIRName = id == 0 ? nil : name
        whisper("IR Acústico: \(name) (\(taps) taps vDSP)")
    }

    public func loadCustomIRPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Carregar Impulse Response (.wav / .aiff)"
        if panel.runModal() == .OK, let url = panel.url {
            if let taps = audio.loadCustomImpulseResponse(from: url) {
                selectedIRPresetId = -1
                customIRName = url.lastPathComponent
                customIRTaps = taps
                whisper("IR carregado: \(url.lastPathComponent) (\(taps) taps vDSP)")
            } else {
                whisper("Não foi possível ler o arquivo IR selecionado")
            }
        }
    }

    public func resetCustomIR() {
        selectedIRPresetId = 0
        audio.resetImpulseResponse()
        customIRName = nil
        customIRTaps = 192
        whisper("IR acústico interno restaurado (192 taps)")
    }

    public func syncDrone() {
        audio.setDrone(enabled: droneEnabled, rootQ: rootQ, baseOctaveQ: droneBaseOctaveQ(), a4Hz: a4Hz, volume: droneVolume)
        syncSympatheticScale()
        persistPrefs()
    }

    public func toggleDrone() {
        droneEnabled.toggle()
        syncDrone()
        whisper(droneEnabled ? "Drone Mestre 3:2 ativo (\(currentRoot.label))" : "Drone silenciado")
    }

    public func toggleMic() {
        let target = !micListening
        audio.setMicrophoneListening(target) { [weak self] in
            self?.a4Hz ?? 440.0
        }
    }

    public func refreshInputDevices() {
        availableInputDevices = CoreAudioHAL.listInputDevices()
        if selectedInputDeviceID != 0 && !availableInputDevices.contains(where: { $0.id == selectedInputDeviceID }) {
            selectedInputDeviceID = 0
            audio.setSelectedInputDevice(0)
        }
    }

    public func selectInputDevice(_ id: AudioDeviceID) {
        selectedInputDeviceID = id
        audio.setSelectedInputDevice(id)
        let devName = availableInputDevices.first(where: { $0.id == id })?.name ?? "Padrão do Sistema"
        if micListening {
            audio.setMicrophoneListening(false) { [weak self] in self?.a4Hz ?? 440.0 }
            audio.setMicrophoneListening(true) { [weak self] in self?.a4Hz ?? 440.0 }
        }
        whisper("Entrada CoreAudio: \(devName)")
    }

    public func syncMicPreprocess() {
        audio.updateMicPreprocess(micPreprocess)
    }

    public func applyMicAcousticProfile(_ profile: MicAcousticProfile) {
        micPreprocess.applyProfile(profile)
        syncMicPreprocess()
        whisper("Perfil de microfone: \(profile.label) (HPF \(Int(profile.recommendedHpfHz))Hz · Gate \(Int(profile.recommendedGateDb))dB)")
    }

    public func calibrateRoomNoiseFloor() {
        guard !isCalibratingRoom else { return }
        if !micListening {
            toggleMic()
        }
        isCalibratingRoom = true
        whisper("Calibrando ruído da sala (1,2s em silêncio)...")
        Task { @MainActor [weak self] in
            guard let self else { return }
            var peakRms: Float = 0.0001
            for _ in 0..<12 {
                try? await Task.sleep(nanoseconds: 100_000_000)
                peakRms = max(peakRms, self.micInputRms)
            }
            let floorDb = 20.0 * log10(Double(max(1e-5, peakRms)))
            let targetGate = max(-62.0, min(-24.0, round(floorDb + 7.5)))
            self.micPreprocess.noiseGateEnabled = true
            self.micPreprocess.noiseGateThresholdDb = targetGate
            self.syncMicPreprocess()
            self.isCalibratingRoom = false
            self.whisper(String(format: "Sala calibrada: piso %.0f dB → Gate em %.0f dB", floorDb, targetGate))
        }
    }

    // MARK: - Recording & WAV Export

    public func toggleRecording() {
        if isRecording {
            recordingTimer?.invalidate()
            recordingTimer = nil
            isRecording = false
            if let take = audio.stopRecording() {
                lastTake = take
                whisper(String(format: "Gravação pronta: %.1fs · %d marca(s)", take.durationSec, take.markers.count))
            }
        } else {
            recordingSeconds = 0
            recordingMarkerCount = 0
            isRecording = true
            audio.startRecording()
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.recordingSeconds += 1
                }
            }
            whisper("Gravando áudio CoreAudio PCM 16-bit...")
        }
    }

    public func addRecordingMarker() {
        guard isRecording else { return }
        let sec = audio.addRecordingMarker()
        recordingMarkerCount += 1
        whisper(String(format: "Marca #%d em %.1fs", recordingMarkerCount, sec))
    }

    public func exportWavPanel() {
        guard let take = lastTake else {
            whisper("Nenhuma gravação pronta para exportar")
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "sayr-rec-\(maqamId)-\(bpm)bpm.wav"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? take.wavData.write(to: url, options: .atomic)
            whisper("WAV exportado: \(url.lastPathComponent)")
        }
    }

}
