import AppKit
import Combine
import CoreAudio
import Foundation
import SwiftUI

extension StudioState {
    // MARK: - Live dBFS & Momentary LUFS Telemetry Timer (18 Hz)

    func startTelemetryMeterTimer() {
        meterTimer?.cancel()
        meterTimer = nil
        let timer = DispatchSource.makeTimerSource(queue: meterQueue)
        timer.schedule(deadline: .now() + 0.055, repeating: 0.055, leeway: .milliseconds(5))
        timer.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let t = self.audio.dspTelemetry()
                // Atualiza telemetria isolada em alta frequência (sem invalidar as 47 views do StudioState)
                self.telemetry.peakLevel = t.peakLevel
                self.telemetry.rmsLevel = t.rmsLevel
                self.telemetry.activeVoices = Int(t.activeVoices)
                self.telemetry.cpuLoad = t.cpuLoadEstimate
                self.telemetry.lufsMomentary = t.lufsMomentary
                if self.customIRTaps != Int(t.irLengthTaps) {
                    self.customIRTaps = Int(t.irLengthTaps)
                }
                // Espelha @Published globais de medidor/osciloscópio apenas quando o Mixer está aberto
                if self.mixerSheetOpen {
                    self.dspPeakLevel = t.peakLevel
                    self.dspRmsLevel = t.rmsLevel
                    self.dspActiveVoices = Int(t.activeVoices)
                    self.dspCpuLoad = t.cpuLoadEstimate
                    self.dspGainReductionDb = t.gainReductionDb
                    self.dspLufsMomentary = t.lufsMomentary
                    self.dspWaveform = self.audio.copyWaveform(count: 128)
                    if self.visualizerShowSpectrum {
                        let spec = self.audio.copySpectrum(bins: 32)
                        self.dspSpectrum = spec
                        self.dspSpectrumHistory.append(spec)
                        if self.dspSpectrumHistory.count > 24 {
                            self.dspSpectrumHistory.removeFirst(self.dspSpectrumHistory.count - 24)
                        }
                    }
                }
            }
        }
        timer.resume()
        meterTimer = timer
    }

    // MARK: - Musical QWERTY Keyboard Monitor (Onda A)

    func installQwertyKeyboardMonitor() {
        if let existing = keyMonitor {
            NSEvent.removeMonitor(existing)
        }
        if let existingUp = keyUpMonitor {
            NSEvent.removeMonitor(existingUp)
        }
        keyUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
            guard let self else { return event }
            let inMicroLab = !self.inSanctuary && (self.activePortal == .microlab || (self.mirrorOpen && self.mirrorPortal == .microlab))
            guard inMicroLab && self.qwertyPlayEnabled else { return event }
            if event.keyCode == 49 {
                self.setMicroLabSustain(false)
                return nil
            }
            if let chars = event.charactersIgnoringModifiers?.lowercased(), let ch = chars.first {
                self.microLabKeyUpHandler?(ch)
            }
            return event
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            // Ignore shortcuts with Cmd/Ctrl modifiers; Shift = Forte, Option = +1/4 tom (+50c) in MicroLab
            let blockedMods = event.modifierFlags.intersection([.command, .control])
            guard blockedMods.isEmpty else { return event }
            let isShiftHeld = event.modifierFlags.contains(.shift)
            let isOptionHeld = event.modifierFlags.contains(.option)

            // Escape closes overlays, cancels QWERTY key-learn, or exits Zen Mode cleanly
            if event.keyCode == 53 {
                if self.microLabQwertyLearnStep != nil {
                    self.microLabQwertyLearnStep = nil
                    self.whisper("Mapeamento QWERTY cancelado")
                    return nil
                }
                if self.commandMirrorOpen || self.themeGalleryOpen || self.studyDrawerOpen || self.chordDictionaryOpen || self.mixerSheetOpen || self.scenesSheetOpen || self.stageWorkflowSheetOpen || self.classroomVaultSheetOpen || self.connectivitySheetOpen || self.zenMode {
                    self.commandMirrorOpen = false
                    self.themeGalleryOpen = false
                    self.studyDrawerOpen = false
                    self.chordDictionaryOpen = false
                    self.mixerSheetOpen = false
                    self.scenesSheetOpen = false
                    self.stageWorkflowSheetOpen = false
                    self.classroomVaultSheetOpen = false
                    self.connectivitySheetOpen = false
                    self.zenMode = false
                    return nil
                }
            }

            // Hands-Free Stage Pedal Key Triggers
            if self.handsFreeConfig.isEnabled {
                let pedalKeyName: String?
                switch event.keyCode {
                case 121: pedalKeyName = "PageDown"
                case 116: pedalKeyName = "PageUp"
                case 96: pedalKeyName = "F5"
                case 97: pedalKeyName = "F6"
                case 98: pedalKeyName = "F7"
                case 100: pedalKeyName = "F8"
                default: pedalKeyName = nil
                }
                if let pk = pedalKeyName, let act = self.handsFreeConfig.action(forKey: pk) {
                    self.triggerHandsFreeAction(act)
                    return nil
                }
            }

            // Do not intercept typing inside TextFields / TextViews
            if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
                return event
            }
            guard !self.commandMirrorOpen,
                  !self.themeGalleryOpen,
                  !self.studyDrawerOpen,
                  !self.chordDictionaryOpen,
                  !self.scenesSheetOpen,
                  !self.stageWorkflowSheetOpen,
                  !self.classroomVaultSheetOpen,
                  !self.connectivitySheetOpen else {
                return event
            }

            let inMicroLab = !self.inSanctuary && (self.activePortal == .microlab || (self.mirrorOpen && self.mirrorPortal == .microlab))

            // Interactive QWERTY key-rebinding capture in MicroLab
            if let learnStep = self.microLabQwertyLearnStep,
               inMicroLab,
               let chars = event.charactersIgnoringModifiers?.lowercased(),
               let ch = chars.first,
               !ch.isWhitespace {
                self.setCustomQwertyBinding(step: learnStep, key: String(ch))
                self.microLabQwertyLearnStep = nil
                return nil
            }

            guard self.qwertyPlayEnabled else {
                return event
            }

            // Spacebar engages momentary Sustain pedal in MicroLab
            if event.keyCode == 49, inMicroLab {
                if !event.isARepeat && !self.microLabSustainEnabled {
                    self.setMicroLabSustain(true)
                }
                return nil
            }

            guard let chars = event.charactersIgnoringModifiers?.lowercased(), let ch = chars.first else {
                return event
            }

            // Route QWERTY directly to MicroLab keyboard when MicroLab is active (or open in Mirror)
            if inMicroLab {
                if event.isARepeat { return nil }
                let vel = isShiftHeld ? 1.0 : 0.84
                let extraCents = isOptionHeld ? 50.0 : 0.0
                if let modHandler = self.microLabModifierKeyHandler, modHandler(ch, vel, extraCents) {
                    return nil
                }
                if self.microLabKeyHandler?(ch) == true {
                    return nil
                }
            }
            guard !isOptionHeld else { return event }

            // Scale degrees (2 Octaves): A-L (base) and Q-O (+1 octave)
            let lowerKeys: [Character] = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
            let upperKeys: [Character] = ["q", "w", "e", "r", "t", "y", "u", "i", "o"]
            if let degIdx = lowerKeys.firstIndex(of: ch) ?? upperKeys.firstIndex(of: ch) {
                let isUpperRow = upperKeys.contains(ch)
                let steps = self.activeEntity.steps24
                guard !steps.isEmpty else { return event }
                let octaveOffset = ((degIdx / steps.count) + (isUpperRow ? 1 : 0)) * 24
                let stepQ = steps[degIdx % steps.count]
                let absQ = self.playbackBaseOctaveQ() + self.rootQ + (self.qwertyOctaveShift * 24) + octaveOffset + stepQ
                self.playNote(quarterTone: absQ, velocity: isUpperRow ? 0.82 : 0.88)
                self.activeStaffPitchQ = absQ
                let pc = ((absQ % 24) + 24) % 24
                self.oudLastPluckedPitchClassQ = pc
                self.fretLastPluckedPitchClass = (pc / 2) % 12
                return nil
            }

            // Octave shift Z / X
            if ch == "z" {
                self.qwertyOctaveShift = max(-1, self.qwertyOctaveShift - 1)
                self.whisper("Teclado QWERTY: Oitava \(self.qwertyOctaveShift >= 0 ? "+\(self.qwertyOctaveShift)" : "\(self.qwertyOctaveShift)")")
                return nil
            }
            if ch == "x" {
                self.qwertyOctaveShift = min(1, self.qwertyOctaveShift + 1)
                self.whisper("Teclado QWERTY: Oitava +\(self.qwertyOctaveShift)")
                return nil
            }

            // Percussion triggers 1 2 3 4 (Dum, Tak, Ka, Riqq)
            switch ch {
            case "1":
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = .dum
                self.audio.triggerDrum(.dum, velocity: 0.95)
                self.ensemble.captureIncomingDrum(kind: .dum, velocity: 0.95, state: self)
                return nil
            case "2":
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = .tak
                self.audio.triggerDrum(.tak, velocity: 0.90)
                self.ensemble.captureIncomingDrum(kind: .tak, velocity: 0.90, state: self)
                return nil
            case "3":
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = .ka
                self.audio.triggerDrum(.ka, velocity: 0.85)
                self.ensemble.captureIncomingDrum(kind: .ka, velocity: 0.85, state: self)
                return nil
            case "4":
                self.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                self.audio.triggerRiqq(velocity: 0.82)
                self.ensemble.captureIncomingDrum(kind: .ka, velocity: 0.82, state: self)
                return nil
            default:
                return event
            }
        }
    }

    public var allMaqamat: [MaqamDefinition] {
        if let custom = customScalaMaqam {
            return [custom] + MicrotonalTheory.maqamat
        }
        return MicrotonalTheory.maqamat
    }

    public var currentMaqam: MaqamDefinition {
        allMaqamat.first { $0.id == maqamId } ?? MicrotonalTheory.maqamat[0]
    }

    public var currentJins: JinsDefinition {
        MicrotonalTheory.ajnasList.first { $0.id == selectedJinsId } ?? MicrotonalTheory.ajnasList[0]
    }

    public var currentScale: ScaleModeDefinition {
        MicrotonalTheory.scalesCatalog.first { $0.id == selectedScaleId } ?? MicrotonalTheory.scalesCatalog[0]
    }

    public var currentChord: ChordDefinition {
        MicrotonalTheory.chordsCatalog.first { $0.id == selectedChordId } ?? MicrotonalTheory.chordsCatalog[0]
    }

    public var currentCadence: CadenceDefinition {
        MicrotonalTheory.cadencesCatalog.first { $0.id == selectedCadenceId } ?? MicrotonalTheory.cadencesCatalog[0]
    }

    public var activeEntity: ActiveEntitySnapshot {
        switch entityMode {
        case .free:
            return ActiveEntitySnapshot(
                mode: .free,
                title: "Modo Livre",
                shortName: "Livre",
                subtitle: "Exploração livre sem escala ativa",
                description: "Toque livremente no braço ou teclado. Selecione um Maqam, Escala, Acorde, Bloco ou Cadência quando desejar visualizar graus e notas.",
                steps24: [],
                orderedIntervalsQ: [],
                degrees: [],
                ghammazQ: -1,
                traditionalRootQ: rootQ,
                centsDev: [:],
                bridgeMaqamId: nil,
                bridgeText: nil,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .maqam:
            let m = currentMaqam
            return ActiveEntitySnapshot(
                mode: .maqam,
                title: "Maqam \(m.name)",
                shortName: m.name,
                subtitle: m.lowerJins,
                description: m.character,
                steps24: m.steps24,
                orderedIntervalsQ: m.steps24 + [24],
                degrees: m.degreesAsc,
                ghammazQ: m.ghammazQ,
                traditionalRootQ: m.traditionalRootQ,
                centsDev: m.centsDev,
                bridgeMaqamId: nil,
                bridgeText: nil,
                cadence: m.linkedCadenceId.flatMap { cid in MicrotonalTheory.cadencesCatalog.first { $0.id == cid } },
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .jins:
            let j = currentJins
            let norm = j.intervalsQ.map { (($0 % 24) + 24) % 24 }
            var devs: [Int: Double] = [:]
            for (i, q) in j.intervalsQ.enumerated() where i < j.centsDev.count && j.centsDev[i] != 0 {
                devs[q % 24] = j.centsDev[i]
            }
            return ActiveEntitySnapshot(
                mode: .jins,
                title: j.name,
                shortName: j.name,
                subtitle: j.degrees.joined(separator: " – "),
                description: j.description,
                steps24: norm,
                orderedIntervalsQ: j.intervalsQ,
                degrees: j.degrees,
                ghammazQ: j.ghammazQ,
                traditionalRootQ: j.traditionalRootQ,
                centsDev: devs,
                bridgeMaqamId: nil,
                bridgeText: nil,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .scale:
            let sc = currentScale
            let steps = sc.intervalsQ.filter { $0 < 24 }
            return ActiveEntitySnapshot(
                mode: .scale,
                title: sc.name,
                shortName: sc.name,
                subtitle: "Ponte: \(sc.bridgeText) · \(sc.degrees.prefix(steps.count).joined(separator: " – "))",
                description: sc.description,
                steps24: steps,
                orderedIntervalsQ: sc.intervalsQ,
                degrees: sc.degrees,
                ghammazQ: sc.ghammazQ.first ?? 14,
                traditionalRootQ: sc.traditionalRootQ,
                centsDev: [:],
                bridgeMaqamId: sc.bridgeMaqamId,
                bridgeText: sc.bridgeText,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .chord:
            let ch = currentChord
            let steps = ch.intervalsQ.map { (($0 % 24) + 24) % 24 }
            return ActiveEntitySnapshot(
                mode: .chord,
                title: "\(ch.name) (\(ch.shortSymbol.isEmpty ? "Maj" : ch.shortSymbol))",
                shortName: ch.name,
                subtitle: "Voicing: \(ch.degrees.joined(separator: " – ")) · Ponte: \(ch.bridgeText)",
                description: ch.description,
                steps24: steps,
                orderedIntervalsQ: ch.intervalsQ,
                degrees: ch.degrees,
                ghammazQ: steps.contains(14) ? 14 : (steps.last ?? 0),
                traditionalRootQ: ch.traditionalRootQ,
                centsDev: ch.centsDev,
                bridgeMaqamId: ch.bridgeMaqamId,
                bridgeText: ch.bridgeText,
                cadence: nil,
                activeCadenceStep: nil,
                activeRootOffsetQ: 0
            )
        case .cadence:
            let cad = currentCadence
            let safeIdx = max(0, min(max(0, cad.steps.count - 1), activeCadenceStepIndex))
            let step = cad.steps.isEmpty ? nil : cad.steps[safeIdx]
            let stepChord = step.flatMap { st in MicrotonalTheory.chordsCatalog.first { $0.id == st.chordId } } ?? MicrotonalTheory.chordsCatalog[0]
            let offset = step?.offsetQ ?? 0
            let transposed = stepChord.intervalsQ.map { ((($0 + offset) % 24) + 24) % 24 }
            let ordered = stepChord.intervalsQ.map { $0 + offset }
            let chordRootName = MicrotonalTheory.pitchClassLabel(forQuarterTone: rootQ + offset)
            return ActiveEntitySnapshot(
                mode: .cadence,
                title: cad.name,
                shortName: "\(cad.name) · \(step?.roman ?? "I")",
                subtitle: "Passo \(safeIdx + 1)/\(cad.steps.count): \(step?.roman ?? "I") (\(chordRootName)\(stepChord.shortSymbol)) — \(step?.role ?? "")",
                description: cad.description,
                steps24: transposed,
                orderedIntervalsQ: ordered,
                degrees: stepChord.degrees,
                ghammazQ: ((offset + (stepChord.intervalsQ.contains(14) ? 14 : 0)) % 24),
                traditionalRootQ: cad.traditionalRootQ,
                centsDev: stepChord.centsDev,
                bridgeMaqamId: cad.bridgeMaqamId,
                bridgeText: cad.bridgeText,
                cadence: cad,
                activeCadenceStep: step,
                activeRootOffsetQ: offset
            )
        }
    }

    public var intiqalTargetMaqam: MaqamDefinition {
        allMaqamat.first { $0.id == intiqalTargetMaqamId } ?? MicrotonalTheory.maqamat[2]
    }

    public var currentRoot: RootNote {
        MicrotonalTheory.roots.first { $0.id == rootQ } ?? MicrotonalTheory.roots[0]
    }

    public var currentIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaId } ?? MicrotonalTheory.iqaPatterns[0]
    }

    public var filteredIqaPatterns: [IqaPattern] {
        if rhythmRegionFilter == "all" { return MicrotonalTheory.iqaPatterns }
        return MicrotonalTheory.iqaPatterns.filter { $0.region == rhythmRegionFilter }
    }

    public var secondaryIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaSecondaryId } ?? MicrotonalTheory.iqaPatterns[1]
    }

    public var tertiaryIqa: IqaPattern {
        MicrotonalTheory.iqaPatterns.first { $0.id == iqaTertiaryId } ?? MicrotonalTheory.iqaPatterns[min(2, MicrotonalTheory.iqaPatterns.count - 1)]
    }

    public var activeSequencerIqa: IqaPattern {
        let mode = max(iqaSequencerMode, iqaSequencerAB ? 1 : 0)
        if mode == 2 && iqaActiveSlot == 2 { return tertiaryIqa }
        if mode >= 1 && (iqaActiveSlot == 1 || iqaActiveSlotB) { return secondaryIqa }
        return currentIqa
    }

    public var allOudTunings: [InstrumentTuning] {
        MicrotonalTheory.oudTunings + customTunings.filter { $0.targetInstrument == "oud" }.map { $0.toInstrumentTuning() }
    }

    public var allGuitarTunings: [InstrumentTuning] {
        MicrotonalTheory.guitarTunings + customTunings.filter { $0.targetInstrument == "fretlab" }.map { $0.toInstrumentTuning() }
    }

    public var currentOudTuning: InstrumentTuning {
        allOudTunings.first { $0.id == oudTuningId } ?? MicrotonalTheory.oudTunings[0]
    }

    public var currentGuitarTuning: InstrumentTuning {
        allGuitarTunings.first { $0.id == guitarTuningId } ?? MicrotonalTheory.guitarTunings[0]
    }

    public var guitarStringCount: Int {
        currentGuitarTuning.stringCount
    }

    public func selectGuitarStringCount(_ count: Int) {
        guard count != guitarStringCount else { return }
        if let firstMatch = MicrotonalTheory.guitarTunings(forStringCount: count).first {
            guitarTuningId = firstMatch.id
            guitarVibrations.removeAll()
            fretLastPluckedString = -1
            persistPrefs()
            whisper("FretLab: \(count) cordas · \(firstMatch.shortName)")
        }
    }

    public var palette: SayrPalette {
        SayrPalette.find(paletteId).applyingColorblind(colorblindMode)
    }

    public var effectiveOudFormId: String {
        artisticFormOverride == "auto" ? palette.oudArtisticForm : artisticFormOverride
    }

    public var effectiveGuitarFormId: String {
        if artisticFormOverride == "auto" { return palette.guitarArtisticForm }
        return SayrArtisticFormCatalog.guitarId(forUnifiedId: artisticFormOverride)
    }

    public var selectedDossier: StudyDossier {
        StudyDossierLibrary.all.first { $0.id == selectedDossierId } ?? StudyDossierLibrary.all[0]
    }

    public var filteredDossiers: [StudyDossier] {
        if studyChapterFilter == "Todos" { return StudyDossierLibrary.all }
        if studyChapterFilter == "Revisão" {
            return analytics.dueReviews(in: StudyDossierLibrary.all).map(\.lesson)
        }
        return StudyDossierLibrary.all.filter { $0.level.labelPt == studyChapterFilter || $0.chapter == studyChapterFilter }
    }

    public func openStudyLesson(_ lessonId: String) {
        selectedDossierId = lessonId
        studyDrawerOpen = true
    }

    public var formattedRecordingTime: String {
        let mins = recordingSeconds / 60
        let secs = recordingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    public func persistPrefs() {
        if !inSanctuary && isInstrumentPortal(activePortal) {
            captureCurrentPortalContext(for: activePortal)
        }
        var serializedContexts: [String: PortalMusicalContext] = [:]
        for (portal, ctx) in portalContexts {
            serializedContexts[portal.rawValue] = ctx
        }
        let prefs = PersistedPrefs(
            maqamId: maqamId == "custom_scala" ? "rast" : maqamId,
            rootQ: rootQ,
            bpm: bpm,
            a4Hz: a4Hz,
            iqaId: iqaId,
            paletteId: paletteId,
            architectureId: architecture.rawValue,
            temperamentId: temperament.rawValue,
            neckLabelModeId: neckLabelMode.rawValue,
            leftHandedMode: leftHandedMode,
            oudTuningId: oudTuningId,
            guitarTuningId: guitarTuningId,
            bassTuningId: bassTuningId,
            portalContexts: serializedContexts,
            scenes: scenes,
            lastPortalId: activePortal.rawValue,
            workbenchHeight: Double(workbenchHeight),
            rishaPosition: rishaPosition,
            roomAmbience: roomAmbience,
            irMix: irMix,
            instrumentGain: instrumentGain,
            droneBusGain: droneBusGain,
            percussionGain: percussionGain,
            dumGain: dumGain,
            takGain: takGain,
            kaGain: kaGain,
            riqqGain: riqqGain,
            eqLowDb: eqLowDb,
            eqMidDb: eqMidDb,
            eqHighDb: eqHighDb,
            iqaPolyrhythmLayer: iqaPolyrhythmLayer,
            iqaSwingAmount: iqaSwingAmount,
            showIntiqalOverlay: showIntiqalOverlay,
            showOudFingering: showOudFingering,
            artisticFormOverride: artisticFormOverride,
            acousticTimbreId: acousticTimbre.rawValue,
            droneTimbreId: droneTimbre.rawValue,
            sympatheticResonance: sympatheticResonance,
            colorblindModeId: colorblindMode.rawValue,
            highContrastEnabled: highContrastEnabled,
            showOudToneGuides: showOudToneGuides,
            showOudSemitoneGuides: showOudSemitoneGuides,
            showOudQuarterToneGuides: showOudQuarterToneGuides,
            fretInlayStyleId: fretInlayStyle.rawValue,
            iqaOverlayModeId: iqaOverlayMode.rawValue,
            iqaDrumMixModeId: iqaDrumMixMode.rawValue,
            percussionKitId: percussionKit.rawValue,
            drumLabCoupled: drumLabCoupled,
            drumLabGain: drumLabGain,
            workspaceProfileId: workspaceProfile.rawValue
        )
        if let data = try? JSONEncoder().encode(prefs) {
            UserDefaults.standard.set(data, forKey: prefsKey)
        }
    }

    func loadPersistedPrefs() {
        let fallbackKey = "labs.sayraudio.studio.macos.prefs.v4"
        guard let data = UserDefaults.standard.data(forKey: prefsKey) ?? UserDefaults.standard.data(forKey: fallbackKey),
              let prefs = try? JSONDecoder().decode(PersistedPrefs.self, from: data) else {
            return
        }
        if MicrotonalTheory.maqamat.contains(where: { $0.id == prefs.maqamId }) { maqamId = prefs.maqamId }
        rootQ = max(0, min(22, prefs.rootQ))
        bpm = max(40, min(220, prefs.bpm))
        a4Hz = max(415, min(446, prefs.a4Hz))
        if let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == prefs.iqaId }) {
            iqaId = pat.id
            activeIqaBeats = pat.beats
        }
        paletteId = SayrPalette.find(prefs.paletteId).id
        if let archId = prefs.architectureId, let arch = SayrArchitecture(rawValue: archId) {
            architecture = arch
        } else {
            architecture = SayrPalette.find(paletteId).defaultArch
        }
        if let tempId = prefs.temperamentId, let t = TemperamentProfile(rawValue: tempId) {
            temperament = t
        }
        if let lblId = prefs.neckLabelModeId, let m = NeckLabelMode(rawValue: lblId) {
            neckLabelMode = m
        }
        if let lh = prefs.leftHandedMode { leftHandedMode = lh }
        if MicrotonalTheory.oudTunings.contains(where: { $0.id == prefs.oudTuningId }) { oudTuningId = prefs.oudTuningId }
        if MicrotonalTheory.guitarTunings.contains(where: { $0.id == prefs.guitarTuningId }) { guitarTuningId = prefs.guitarTuningId }
        if let bt = prefs.bassTuningId, BassTuningPreset.all.contains(where: { $0.id == bt }) { bassTuningId = bt }
        if let savedContexts = prefs.portalContexts {
            for (key, ctx) in savedContexts {
                if let p = PortalKind(rawValue: key), isInstrumentPortal(p) {
                    portalContexts[p] = ctx
                }
            }
        }
        if !prefs.scenes.isEmpty { scenes = prefs.scenes }
        if let pId = prefs.lastPortalId, let p = PortalKind(rawValue: pId) { activePortal = p }
        if let wh = prefs.workbenchHeight { workbenchHeight = CGFloat(max(175, min(460, wh))) }
        if let rp = prefs.rishaPosition { rishaPosition = rp }
        if let ra = prefs.roomAmbience { roomAmbience = ra }
        if let im = prefs.irMix { irMix = im }
        if let ig = prefs.instrumentGain { instrumentGain = ig }
        if let dg = prefs.droneBusGain { droneBusGain = dg }
        if let pg = prefs.percussionGain { percussionGain = pg }
        if let v = prefs.dumGain { dumGain = v }
        if let v = prefs.takGain { takGain = v }
        if let v = prefs.kaGain { kaGain = v }
        if let v = prefs.riqqGain { riqqGain = v }
        if let v = prefs.eqLowDb { eqLowDb = v }
        if let v = prefs.eqMidDb { eqMidDb = v }
        if let v = prefs.eqHighDb { eqHighDb = v }
        if let v = prefs.iqaPolyrhythmLayer { iqaPolyrhythmLayer = v }
        if let v = prefs.iqaSwingAmount { iqaSwingAmount = v }
        if let v = prefs.showIntiqalOverlay { showIntiqalOverlay = v }
        if let v = prefs.showOudFingering { showOudFingering = v }
        if let v = prefs.artisticFormOverride { artisticFormOverride = v }
        if let tId = prefs.acousticTimbreId, let t = AcousticTimbre(rawValue: tId) { acousticTimbre = t }
        if let dId = prefs.droneTimbreId, let d = DroneTimbre(rawValue: dId) { droneTimbre = d }
        if let sr = prefs.sympatheticResonance { sympatheticResonance = max(0.0, min(1.0, sr)) }
        if let cbId = prefs.colorblindModeId, let cb = SayrColorblindMode(rawValue: cbId) { colorblindMode = cb }
        if let hc = prefs.highContrastEnabled { highContrastEnabled = hc }
        if let v = prefs.showOudToneGuides { showOudToneGuides = v }
        if let v = prefs.showOudSemitoneGuides { showOudSemitoneGuides = v }
        if let v = prefs.showOudQuarterToneGuides { showOudQuarterToneGuides = v }
        if let id = prefs.fretInlayStyleId { fretInlayStyle = FretInlayStyle.fromPersisted(id) }
        if let id = prefs.iqaOverlayModeId, let mode = IqaOverlayMode(rawValue: id) { iqaOverlayMode = mode }
        if let id = prefs.iqaDrumMixModeId, let mix = IqaDrumMixMode(rawValue: id) { iqaDrumMixMode = mix }
        if let id = prefs.percussionKitId, let kit = PercussionKitProfile(rawValue: id) { percussionKit = kit }
        if let v = prefs.drumLabCoupled { drumLabCoupled = v }
        if let v = prefs.drumLabGain { drumLabGain = max(0.0, min(1.0, v)) }
        if let wpId = prefs.workspaceProfileId, let wp = SayrWorkspaceProfile(rawValue: wpId) {
            workspaceProfile = wp
        }
    }

    // MARK: - String & Acoustic Physics Triggers

    public func triggerOudPluck(courseIndex: Int, stepQ: Int, quarterTone q: Int, extraCents: Double = 0.0, velocity: Double = 0.90) {
        let now = Date().timeIntervalSinceReferenceDate
        let vel = max(0.32, min(1.0, velocity))
        let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
        let hz = abs(extraCents) > 0.5 ? baseHz * pow(2.0, extraCents / 1200.0) : baseHz
        let pc = ((q % 24) + 24) % 24

        oudLastPluckedCourse = courseIndex
        oudLastPluckedStep = stepQ
        oudLastPluckedPitchClassQ = pc
        activeStaffPitchQ = q

        oudVibrations.removeAll { now - $0.startedAt > 2.6 || $0.stringIndex == courseIndex }
        oudVibrations.append(StringVibrationEvent(
            stringIndex: courseIndex,
            stepIndex: stepQ,
            pitchClassQ: pc,
            frequencyHz: hz,
            startedAt: now,
            amplitude: vel,
            isSympathetic: false
        ))

        // Visual sympathetic resonance on harmonically coupled open courses (unison/octave & 3:2 fifth)
        if sympatheticResonance > 0.05 {
            let openCourses = currentOudTuning.openQuarterTones
            for otherIdx in 0..<openCourses.count where otherIdx != courseIndex {
                let openQ = openCourses[otherIdx]
                let openPc = ((openQ % 24) + 24) % 24
                let isUnison = (openPc == pc)
                let diff = (openPc - pc + 24) % 24
                let isFifth = (diff == 14 || diff == 10)
                guard isUnison || isFifth else { continue }
                let hasActivePrimary = oudVibrations.contains { !$0.isSympathetic && $0.stringIndex == otherIdx && (now - $0.startedAt) < 1.2 }
                guard !hasActivePrimary else { continue }
                oudVibrations.removeAll { $0.isSympathetic && $0.stringIndex == otherIdx }
                let sympAmp = min(0.76, sympatheticResonance * vel * (isUnison ? 0.58 : 0.36))
                let openHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(openQ), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                oudVibrations.append(StringVibrationEvent(
                    stringIndex: otherIdx,
                    stepIndex: 0,
                    pitchClassQ: openPc,
                    frequencyHz: openHz,
                    startedAt: now,
                    amplitude: sympAmp,
                    isSympathetic: true
                ))
            }
        }

        if abs(extraCents) > 0.5 {
            audio.playPluck(frequencyHz: hz, velocity: vel)
            lastPlayedLabel = "\(MicrotonalTheory.noteLabel(forQuarterTone: q)) (\(String(format: "%+.0f¢", extraCents)))"
            lastPlayedHz = hz
        } else {
            playNote(quarterTone: q, velocity: vel)
        }
    }

    public func triggerGuitarPluck(stringIndex: Int, fret: Int, quarterTone q: Int, velocity: Double = 0.88) {
        let now = Date().timeIntervalSinceReferenceDate
        let vel = max(0.32, min(1.0, velocity))
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
        let pc12 = (((q / 2) % 12) + 12) % 12

        fretLastPluckedString = stringIndex
        fretLastPluckedFret = fret
        fretLastPluckedPitchClass = pc12
        activeStaffPitchQ = q

        guitarVibrations.removeAll { now - $0.startedAt > 2.6 || $0.stringIndex == stringIndex }
        guitarVibrations.append(StringVibrationEvent(
            stringIndex: stringIndex,
            stepIndex: fret,
            pitchClassQ: pc12 * 2,
            frequencyHz: hz,
            startedAt: now,
            amplitude: vel,
            isSympathetic: false
        ))

        // Visual sympathetic resonance on harmonically coupled open strings (unison/octave & 3:2 fifth)
        if sympatheticResonance > 0.05 {
            let openStrings = currentGuitarTuning.openQuarterTones
            for otherIdx in 0..<openStrings.count where otherIdx != stringIndex {
                let openQ = openStrings[otherIdx]
                let openPc12 = (((openQ / 2) % 12) + 12) % 12
                let isUnison = (openPc12 == pc12)
                let diff = (openPc12 - pc12 + 12) % 12
                let isFifth = (diff == 7 || diff == 5)
                guard isUnison || isFifth else { continue }
                let hasActivePrimary = guitarVibrations.contains { !$0.isSympathetic && $0.stringIndex == otherIdx && (now - $0.startedAt) < 1.2 }
                guard !hasActivePrimary else { continue }
                guitarVibrations.removeAll { $0.isSympathetic && $0.stringIndex == otherIdx }
                let sympAmp = min(0.74, sympatheticResonance * vel * (isUnison ? 0.54 : 0.34))
                let openHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(openQ), rootQ: rootQ, temperament: temperament, a4Hz: a4Hz)
                guitarVibrations.append(StringVibrationEvent(
                    stringIndex: otherIdx,
                    stepIndex: 0,
                    pitchClassQ: openPc12 * 2,
                    frequencyHz: openHz,
                    startedAt: now,
                    amplitude: sympAmp,
                    isSympathetic: true
                ))
            }
        }

        playNote(quarterTone: q, velocity: vel)
    }

    // MARK: - Transport & Tap Tempo (with A->B Sequencer)

    public func toggleTransport() {
        if transportRunning { stopTransport() } else { startTransport() }
    }

    public func startTransport() {
        stopTransport()
        transportRunning = true
        currentIqaStep = 0
        iqaCycleCounter = 0
        activeArrangerSectionIndex = 0
        activeArrangerBpmOffset = iqaArrangerEnabled ? (iqaArranger.sections.first?.bpmOffset ?? 0) : 0
        iqaChainSlotIndex = 0
        iqaChainRepeatCounter = 0
        iqaBpmRampCycleCounter = 0
        iqaCountInRemaining = iqaCountInBars * 4
        midi.midiClockOutEnabled = midiClockOutEnabled
        if midiClockOutEnabled { midi.startMidiClock(bpm: bpm) }
        scheduleTransportTimer()
        triggerCurrentBeat()
    }

    public func stopTransport() {
        transportTimer?.cancel()
        transportTimer = nil
        transportRunning = false
        arrangerTimeline.isPlaying = false
        arrangerSectionCycleCounter = 0
        iqaCountInRemaining = 0
        cancelPendingAudioWork()
        midi.stopMidiClock()
    }

    public func rescheduleTransportIfRunning() {
        persistPrefs()
        guard transportRunning else { return }
        transportTimer?.cancel()
        transportTimer = nil
        if midiClockOutEnabled { midi.updateMidiClock(bpm: bpm) }
        scheduleTransportTimer()
    }

    func scheduleTransportTimer() {
        let effectiveBpm = max(40, min(220, bpm + (iqaArrangerEnabled ? activeArrangerBpmOffset : 0)))
        let interval = max(0.08, 60.0 / Double(effectiveBpm) / 2.0)
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: transportQueue)
        timer.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(1))
        timer.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                guard let self, self.transportRunning else { return }
                if self.iqaCountInRemaining > 0 {
                    self.iqaCountInRemaining -= 1
                    self.audio.triggerDrum(self.iqaCountInRemaining % 4 == 3 ? .tak : .ka, velocity: 0.72)
                    if self.iqaCountInRemaining == 0 {
                        self.currentIqaStep = 0
                    }
                    return
                }
                let beatsCount = max(1, self.activeIqaBeats.count)
                let nextStep = (self.currentIqaStep + 1) % beatsCount
                if nextStep == 0 {
                    self.iqaCycleCounter += 1
                    if self.arrangerTimeline.isPlaying {
                        self.advanceArrangerTimelineOnCycleBoundary()
                    }
                }
                if nextStep == 0 && self.iqaBpmRampEnabled && self.bpm < self.iqaBpmRampTarget {
                    self.iqaBpmRampCycleCounter += 1
                    if self.iqaBpmRampCycleCounter >= max(1, self.iqaBpmRampEveryCycles) {
                        self.iqaBpmRampCycleCounter = 0
                        self.bpm = min(self.iqaBpmRampTarget, self.bpm + max(1, self.iqaBpmRampStep))
                        self.rescheduleTransportIfRunning()
                        self.whisper("Auto-BPM: \(self.bpm) BPM")
                    }
                }
                if nextStep == 0 && self.iqaArrangerEnabled,
                   let hit = self.iqaArranger.section(forGlobalCycle: self.iqaCycleCounter) {
                    self.activeArrangerSectionIndex = hit.sectionIndex
                    if let pat = MicrotonalTheory.iqaPatterns.first(where: { $0.id == hit.section.iqaId }) {
                        self.activeIqaBeats = self.iqaOrnamented ? self.ornamentedBeats(from: pat.beats) : pat.beats
                    }
                    if self.activeArrangerBpmOffset != hit.section.bpmOffset {
                        self.activeArrangerBpmOffset = hit.section.bpmOffset
                        self.rescheduleTransportIfRunning()
                    }
                } else if nextStep == 0 && self.iqaChainEnabled && !self.iqaChainSlots.isEmpty {
                    let curSlot = self.iqaChainSlots[self.iqaChainSlotIndex % self.iqaChainSlots.count]
                    self.iqaChainRepeatCounter += 1
                    if self.iqaChainRepeatCounter >= curSlot.repeats {
                        self.iqaChainRepeatCounter = 0
                        self.iqaChainSlotIndex = (self.iqaChainSlotIndex + 1) % self.iqaChainSlots.count
                    }
                    let slot = self.iqaChainSlots[self.iqaChainSlotIndex]
                    let target: [IqaBeatKind]
                    switch slot.section {
                    case .a:
                        self.iqaActiveSlot = 0
                        target = self.currentIqa.beats
                    case .b:
                        self.iqaActiveSlot = 1
                        target = self.secondaryIqa.beats
                    case .c:
                        self.iqaActiveSlot = 2
                        target = self.tertiaryIqa.beats
                    case .brk:
                        self.iqaActiveSlot = 3
                        target = Array(repeating: IqaBeatKind.rest, count: max(4, self.currentIqa.beats.count))
                    }
                    if slot.section == .brk {
                        var brk = target
                        if brk.count >= 4 {
                            brk[0] = .dum
                            brk[brk.count - 2] = .tak
                            brk[brk.count - 1] = .ka
                        }
                        self.activeIqaBeats = brk
                    } else {
                        self.activeIqaBeats = self.iqaOrnamented ? self.ornamentedBeats(from: target) : target
                    }
                } else {
                    let seqMode = max(self.iqaSequencerMode, self.iqaSequencerAB ? 1 : 0)
                    if nextStep == 0 && seqMode > 0 {
                        let slots = seqMode == 2 ? 3 : 2
                        self.iqaActiveSlot = (self.iqaActiveSlot + 1) % slots
                        self.iqaActiveSlotB = (self.iqaActiveSlot == 1)
                        let target: [IqaBeatKind] = self.iqaActiveSlot == 2 ? self.tertiaryIqa.beats : (self.iqaActiveSlot == 1 ? self.secondaryIqa.beats : self.currentIqa.beats)
                        self.activeIqaBeats = self.iqaOrnamented ? self.ornamentedBeats(from: target) : target
                    }
                }
                self.currentIqaStep = nextStep
                self.triggerCurrentBeat()
            }
        }
        timer.resume()
        transportTimer = timer
    }

    func triggerCurrentBeat() {
        if iqaCountInRemaining > 0 {
            audio.triggerDrum(.tak, velocity: 0.78)
            iqaCountInRemaining -= 1
            return
        }
        guard !activeIqaBeats.isEmpty else { return }
        let idx = currentIqaStep % activeIqaBeats.count
        let seqMode = max(iqaSequencerMode, iqaSequencerAB ? 1 : 0)
        let isFourthCycle = (iqaCycleCounter % 4 == 3)
        let isFillStep = iqaAutoFill && activeIqaBeats.count >= 4 && idx >= activeIqaBeats.count - 2 && ((seqMode > 0 || iqaChainEnabled) || isFourthCycle)
        let kind: IqaBeatKind = isFillStep ? (idx == activeIqaBeats.count - 2 ? .tak : .ka) : activeIqaBeats[idx]
        self.lastIqaStepAt = Date().timeIntervalSinceReferenceDate
        self.lastIqaWasFill = isFillStep
        let stepDur = 60.0 / Double(max(40, bpm)) * 0.5
        let swingDelaySec = (idx % 2 == 1 && iqaSwingAmount > 0.01) ? (stepDur * iqaSwingAmount) : 0.0
        let feelFrac = iqaRegionalFeel.timingOffsetFraction(step: idx, totalSteps: activeIqaBeats.count)
        let feelDelaySec = max(0.0, feelFrac * stepDur)
        let microSec = (idx < iqaStepMicroMs.count ? max(0.0, iqaStepMicroMs[idx] / 1000.0) : 0.0)
        let humanizeJitterSec = (idx > 0 && rhythmHumanize > 0.02) ? Double.random(in: 0.0...(rhythmHumanize * 0.014)) : 0.0
        let culturalSwingSec = max(0.0, iqaCulturalSwing.timingOffsetFraction(step: idx, totalSteps: activeIqaBeats.count) * stepDur)
        let totalDelaySec = swingDelaySec + feelDelaySec + culturalSwingSec + microSec + humanizeJitterSec
        let humanizeVelDelta = (idx > 0 && rhythmHumanize > 0.02) ? Double.random(in: (-rhythmHumanize * 0.12)...(rhythmHumanize * 0.08)) : 0.0
        let velMult = max(0.55, min(1.12, iqaRegionalFeel.velocityMultiplier(step: idx, kind: kind) + humanizeVelDelta))
        let ornament = iqaSubdivisionOrnament
        let kit = self.percussionKit
        let mixMode = self.iqaDrumMixMode
        let playIqaLayer = (mixMode == .iqaOnly || mixMode == .both)
        let playDrumLabLayer = (mixMode == .drumLabOnly || mixMode == .both || self.drumLabCoupled)
        let dlGain = (mixMode == .drumLabOnly) ? max(0.75, self.drumLabGain) : self.drumLabGain
        let dlKick = self.drumLabKickGain
        let dlSnare = self.drumLabSnareGain
        let dlHat = self.drumLabHatGain
        let fireBlock = {
            if kind != .rest {
                self.lastDrumHitAt = Date().timeIntervalSinceReferenceDate
                self.lastDrumHitKind = kind
            }
            if playIqaLayer && kind != .rest {
                let baseVel = min(1.0, 0.90 * velMult)
                switch kit {
                case .egyptianDarbuka:
                    self.audio.triggerDrum(kind, velocity: baseVel)
                case .turkishDarbuka:
                    if kind == .dum { self.audio.triggerDrum(.dum, velocity: baseVel * 0.92) }
                    else if kind == .tak { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.96) }
                    else { self.audio.triggerDrum(.ka, velocity: baseVel * 0.82) }
                case .clayDoholla:
                    if kind == .dum {
                        self.audio.triggerBendir(velocity: baseVel)
                        self.audio.triggerDrum(.dum, velocity: baseVel * 0.72)
                    } else if kind == .tak {
                        self.audio.triggerDaf(velocity: baseVel * 0.84)
                    } else {
                        self.audio.triggerDrum(.ka, velocity: baseVel * 0.55)
                    }
                case .classicRiqq:
                    if kind == .dum { self.audio.triggerDrum(.dum, velocity: baseVel * 0.82) }
                    self.audio.triggerRiqq(velocity: baseVel * (kind == .ka ? 0.65 : 0.92))
                case .sufiBendirDaf:
                    if kind == .dum { self.audio.triggerBendir(velocity: baseVel) }
                    else if kind == .tak { self.audio.triggerDaf(velocity: baseVel * 0.92) }
                    else { self.audio.triggerDaf(velocity: baseVel * 0.56) }
                case .persianTombak:
                    if kind == .dum { self.audio.triggerDrum(.dum, velocity: baseVel * 0.96) }
                    else if kind == .tak { self.audio.triggerDaf(velocity: baseVel * 0.88); self.audio.triggerDrum(.tak, velocity: baseVel * 0.48) }
                    else { self.audio.triggerDrum(.ka, velocity: baseVel * 0.74) }
                case .tablaBaya:
                    if kind == .dum { self.audio.triggerBendir(velocity: baseVel * 0.96) }
                    else if kind == .tak { self.audio.triggerDrumCode(Int32(SAYR_DRUM_TABLA_DAYAN.rawValue), velocity: baseVel * 0.94) }
                    else { self.audio.triggerDrumCode(Int32(SAYR_DRUM_TABLA_DAYAN.rawValue), velocity: baseVel * 0.56) }
                case .mridangam:
                    if kind == .dum { self.audio.triggerBendir(velocity: baseVel * 0.92); self.audio.triggerDrumCode(Int32(SAYR_DRUM_SURDO_ZABUMBA.rawValue), velocity: baseVel * 0.36) }
                    else if kind == .tak { self.audio.triggerDrumCode(Int32(SAYR_DRUM_TABLA_DAYAN.rawValue), velocity: baseVel * 0.95) }
                    else { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.66) }
                case .cajonPalmas:
                    if kind == .dum { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CAJON_BASS.rawValue), velocity: baseVel * 0.96) }
                    else if kind == .tak { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CAJON_SNARE.rawValue), velocity: baseVel * 0.92) }
                    else { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CLAP.rawValue), velocity: baseVel * 0.72) }
                case .pandeiroZabumba:
                    if kind == .dum { self.audio.triggerDrumCode(Int32(SAYR_DRUM_SURDO_ZABUMBA.rawValue), velocity: baseVel * 0.98); self.audio.triggerRiqq(velocity: baseVel * 0.24) }
                    else if kind == .tak { self.audio.triggerDarbukaSlap(velocity: baseVel * 0.86); self.audio.triggerRiqq(velocity: baseVel * 0.54) }
                    else { self.audio.triggerDrumCode(Int32(SAYR_DRUM_SHAKER_CAXIXI.rawValue), velocity: baseVel * 0.78) }
                case .atabaqueAgogo:
                    if kind == .dum { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_OPEN.rawValue), velocity: baseVel * 0.96); self.audio.triggerBendir(velocity: baseVel * 0.38) }
                    else if kind == .tak { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_SLAP.rawValue), velocity: baseVel * 0.94) }
                    else { self.audio.triggerDrumCode(Int32(SAYR_DRUM_AGOGO_BELL.rawValue), velocity: baseVel * 0.80) }
                case .congaClave:
                    if kind == .dum { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_OPEN.rawValue), velocity: baseVel * 0.96) }
                    else if kind == .tak { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CONGA_SLAP.rawValue), velocity: baseVel * 0.94) }
                    else { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CLAVE_WOOD.rawValue), velocity: baseVel * 0.84) }
                case .drumLabAcoustic:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel * 0.98) }
                    else if kind == .tak { self.audio.triggerDrumLabSnare(velocity: baseVel * 0.92) }
                    else { self.audio.triggerDrumLabHat(velocity: baseVel * 0.76) }
                case .drumLabJazzBrush:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel * 0.68) }
                    else if kind == .tak { self.audio.triggerDrumCode(Int32(SAYR_DRUM_RIMSHOT.rawValue), velocity: baseVel * 0.76); self.audio.triggerDrumCode(Int32(SAYR_DRUM_RIDE.rawValue), velocity: baseVel * 0.52) }
                    else { self.audio.triggerDrumCode(Int32(SAYR_DRUM_RIDE.rawValue), velocity: baseVel * 0.70) }
                case .drumLabFunkDry:
                    if kind == .dum { self.audio.triggerDrumLabKick(velocity: baseVel) }
                    else if kind == .tak { self.audio.triggerDrumLabSnare(velocity: baseVel * 0.98); self.audio.triggerDrumCode(Int32(SAYR_DRUM_RIMSHOT.rawValue), velocity: baseVel * 0.36) }
                    else { self.audio.triggerDrumLabHat(velocity: baseVel * 0.74) }
                case .drumLabElectronic:
                    if kind == .dum { self.audio.triggerDrumCode(Int32(SAYR_DRUM_808_SUB.rawValue), velocity: baseVel); self.audio.triggerDrumLabKick(velocity: baseVel * 0.55) }
                    else if kind == .tak { self.audio.triggerDrumCode(Int32(SAYR_DRUM_CLAP.rawValue), velocity: baseVel * 0.92); self.audio.triggerDrumLabSnare(velocity: baseVel * 0.52) }
                    else { self.audio.triggerDrumCode(Int32(SAYR_DRUM_OPEN_HAT.rawValue), velocity: baseVel * 0.76) }
                }
            }
            if playDrumLabLayer && dlGain > 0.02 {
                let customHits = self.drumLab.eventsToTrigger(atStep: idx, masterGain: dlGain, velMult: velMult)
                if !customHits.isEmpty {
                    for hit in customHits {
                        self.audio.triggerDrumCode(hit.voice.dspCode, velocity: hit.velocity)
                    }
                } else if !self.drumLab.tracks.contains(where: { $0.steps.contains(where: { $0 != DrumLabStepLevel.off.rawValue }) }) {
                    if kind == .dum && dlKick > 0.02 {
                        self.audio.triggerDrumLabKick(velocity: min(1.0, 0.94 * velMult * dlGain * dlKick))
                    } else if kind == .tak && dlSnare > 0.02 {
                        self.audio.triggerDrumLabSnare(velocity: min(1.0, 0.88 * velMult * dlGain * dlSnare))
                    }
                    if dlHat > 0.02 {
                        let hatAccent = (idx % 2 == 0) ? 0.68 : 0.38
                        self.audio.triggerDrumLabHat(velocity: min(1.0, hatAccent * dlGain * dlHat))
                    }
                }
            }
            if self.modalBackingTrackEnabled {
                let steps = self.activeEntity.steps24
                let ghammazQ = steps.count >= 5 ? steps[3] : 14
                if let bassOffsetQ = SayrModalBackingTrackEngine.bassQuarterToneOffset(
                    cycleIndex: self.iqaCycleCounter,
                    stepIndex: idx,
                    totalSteps: self.activeIqaBeats.count,
                    ghammazQ: ghammazQ
                ) {
                    let bassAbsQ = self.droneBaseOctaveQ() + self.rootQ + bassOffsetQ
                    self.playNote(quarterTone: bassAbsQ, velocity: 0.54, recordToMotif: false)
                }
            }
            // v25.0 Subdivision Ornaments (canceláveis no Stop/Panic)
            if ornament == .ghostKa && kind == .rest {
                self.scheduleAudioWork(after: stepDur * 0.5) { [weak self = self] in
                    self?.audio.triggerDrum(.ka, velocity: 0.36)
                }
            } else if ornament == .riqqRoll && idx % 2 == 1 {
                self.scheduleAudioWork(after: stepDur * 0.35) { [weak self = self] in
                    self?.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                    self?.audio.triggerRiqq(velocity: 0.48)
                }
                self.scheduleAudioWork(after: stepDur * 0.68) { [weak self = self] in
                    self?.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                    self?.audio.triggerRiqq(velocity: 0.58)
                }
            } else if ornament == .doubleTak && kind == .tak {
                self.scheduleAudioWork(after: stepDur * 0.45) { [weak self = self] in
                    self?.audio.triggerDrum(.tak, velocity: 0.62)
                }
            }
            let playRiqq = (self.iqaPolyrhythmLayer == 1)
                || (self.iqaPolyrhythmLayer == 2 && idx % 2 == 1)
                || (self.iqaPolyrhythmLayer == 3 && idx % 3 == 0)
                || isFillStep
            if playRiqq {
                self.lastRiqqHitAt = Date().timeIntervalSinceReferenceDate
                self.audio.triggerRiqq(velocity: idx == 0 || isFillStep ? 0.85 : 0.62)
            }
            // v30.0 + Frente 5 Multitrack Looper 4x playback synced to Iqa' clock & multi-cycle counter
            let looperHits = self.looper.eventsToTrigger(atStep: idx, cycleSteps: max(4, self.activeIqaBeats.count), globalCycle: self.iqaCycleCounter)
            for hit in looperHits {
                let vel = max(0.15, min(1.0, hit.event.velocity * hit.track.volume))
                self.playNote(quarterTone: hit.event.quarterTone, velocity: vel, recordToMotif: false)
            }
            if self.takhtEnsembleEnabled {
                let steps = self.activeEntity.steps24
                let ensBaseQ = self.playbackBaseOctaveQ(isChord: true) + self.rootQ
                switch kind {
                case .dum:
                    self.playNote(quarterTone: ensBaseQ, velocity: 0.50, recordToMotif: false)
                case .tak:
                    self.playNote(quarterTone: ensBaseQ + self.activeEntity.ghammazQ, velocity: 0.45, recordToMotif: false)
                case .ka where idx % 2 == 1:
                    let colorStep = steps.isEmpty ? 4 : steps[min(2, steps.count - 1)]
                    self.playNote(quarterTone: ensBaseQ + colorStep, velocity: 0.40, recordToMotif: false)
                default:
                    break
                }
            }
        }
        if totalDelaySec > 0.002 {
            DispatchQueue.main.asyncAfter(deadline: .now() + totalDelaySec) { fireBlock() }
        } else {
            fireBlock()
        }
    }

    public func tapTempo() {
        let now = Date()
        if let last = tapTimes.last, now.timeIntervalSince(last) > 2.2 { tapTimes.removeAll() }
        tapTimes.append(now)
        if tapTimes.count > 6 { tapTimes.removeFirst() }
        guard tapTimes.count >= 2 else { return }
        var sum = 0.0
        for i in 1..<tapTimes.count { sum += tapTimes[i].timeIntervalSince(tapTimes[i - 1]) }
        let avg = sum / Double(tapTimes.count - 1)
        if avg > 0.25 && avg < 1.6 {
            bpm = max(40, min(220, Int(round(60.0 / avg))))
            rescheduleTransportIfRunning()
        }
    }

}
