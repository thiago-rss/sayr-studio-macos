import SwiftUI

struct FretHoverInfo {
    let note: String
    let fret: Int
    let hz: Double
    let role: String
}

final class FretPortalUIState: ObservableObject {
    @Published var hoverInfo: FretHoverInfo? = nil
    @Published var hoverPoint: CGPoint = .zero
    @Published var activeBendCents: Double = 0.0
    @Published var activeBendString: Int = -1
    @Published var activeBendFret: Int = -1
    @Published var activeBendPoint: CGPoint = .zero
    var dragStartPoint: CGPoint? = nil
    var dragStartTime: TimeInterval = 0
    var hasPluckedCurrentDrag: Bool = false
    var workbenchDragStartH: CGFloat? = nil
}

struct FretLabPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject var ui = FretPortalUIState()
    @StateObject var capsule = SayrCapsuleController()

    var fretCount: Int { max(12, min(24, state.fretCount)) }
    var extraNeckW: CGFloat { CGFloat(max(0, fretCount - 15)) * 16.0 }

    // Adaptive 1:1 Web SVG Virtual Coordinate Frame (1120–1264 × 430 for up to 24 frets)
    var vW: CGFloat { 1120.0 + extraNeckW }
    let vH: CGFloat = 430.0
    let vNutX: CGFloat = 175.0
    var vNeckEndX: CGFloat { 955.0 + extraNeckW }
    let vTopY: CGFloat = 112.0
    let vBottomY: CGFloat = 328.0
    let vCenterY: CGFloat = 220.0
    let vTaperNutScale: CGFloat = 0.80
    let vTaperEndScale: CGFloat = 1.04
    var vFarX: CGFloat { 1118.0 + extraNeckW }
    var vPickupX: CGFloat { 1034.0 + extraNeckW }
    let vFocalR: CGFloat = 36.0
    let vMaxHalfPerp: CGFloat = 174.0
    let vNodeRadius: CGFloat = 15.2

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let entity = state.activeEntity
        let tuning = state.currentGuitarTuning
        let activeFormId = state.effectiveGuitarFormId
        let formOption = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(spacing: 8) {
            // Central 4-Selector Floating Command Capsule (Web Smoke & Mirrors Parity)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "tuningfork", kicker: SayrStrings.t("capsule.fretlab.tuning", lang: state.appLanguage), value: "\(tuning.stringCount)c · \(tuning.shortName) · \(Int(state.a4Hz))Hz"),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: "\(entity.mode.label) & \(SayrStrings.t("label.root", lang: state.appLanguage))", value: (state.showIntiqalOverlay && entity.mode == .maqam ? "\(entity.shortName) → \(state.intiqalTargetMaqam.name)" : entity.shortName) + " · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 2, icon: "sparkles", kicker: SayrStrings.t("capsule.fretlab.neck", lang: state.appLanguage), value: "\(fretCount) casas · \(formOption.label) · \(positionLabel)"),
                    SayrCommandSegment(id: 3, icon: "slider.horizontal.3", kicker: SayrStrings.t("capsule.timbre_fx", lang: state.appLanguage), value: state.droneEnabled ? "\(state.acousticTimbre.name) · Drone" : state.acousticTimbre.name)
                ],
                controller: capsule
            ) { idx in
                fretPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .zIndex(60)

            // Scrollable Guitar Stage + Staff + Stage Clarity Pill + Collapsed/Expanded Theory Deck
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 10) {
                    // Separated Smoke & Mirrors Interactive Musical Staff
                    if state.showStaffAboveNeck {
                        MusicalStaffView(state: state)
                            .padding(.horizontal, 18)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // Open-Air Guitar Protagonist — Adaptive 12–24 Fret Canvas + Metal Dream-Matter Aura
                    GeometryReader { geo in
                        let normFocus = CGPoint(
                            x: ui.hoverInfo != nil ? (ui.hoverPoint.x / max(1, geo.size.width)) : 0.52,
                            y: ui.hoverInfo != nil ? (ui.hoverPoint.y / max(1, geo.size.height)) : 0.48
                        )
                        let stageEnergy = min(1.0, max(Double(state.dspRmsLevel) * 2.2, state.droneEnabled ? 0.30 : 0.0))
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
                                    drawVirtualGuitar(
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
                                .shadow(color: p.stageShadow, radius: 20, y: 12)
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
                                            if ui.dragStartPoint == nil {
                                                ui.dragStartPoint = val.location
                                                ui.dragStartTime = Date().timeIntervalSinceReferenceDate
                                                ui.hasPluckedCurrentDrag = true
                                                handleTap(at: vPt, tuning: tuning, formId: activeFormId, velocity: 0.88)
                                                ui.activeBendString = state.fretLastPluckedString
                                                ui.activeBendFret = state.fretLastPluckedFret
                                                ui.activeBendPoint = vPt
                                            } else if let origin = ui.dragStartPoint, ui.activeBendString >= 0 {
                                                // Vertical microtonal string bend (-50¢ down to +100¢ up)
                                                let dy = Double(origin.y - val.location.y)
                                                let rawCents = max(-50.0, min(100.0, dy * 1.45))
                                                // Subtle magnetic detent at -50¢, +50¢, +100¢
                                                let snapped: Double
                                                if abs(rawCents - 50.0) < 6.0 { snapped = 50.0 }
                                                else if abs(rawCents + 50.0) < 6.0 { snapped = -50.0 }
                                                else if abs(rawCents - 100.0) < 6.0 { snapped = 100.0 }
                                                else { snapped = rawCents }
                                                ui.activeBendCents = snapped
                                                ui.activeBendPoint = vPt
                                                state.audio.setPitchBend(cents: snapped)
                                            }
                                        }
                                        .onEnded { _ in
                                            ui.dragStartPoint = nil
                                            ui.hasPluckedCurrentDrag = false
                                            ui.activeBendCents = 0.0
                                            ui.activeBendString = -1
                                            ui.activeBendFret = -1
                                            state.audio.setPitchBend(cents: 0.0)
                                        }
                                )
                            }

                            // Pillar 3: Pedagogical Stage Overlays (Sayr Flow, Ajnas & Harmonic Nodes)
                            SayrPedagogicalStageOverlayView(state: state, palette: p)
                                .frame(width: geo.size.width, height: geo.size.height)

                            if let info = ui.hoverInfo {
                                HStack(spacing: 8) {
                                    Text(info.note)
                                        .font(.system(size: 12, weight: .bold, design: .serif))
                                        .foregroundStyle(p.brass)
                                    Text("Casa \(info.fret)")
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                    Text(String(format: "%.1f Hz", info.hz))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(p.micro)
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
                                    tintOpacity: p.isLight ? 0.72 : 0.64,
                                    borderAccent: p.brass.opacity(0.48),
                                    shadowRadius: 10
                                )
                                .position(
                                    x: min(max(130, ui.hoverPoint.x), max(130, geo.size.width - 130)),
                                    y: max(22, ui.hoverPoint.y - 28)
                                )
                                .allowsHitTesting(false)
                            }
                        }
                    }
                    .frame(height: (state.workbenchOpen && !state.rightInspectorOpen) ? 372 : 452)
                    .clipped()
                    .sayrStageWell(palette: p, arch: arch)
                    .padding(.horizontal, 14)

                    // Floating Stage Clarity & Position Toolbar Pill (1:1 Web CLAREZA + Movable Window + 24-TET Guides + CAGED/3NPS)
                    VStack(spacing: 6) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                            Text("CLAREZA")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(p.muted)
                                .padding(.leading, 4)

                            ForEach(FretDisplayClarityMode.allCases) { cm in
                                let active = (cm == .free && entity.mode == .free) || (entity.mode != .free && state.fretDisplayClarityMode == cm)
                                Button {
                                    withAnimation(.easeOut(duration: 0.16)) {
                                        state.setFretDisplayClarityMode(cm)
                                    }
                                } label: {
                                    Text(cm.label)
                                        .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.22 : 0.24) : Color.clear))
                                        .overlay(Capsule().stroke(active ? p.brass.opacity(0.58) : Color.clear, lineWidth: 0.85))
                                        .foregroundStyle(active ? p.brass : p.muted)
                                }
                                .buttonStyle(.plain)
                            }

                            Rectangle().fill(p.line.opacity(0.45)).frame(width: 1, height: 15)

                            SayrStageToolbarPill(title: "Pauta", icon: "music.quarternote.3", isActive: state.showStaffAboveNeck, palette: p, arch: arch) {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { state.showStaffAboveNeck.toggle() }
                            }
                            SayrStageToolbarPill(title: "24-TET", icon: "ruler", isActive: state.fretMicroMode == .frets24, accent: p.micro, palette: p, arch: arch) {
                                state.fretMicroMode = (state.fretMicroMode == .frets24) ? .frets12 : .frets24
                            }
                            SayrStageToolbarPill(title: "Canhoto", icon: "arrow.left.and.right", isActive: state.leftHandedMode, palette: p, arch: arch) {
                                state.leftHandedMode.toggle(); state.persistPrefs()
                            }
                            SayrStageToolbarPill(title: "Tensão", icon: "flame", isActive: state.fretTensionHeatEnabled, palette: p, arch: arch) {
                                state.fretTensionHeatEnabled.toggle()
                                state.whisper(state.fretTensionHeatEnabled ? "Mapa de Tensão Harmônica ativado" : "Mapa de Tensão oculto")
                            }
                            SayrStageToolbarPill(title: state.riffRecorderActive ? "Gravando (\(state.riffRecorderNotes.count))" : "Riff", icon: state.riffRecorderActive ? "record.circle.fill" : "record.circle", isActive: state.riffRecorderActive, accent: p.accentBlue, palette: p, arch: arch) {
                                state.riffRecorderActive.toggle()
                                state.whisper(state.riffRecorderActive ? "Gravador de Riff armado — toque no braço" : "Gravação de Riff pausada (\(state.riffRecorderNotes.count) notas)")
                            }
                            if !state.riffRecorderNotes.isEmpty {
                                SayrStageToolbarPill(title: "▶ Riff", icon: "play.fill", isActive: false, accent: p.statusOk, palette: p, arch: arch) {
                                    state.playRecordedRiff()
                                }
                                if let riffURL = state.makeDraggableRiffMidiURL() {
                                    Label("MIDI", systemImage: "hand.draw")
                                        .font(.system(size: 10, weight: .bold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(p.accentBlue.opacity(0.18)))
                                        .foregroundStyle(p.accentBlue)
                                        .draggable(riffURL)
                                        .help("Arraste o riff gravado (.mid) para sua DAW")
                                }
                            }
                            SayrStageToolbarPill(title: "Pedagogia", icon: "square.grid.3x3.topright.filled", isActive: state.fretPedagogyPanelOpen, palette: p, arch: arch) {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { state.fretPedagogyPanelOpen.toggle() }
                            }
                            SayrStageToolbarPill(title: "Luthieria", icon: "wrench.and.screwdriver", isActive: state.fretLuthierSheetOpen, accent: p.brass, palette: p, arch: arch) {
                                state.fretLuthierSheetOpen = true
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                            .sayrSmokeGlass(
                                palette: p,
                                cornerRadius: 999,
                                material: .hudWindow,
                                tintOpacity: p.isLight ? 0.54 : 0.42,
                                shadowRadius: 10
                            )
                            .padding(.horizontal, 14)
                        }

                        // Row 2: Position Stepper (Open / Movable / CAGED / 3NPS) + Fret Count (12–24)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                            if entity.mode != .free && state.fretDisplayClarityMode == .position {
                                Text("POSIÇÃO")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .tracking(0.9)
                                    .foregroundStyle(p.muted)
                                    .padding(.leading, 4)

                                Button {
                                    state.applyFretPositionFilter(1)
                                } label: {
                                    Text("Aberta (0–4)")
                                        .font(.system(size: 10, weight: state.fretWindowStart == 0 ? .bold : .medium))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3.5)
                                        .background(Capsule().fill(state.fretWindowStart == 0 ? p.micro.opacity(0.20) : Color.clear))
                                        .overlay(Capsule().stroke(state.fretWindowStart == 0 ? p.micro.opacity(0.55) : p.line.opacity(0.32), lineWidth: 0.8))
                                        .foregroundStyle(state.fretWindowStart == 0 ? p.micro : p.muted)
                                }
                                .buttonStyle(.plain)

                                HStack(spacing: 4) {
                                    Button { state.shiftFretWindow(delta: -1) } label: {
                                        Image(systemName: "chevron.left")
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundStyle(p.brass)
                                            .frame(width: 20, height: 20)
                                            .background(Circle().fill(p.brass.opacity(0.14)))
                                    }
                                    .buttonStyle(.plain)
                                    let winEnd = min(fretCount, state.fretWindowStart + state.fretWindowSpan)
                                    Text("Casas \(state.fretWindowStart)–\(winEnd)")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                    Button { state.shiftFretWindow(delta: 1) } label: {
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundStyle(p.brass)
                                            .frame(width: 20, height: 20)
                                            .background(Circle().fill(p.brass.opacity(0.14)))
                                    }
                                    .buttonStyle(.plain)
                                }

                                Rectangle().fill(p.line.opacity(0.45)).frame(width: 1, height: 14)
                            }

                            // Quick CAGED / 3NPS System Switch
                            ForEach([FretFingeringSystem.none, .caged, .threeNPS], id: \.self) { sys in
                                let sel = state.fretFingeringSystem == sys
                                Button {
                                    state.fretFingeringSystem = sys
                                    if sys != .none && entity.mode == .free { state.entityMode = .maqam }
                                } label: {
                                    Text(sys == .none ? "Livre" : sys.rawValue)
                                        .font(.system(size: 10, weight: sel ? .bold : .medium))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3.5)
                                        .background(Capsule().fill(sel ? p.brass.opacity(0.20) : Color.clear))
                                        .overlay(Capsule().stroke(sel ? p.brass.opacity(0.55) : p.line.opacity(0.30), lineWidth: 0.8))
                                        .foregroundStyle(sel ? p.brass : p.muted)
                                }
                                .buttonStyle(.plain)
                            }

                            Rectangle().fill(p.line.opacity(0.45)).frame(width: 1, height: 14)

                            HStack(spacing: 3) {
                                Text("CASAS")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(p.muted)
                                    .padding(.trailing, 2)
                                ForEach([12, 15, 18, 22, 24], id: \.self) { countOpt in
                                    let isSel = state.fretCount == countOpt
                                    Button {
                                        withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                                            state.fretCount = countOpt
                                            state.fretWindowStart = min(state.fretWindowStart, max(0, countOpt - state.fretWindowSpan))
                                            state.persistPrefs()
                                        }
                                    } label: {
                                        Text("\(countOpt)")
                                            .font(.system(size: 10, weight: isSel ? .bold : .medium, design: .monospaced))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3.5)
                                            .background(Capsule().fill(isSel ? p.brass.opacity(p.isLight ? 0.22 : 0.24) : Color.clear))
                                            .overlay(Capsule().stroke(isSel ? p.brass.opacity(0.55) : Color.clear, lineWidth: 0.8))
                                            .foregroundStyle(isSel ? p.brass : p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                            .sayrSmokeGlass(
                                palette: p,
                                cornerRadius: 999,
                                material: .hudWindow,
                                tintOpacity: p.isLight ? 0.48 : 0.36,
                                shadowRadius: 8
                            )
                            .padding(.horizontal, 14)
                        }
                    }

                    if state.fretPedagogyPanelOpen {
                        FretLabPedagogyPanelView(state: state)
                            .padding(.horizontal, 18)
                    }

                    // Inline Interactive Cadence Step Bar (when entityMode == .cadence)
                    if entity.mode == .cadence, let cad = entity.cadence {
                        cadenceStepBar(cadence: cad, palette: p)
                            .padding(.horizontal, 18)
                    }

                    // Quiet Centered Legend Strip (or Free-Mode Hint)
                    if entity.mode == .free {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10))
                                .foregroundStyle(p.brass)
                            Text("Modo Livre · Toque livremente ou selecione uma escala no menu superior")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(p.muted)
                        }
                        .opacity(0.82)
                        .padding(.horizontal, 18)
                    } else {
                        let cb = state.colorblindMode.isEnabled
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                SayrLegendBadge(color: p.luthier.rootGem, label: SayrStrings.t("legend.root", lang: state.appLanguage), glyph: .root, colorblindActive: cb, palette: p)
                                SayrLegendBadge(color: p.luthier.ghammazGem, label: SayrStrings.t("legend.dominant", lang: state.appLanguage), glyph: .ghammaz, colorblindActive: cb, palette: p)
                                SayrLegendBadge(color: p.luthier.microGem, label: "Bend -50¢", glyph: .micro, colorblindActive: cb, palette: p)
                                if state.showIntiqalOverlay && entity.mode == .maqam {
                                    SayrLegendBadge(color: p.statusOk, label: SayrStrings.t("legend.pivot", lang: state.appLanguage), glyph: .standard, colorblindActive: cb, palette: p)
                                    SayrLegendBadge(color: p.accentBlue, label: "→ \(state.intiqalTargetMaqam.name)", glyph: .modulation, colorblindActive: cb, palette: p)
                                }
                                if !state.highlightedChordSteps.isEmpty || entity.mode == .chord {
                                    SayrLegendBadge(color: p.accentBlue, label: SayrStrings.t("legend.chord", lang: state.appLanguage), glyph: .root, colorblindActive: cb, palette: p)
                                }
                            }
                            .opacity(0.78)
                            .padding(.horizontal, 18)
                        }
                    }

                    // Floating Bottom Deck: Hidden when Right Inspector is active so the FretLab neck dominates the stage
                    if !state.rightInspectorOpen {
                        if state.workbenchOpen {
                            SayrWorkbenchResizeHandle(palette: p) { delta in
                                state.workbenchHeight = min(440, max(195, state.workbenchHeight - delta * 0.25))
                            }
                            StudioWorkbenchView(state: state, instrumentKind: .fretlab)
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
        }
        .sheet(isPresented: $state.fretLuthierSheetOpen) {
            FretLabLuthierWorkbenchView(state: state)
        }
    }

    func stageToolbarPill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.18 : 0.22) : Color.clear))
                .overlay(Capsule().stroke(active ? p.brass.opacity(0.48) : Color.clear, lineWidth: 0.8))
                .foregroundStyle(active ? p.brass : p.muted)
        }
        .buttonStyle(.plain)
    }

    var positionLabel: String {
        switch state.fretPositionFilter {
        case 1: return "Pos I"
        case 2: return "Pos II"
        case 3: return "Pos III"
        case 4: return "Pos IV"
        case 5: return "Pos V"
        case 6: return "Pos VI"
        default: return "Braço Todo"
        }
    }

    // MARK: - Virtual Frame Transform (Exact 1120 × 430)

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

    /// Exact 1:1 Web FretLab progressive geometric fret spacing (decay 0.968 for ≤12 frets, 0.958 for >12 frets)
    func vFretX(_ fret: Int) -> CGFloat {
        if fret <= 0 { return vNutX }
        let clamped = min(fretCount, max(1, fret))
        let decay = fretCount <= 12 ? 0.968 : 0.958
        let sumAll = (1.0 - pow(decay, Double(fretCount))) / (1.0 - decay)
        let sumPart = (1.0 - pow(decay, Double(clamped))) / (1.0 - decay)
        let ratio = sumPart / max(0.0001, sumAll)
        return vNutX + CGFloat(ratio) * (vNeckEndX - vNutX)
    }

    func vFretCenterX(_ fret: Int) -> CGFloat {
        if fret <= 0 { return vNutX - 18 }
        return (vFretX(fret - 1) + vFretX(fret)) * 0.5
    }

    func vHalfH(atX x: CGFloat, stringCount: Int = 6) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        let countScale: CGFloat = stringCount >= 8 ? 1.22 : (stringCount == 7 ? 1.12 : 1.0)
        let halfSpan = (vBottomY - vTopY) * 0.5 * countScale
        let scale = vTaperNutScale + (vTaperEndScale - vTaperNutScale) * t
        return halfSpan * scale
    }

    func vStringY(index: Int, total: Int, atX x: CGFloat) -> CGFloat {
        let spread: CGFloat = total >= 8 ? 0.85 : (total == 7 ? 0.83 : 0.80)
        let hh = vHalfH(atX: x, stringCount: total) * spread
        let frac = total > 1 ? CGFloat(index) / CGFloat(total - 1) : 0.5
        return vCenterY - hh + frac * (hh * 2.0)
    }

    func effectiveNodeRadius(forStringCount count: Int) -> CGFloat {
        count >= 8 ? 12.6 : (count == 7 ? 13.8 : vNodeRadius)
    }

    func markerScale(forStringCount count: Int) -> CGFloat {
        count >= 8 ? 0.84 : (count == 7 ? 0.92 : 1.0)
    }

    func guitarTuningPopover(palette p: SayrPalette) -> some View {
        let sc = state.guitarStringCount
        let tuning = state.currentGuitarTuning
        let groups = MicrotonalTheory.guitarTuningGroups(forStringCount: sc)
        let totalForCount = MicrotonalTheory.guitarTunings(forStringCount: sc).count

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                SayrPopoverField("Número de Cordas", palette: p) {
                    HStack(spacing: 5) {
                        ForEach([6, 7, 8], id: \.self) { n in
                            let active = sc == n
                            let bgFill = active ? p.brass.opacity(p.isLight ? 0.22 : 0.24) : p.ink.opacity(p.isLight ? 0.05 : 0.07)
                            let borderCol = active ? p.brass.opacity(0.68) : p.line.opacity(0.35)
                            Button {
                                state.selectGuitarStringCount(n)
                            } label: {
                                Text("\(n) Cordas")
                                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5.5)
                                    .background(Capsule().fill(bgFill))
                                    .overlay(Capsule().stroke(borderCol, lineWidth: 0.9))
                                    .foregroundStyle(active ? p.brass : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                SayrPopoverField("Referência A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                    Slider(value: $state.a4Hz, in: 415...446, step: 1)
                        .tint(p.brass)
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                }
            }

            SayrPopoverField("Afinação (\(sc) Cordas · \(totalForCount) presets)", palette: p) {
                guitarTuningPicker(groups: groups)
            }

            HStack(spacing: 8) {
                Text(tuning.lowToHighSignature)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.brass)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.brass.opacity(0.14)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.36), lineWidth: 0.7))
                Text(tuning.description)
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.muted)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }

            SayrInlineInstrumentTunerView(
                state: state,
                instrumentKind: .fretlab,
                palette: p,
                onOpenFullTuner: {
                    capsule.close()
                    state.workbenchOpen = true
                    state.activeWorkbenchTab = .tuner
                },
                onOpenMelograph: {
                    capsule.close()
                    state.enterPortal(.melograph)
                }
            )
        }
    }

    func guitarTuningPicker(groups: [(group: String, items: [InstrumentTuning])]) -> some View {
        let binding = Binding<String>(
            get: { state.guitarTuningId },
            set: { newId in
                state.guitarTuningId = newId
                state.guitarVibrations.removeAll()
                state.persistPrefs()
            }
        )
        return Picker("Afinação", selection: binding) {
            ForEach(0..<groups.count, id: \.self) { gIdx in
                let section = groups[gIdx]
                Section(section.group) {
                    ForEach(section.items) { t in
                        let title = t.name + " — " + t.lowToHighSignature
                        Text(title).tag(t.id)
                    }
                }
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 4-Selector Popover Contents (Web-Parity Clean Dropdowns · Zero Button Clutter)

    @ViewBuilder
    func fretPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Cordas, Afinação (40 presets WEB 6/7/8c) & Diapasão A4
            guitarTuningPopover(palette: p)

        case 1: // Catálogo de Maqamat, Blocos, Escalas, Acordes, Cadências & Tônica
            SayrEntityCatalogBrowser(
                state: state,
                showModulation: true,
                showRootControls: true,
                onSelect: { capsule.close() }
            )

        case 2: // Braço, Forma & Timbre Físico
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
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
                    }

                    SayrPopoverField("Marcações do Braço (Inlays)", palette: p) {
                        Picker("Marcações", selection: Binding(
                            get: { state.fretInlayStyle },
                            set: { state.fretInlayStyle = $0; state.persistPrefs() }
                        )) {
                            ForEach(FretInlayStyle.allCases) { style in
                                Text(style.label).tag(style)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }

                    SayrPopoverField("Casas no Braço", palette: p) {
                        Picker("Casas", selection: Binding(
                            get: { state.fretCount },
                            set: { state.fretCount = $0; state.persistPrefs() }
                        )) {
                            Text("12 Casas").tag(12)
                            Text("15 Casas").tag(15)
                            Text("18 Casas").tag(18)
                            Text("22 Casas").tag(22)
                            Text("24 Casas (2 Oitavas)").tag(24)
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }

                    SayrPopoverField("Posição / Janela", palette: p) {
                        Picker("Região", selection: Binding(
                            get: { state.fretPositionFilter },
                            set: { state.applyFretPositionFilter($0) }
                        )) {
                            Text("Braço Todo (0–\(fretCount))").tag(0)
                            Text("Posição Aberta (0–4)").tag(1)
                            Text("Posição II (4–8)").tag(2)
                            Text("Posição III (7–11)").tag(3)
                            Text("Posição IV (10–15)").tag(4)
                            if fretCount >= 18 {
                                Text("Posição V (14–19)").tag(5)
                            }
                            if fretCount >= 22 {
                                Text("Posição VI (19–24)").tag(6)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }
                }

                HStack(spacing: 12) {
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
                    }

                    SayrPopoverField("Timbre (Cordas Trastejadas)", palette: p) {
                        Picker("Timbre", selection: Binding(
                            get: { state.acousticTimbre },
                            set: { state.acousticTimbre = $0; state.syncAcousticModel() }
                        )) {
                            ForEach(state.allowedTimbres(for: .fretlab)) { t in
                                Text(t.name).tag(t)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }
                }
            }

        default: // Timbre & Efeitos + Link para Iqa' Studio
            SayrToneAndEffectsPopoverView(state: state, portal: .fretlab) {
                capsule.close()
            }
        }
    }

    func workbenchResizeHandle(palette p: SayrPalette) -> some View {
        ZStack {
            Rectangle().fill(Color.clear).frame(height: 9)
            Capsule().fill(p.brass.opacity(0.45)).frame(width: 48, height: 3)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { val in
                    if ui.workbenchDragStartH == nil { ui.workbenchDragStartH = state.workbenchHeight }
                    let proposed = (ui.workbenchDragStartH ?? state.workbenchHeight) - val.translation.height
                    state.workbenchHeight = min(440, max(195, proposed))
                }
                .onEnded { _ in
                    ui.workbenchDragStartH = nil
                    state.persistPrefs()
                }
        )
        .help("Arraste para redimensionar o bloco teórico")
    }

    func fretInFocusRange(_ fret: Int) -> Bool {
        if let box = state.activeFretBox {
            return fret >= max(0, box.startFret) && fret <= min(fretCount, box.endFret)
        }
        switch state.fretDisplayClarityMode {
        case .free: return false
        case .fullNeck: return true
        case .firstOctave: return fret <= 12
        case .position:
            let end = min(fretCount, state.fretWindowStart + state.fretWindowSpan)
            return fret >= state.fretWindowStart && fret <= end
        }
    }

    func cadenceStepBar(cadence: CadenceDefinition, palette p: SayrPalette) -> some View {
        HStack(spacing: 8) {
            Label("Cadência · \(cadence.name)", systemImage: "music.note.list")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(p.brass)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(cadence.steps.enumerated()), id: \.offset) { idx, step in
                        let active = state.activeCadenceStepIndex == idx
                        let ch = MicrotonalTheory.chordsCatalog.first { $0.id == step.chordId }
                        let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step.offsetQ)
                        Button {
                            state.selectCadenceStep(idx, play: true)
                        } label: {
                            HStack(spacing: 4) {
                                Text(step.roman)
                                    .font(.system(size: 11, weight: .bold, design: .serif))
                                Text("\(rootLbl)\(ch?.shortSymbol ?? "")")
                                    .font(.system(size: 10, design: .monospaced))
                                    .opacity(0.85)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 7).fill(active ? p.brass : p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? p.brass : p.line, lineWidth: 1))
                            .foregroundStyle(active ? p.ground : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer(minLength: 6)

            Button {
                state.playActiveCadence()
            } label: {
                Label("Tocar Progressão", systemImage: "play.fill")
                    .font(.system(size: 10.5, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(p.brass.opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(p.brass.opacity(0.55), lineWidth: 1))
                    .foregroundStyle(p.brass)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.52 : 0.40,
            shadowRadius: 10
        )
    }

    // MARK: - Hit Testing & Hover in Virtual 1120×430 Space

    func computeHoverInfo(at pt: CGPoint, tuning: InstrumentTuning, entity: ActiveEntitySnapshot) -> FretHoverInfo? {
        guard pt.x >= vNutX - 18 && pt.x <= vNeckEndX + 12 else { return nil }
        let count = tuning.openQuarterTones.count
        guard count > 0 else { return nil }

        let cx = max(vNutX, min(vNeckEndX, pt.x))
        var bestStr = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for i in 0..<count {
            let sy = vStringY(index: i, total: count, atX: cx)
            let d = abs(pt.y - sy)
            if d < bestDist { bestDist = d; bestStr = i }
        }
        guard bestDist < 26 else { return nil }

        var chosenFret = 0
        if pt.x > vNutX {
            for f in 1...fretCount {
                if pt.x <= vFretX(f) { chosenFret = f; break }
                chosenFret = fretCount
            }
        }
        let absQ = tuning.openQuarterTones[bestStr] + chosenFret * 2
        let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(absQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
        let steps24 = Set(entity.steps24)
        let role: String
        if relQ == entity.activeRootOffsetQ { role = "Tônica" }
        else if steps24.contains(relQ) { role = entity.mode.label }
        else if steps24.contains((relQ + 1) % 24) { role = "Bend -50¢" }
        else if state.showIntiqalOverlay && entity.mode == .maqam && state.intiqalTargetMaqam.contains(quarterToneFromRoot: relQ) { role = "Destino" }
        else { role = "Fora do modo" }

        return FretHoverInfo(note: MicrotonalTheory.noteLabel(forQuarterTone: absQ), fret: chosenFret, hz: hz, role: role)
    }

    func handleTap(at pt: CGPoint, tuning: InstrumentTuning, formId: String, velocity: Double = 0.88) {
        let count = tuning.openQuarterTones.count
        guard count > 0 else { return }

        let nutHH = vHalfH(atX: vNutX, stringCount: count)
        let nodeR = effectiveNodeRadius(forStringCount: count)
        let head = SculpturalHeadFrame(
            nutAxis: vNutX,
            openAxis: vNutX - 8,
            awayDir: -1.0,
            availAxis: vNutX - 24,
            centerPerp: vCenterY,
            nutHalfW: nutHH
        )
        let stringNutYs = (0..<count).map { vStringY(index: $0, total: count, atX: vNutX) }
        let nodes = SayrArtisticFormRenderer.computeCourseTuners(
            formId: formId,
            head: head,
            stringNutYs: stringNutYs,
            nodeRadius: nodeR
        )
        for node in nodes where node.slotIndex < count {
            if hypot(pt.x - node.nodeCenter.x, pt.y - node.nodeCenter.y) < nodeR * 1.45 {
                state.triggerGuitarPluck(stringIndex: node.slotIndex, fret: 0, quarterTone: tuning.openQuarterTones[node.slotIndex], velocity: velocity)
                return
            }
        }

        if hypot(pt.x - vPickupX, pt.y - vCenterY) < vFocalR * 1.25 {
            state.playSayrPreview()
            return
        }

        let cx = max(vNutX, min(vNeckEndX, pt.x))
        var bestStr = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for i in 0..<count {
            let sy = vStringY(index: i, total: count, atX: cx)
            let d = abs(pt.y - sy)
            if d < bestDist { bestDist = d; bestStr = i }
        }
        guard bestDist < 42 else { return }

        var chosenFret = 0
        if pt.x > vNutX {
            for f in 1...fretCount {
                if pt.x <= vFretX(f) { chosenFret = f; break }
                chosenFret = fretCount
            }
        }

        let posBoost = Double(max(0, min(1, (cx - vNutX) / max(1, vNeckEndX - vNutX)))) * 0.08
        let dynVel = max(0.45, min(1.0, velocity + posBoost - 0.03))
        let pitchQ = tuning.openQuarterTones[bestStr] + chosenFret * 2
        state.triggerGuitarPluck(stringIndex: bestStr, fret: chosenFret, quarterTone: pitchQ, velocity: dynVel)
    }

}
