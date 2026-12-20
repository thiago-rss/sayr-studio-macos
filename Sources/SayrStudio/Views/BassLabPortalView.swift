import os
import SwiftUI

// MARK: - Hover & UI State (StateObject)

struct BassHoverInfo {
    let note: String
    let positionLabel: String
    let hz: Double
    let finger: String
    let role: String
}

@MainActor
final class BassLabUIState: ObservableObject {
    @Published var instrument: BassInstrumentKind = .electric4
    @Published var tuningId: String = "bass_4_std"
    @Published var technique: BassTechnique = .fingerstyle
    @Published var fingering: BassFingeringSystem = .onePerFret
    @Published var clarityMode: BassClarityMode = .fullNeck
    @Published var positionStartSemi: Int = 0
    @Published var positionSpanSemi: Int = 5
    @Published var grooveStyle: BassGrooveStyle = .walkingJazz
    @Published var showQuarterToneGuides: Bool = true
    @Published var showBassStaff: Bool = true
    @Published var lastPlayedNote: String = "E1"
    @Published var lastPlayedHz: Double = 41.20
    @Published var lastPlayedQ: Int = 56
    @Published var lastPlayedString: String = "4ª · E1"
    @Published var lastPlayedFinger: String = "0"
    @Published var lastPluckedStringIdx: Int = -1
    @Published var lastPluckedPitchClassQ: Int = -1
    @Published var activeCellKey: String? = nil
    @Published var vibrations: [BassStringVibration] = []
    @Published var hoverInfo: BassHoverInfo? = nil
    @Published var hoverPoint: CGPoint = .zero
    @Published var activeGlissString: Int = -1
    @Published var activeGlissCents: Double = 0.0
    @Published var activeGlissVirtualPt: CGPoint = .zero
    @Published var isPlayingGroove: Bool = false
    @Published var activeGrooveStep: Int = -1
    var dragOrigin: CGPoint? = nil
    let grooveTaskLock = OSAllocatedUnfairLock<Task<Void, Never>?>(initialState: nil)

    deinit {
        grooveTaskLock.withLock { task in
            task?.cancel()
            task = nil
        }
    }

    var currentTuning: BassTuningPreset {
        BassTuningPreset.find(tuningId)
    }

    func stopGroove() {
        grooveTaskLock.withLock { task in
            task?.cancel()
            task = nil
        }
        isPlayingGroove = false
        activeGrooveStep = -1
    }
}

// MARK: - Sayr BassLab Portal View (Sculptural Atelier Low-End & Fretless 24-TET Studio)

public struct BassLabPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject var ui = BassLabUIState()
    @StateObject var capsule = SayrCapsuleController()

    // Virtual Luthiery Stage Frame (1180 × 440 — long-scale bass proportions)
    let vW: CGFloat = 1180.0
    let vH: CGFloat = 440.0
    let vNutX: CGFloat = 186.0
    let vNeckEndX: CGFloat = 956.0
    let vTopY: CGFloat = 118.0
    let vBottomY: CGFloat = 326.0
    let vCenterY: CGFloat = 222.0
    let vTaperNutScale: CGFloat = 0.74
    let vTaperEndScale: CGFloat = 1.06
    let vFarX: CGFloat = 1164.0
    let vBridgeX: CGFloat = 1044.0

    public init(state: StudioState) {
        self.state = state
    }

    var maxSemitones: Int {
        ui.instrument.maxQuarterTones / 2
    }

    public var body: some View {
        let p = state.palette
        let arch = state.architecture
        let entity = state.activeEntity
        let tuning = ui.currentTuning
        let activeFormId = state.effectiveOudFormId
        let formOption = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(spacing: 8) {
            // 1. Central 4-Selector Floating Command Capsule (Atelier Parity with Oud & FretLab)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(
                        id: 0,
                        icon: "tuningfork",
                        kicker: SayrStrings.t("capsule.bass.tuning", lang: state.appLanguage),
                        value: "\(ui.instrument.title) · \(tuning.shortName) · \(Int(state.a4Hz))Hz",
                        popoverWidth: 560,
                        popoverMaxHeight: 580
                    ),
                    SayrCommandSegment(
                        id: 1,
                        icon: "music.note.list",
                        kicker: "\(entity.mode.label) & \(SayrStrings.t("label.root", lang: state.appLanguage))",
                        value: (state.showIntiqalOverlay && entity.mode == .maqam ? "\(entity.shortName) → \(state.intiqalTargetMaqam.name)" : entity.shortName) + " · \(state.currentRoot.label)",
                        popoverWidth: 720,
                        popoverMaxHeight: 620
                    ),
                    SayrCommandSegment(
                        id: 2,
                        icon: "sparkles",
                        kicker: SayrStrings.t("capsule.bass.neck", lang: state.appLanguage),
                        value: "\(formOption.label) · \(ui.fingering.label) · \(ui.clarityMode.label)",
                        popoverWidth: 540,
                        popoverMaxHeight: 500
                    ),
                    SayrCommandSegment(
                        id: 3,
                        icon: "slider.horizontal.3",
                        kicker: SayrStrings.t("capsule.bass.articulation", lang: state.appLanguage),
                        value: "\(ui.technique.label)" + (state.droneEnabled ? " · Drone" : ""),
                        popoverWidth: 480,
                        popoverMaxHeight: 540
                    )
                ],
                controller: capsule
            ) { idx in
                bassPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .zIndex(60)

            // 2. Scrollable Open-Air Sculptural Bass Stage + Bass Clef Staff + Controls + Theory Deck
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 10) {
                    // Interactive Bass Clef Staff (𝄢)
                    if ui.showBassStaff {
                        BassClefStaffView(
                            entity: entity,
                            rootQ: state.rootQ,
                            activeQ: ui.lastPlayedQ,
                            activeNoteLabel: ui.lastPlayedNote,
                            activeHz: ui.lastPlayedHz,
                            clefTitle: SayrStrings.t("bass.clef_f", lang: state.appLanguage),
                            palette: p,
                            arch: arch
                        ) { tappedQ in
                            playBassPitch(absQ: Double(tappedQ), stringIdx: -1, qOffset: 0, velocity: ui.technique.velocity)
                        }
                        .padding(.horizontal, 18)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // Open-Air Sculptural Bass Protagonist (60fps Canvas + Metal Dream-Matter Aura)
                    GeometryReader { geo in
                        let normFocus = CGPoint(
                            x: ui.hoverInfo != nil ? (ui.hoverPoint.x / max(1, geo.size.width)) : 0.50,
                            y: ui.hoverInfo != nil ? (ui.hoverPoint.y / max(1, geo.size.height)) : 0.50
                        )
                        let stageEnergy = min(1.0, max(Double(state.telemetry.rmsLevel) * 2.4, state.droneEnabled ? 0.30 : 0.0))

                        ZStack(alignment: .topLeading) {
                            if SayrMetalRuntime.shared.isHarmonicFieldAvailable {
                                SayrDreamFieldMetalView(
                                    atmosphere: state.soundBodyAtmosphere,
                                    nodalOverlay: state.showHarmonicNodesOverlay,
                                    normalizedFocus: normFocus,
                                    energy: stageEnergy,
                                    palette: p
                                )
                                .frame(width: geo.size.width * 0.98, height: geo.size.height * 0.96)
                                .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                                .allowsHitTesting(false)
                            } else if SayrMetalRuntime.shared.isDreamMatterAvailable {
                                SayrDreamMatterMetalView(
                                    normalizedFocus: normFocus,
                                    energy: stageEnergy,
                                    palette: p
                                )
                                .frame(width: geo.size.width * 0.98, height: geo.size.height * 0.96)
                                .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                                .allowsHitTesting(false)
                            } else {
                                Ellipse()
                                    .fill(
                                        RadialGradient(
                                            colors: [p.stageSpot, p.stageSpot.opacity(0.20), Color.clear],
                                            center: .center,
                                            startRadius: 24,
                                            endRadius: max(geo.size.width, geo.size.height) * 0.56
                                        )
                                    )
                                    .frame(width: geo.size.width * 0.96, height: geo.size.height * 0.94)
                                    .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                                    .allowsHitTesting(false)
                            }

                            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                                let now = timeline.date.timeIntervalSinceReferenceDate
                                Canvas { ctx, size in
                                    let xf = virtualTransform(in: size)
                                    ctx.translateBy(x: xf.offsetX, y: xf.offsetY)
                                    ctx.scaleBy(x: xf.scale, y: xf.scale)
                                    if state.leftHandedMode {
                                        ctx.translateBy(x: vW, y: 0)
                                        ctx.scaleBy(x: -1, y: 1)
                                    }
                                    let hoverVirt = ui.hoverInfo != nil ? screenToVirtual(ui.hoverPoint, in: size) : nil
                                    drawVirtualBass(
                                        ctx: &ctx,
                                        now: now,
                                        palette: p,
                                        entity: entity,
                                        tuning: tuning,
                                        formId: activeFormId,
                                        hoverVirtual: hoverVirt
                                    )
                                }
                                .drawingGroup()
                                .shadow(color: p.stageShadow, radius: 22, y: 12)
                                .contentShape(Rectangle())
                                .onContinuousHover { phase in
                                    switch phase {
                                    case .active(let loc):
                                        ui.hoverPoint = loc
                                        let vPt = screenToVirtual(loc, in: geo.size)
                                        ui.hoverInfo = computeHoverInfo(at: vPt, tuning: tuning, entity: entity)
                                    case .ended:
                                        ui.hoverInfo = nil
                                    }
                                }
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { val in
                                            let vPt = screenToVirtual(val.location, in: geo.size)
                                            handleVirtualDrag(at: vPt, screenLoc: val.location, tuning: tuning)
                                        }
                                        .onEnded { _ in
                                            ui.dragOrigin = nil
                                            ui.activeCellKey = nil
                                            ui.activeGlissString = -1
                                            ui.activeGlissCents = 0.0
                                            state.audio.setPitchBend(cents: 0.0)
                                        }
                                )
                            }

                            // Floating Frosted Hover Telemetry Pill
                            if let info = ui.hoverInfo {
                                HStack(spacing: 8) {
                                    Text(info.note)
                                        .font(.system(size: 12, weight: .bold, design: .serif))
                                        .foregroundStyle(p.brass)
                                    Text(info.positionLabel)
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                    Text(String(format: "%.2f Hz", info.hz))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(p.micro)
                                    if !info.finger.isEmpty {
                                        Text("Dedo \(info.finger)")
                                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.statusOk)
                                    }
                                    Text(info.role)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(p.muted)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5.5)
                                .sayrSmokeGlass(
                                    palette: p,
                                    cornerRadius: 999,
                                    material: .popover,
                                    tintOpacity: p.isLight ? 0.74 : 0.66,
                                    borderAccent: p.brass.opacity(0.48),
                                    shadowRadius: 10
                                )
                                .position(
                                    x: min(max(150, ui.hoverPoint.x), max(150, geo.size.width - 150)),
                                    y: max(22, ui.hoverPoint.y - 28)
                                )
                                .allowsHitTesting(false)
                            }
                        }
                    }
                    .frame(height: state.workbenchOpen ? 378 : 458)
                    .clipped()
                    .sayrStageWell(palette: p, arch: arch)
                    .padding(.horizontal, 14)

                    // 3. Centered Single-Row Stage Strip (Adaptive with Horizontal Scroll on Narrow Windows)
                    let stageStrip = HStack(spacing: 6) {
                        // Quick Instrument Switcher
                        ForEach(BassInstrumentKind.allCases) { kind in
                            SayrStageToolbarPill(title: kind.shortTitle, isActive: ui.instrument == kind, palette: p, arch: arch) {
                                selectInstrument(kind)
                            }
                        }

                        Divider().frame(height: 16).overlay(p.line)

                        // Clarity Modes
                        ForEach(BassClarityMode.allCases) { cm in
                            let active = (cm == .free && entity.mode == .free) || (entity.mode != .free && ui.clarityMode == cm)
                            SayrStageToolbarPill(title: cm.label, isActive: active, palette: p, arch: arch) {
                                withAnimation(.easeOut(duration: 0.16)) {
                                    applyClarityMode(cm)
                                }
                            }
                        }

                        if entity.mode != .free && ui.clarityMode == .position {
                            HStack(spacing: 3) {
                                Button {
                                    ui.positionStartSemi = max(0, ui.positionStartSemi - 1)
                                } label: {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(p.brass)
                                        .frame(width: 20, height: 20)
                                        .background(Circle().fill(p.brass.opacity(0.14)))
                                }
                                .buttonStyle(.plain)
                                let winEnd = min(maxSemitones, ui.positionStartSemi + ui.positionSpanSemi)
                                Text("\(ui.positionStartSemi)–\(winEnd)")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.ink)
                                Button {
                                    ui.positionStartSemi = min(max(0, maxSemitones - ui.positionSpanSemi), ui.positionStartSemi + 1)
                                } label: {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(p.brass)
                                        .frame(width: 20, height: 20)
                                        .background(Circle().fill(p.brass.opacity(0.14)))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Divider().frame(height: 16).overlay(p.line)

                        // Fingering Toggle
                        ForEach(BassFingeringSystem.allCases) { sys in
                            SayrStageToolbarPill(title: sys.label, isActive: ui.fingering == sys, accent: p.micro, palette: p, arch: arch) {
                                ui.fingering = sys
                            }
                        }

                        Divider().frame(height: 16).overlay(p.line)

                        // Staff & Quarter-tone guides
                        SayrStageToolbarPill(title: SayrStrings.t("bass.staff", lang: state.appLanguage), icon: "music.quarternote.3", isActive: ui.showBassStaff, palette: p, arch: arch) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.showBassStaff.toggle() }
                        }

                        if ui.instrument.isFretless {
                            SayrStageToolbarPill(title: SayrStrings.t("bass.quarter_guides", lang: state.appLanguage), icon: "line.3.horizontal.decrease", isActive: ui.showQuarterToneGuides, accent: p.micro, palette: p, arch: arch) {
                                ui.showQuarterToneGuides.toggle()
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .sayrSmokeGlass(
                        palette: p,
                        cornerRadius: 999,
                        material: .hudWindow,
                        tintOpacity: p.isLight ? 0.56 : 0.44,
                        shadowRadius: 10
                    )

                    ViewThatFits(in: .horizontal) {
                        stageStrip.frame(maxWidth: .infinity, alignment: .center)
                        ScrollView(.horizontal, showsIndicators: false) {
                            stageStrip.padding(.horizontal, 14)
                        }
                    }
                    .padding(.horizontal, 14)

                    // 4. Compact Centered Groove & Live Low-End Telemetry Dock
                    let grooveDock = HStack(spacing: 10) {
                        // Bass Clef Telemetry
                        HStack(spacing: 6) {
                            Text("𝄢")
                                .font(.system(size: 18))
                                .foregroundStyle(p.brass)
                            Text(ui.lastPlayedNote)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.ink)
                            Text(String(format: "%.2f Hz", ui.lastPlayedHz))
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.brass)
                            Text("· \(ui.technique.shortLabel)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(p.muted)
                        }

                        Divider().frame(height: 16).overlay(p.line)

                        // Groove Styles
                        ForEach(BassGrooveStyle.allCases) { style in
                            let active = ui.grooveStyle == style
                            Button {
                                ui.grooveStyle = style
                                if ui.isPlayingGroove {
                                    ui.stopGroove()
                                    toggleGroovePlayback(entity: entity)
                                }
                            } label: {
                                Text(style.label)
                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                    .foregroundStyle(active ? p.ground : p.ink.opacity(0.84))
                                    .padding(.horizontal, 8.5)
                                    .padding(.vertical, 4.5)
                                    .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            toggleGroovePlayback(entity: entity)
                        } label: {
                            Label(SayrStrings.t(ui.isPlayingGroove ? "bass.stop_line" : "bass.play_line", lang: state.appLanguage), systemImage: ui.isPlayingGroove ? "stop.fill" : "play.fill")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(p.ground)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(ui.isPlayingGroove ? p.micro : p.statusOk))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5.5)
                    .sayrSmokeGlass(
                        palette: p,
                        cornerRadius: 999,
                        material: .hudWindow,
                        tintOpacity: p.isLight ? 0.56 : 0.44,
                        shadowRadius: 10
                    )

                    ViewThatFits(in: .horizontal) {
                        grooveDock.frame(maxWidth: .infinity, alignment: .center)
                        ScrollView(.horizontal, showsIndicators: false) {
                            grooveDock.padding(.horizontal, 14)
                        }
                    }
                    .padding(.horizontal, 14)

                    // 5. Quiet Centered Legend Strip (matching Oud & FretLab)
                    if entity.mode == .free {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10))
                                .foregroundStyle(p.brass)
                            Text(ui.instrument.isFretless ? "Modo Livre Fretless · Arraste horizontalmente para glissando 24-TET ou escolha um Maqam no topo" : "Modo Livre · Toque no braço ou selecione uma escala no menu superior")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(p.muted)
                        }
                        .opacity(0.84)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 18)
                    } else {
                        let cb = state.colorblindMode.isEnabled
                        let legend = HStack(spacing: 14) {
                            SayrLegendBadge(color: p.luthier.rootGem, label: SayrStrings.t("legend.root", lang: state.appLanguage), glyph: .root, colorblindActive: cb, palette: p)
                            SayrLegendBadge(color: p.luthier.ghammazGem, label: SayrStrings.t("legend.dominant", lang: state.appLanguage), glyph: .ghammaz, colorblindActive: cb, palette: p)
                            SayrLegendBadge(color: p.luthier.microGem, label: ui.instrument.isFretless ? "Quarto de Tom (-50¢)" : "Bend -50¢", glyph: .micro, colorblindActive: cb, palette: p)
                            if state.showIntiqalOverlay && entity.mode == .maqam {
                                SayrLegendBadge(color: p.statusOk, label: SayrStrings.t("legend.pivot", lang: state.appLanguage), glyph: .standard, colorblindActive: cb, palette: p)
                                SayrLegendBadge(color: p.accentBlue, label: "→ \(state.intiqalTargetMaqam.name)", glyph: .modulation, colorblindActive: cb, palette: p)
                            }
                            if ui.instrument.isAcousticUpright {
                                SayrLegendBadge(color: p.brass, label: "Simandl 1–2–4 · Thumb 12ª", glyph: .standard, colorblindActive: cb, palette: p)
                            }
                        }
                        .opacity(0.82)

                        ViewThatFits(in: .horizontal) {
                            legend.frame(maxWidth: .infinity, alignment: .center)
                            ScrollView(.horizontal, showsIndicators: false) {
                                legend.padding(.horizontal, 18)
                            }
                        }
                        .padding(.horizontal, 18)
                    }

                    // 6. Floating Bottom Workbench Deck (Theory, Neighbors, Study Guide, Chords, Tools)
                    if state.workbenchOpen {
                        SayrWorkbenchResizeHandle(palette: p) { delta in
                            state.workbenchHeight = min(440, max(195, state.workbenchHeight - delta * 0.25))
                        }
                        StudioWorkbenchView(state: state, instrumentKind: .basslab)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else {
                        StudioWorkbenchCollapsedPill(state: state) { tab in
                            state.activeWorkbenchTab = tab
                            if tab == .earTrainer && state.earQuestion == nil {
                                state.nextEarQuestion()
                            }
                            state.workbenchOpen = true
                        }
                        .padding(.top, 4)
                        .padding(.bottom, 16)
                    }
                }
            }
        }
        .onAppear {
            ui.tuningId = state.bassTuningId
            state.coerceTimbreForActivePortal(silent: true)
        }
        .onChange(of: ui.tuningId) { _, newId in
            if state.bassTuningId != newId {
                state.bassTuningId = newId
                state.persistPrefs()
            }
        }
        .onDisappear {
            ui.stopGroove()
        }
    }

    // MARK: - 4-Selector Popover Contents

    @ViewBuilder
    private func bassPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Baixo, Afinação, Diapasão A4 & Afinador de Cordas Soltas em Hz
            let presets = BassTuningPreset.presets(for: ui.instrument)
            let tuning = ui.currentTuning
            VStack(alignment: .leading, spacing: 11) {
                SayrPopoverField("Modelo de Baixo (Elétrico · Fretless · 3/4 · 4/4)", palette: p) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                        ForEach(BassInstrumentKind.allCases) { kind in
                            let active = ui.instrument == kind
                            Button {
                                selectInstrument(kind)
                            } label: {
                                Text(kind.title)
                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.22 : 0.24) : p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                                    .overlay(Capsule().stroke(active ? p.brass.opacity(0.68) : p.line.opacity(0.35), lineWidth: 0.9))
                                    .foregroundStyle(active ? p.brass : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 12) {
                    SayrPopoverField("Afinação (\(tuning.stringCount) Cordas)", palette: p) {
                        Picker("Afinação", selection: $ui.tuningId) {
                            ForEach(presets) { preset in
                                Text(preset.name).tag(preset.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    SayrPopoverField("Referência A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                        Slider(value: $state.a4Hz, in: 415...446, step: 1)
                            .tint(p.brass)
                            .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                    }
                }

                // Inline Bass Open-String Tuner & YIN Strobe
                bassInlineTunerPanel(tuning: tuning, palette: p)
            }

        case 1: // Catálogo completo de Maqamat, Blocos, Escalas, Acordes, Cadências & Tônica
            SayrEntityCatalogBrowser(
                state: state,
                showModulation: true,
                showRootControls: true,
                onSelect: { capsule.close() }
            )

        case 2: // Braço, Forma, Dedilhado, Posição & Visualização
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], alignment: .leading, spacing: 10) {
                    SayrPopoverField("Forma do Instrumento (16 Estilos)", palette: p) {
                        Picker("Forma", selection: Binding(
                            get: { state.artisticFormOverride },
                            set: { state.artisticFormOverride = $0; state.persistPrefs() }
                        )) {
                            Text("Automática (segue o Tema)").tag("auto")
                            ForEach(SayrArtisticFormCatalog.forms) { form in
                                Text(form.label).tag(form.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    SayrPopoverField("Sistema de Dedilhado", palette: p) {
                        Picker("Dedilhado", selection: $ui.fingering) {
                            ForEach(BassFingeringSystem.allCases) { sys in
                                Text(sys.label).tag(sys)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    SayrPopoverField("Clareza / Janela", palette: p) {
                        Picker("Clareza", selection: Binding(
                            get: { ui.clarityMode },
                            set: { applyClarityMode($0) }
                        )) {
                            ForEach(BassClarityMode.allCases) { cm in
                                Text(cm.label).tag(cm)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    SayrPopoverField("Rótulos no Braço", palette: p) {
                        Picker("Rótulos", selection: Binding(
                            get: { state.neckLabelMode },
                            set: { state.neckLabelMode = $0; state.persistPrefs() }
                        )) {
                            ForEach(NeckLabelMode.allCases) { mode in
                                Text(mode.label).tag(mode)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    SayrPopoverField("Pauta & Guias", palette: p) {
                        HStack(spacing: 6) {
                            SayrPopoverChip("Pauta 𝄢", isActive: ui.showBassStaff, palette: p) {
                                ui.showBassStaff.toggle()
                            }
                            SayrPopoverChip("Guias ¼ Tom", isActive: ui.showQuarterToneGuides, palette: p, accent: p.micro) {
                                ui.showQuarterToneGuides.toggle()
                            }
                        }
                    }
                }

                SayrPopoverField("Ergonomia", palette: p) {
                    HStack(spacing: 6) {
                        SayrPopoverChip("Modo Canhoto", isActive: state.leftHandedMode, palette: p) {
                            state.leftHandedMode.toggle(); state.persistPrefs()
                        }
                        SayrPopoverChip("Comparar Intiqal", isActive: state.showIntiqalOverlay, palette: p, accent: p.accentBlue) {
                            state.showIntiqalOverlay.toggle(); state.persistPrefs()
                        }
                    }
                }
            }

        default: // Articulação + Timbre & Efeitos
            VStack(alignment: .leading, spacing: 10) {
                SayrPopoverField("Articulação & Mão Direita", palette: p) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                        ForEach(BassTechnique.allCases) { tech in
                            let active = ui.technique == tech
                            Button {
                                ui.technique = tech
                                syncBassTimbre()
                            } label: {
                                Text(tech.label)
                                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(active ? p.micro.opacity(0.22) : p.ink.opacity(0.05)))
                                    .overlay(Capsule().stroke(active ? p.micro.opacity(0.65) : p.line.opacity(0.32), lineWidth: 0.85))
                                    .foregroundStyle(active ? p.micro : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                SayrToneAndEffectsPopoverView(state: state, portal: .basslab) {
                    capsule.close()
                }
            }
        }
    }

    private func bassInlineTunerPanel(tuning: BassTuningPreset, palette p: SayrPalette) -> some View {
        let latest = state.pitchHistory.last
        let cents = latest?.centsDeviation ?? 0.0
        let accent: Color = latest == nil ? p.muted : (abs(cents) <= 4.0 ? p.statusOk : (abs(cents) <= 15.0 ? p.brass : p.micro))

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("AFINADOR DE BAIXO · CORDA SOLTA (28 Hz+)", systemImage: "tuningfork")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                Spacer()
                Button {
                    state.toggleMic()
                } label: {
                    HStack(spacing: 4) {
                        Circle().fill(state.micListening ? p.statusDanger : p.muted.opacity(0.6)).frame(width: 6, height: 6)
                        Text(state.micListening ? "Mic Ativo (YIN)" : "Ativar Mic")
                            .font(.system(size: 9.5, weight: .semibold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.18) : p.ink.opacity(0.06)))
                    .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 5) {
                ForEach(tuning.stringsTopToBottom.reversed()) { str in
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(str.openQ), a4Hz: state.a4Hz)
                    Button {
                        triggerBassPluck(stringIndex: str.index, qOffset: 0, absQ: Double(str.openQ), velocity: ui.technique.velocity)
                    } label: {
                        VStack(spacing: 1) {
                            Text(str.label)
                                .font(.system(size: 11.5, weight: .bold, design: .serif))
                                .foregroundStyle(p.ink)
                            Text(String(format: "%.1f Hz", hz))
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundStyle(p.brass)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.07)))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(p.brass.opacity(0.28), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
            }

            if let cur = latest {
                HStack {
                    Text("Leitura YIN: \(cur.noteLabel)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent)
                    Spacer()
                    Text(String(format: "%+.1f¢ · %.2f Hz", cents, cur.frequencyHz))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(accent)
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.panel.opacity(p.isLight ? 0.45 : 0.34)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.brass.opacity(0.28), lineWidth: 0.85))
    }

    // MARK: - Virtual Frame Geometry (1180 × 440)

    func virtualTransform(in size: CGSize) -> (scale: CGFloat, offsetX: CGFloat, offsetY: CGFloat) {
        let padX: CGFloat = 12
        let padY: CGFloat = 8
        let availW = max(100, size.width - padX * 2)
        let availH = max(80, size.height - padY * 2)
        let scale = min(availW / vW, availH / vH)
        let drawW = vW * scale
        let drawH = vH * scale
        return (scale, (size.width - drawW) * 0.5, (size.height - drawH) * 0.5)
    }

    func screenToVirtual(_ pt: CGPoint, in size: CGSize) -> CGPoint {
        let xf = virtualTransform(in: size)
        var vx = (pt.x - xf.offsetX) / max(0.001, xf.scale)
        let vy = (pt.y - xf.offsetY) / max(0.001, xf.scale)
        if state.leftHandedMode {
            vx = vW - vx
        }
        return CGPoint(x: vx, y: vy)
    }

    /// Progressive geometric fret spacing (long-scale 34" bass feel)
    func vSemiX(_ semi: Double) -> CGFloat {
        if semi <= 0 { return vNutX }
        let clamped = min(Double(maxSemitones), max(0.0, semi))
        let decay = 0.958
        let sumAll = (1.0 - pow(decay, Double(maxSemitones))) / (1.0 - decay)
        let sumPart = (1.0 - pow(decay, clamped)) / (1.0 - decay)
        let ratio = sumPart / max(0.0001, sumAll)
        return vNutX + CGFloat(ratio) * (vNeckEndX - vNutX)
    }

    func vSemiCenterX(_ semi: Int) -> CGFloat {
        if semi <= 0 { return vNutX }
        return (vSemiX(Double(semi - 1)) + vSemiX(Double(semi))) * 0.5
    }

    func vQuarterToneX(_ qOffset: Int) -> CGFloat {
        if qOffset <= 0 { return vNutX }
        if ui.instrument.isFretless {
            return vSemiX(Double(qOffset) * 0.5)
        }
        let semi = qOffset / 2
        return vSemiCenterX(semi)
    }

    func vHalfH(atX x: CGFloat, stringCount: Int) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        let countScale: CGFloat = stringCount >= 6 ? 1.18 : (stringCount == 5 ? 1.08 : 0.96)
        let halfSpan = (vBottomY - vTopY) * 0.5 * countScale
        let scale = vTaperNutScale + (vTaperEndScale - vTaperNutScale) * t
        return halfSpan * scale
    }

    func vStringY(index: Int, total: Int, atX x: CGFloat) -> CGFloat {
        let spread: CGFloat = total >= 6 ? 0.84 : (total == 5 ? 0.81 : 0.76)
        let hh = vHalfH(atX: x, stringCount: total) * spread
        let frac = total > 1 ? CGFloat(index) / CGFloat(total - 1) : 0.5
        return vCenterY - hh + frac * (hh * 2.0)
    }

    func semiInFocusRange(_ semi: Int) -> Bool {
        switch ui.clarityMode {
        case .free: return false
        case .fullNeck: return true
        case .firstOctave: return semi <= 12
        case .position:
            let end = min(maxSemitones, ui.positionStartSemi + ui.positionSpanSemi)
            return semi >= ui.positionStartSemi && semi <= end
        }
    }

    // MARK: - Interaction, Selection & Audio Physics

    private func selectInstrument(_ kind: BassInstrumentKind) {
        ui.instrument = kind
        ui.tuningId = kind.defaultTuningId
        ui.vibrations.removeAll()
        switch kind {
        case .electric4, .electric5, .electric6:
            ui.technique = .fingerstyle
            ui.fingering = .onePerFret
        case .fretless24:
            ui.technique = .fretlessMwah
            ui.fingering = .onePerFret
            ui.showQuarterToneGuides = true
        case .upright34, .upright44:
            ui.technique = .pizzicato
            ui.fingering = .simandl
        }
        syncBassTimbre()
        state.whisper("BassLab: \(kind.title) (\(ui.currentTuning.signature))")
    }

    private func applyClarityMode(_ mode: BassClarityMode) {
        ui.clarityMode = mode
        if mode == .free {
            state.entityMode = .free
        } else if state.entityMode == .free {
            state.entityMode = .maqam
        }
    }

    private func syncBassTimbre() {
        let uprightIR: Double = ui.instrument.isFullConcert44 ? 0.72 : (ui.instrument.isAcousticUpright ? 0.62 : 0.32)
        state.acousticTimbre = ui.technique.timbre
        state.rishaPosition = ui.technique.brightness
        state.irMix = uprightIR
        state.syncAcousticModel()
    }

    private func resolveQuarterToneOffset(atVirtualX vx: CGFloat, isFretless: Bool) -> Double {
        if vx <= vNutX + 4 { return 0.0 }
        let ratio = max(0.0, min(1.0, Double((vx - vNutX) / max(1, vNeckEndX - vNutX))))
        let decay = 0.958
        let sumAll = (1.0 - pow(decay, Double(maxSemitones))) / (1.0 - decay)
        let targetSum = ratio * sumAll
        let inner = max(0.0001, 1.0 - targetSum * (1.0 - decay))
        let semiFloat = max(0.0, min(Double(maxSemitones), log(inner) / log(decay)))
        if isFretless {
            return min(Double(ui.instrument.maxQuarterTones), (semiFloat * 2.0).rounded())
        } else {
            let fret = max(1, min(maxSemitones, Int(ceil(semiFloat))))
            return Double(fret * 2)
        }
    }

    private func computeHoverInfo(at vPt: CGPoint, tuning: BassTuningPreset, entity: ActiveEntitySnapshot) -> BassHoverInfo? {
        guard vPt.x >= vNutX - 24 && vPt.x <= vNeckEndX + 14 else { return nil }
        let strings = tuning.stringsTopToBottom
        let cx = max(vNutX, min(vNeckEndX, vPt.x))
        var bestIdx = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for i in 0..<strings.count {
            let d = abs(vPt.y - vStringY(index: i, total: strings.count, atX: cx))
            if d < bestDist { bestDist = d; bestIdx = i }
        }
        guard bestDist < 28 else { return nil }

        let qOffset = Int(resolveQuarterToneOffset(atVirtualX: vPt.x, isFretless: ui.instrument.isFretless))
        let absQ = strings[bestIdx].openQ + qOffset
        let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(absQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
        let steps24 = Set(entity.steps24)
        let role: String
        if entity.mode == .free { role = "Livre" }
        else if relQ == entity.activeRootOffsetQ { role = "Tônica" }
        else if steps24.contains(relQ) { role = entity.mode.label }
        else if steps24.contains((relQ + 1) % 24) { role = "Quarto de Tom" }
        else { role = "Fora do modo" }

        let semi = qOffset / 2
        let posLbl = qOffset == 0 ? "Solta" : (ui.instrument.isFretless ? String(format: "%.1f st", Double(qOffset) * 0.5) : "Casa \(semi)")
        let finger = ui.fingering.fingerLabel(forSemitone: semi)
        return BassHoverInfo(
            note: MicrotonalTheory.noteLabel(forQuarterTone: absQ),
            positionLabel: posLbl,
            hz: hz,
            finger: finger,
            role: role
        )
    }

    private func handleVirtualDrag(at vPt: CGPoint, screenLoc: CGPoint, tuning: BassTuningPreset) {
        let strings = tuning.stringsTopToBottom
        let count = strings.count
        guard count > 0 else { return }

        // 1. Check headstock tuning pegs (left of nut)
        if vPt.x < vNutX - 18 {
            if ui.dragOrigin == nil {
                ui.dragOrigin = screenLoc
                for i in 0..<count {
                    let pegPt = headstockPegPoint(index: i, total: count)
                    if hypot(vPt.x - pegPt.x, vPt.y - pegPt.y) < 26 {
                        triggerBassPluck(stringIndex: i, qOffset: 0, absQ: Double(strings[i].openQ), velocity: ui.technique.velocity)
                        return
                    }
                }
            }
            return
        }

        // 2. Check body / pickup click -> preview active bass groove/scale
        if vPt.x > vNeckEndX + 20 && ui.dragOrigin == nil {
            ui.dragOrigin = screenLoc
            toggleGroovePlayback(entity: state.activeEntity)
            return
        }

        let cx = max(vNutX, min(vNeckEndX, vPt.x))
        var bestIdx = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for i in 0..<count {
            let d = abs(vPt.y - vStringY(index: i, total: count, atX: cx))
            if d < bestDist { bestDist = d; bestIdx = i }
        }
        guard bestDist < 42 else { return }

        let qOffset = resolveQuarterToneOffset(atVirtualX: vPt.x, isFretless: ui.instrument.isFretless)
        let cellKey = "\(bestIdx)_\(Int(qOffset))"

        if ui.dragOrigin == nil {
            ui.dragOrigin = screenLoc
            ui.activeCellKey = cellKey
            ui.activeGlissString = bestIdx
            ui.activeGlissVirtualPt = vPt
            let absQ = Double(strings[bestIdx].openQ) + qOffset
            triggerBassPluck(stringIndex: bestIdx, qOffset: qOffset, absQ: absQ, velocity: ui.technique.velocity)
        } else if ui.instrument.isFretless {
            // Continuous horizontal fretless 24-TET glissando
            ui.activeGlissVirtualPt = vPt
            if ui.activeCellKey != cellKey {
                ui.activeCellKey = cellKey
                let absQ = Double(strings[bestIdx].openQ) + qOffset
                triggerBassPluck(stringIndex: bestIdx, qOffset: qOffset, absQ: absQ, velocity: ui.technique.velocity * 0.88)
            }
            let dy = Double((ui.dragOrigin?.y ?? screenLoc.y) - screenLoc.y)
            let vibratoCents = max(-50.0, min(50.0, dy * 1.1))
            ui.activeGlissCents = vibratoCents
            state.audio.setPitchBend(cents: vibratoCents)
        } else if let origin = ui.dragOrigin {
            // Vertical microtonal string bend on fretted electric bass
            let dy = Double(origin.y - screenLoc.y)
            let rawCents = max(-50.0, min(100.0, dy * 1.35))
            ui.activeGlissCents = rawCents
            ui.activeGlissVirtualPt = vPt
            state.audio.setPitchBend(cents: rawCents)
        }
    }

    func triggerBassPluck(stringIndex: Int, qOffset: Double, absQ: Double, velocity: Double) {
        let now = Date().timeIntervalSinceReferenceDate
        let pc = ((Int(absQ.rounded()) % 24) + 24) % 24
        let strings = ui.currentTuning.stringsTopToBottom

        ui.lastPluckedStringIdx = stringIndex
        ui.lastPluckedPitchClassQ = pc
        if stringIndex >= 0 && stringIndex < strings.count {
            ui.lastPlayedString = "\(stringIndex + 1)ª · \(strings[stringIndex].label)"
        }
        ui.lastPlayedFinger = ui.fingering.fingerLabel(forSemitone: Int(qOffset / 2.0))

        // Primary string vibration
        ui.vibrations.removeAll { now - $0.startedAt > 2.8 || $0.stringIndex == stringIndex }
        if stringIndex >= 0 {
            ui.vibrations.append(BassStringVibration(
                stringIndex: stringIndex,
                quarterToneOffset: qOffset,
                pitchClassQ: pc,
                startedAt: now,
                amplitude: velocity,
                isSympathetic: false
            ))

            // Sympathetic low-end resonance on open strings (octave/fifth)
            if state.sympatheticResonance > 0.05 {
                for other in strings where other.index != stringIndex {
                    let openPc = ((other.openQ % 24) + 24) % 24
                    let diff = (openPc - pc + 24) % 24
                    guard openPc == pc || diff == 14 || diff == 10 else { continue }
                    ui.vibrations.removeAll { $0.isSympathetic && $0.stringIndex == other.index }
                    ui.vibrations.append(BassStringVibration(
                        stringIndex: other.index,
                        quarterToneOffset: 0,
                        pitchClassQ: openPc,
                        startedAt: now,
                        amplitude: min(0.72, state.sympatheticResonance * velocity * 0.52),
                        isSympathetic: true
                    ))
                }
            }
        }

        playBassPitch(absQ: absQ, stringIdx: stringIndex, qOffset: qOffset, velocity: velocity)
    }

    private func playBassPitch(absQ: Double, stringIdx: Int, qOffset: Double, velocity: Double) {
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: absQ, rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
        let qInt = Int(absQ.rounded())
        let label = MicrotonalTheory.noteLabel(forQuarterTone: qInt)
        ui.lastPlayedNote = label
        ui.lastPlayedHz = hz
        ui.lastPlayedQ = qInt

        state.audio.playPluck(frequencyHz: hz, velocity: velocity)
        state.lastPlayedLabel = label
        state.lastPlayedHz = hz
        if state.sayrSyncEnabled {
            state.syncBridge.broadcast(SayrSyncPayload(
                senderId: state.syncBridge.peerId,
                bpm: state.bpm,
                maqamId: state.maqamId,
                rootQ: state.rootQ,
                iqaId: state.iqaId,
                transportPlaying: ui.isPlayingGroove,
                portalKind: PortalKind.basslab.rawValue,
                bassTuningId: ui.tuningId,
                lastNoteQ: qInt
            ))
        }
    }

    private func toggleGroovePlayback(entity: ActiveEntitySnapshot) {
        if ui.isPlayingGroove {
            ui.stopGroove()
            return
        }
        let line = ui.grooveStyle.generateLine(entity: entity, rootQ: state.rootQ)
        guard !line.isEmpty else { return }
        ui.isPlayingGroove = true
        ui.activeGrooveStep = 0
        let beatSec = 60.0 / Double(max(40, state.bpm))
        let strings = ui.currentTuning.stringsTopToBottom
        var idx = 0

        func playCurrent() {
            let step = line[idx % line.count]
            let qInt = Int(step.q.rounded())
            // Find best bass string & offset to animate visually
            var chosenStr = strings.count - 1
            var chosenOffset = 0.0
            for s in strings.reversed() {
                let diff = qInt - s.openQ
                if diff >= 0 && diff <= ui.instrument.maxQuarterTones {
                    chosenStr = s.index
                    chosenOffset = Double(diff)
                    break
                }
            }
            ui.activeGrooveStep = idx % line.count
            triggerBassPluck(
                stringIndex: chosenStr,
                qOffset: chosenOffset,
                absQ: step.q,
                velocity: step.accent ? ui.technique.velocity : ui.technique.velocity * 0.78
            )
            idx += 1
        }

        playCurrent()
        let beatNanos = UInt64(max(0.08, beatSec) * 1_000_000_000.0)
        let task = Task { @MainActor [weak ui] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: beatNanos)
                guard !Task.isCancelled, let ui, ui.isPlayingGroove else { break }
                playCurrent()
            }
        }
        ui.grooveTaskLock.withLock { $0 = task }
    }
}

// MARK: - Interactive Bass Clef Staff View (𝄢)

struct BassClefStaffView: View {
    let entity: ActiveEntitySnapshot
    let rootQ: Int
    let activeQ: Int
    let activeNoteLabel: String
    let activeHz: Double
    let clefTitle: String
    let palette: SayrPalette
    let arch: SayrArchitecture
    let onTapNote: (Int) -> Void

    var body: some View {
        let p = palette
        let normRoot = ((rootQ % 24) + 24) % 24
        let baseQ = (normRoot >= 8 ? 48 : 72) + normRoot // E1..B1 (56..70) e C2..Eb2 (72..78)
        let scaleNotes: [Int] = {
            if entity.mode == .free || entity.orderedIntervalsQ.isEmpty {
                return [56, 60, 64, 66, 70, 74, 78, 80] // E1–E2 diatonic reference
            }
            return entity.orderedIntervalsQ.prefix(8).map { baseQ + $0 }
        }()

        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Text("𝄢")
                    .font(.system(size: 24))
                    .foregroundStyle(p.brass)
                VStack(alignment: .leading, spacing: 1) {
                    Text(clefTitle)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(p.brass)
                    Text("\(activeNoteLabel) · \(String(format: "%.1f Hz", activeHz))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                }
            }
            .frame(width: 126, alignment: .leading)

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let lineSpacing: CGFloat = 7.5
                let topLineY = (h - lineSpacing * 4) * 0.5

                ZStack(alignment: .topLeading) {
                    Canvas { ctx, _ in
                        // 5 crisp staff lines (G2, B2, D3, F3, A3 — bass clef sounds octave lower)
                        for i in 0..<5 {
                            let y = topLineY + CGFloat(i) * lineSpacing
                            var line = Path()
                            line.move(to: CGPoint(x: 6, y: y))
                            line.addLine(to: CGPoint(x: w - 6, y: y))
                            ctx.stroke(line, with: .color(p.ink.opacity(p.isLight ? 0.24 : 0.28)), lineWidth: 0.85)
                        }

                        // Scale / active notes positioned proportionally by pitch
                        let count = max(1, scaleNotes.count)
                        let stepW = (w - 56) / CGFloat(count)
                        for (idx, q) in scaleNotes.enumerated() {
                            let x = 28 + stepW * (CGFloat(idx) + 0.5)
                            // Map q=56 (E1) near bottom ledger, q=86 (G2) near top line
                            let norm = max(0.0, min(1.0, Double(q - 52) / 36.0))
                            let y = (topLineY + lineSpacing * 4.5) - CGFloat(norm) * (lineSpacing * 5.0)
                            let isCurrent = (q % 24) == (activeQ % 24)
                            let isMicro = (q % 2) != 0
                            let col: Color = isCurrent ? p.brass : (isMicro ? p.micro : p.ink.opacity(0.84))

                            // Ledger line if below staff
                            if y > topLineY + lineSpacing * 4.2 {
                                var led = Path()
                                led.move(to: CGPoint(x: x - 9, y: topLineY + lineSpacing * 5))
                                led.addLine(to: CGPoint(x: x + 9, y: topLineY + lineSpacing * 5))
                                ctx.stroke(led, with: .color(p.ink.opacity(0.32)), lineWidth: 0.9)
                            }

                            let oval = Path(ellipseIn: CGRect(x: x - 5.2, y: y - 3.6, width: 10.4, height: 7.2))
                            ctx.fill(oval, with: .color(col))
                            if isCurrent {
                                ctx.stroke(Path(ellipseIn: CGRect(x: x - 8.5, y: y - 6.5, width: 17, height: 13)), with: .color(p.brass.opacity(0.65)), lineWidth: 1.4)
                            }

                            if isMicro {
                                ctx.draw(
                                    Text("𝄳")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(p.micro),
                                    at: CGPoint(x: x - 11, y: y)
                                )
                            }

                            ctx.draw(
                                Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                    .font(.system(size: 8.5, weight: isCurrent ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(isCurrent ? p.brass : p.muted),
                                at: CGPoint(x: x, y: h - 7)
                            )
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { loc in
                        let count = max(1, scaleNotes.count)
                        let stepW = (w - 56) / CGFloat(count)
                        let idx = max(0, min(count - 1, Int((loc.x - 28) / max(1, stepW))))
                        onTapNote(scaleNotes[idx])
                    }
                }
            }
            .frame(height: 58)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 16,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.56 : 0.42,
            shadowRadius: 8
        )
    }
}
