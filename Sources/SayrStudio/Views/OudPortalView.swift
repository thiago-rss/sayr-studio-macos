import SwiftUI

private struct OudHoverNoteInfo {
    let note: String
    let hz: Double
    let cents: Double
    let role: String
    let courseLabel: String
    let stepQ: Int
}

private final class OudPortalUIState: ObservableObject {
    @Published var hoverInfo: OudHoverNoteInfo? = nil
    @Published var hoverPoint: CGPoint = .zero
    @Published var dragTrail: [CGPoint] = []
    @Published var activeGlissCents: Double = 0.0
    @Published var isDraggingFingerboard: Bool = false
    var dragOriginY: CGFloat? = nil
    var lastVibratoBucket: Int = 0
    var lastDragPoint: CGPoint? = nil
    var lastDragTime: TimeInterval = 0
    var workbenchDragStartH: CGFloat? = nil
}

struct OudPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = OudPortalUIState()
    @StateObject private var capsule = SayrCapsuleController()

    private let maxQuarterSteps = 24 // 24q (SOLTA..S12, 1 oitava acústica completa): S2/D em ~21.8% e junção 10q em ~50.2%

    // Exact 1:1 Web SVG Horizontal Coordinate Frame (App-Oud-Visualizer — Refined Proportions)
    private let vW: CGFloat = 1120.0
    private let vH: CGFloat = 446.0
    private let vNutX: CGFloat = 175.0
    private let vNeckEndX: CGFloat = 965.0
    private let vTopY: CGFloat = 106.0
    private let vBottomY: CGFloat = 334.0
    private let vCenterY: CGFloat = 226.0
    private let vFarX: CGFloat = 1118.0
    private let vRosetteX: CGFloat = 1036.0
    private let vFocalR: CGFloat = 38.0
    private let vMaxHalfPerp: CGFloat = 178.0
    private let vNodeRadius: CGFloat = 15.2

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let entity = state.activeEntity
        let tuning = state.currentOudTuning
        let activeFormId = state.effectiveOudFormId
        let formOption = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(spacing: 8) {
            // Central 4-Selector Floating Command Capsule (Web Smoke & Mirrors Parity)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "tuningfork", kicker: SayrStrings.t("capsule.oud.tuning", lang: state.appLanguage), value: "\(tuning.name) · \(Int(state.a4Hz))Hz", popoverWidth: 540, popoverMaxHeight: 540),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: "\(entity.mode.label) & \(SayrStrings.t("label.root", lang: state.appLanguage))", value: (state.showIntiqalOverlay && entity.mode == .maqam ? "\(entity.shortName) → \(state.intiqalTargetMaqam.name)" : entity.shortName) + " · \(state.currentRoot.label)", popoverWidth: 720, popoverMaxHeight: 620),
                    SayrCommandSegment(id: 2, icon: "sparkles", kicker: SayrStrings.t("capsule.oud.mirror", lang: state.appLanguage), value: "\(state.oudPositionMode.compactLabel) · \(state.neckLabelMode.label) · \(formOption.label)", popoverWidth: 540, popoverMaxHeight: 460),
                    SayrCommandSegment(id: 3, icon: "slider.horizontal.3", kicker: SayrStrings.t("capsule.timbre_fx", lang: state.appLanguage), value: state.droneEnabled ? "\(state.acousticTimbre.name) · Drone" : state.acousticTimbre.name, popoverWidth: 460, popoverMaxHeight: 520)
                ],
                controller: capsule
            ) { idx in
                oudPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .zIndex(60)

            // Scrollable Instrument Stage + Staff + Stage Clarity Pill + Collapsed/Expanded Theory Deck
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 10) {
                    // Separated Smoke & Mirrors Interactive Musical Staff
                    if state.showStaffAboveNeck {
                        MusicalStaffView(state: state)
                            .padding(.horizontal, 18)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // Open-Air Instrument Protagonist — Exact 1:1 Web SVG 1120×430 Scaled Canvas + Metal Dream-Matter Aura
                    GeometryReader { geo in
                        let normFocus = CGPoint(
                            x: ui.hoverInfo != nil ? (ui.hoverPoint.x / max(1, geo.size.width)) : 0.54,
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
                                    drawVirtualOud(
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
                                            let nowT = Date().timeIntervalSinceReferenceDate
                                            let vPt = screenToVirtual(val.location, in: geo.size)
                                            if ui.dragOriginY == nil {
                                                ui.dragOriginY = val.location.y
                                                ui.lastVibratoBucket = 0
                                                ui.dragTrail = [vPt]
                                            } else {
                                                ui.dragTrail.append(vPt)
                                                if ui.dragTrail.count > 24 { ui.dragTrail.removeFirst() }
                                            }
                                            var vel = 0.84
                                            if let prev = ui.lastDragPoint {
                                                let dt = max(0.008, nowT - ui.lastDragTime)
                                                let speed = Double(hypot(val.location.x - prev.x, val.location.y - prev.y)) / dt
                                                vel = max(0.46, min(1.0, 0.52 + speed / 900.0))
                                            }
                                            ui.lastDragPoint = val.location
                                            ui.lastDragTime = nowT
                                            ui.isDraggingFingerboard = true
                                            let dy = (ui.dragOriginY ?? val.location.y) - val.location.y
                                            let extraCents = max(-45.0, min(45.0, Double(dy) * 1.1))
                                            ui.activeGlissCents = extraCents
                                            handleInteractiveTouch(at: vPt, tuning: tuning, formId: activeFormId, isDrag: true, extraCents: extraCents, velocity: vel)
                                        }
                                        .onEnded { val in
                                            let vPt = screenToVirtual(val.location, in: geo.size)
                                            let dist = ui.lastDragPoint.map { hypot(val.location.x - $0.x, val.location.y - $0.y) } ?? 0
                                            let vel = max(0.62, min(1.0, 0.78 + Double(dist) / 140.0))
                                            let wasDrag = ui.dragTrail.count > 2
                                            ui.dragOriginY = nil
                                            ui.lastVibratoBucket = 0
                                            ui.lastDragPoint = nil
                                            ui.isDraggingFingerboard = false
                                            ui.activeGlissCents = 0.0
                                            ui.dragTrail.removeAll()
                                            state.audio.setPitchBend(cents: 0.0)
                                            if !wasDrag {
                                                handleInteractiveTouch(at: vPt, tuning: tuning, formId: activeFormId, isDrag: false, extraCents: 0.0, velocity: vel)
                                            }
                                        }
                                )
                            }

                            // Pillar 3: Pedagogical Stage Overlays (Sayr Flow, Ajnas & Harmonic Nodes)
                            SayrPedagogicalStageOverlayView(state: state, palette: p)
                                .frame(width: geo.size.width, height: geo.size.height)

                            // Hover Tooltip Pill
                            if let info = ui.hoverInfo {
                                HStack(spacing: 8) {
                                    Text(info.note)
                                        .font(.system(size: 12, weight: .bold, design: .serif))
                                        .foregroundStyle(p.brass)
                                    Text(String(format: "%.1f Hz", info.hz))
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                    Text(String(format: "+%.0f¢", info.cents))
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
                    .frame(height: state.workbenchOpen ? 372 : 452)
                    .clipped()
                    .sayrStageWell(palette: p, arch: arch)
                    .padding(.horizontal, 14)

                    // Centered Single-Row Luthier Stage Strip (Full-Width Adaptive + Horizontal Scroll on Narrow)
                    let stageStrip = HStack(spacing: 6) {
                        ForEach(OudClarityMode.allCases) { cm in
                            let active = (entity.mode == .free && cm == .free) || (entity.mode != .free && state.oudClarityMode == cm)
                            SayrStageToolbarPill(title: cm.label, isActive: active, palette: p, arch: arch) {
                                state.setOudClarityMode(cm)
                            }
                        }

                        if entity.mode != .free && state.oudClarityMode == .position && state.oudPositionMode == .movableBox {
                            Divider().frame(height: 16).overlay(p.line)
                            HStack(spacing: 4) {
                                Button {
                                    state.oudBoxAnchorQ = max(1, state.oudBoxAnchorQ - 1)
                                } label: {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(p.brass)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(p.control))
                                }
                                .buttonStyle(.plain)

                                Text("\(state.oudBoxAnchorQ)q–\(min(24, state.oudBoxAnchorQ + 6))q")
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.ink)

                                Button {
                                    state.oudBoxAnchorQ = min(18, state.oudBoxAnchorQ + 1)
                                } label: {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(p.brass)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(p.control))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Divider().frame(height: 16).overlay(p.line)

                        SayrStageToolbarPill(title: "Pauta", icon: "music.quarternote.3", isActive: state.showStaffAboveNeck, palette: p, arch: arch) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { state.showStaffAboveNeck.toggle() }
                        }
                        SayrStageToolbarPill(title: "Zahfa", icon: "waveform.path", isActive: false, accent: p.accentBlue, palette: p, arch: arch) {
                            state.playZahfaSlideDrill()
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
                        stageStrip
                            .frame(maxWidth: .infinity, alignment: .center)
                        ScrollView(.horizontal, showsIndicators: false) {
                            stageStrip
                                .padding(.horizontal, 14)
                        }
                    }
                    .padding(.horizontal, 14)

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
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(p.muted)
                        }
                        .opacity(0.84)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 18)
                    } else {
                        let cb = state.colorblindMode.isEnabled
                        let legendStrip = HStack(spacing: 14) {
                            SayrLegendBadge(color: p.luthier.rootGem, label: SayrStrings.t("legend.root", lang: state.appLanguage), glyph: .root, colorblindActive: cb, palette: p)
                            SayrLegendBadge(color: p.luthier.ghammazGem, label: SayrStrings.t("legend.dominant", lang: state.appLanguage), glyph: .ghammaz, colorblindActive: cb, palette: p)
                            SayrLegendBadge(color: p.luthier.microGem, label: SayrStrings.t("legend.quartertone", lang: state.appLanguage), glyph: .micro, colorblindActive: cb, palette: p)
                            SayrLegendBadge(color: p.luthier.sadaf, label: SayrStrings.t("legend.scale", lang: state.appLanguage), glyph: .standard, colorblindActive: cb, palette: p)
                            if state.showIntiqalOverlay && entity.mode == .maqam {
                                SayrLegendBadge(color: p.statusOk, label: SayrStrings.t("legend.pivot", lang: state.appLanguage), glyph: .standard, colorblindActive: cb, palette: p)
                                SayrLegendBadge(color: p.accentBlue, label: "→ \(state.intiqalTargetMaqam.name)", glyph: .modulation, colorblindActive: cb, palette: p)
                            }
                            if !state.highlightedChordSteps.isEmpty || entity.mode == .chord {
                                SayrLegendBadge(color: p.accentBlue, label: SayrStrings.t("legend.chord", lang: state.appLanguage), glyph: .root, colorblindActive: cb, palette: p)
                            }
                        }
                        .opacity(0.82)

                        ViewThatFits(in: .horizontal) {
                            legendStrip
                                .frame(maxWidth: .infinity, alignment: .center)
                            ScrollView(.horizontal, showsIndicators: false) {
                                legendStrip
                                    .padding(.horizontal, 18)
                            }
                        }
                        .padding(.horizontal, 18)
                    }

                    // Floating Bottom Workbench Deck
                    if state.workbenchOpen {
                        SayrWorkbenchResizeHandle(palette: p) { delta in
                            state.workbenchHeight = min(440, max(195, state.workbenchHeight - delta * 0.25))
                        }
                        StudioWorkbenchView(state: state, instrumentKind: .oud)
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

    private func stageToolbarPill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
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

    private func oudGuideTogglePill(
        title: String,
        isOn: Bool,
        color: Color,
        dash: [CGFloat],
        palette p: SayrPalette,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isOn ? color : p.muted.opacity(0.55))

                Canvas { ctx, size in
                    var line = Path()
                    line.move(to: CGPoint(x: 1, y: size.height * 0.5))
                    line.addLine(to: CGPoint(x: size.width - 1, y: size.height * 0.5))
                    let strokeColor = isOn ? color : p.muted.opacity(0.42)
                    if dash.isEmpty {
                        ctx.stroke(line, with: .color(strokeColor), lineWidth: 2.0)
                    } else {
                        ctx.stroke(line, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, dash: dash))
                    }
                }
                .frame(width: 22, height: 10)

                Text(title)
                    .font(.system(size: 10.5, weight: isOn ? .bold : .medium))
                    .foregroundStyle(isOn ? p.ink : p.muted)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule().fill(isOn ? color.opacity(p.isLight ? 0.22 : 0.28) : p.ink.opacity(p.isLight ? 0.03 : 0.05))
            )
            .overlay(
                Capsule().stroke(isOn ? color.opacity(0.88) : p.line.opacity(0.45), lineWidth: isOn ? 1.3 : 0.9)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Virtual Frame Transform (Exact Web SVG Scaling)

    private func virtualTransform(in size: CGSize) -> (scale: CGFloat, offsetX: CGFloat, offsetY: CGFloat) {
        let padX: CGFloat = 12
        let padY: CGFloat = 8
        let availW = max(100, size.width - padX * 2)
        let availH = max(80, size.height - padY * 2)
        let scale = min(availW / vW, availH / vH)
        let drawW = vW * scale
        let drawH = vH * scale
        return (scale, (size.width - drawW) * 0.5, (size.height - drawH) * 0.5)
    }

    private func screenToVirtual(_ pt: CGPoint, in size: CGSize) -> CGPoint {
        let xf = virtualTransform(in: size)
        var vx = (pt.x - xf.offsetX) / max(0.001, xf.scale)
        let vy = (pt.y - xf.offsetY) / max(0.001, xf.scale)
        if state.leftHandedMode {
            vx = vW - vx
        }
        return CGPoint(x: vx, y: vy)
    }

    private func vXForQuarterStep(_ q: Double) -> CGFloat {
        if q <= 0 { return vNutX }
        let clamped = min(Double(maxQuarterSteps), q)
        // Exact 1:1 Web App-Oud-Visualizer logarithmic string division along 16 quarter-tones (S1–S8)
        let ratio = (1.0 - pow(2.0, -clamped / 24.0)) / (1.0 - pow(2.0, -Double(maxQuarterSteps) / 24.0))
        return vNutX + CGFloat(ratio) * (vNeckEndX - vNutX)
    }

    /// Realistic Oud string spread (half-span 86px at nut → 114px at body joint, no double-compression)
    private func vStringHalfSpanAt(x: CGFloat) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        return 86.0 + (114.0 - 86.0) * t
    }

    /// Realistic trapezoidal Oud fingerboard width (half-height 98px at nut → 136px at body joint, ~1.39× flare)
    private func vHalfHeightAt(x: CGFloat) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        return vStringHalfSpanAt(x: x) + 12.0 + 10.0 * t
    }

    private func vStringY(courseIdx: Int, totalCourses: Int, atX x: CGFloat) -> CGFloat {
        let hh = vStringHalfSpanAt(x: x)
        let frac = totalCourses > 1 ? CGFloat(courseIdx) / CGFloat(totalCourses - 1) : 0.5
        return vCenterY - hh + frac * (hh * 2.0)
    }

    // MARK: - 4-Selector Popover Contents (Web-Parity Clean Dropdowns · Zero Button Clutter)

    @ViewBuilder
    private func oudPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Afinação & Diapasão (Tônica unificada no menu de Maqamat/Modos)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    SayrPopoverField("Afinação do Oud", palette: p) {
                        Picker("Afinação", selection: Binding(
                            get: { state.oudTuningId },
                            set: { state.oudTuningId = $0; state.persistPrefs() }
                        )) {
                            ForEach(MicrotonalTheory.oudTunings) { t in
                                Text(t.name).tag(t.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    SayrPopoverField("Temperamento Regional", palette: p) {
                        Picker("Temperamento", selection: Binding(
                            get: { state.temperament },
                            set: { state.selectTemperament($0) }
                        )) {
                            ForEach(TemperamentProfile.allCases) { prof in
                                Text(prof.name).tag(prof)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                SayrPopoverField("Referência A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                    Slider(value: $state.a4Hz, in: 415...446, step: 1)
                        .tint(p.brass)
                        .frame(maxWidth: .infinity)
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                }

                SayrInlineInstrumentTunerView(
                    state: state,
                    instrumentKind: .oud,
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

        case 1: // Catálogo de Maqamat, Blocos, Escalas, Acordes, Cadências & Tônica
            SayrEntityCatalogBrowser(
                state: state,
                showModulation: true,
                showRootControls: true,
                onSelect: { capsule.close() }
            )

        case 2: // Espelho, Posição, Tracejados 24-TET & Forma
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], alignment: .leading, spacing: 10) {
                    SayrPopoverField("Posição no Espelho", palette: p) {
                        Picker("Posição", selection: Binding(
                            get: { state.oudPositionMode },
                            set: { state.setOudPositionMode($0) }
                        )) {
                            ForEach(OudPositionMode.allCases) { pos in
                                Text(pos.shortTitle).tag(pos)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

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

                    SayrPopoverField("Timbre (Oud)", palette: p) {
                        Picker("Timbre", selection: Binding(
                            get: { state.acousticTimbre },
                            set: { state.acousticTimbre = $0; state.syncAcousticModel() }
                        )) {
                            ForEach(state.allowedTimbres(for: .oud)) { t in
                                Text(t.name).tag(t)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                SayrPopoverField("Tracejados de Guia no Espelho (24-TET)", palette: p) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            oudGuideTogglePill(
                                title: "Tom (200¢)",
                                isOn: state.showNeckGuides && state.showOudToneGuides,
                                color: p.brass,
                                dash: [],
                                palette: p
                            ) {
                                state.toggleOudGuideKind("tone")
                            }
                            oudGuideTogglePill(
                                title: "Meio-Tom (100¢)",
                                isOn: state.showNeckGuides && state.showOudSemitoneGuides,
                                color: p.luthier.sadaf,
                                dash: [5, 3],
                                palette: p
                            ) {
                                state.toggleOudGuideKind("semitone")
                            }
                            oudGuideTogglePill(
                                title: "Quarto de Tom (50¢)",
                                isOn: state.showNeckGuides && state.showOudQuarterToneGuides,
                                color: p.micro,
                                dash: [1.5, 3.5],
                                palette: p
                            ) {
                                state.toggleOudGuideKind("quarter")
                            }
                        }
                        if !state.showNeckGuides {
                            Text("Guias 24-TET ocultas no palco — clique em qualquer opção acima para reativar.")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(p.muted)
                        }
                    }
                }

                SayrPopoverField("Exibição no Espelho", palette: p) {
                    HStack(spacing: 6) {
                        SayrPopoverChip("Guias 24-TET", isActive: state.showNeckGuides, palette: p) {
                            state.toggleOudMasterGuides()
                        }
                        SayrPopoverChip("Dedilhado", isActive: state.showOudFingering, palette: p) {
                            state.showOudFingering.toggle(); state.persistPrefs()
                        }
                        SayrPopoverChip("Atlas =4ª", isActive: state.oudStringAtlasEnabled, palette: p, accent: p.accentBlue) {
                            state.oudStringAtlasEnabled.toggle()
                            state.whisper(state.oudStringAtlasEnabled ? "Atlas de Uníssonos (=4ª / ⇄P2) ativado" : "Atlas de Uníssonos oculto")
                        }
                        SayrPopoverChip("Canhoto", isActive: state.leftHandedMode, palette: p) {
                            state.leftHandedMode.toggle(); state.persistPrefs()
                        }
                        SayrPopoverChip("Pauta", isActive: state.showStaffAboveNeck, palette: p) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { state.showStaffAboveNeck.toggle() }
                        }
                    }
                }
            }

        default: // Timbre & Efeitos + Link para Iqa' Studio
            SayrToneAndEffectsPopoverView(state: state, portal: .oud) {
                capsule.close()
            }
        }
    }

    private func workbenchResizeHandle(palette p: SayrPalette) -> some View {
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

    private func cadenceStepBar(cadence: CadenceDefinition, palette p: SayrPalette) -> some View {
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

    private func computeHoverInfo(at pt: CGPoint, tuning: InstrumentTuning, entity: ActiveEntitySnapshot) -> OudHoverNoteInfo? {
        guard pt.x >= vNutX - 18 && pt.x <= vNeckEndX + 18 else { return nil }
        let courses = tuning.openQuarterTones.count
        guard courses > 0 else { return nil }

        let clampedX = max(vNutX, min(vNeckEndX, pt.x))
        var bestCourse = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in 0..<courses {
            let sy = vStringY(courseIdx: c, totalCourses: courses, atX: clampedX)
            let d = abs(pt.y - sy)
            if d < bestDist { bestDist = d; bestCourse = c }
        }
        guard bestDist < 28 else { return nil }

        var bestQ = 0
        var bestXDist = abs(pt.x - (vNutX - 6))
        for q in 0...maxQuarterSteps {
            let qx = vXForQuarterStep(Double(q))
            let d = abs(pt.x - qx)
            if d < bestXDist { bestXDist = d; bestQ = q }
        }
        guard bestXDist < 38 else { return nil }

        let absQ = tuning.openQuarterTones[bestCourse] + bestQ
        let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
        let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(absQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
        let cents = Double(relQ * 50) + state.temperament.centsOffset(forRelativeQ: relQ)
        let inScale = entity.contains(quarterToneFromRoot: relQ)
        let inTarget = state.showIntiqalOverlay && entity.mode == .maqam && state.intiqalTargetMaqam.contains(quarterToneFromRoot: relQ)
        let role: String
        if relQ == entity.activeRootOffsetQ { role = "Tônica" }
        else if relQ == entity.ghammazQ { role = "Dominante" }
        else if inScale && inTarget { role = "Nota Pivô" }
        else if !inScale && inTarget { role = "Destino" }
        else if relQ % 2 != 0 { role = "Quarto de Tom" }
        else if inScale { role = entity.mode.label }
        else { role = "Cromática" }

        return OudHoverNoteInfo(
            note: MicrotonalTheory.noteLabel(forQuarterTone: absQ),
            hz: hz,
            cents: cents,
            role: role,
            courseLabel: MicrotonalTheory.noteLabel(forQuarterTone: tuning.openQuarterTones[bestCourse]),
            stepQ: bestQ
        )
    }

    private func handleInteractiveTouch(at pt: CGPoint, tuning: InstrumentTuning, formId: String, isDrag: Bool, extraCents: Double, velocity: Double = 0.88) {
        let courses = tuning.openQuarterTones.count
        guard courses > 0 else { return }

        let nutHH = vHalfHeightAt(x: vNutX)
        let head = SculpturalHeadFrame(
            nutAxis: vNutX,
            openAxis: vNutX - 8,
            awayDir: -1.0,
            availAxis: vNutX - 24,
            centerPerp: vCenterY,
            nutHalfW: nutHH
        )
        let stringNutYs = (0..<courses).map { vStringY(courseIdx: $0, totalCourses: courses, atX: vNutX) }

        if !isDrag {
            // Clickable Position Bracket Headers + inline ▶ Play button
            if state.showNeckGuides && pt.y <= 72 {
                for b in oudPositionBracketGeometry() {
                    let isSelected = (state.oudClarityMode == .position && state.oudPositionMode == b.mode)
                    let midX = (b.startX + b.endX) * 0.5
                    let pillW: CGFloat = b.mode == .firstPos ? 136.0 : (b.mode == .secondPos ? 124.0 : 126.0)
                    let pillRect = CGRect(x: midX - pillW * 0.5, y: b.y - 13.0, width: pillW, height: 26.0)
                    if isSelected {
                        let playCenter = CGPoint(x: pillRect.maxX + 13.0, y: b.y)
                        if hypot(pt.x - playCenter.x, pt.y - playCenter.y) <= 14.0 {
                            state.playOudPositionSequence(b.mode)
                            return
                        }
                    }
                    if pillRect.contains(pt) {
                        state.setOudPositionMode(b.mode)
                        return
                    }
                }
            }

            let nodes = SayrArtisticFormRenderer.computeCourseTuners(
                formId: formId,
                head: head,
                stringNutYs: stringNutYs,
                nodeRadius: vNodeRadius
            )
            for node in nodes where node.slotIndex < courses {
                if hypot(pt.x - node.nodeCenter.x, pt.y - node.nodeCenter.y) < vNodeRadius * 1.45 {
                    state.triggerOudPluck(courseIndex: node.slotIndex, stepQ: 0, quarterTone: tuning.openQuarterTones[node.slotIndex], velocity: velocity)
                    return
                }
            }

            if hypot(pt.x - vRosetteX, pt.y - vCenterY) < vFocalR * 1.25 {
                state.playSayrPreview()
                return
            }
        }

        let clampedX = max(vNutX, min(vNeckEndX, pt.x))
        var bestCourse = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in 0..<courses {
            let sy = vStringY(courseIdx: c, totalCourses: courses, atX: clampedX)
            let d = abs(pt.y - sy)
            if d < bestDist { bestDist = d; bestCourse = c }
        }
        guard bestDist < 42 else { return }

        var bestQ = 0
        var bestXDist = abs(pt.x - vXForQuarterStep(0))
        for q in 0...maxQuarterSteps {
            let qx = vXForQuarterStep(Double(q))
            let d = abs(pt.x - qx)
            if d < bestXDist { bestXDist = d; bestQ = q }
        }

        // Position micro-dynamics: closer to rosette gives slightly crisper attack
        let posBoost = Double(max(0, min(1, (clampedX - vNutX) / max(1, vNeckEndX - vNutX)))) * 0.10
        let dynVel = max(0.38, min(1.0, velocity + posBoost - 0.04))

        if isDrag && bestCourse == state.oudLastPluckedCourse && bestQ == state.oudLastPluckedStep {
            // Continuous lock-free C++20 pitch-bend without re-plucking
            state.audio.setPitchBend(cents: extraCents)
            let pitchQ = tuning.openQuarterTones[bestCourse] + bestQ
            let baseHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(pitchQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            state.lastPlayedHz = baseHz * pow(2.0, extraCents / 1200.0)
            state.lastPlayedLabel = abs(extraCents) >= 3.0
                ? "\(MicrotonalTheory.noteLabel(forQuarterTone: pitchQ)) (\(String(format: "%+.0f¢", extraCents)))"
                : MicrotonalTheory.noteLabel(forQuarterTone: pitchQ)
            return
        }

        state.audio.setPitchBend(cents: isDrag ? extraCents : 0.0)
        let pitchQ = tuning.openQuarterTones[bestCourse] + bestQ
        state.triggerOudPluck(courseIndex: bestCourse, stepQ: bestQ, quarterTone: pitchQ, extraCents: 0.0, velocity: dynVel)
    }

    private func fingerIndex(forStepQ q: Int) -> Int {
        if q == 0 { return 0 }
        let anchor = state.oudPositionMode.finger1AnchorQ(boxAnchorQ: state.oudBoxAnchorQ)
        let delta = q - anchor
        if delta <= 1 { return 1 }
        if delta <= 3 { return 2 }
        if delta <= 5 { return 3 }
        return 4
    }

    // MARK: - Exact 1:1 Web SVG Abstract Oud Renderer (1120 × 430)

    private func drawVirtualOud(
        ctx: inout GraphicsContext,
        now: TimeInterval,
        palette p: SayrPalette,
        entity: ActiveEntitySnapshot,
        tuning: InstrumentTuning,
        formId: String,
        hoverVirtual: CGPoint?
    ) {
        let luth = p.luthier
        let courses = tuning.openQuarterTones.count
        let nutHH = vHalfHeightAt(x: vNutX)
        let endHH = vHalfHeightAt(x: vNeckEndX)

        let recentVib = state.oudVibrations.map { max(0.0, 1.0 - (now - $0.startedAt) / 1.4) }.max() ?? 0.0
        let rmsLift = min(1.0, Double(state.dspRmsLevel) * 2.0)
        let pulseEnergy = max(rmsLift, state.droneEnabled ? max(recentVib, 0.25 + 0.14 * sin(now * 2.4)) : recentVib)

        // 1. Exact Web Soundboard + Volumetric Dream-Matter Acoustic Portal
        let body = SculpturalBodyFrame(
            dir: 1.0,
            axisOrigin: vNeckEndX,
            farAxis: vFarX,
            centerPerp: vCenterY,
            neckHalfEnd: endHH,
            maxHalfPerp: vMaxHalfPerp,
            rosetteU: vRosetteX - vNeckEndX
        )
        SayrArtisticFormRenderer.drawArtisticSoundboard(
            ctx: &ctx,
            formId: formId,
            palette: p,
            body: body,
            focalRadius: vFocalR,
            pulseEnergy: pulseEnergy,
            time: now
        )

        // 2. Exact Web Sculptural Open Pegbox + 6 Clickable Tuning Jewels (r = 15.2)
        let stringNutYs = (0..<courses).map { vStringY(courseIdx: $0, totalCourses: courses, atX: vNutX) }
        let stringLabels = (0..<courses).map { MicrotonalTheory.pitchClassLabel(forQuarterTone: tuning.openQuarterTones[$0]) }
        let head = SculpturalHeadFrame(
            nutAxis: vNutX,
            openAxis: vNutX - 8,
            awayDir: -1.0,
            availAxis: vNutX - 24,
            centerPerp: vCenterY,
            nutHalfW: nutHH
        )
        let openStates = buildOpenStringScaleStates(entity: entity, tuning: tuning)
        _ = SayrArtisticFormRenderer.drawArtisticPegbox(
            ctx: &ctx,
            formId: formId,
            palette: p,
            head: head,
            stringNutYs: stringNutYs,
            stringLabels: stringLabels,
            isDoubleCourse: true,
            activeIndex: recentVib > 0.15 ? state.oudLastPluckedCourse : -1,
            nodeRadius: vNodeRadius,
            openStringStates: openStates,
            colorblindActive: state.colorblindMode.isEnabled,
            isLeftHanded: state.leftHandedMode
        )

        // 3. Detailed Tapered Liquid-Obsidian Silk Fingerboard (1120 × 430 proportions)
        var neck = Path()
        neck.move(to: CGPoint(x: vNutX, y: vCenterY - nutHH))
        neck.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY - endHH))
        neck.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY + endHH))
        neck.addLine(to: CGPoint(x: vNutX, y: vCenterY + nutHH))
        neck.closeSubpath()
        ctx.fill(
            neck,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyDark, luth.ebonyLight, luth.ebony, luth.ebonyDark]),
                startPoint: CGPoint(x: vNutX, y: vCenterY - endHH),
                endPoint: CGPoint(x: vNutX, y: vCenterY + endHH)
            )
        )

        // Sculptural Neck Purfling & 10q Liquid-Gold Dissolution
        SayrArtisticFormRenderer.drawArtisticNeckDress(
            ctx: &ctx,
            formId: formId,
            palette: p,
            nutX: vNutX,
            endX: vNeckEndX,
            nutTop: vCenterY - nutHH,
            nutBot: vCenterY + nutHH,
            endTop: vCenterY - endHH,
            endBot: vCenterY + endHH,
            dir: 1.0
        )

        // Fase 4B: Dream-Matter Silk Curvature, Flowing Harmonic Veins & Cursor-Reactive Iridescent Sheen
        SayrDreamLuthierPrimitives.drawDreamNeckOverlay(
            ctx: &ctx,
            neckPath: neck,
            nutX: vNutX,
            endX: vNeckEndX,
            nutTop: vCenterY - nutHH,
            nutBot: vCenterY + nutHH,
            endTop: vCenterY - endHH,
            endBot: vCenterY + endHH,
            hoverVirtual: hoverVirtual,
            now: now,
            energy: pulseEnergy,
            palette: p
        )

        // Sculpted Translucent Pearl-Brass ANF Nut (luminous dream rim + cast shadow + carved string slots)
        let nutRect = CGRect(x: vNutX - 4.8, y: vCenterY - nutHH - 2.5, width: 9.6, height: nutHH * 2 + 5.0)
        ctx.fill(
            Path(roundedRect: nutRect.insetBy(dx: -3, dy: -2), cornerRadius: 5),
            with: .color(p.brass.opacity(0.16 + pulseEnergy * 0.14))
        )
        ctx.fill(
            Path(roundedRect: nutRect.offsetBy(dx: 3.2, dy: 1.2), cornerRadius: 3),
            with: .color(Color.black.opacity(0.42))
        )
        ctx.fill(
            Path(roundedRect: nutRect, cornerRadius: 3),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFFDF8), luth.sadaf, p.brass.opacity(0.88), luth.inlayStripe.opacity(0.75)]),
                startPoint: CGPoint(x: nutRect.minX, y: nutRect.midY),
                endPoint: CGPoint(x: nutRect.maxX, y: nutRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: nutRect, cornerRadius: 3), with: .color(Color.white.opacity(0.45)), lineWidth: 0.8)
        for c in 0..<courses {
            let sy = vStringY(courseIdx: c, totalCourses: courses, atX: vNutX)
            var groove = Path()
            groove.move(to: CGPoint(x: nutRect.minX + 1.5, y: sy))
            groove.addLine(to: CGPoint(x: nutRect.maxX - 1.5, y: sy))
            ctx.stroke(groove, with: .color(Color.black.opacity(0.32)), lineWidth: 1.2)
        }

        // 4. Quarter-tone Guides, Position Brackets, Top Stars, Bottom Ruler & Thumb Anchor
        if state.showNeckGuides {
            drawVirtualGuides(ctx: &ctx, entity: entity, luth: luth, palette: p)
        }

        // 5. Vibrating Double Courses (60fps physics)
        drawVirtualDoubleCourses(ctx: &ctx, now: now, tuning: tuning, luth: luth, palette: p)

        // 6. Unified Atelier Marquetry Inlays, Ghost Dots, Shift Pivots & Unison Bridges
        drawVirtualInlays(ctx: &ctx, now: now, entity: entity, tuning: tuning, luth: luth, palette: p)

        // 7. Expressive Glissando & Vibrato Ribbon Trail during fingerboard drag
        if ui.isDraggingFingerboard && ui.dragTrail.count >= 2 {
            let trailColor = abs(ui.activeGlissCents) >= 12.0 ? p.micro : p.brass
            let pts = ui.dragTrail
            for i in 1..<pts.count {
                let frac = CGFloat(i) / CGFloat(pts.count)
                var seg = Path()
                seg.move(to: pts[i - 1])
                seg.addLine(to: pts[i])
                ctx.stroke(
                    seg,
                    with: .color(trailColor.opacity(Double(frac) * 0.34)),
                    style: StrokeStyle(lineWidth: 3.0 + frac * 9.0, lineCap: .round)
                )
                ctx.stroke(
                    seg,
                    with: .color(Color(hex: 0xFFFDF8).opacity(Double(frac) * 0.78)),
                    style: StrokeStyle(lineWidth: 1.0 + frac * 2.2, lineCap: .round)
                )
            }
            if let tip = pts.last {
                ctx.fill(
                    Path(ellipseIn: CGRect(x: tip.x - 16, y: tip.y - 16, width: 32, height: 32)),
                    with: .radialGradient(Gradient(colors: [trailColor.opacity(0.45), Color.clear]), center: tip, startRadius: 2, endRadius: 16)
                )
                ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 5.5, y: tip.y - 5.5, width: 11, height: 11)), with: .color(Color(hex: 0xFFFDF8)))
                ctx.stroke(Path(ellipseIn: CGRect(x: tip.x - 5.5, y: tip.y - 5.5, width: 11, height: 11)), with: .color(trailColor), lineWidth: 2.0)

                if abs(ui.activeGlissCents) >= 4.0 {
                    let badgePt = CGPoint(x: tip.x, y: max(28, tip.y - 24))
                    let badgeRect = CGRect(x: badgePt.x - 26, y: badgePt.y - 11, width: 52, height: 22)
                    ctx.fill(Path(roundedRect: badgeRect, cornerRadius: 11), with: .color(p.ground.opacity(0.88)))
                    ctx.stroke(Path(roundedRect: badgeRect, cornerRadius: 11), with: .color(trailColor.opacity(0.85)), lineWidth: 1.2)
                    drawUnflippedText(
                        ctx: &ctx,
                        text: String(format: "%+.0f¢", ui.activeGlissCents),
                        font: .system(size: 10.5, weight: .bold, design: .monospaced),
                        color: trailColor,
                        at: badgePt
                    )
                }
            }
        }

        if state.micListening, let live = state.pitchHistory.last {
            for c in 0..<courses {
                let rel = live.quarterTone - Double(tuning.openQuarterTones[c])
                if rel >= 0 && rel <= Double(maxQuarterSteps) {
                    let x = vXForQuarterStep(rel)
                    let y = vStringY(courseIdx: c, totalCourses: courses, atX: max(vNutX, x))
                    let pt = CGPoint(x: x, y: y)
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 18, y: pt.y - 18, width: 36, height: 36)), with: .color(p.statusOk.opacity(0.32)))
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 8, y: pt.y - 8, width: 16, height: 16)), with: .color(p.statusOk))
                    ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - 8, y: pt.y - 8, width: 16, height: 16)), with: .color(.white), lineWidth: 2.0)
                    break
                }
            }
        }
    }

    private func oudPositionBracketGeometry() -> [(mode: OudPositionMode, startX: CGFloat, endX: CGFloat, y: CGFloat, accent: Color)] {
        let p = state.palette
        return [
            (.firstPos, vXForQuarterStep(1), vXForQuarterStep(8), 26.0, p.ink),
            (.secondPos, vXForQuarterStep(4), vXForQuarterStep(12), 50.0, p.brass),
            (.thirdPos, vXForQuarterStep(10), vXForQuarterStep(20), 26.0, p.micro)
        ]
    }

    private func drawVirtualGuides(ctx: inout GraphicsContext, entity: ActiveEntitySnapshot, luth: LuthierColors, palette p: SayrPalette) {
        let nutHH = vHalfHeightAt(x: vNutX)
        let isPositionFocused = entity.mode != .free && state.oudClarityMode == .position && state.oudPositionMode != .fullNeck

        // 1. Active Position Dashed Highlight Window on Fingerboard (1:1 Web App-Oud-Visualizer)
        if isPositionFocused {
            let range = state.oudPositionMode.rangeQ(boxAnchorQ: state.oudBoxAnchorQ)
            let boxX0 = (range.lowerBound == 0) ? (vNutX - 14.0) : (vXForQuarterStep(Double(range.lowerBound)) - 22.0)
            let boxX1 = vXForQuarterStep(Double(range.upperBound)) + 22.0
            let hhLeft = vHalfHeightAt(x: max(vNutX, boxX0))
            let hhRight = vHalfHeightAt(x: min(vNeckEndX, boxX1))
            let maxHH = max(hhLeft, hhRight) + 20.0
            let boxRect = CGRect(x: boxX0, y: vCenterY - maxHH, width: max(40, boxX1 - boxX0), height: maxHH * 2.0)
            ctx.fill(Path(roundedRect: boxRect, cornerRadius: 12), with: .color(p.brass.opacity(p.isLight ? 0.08 : 0.11)))
            ctx.stroke(Path(roundedRect: boxRect, cornerRadius: 12), with: .color(p.brass.opacity(0.42)), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
        }

        // 2. PESTANA (ANF) Label above the Nut
        drawUnflippedText(
            ctx: &ctx,
            text: "PESTANA (ANF)",
            font: .system(size: 8.5, weight: .bold, design: .monospaced),
            color: p.brass.opacity(0.88),
            at: CGPoint(x: vNutX + 2.0, y: vCenterY - nutHH - 13.0)
        )

        // 3. Interactive Position Bracket Headers (I · 1ª Pos, II · 2ª Pos, III · 3ª Pos) + Inline ▶ Play
        for b in oudPositionBracketGeometry() {
            let isSelected = (state.oudClarityMode == .position && state.oudPositionMode == b.mode)
            let midX = (b.startX + b.endX) * 0.5
            let pillW: CGFloat = b.mode == .firstPos ? 136.0 : (b.mode == .secondPos ? 124.0 : 126.0)
            let pillH: CGFloat = 20.0
            let pillRect = CGRect(x: midX - pillW * 0.5, y: b.y - pillH * 0.5, width: pillW, height: pillH)
            let lineColor = isSelected ? b.accent.opacity(0.85) : b.accent.opacity(0.42)

            // Left & right bracket arms
            var leftArm = Path()
            leftArm.move(to: CGPoint(x: b.startX, y: b.y + 7))
            leftArm.addLine(to: CGPoint(x: b.startX, y: b.y))
            leftArm.addLine(to: CGPoint(x: pillRect.minX - 4, y: b.y))
            ctx.stroke(leftArm, with: .color(lineColor), lineWidth: isSelected ? 1.6 : 1.0)

            let playOffset: CGFloat = isSelected ? 24.0 : 0.0
            var rightArm = Path()
            rightArm.move(to: CGPoint(x: pillRect.maxX + playOffset + 4, y: b.y))
            rightArm.addLine(to: CGPoint(x: b.endX, y: b.y))
            rightArm.addLine(to: CGPoint(x: b.endX, y: b.y + 7))
            ctx.stroke(rightArm, with: .color(lineColor), lineWidth: isSelected ? 1.6 : 1.0)

            // Pill badge
            ctx.fill(
                Path(roundedRect: pillRect, cornerRadius: 10),
                with: .color(isSelected ? p.elevated.opacity(0.96) : p.ground.opacity(0.76))
            )
            ctx.stroke(
                Path(roundedRect: pillRect, cornerRadius: 10),
                with: .color(isSelected ? b.accent.opacity(0.90) : b.accent.opacity(0.45)),
                lineWidth: isSelected ? 1.4 : 0.9
            )
            drawUnflippedText(
                ctx: &ctx,
                text: b.mode.shortTitle,
                font: .system(size: 9.2, weight: isSelected ? .bold : .semibold, design: .serif),
                color: isSelected ? b.accent : b.accent.opacity(0.82),
                at: CGPoint(x: pillRect.midX, y: pillRect.midY)
            )

            // Inline ▶ Play button next to active position pill
            if isSelected {
                let playCenter = CGPoint(x: pillRect.maxX + 13.0, y: b.y)
                let playRect = CGRect(x: playCenter.x - 9.0, y: playCenter.y - 9.0, width: 18.0, height: 18.0)
                ctx.fill(Path(ellipseIn: playRect), with: .color(p.brass))
                var tri = Path()
                tri.move(to: CGPoint(x: playCenter.x - 2.5, y: playCenter.y - 4.0))
                tri.addLine(to: CGPoint(x: playCenter.x + 4.5, y: playCenter.y))
                tri.addLine(to: CGPoint(x: playCenter.x - 2.5, y: playCenter.y + 4.0))
                tri.closeSubpath()
                ctx.fill(tri, with: .color(p.ground))
            }
        }

        // 4. 24q Vertical Guides — Synchronized Toggles & Clear Visual Grammar (Tom / Meio-Tom / Quarto de Tom)
        let topStarSteps: Set<Int> = [2, 4, 5, 7, 9, 10, 12, 14, 17, 19, 24]
        for q in 1...maxQuarterSteps {
            let x = vXForQuarterStep(Double(q))
            let hh = vHalfHeightAt(x: x)
            var line = Path()
            line.move(to: CGPoint(x: x, y: vCenterY - hh + 2))
            line.addLine(to: CGPoint(x: x, y: vCenterY + hh - 2))

            if q % 4 == 0 {
                // Tom Inteiro (200¢ — 4q, 8q, 12q, 16q, 20q, 24q): linha contínua nítida em latão quente
                if state.showOudToneGuides {
                    ctx.stroke(line, with: .color(luth.rosetteRing.opacity(0.55)), lineWidth: 1.35)
                }
            } else if q % 4 == 2 {
                // Meio-Tom (100¢ — 2q, 6q, 10q, 14q, 18q, 22q): tracejado nítido em madrepérola (10q com destaque da junção do tampo)
                if state.showOudSemitoneGuides {
                    if q == 10 {
                        var joint = Path()
                        joint.move(to: CGPoint(x: x, y: vCenterY - hh - 4))
                        joint.addLine(to: CGPoint(x: x, y: vCenterY + hh + 4))
                        ctx.stroke(joint, with: .color(luth.rosetteRing.opacity(0.68)), style: StrokeStyle(lineWidth: 1.45, dash: [5, 3]))
                    } else {
                        ctx.stroke(line, with: .color(luth.sadaf.opacity(0.42)), style: StrokeStyle(lineWidth: 1.15, dash: [6, 3.5]))
                    }
                }
            } else {
                // Quarto de Tom (50¢ — 1q, 3q, 5q, ...): pontilhado limpo em lavanda
                if state.showOudQuarterToneGuides {
                    ctx.stroke(line, with: .color(p.micro.opacity(0.42)), style: StrokeStyle(lineWidth: 1.0, dash: [2, 4]))
                }
            }

            // Top 4-point star inlays (gold even / lavender odd)
            if topStarSteps.contains(q) {
                let starCol = (q % 2 == 0) ? luth.rosetteRing.opacity(0.94) : p.micro.opacity(0.88)
                SayrFretboardCanvasHelpers.drawFourPointStar(
                    ctx: &ctx,
                    center: CGPoint(x: x, y: vCenterY - hh - 13.0),
                    outerR: q == 24 ? 6.2 : 5.2,
                    innerR: 1.7,
                    color: starCol
                )
            }

            // Bottom ruler labels: S1..S12 for all semitones; odd quarter-tones up to 11q to prevent crowding in upper octave
            if q % 2 == 0 || q <= 11 {
                let rulerLabel = (q % 2 == 0) ? "S\(q / 2)" : "\(q)q"
                let rulerColor = (q % 2 == 0) ? p.brass.opacity(0.92) : p.micro.opacity(0.82)
                drawUnflippedText(
                    ctx: &ctx,
                    text: rulerLabel,
                    font: .system(size: q % 2 == 0 ? 9.6 : 8.8, weight: q % 2 == 0 ? .bold : .semibold, design: .monospaced),
                    color: rulerColor,
                    at: CGPoint(x: x, y: 392.0)
                )
            }
        }

        // Open string ruler label SOLTA (0)
        drawUnflippedText(
            ctx: &ctx,
            text: "SOLTA (0)",
            font: .system(size: 9.5, weight: .bold, design: .monospaced),
            color: p.ink.opacity(0.85),
            at: CGPoint(x: vNutX, y: 392.0)
        )

        // 5. ▲ Polegar (Xq) Thumb Anchor Pill
        if entity.mode != .free {
            let thumbQ = state.oudPositionMode.thumbAnchorQ(boxAnchorQ: state.oudBoxAnchorQ)
            let tx = vXForQuarterStep(Double(thumbQ))
            let thumbRect = CGRect(x: tx - 46.0, y: 408.0, width: 92.0, height: 22.0)
            ctx.fill(Path(roundedRect: thumbRect, cornerRadius: 11), with: .color(p.elevated.opacity(0.92)))
            ctx.stroke(Path(roundedRect: thumbRect, cornerRadius: 11), with: .color(p.micro.opacity(0.65)), lineWidth: 1.1)
            drawUnflippedText(
                ctx: &ctx,
                text: "▲ Polegar (\(thumbQ)q)",
                font: .system(size: 9.5, weight: .bold, design: .monospaced),
                color: p.ink,
                at: CGPoint(x: thumbRect.midX, y: thumbRect.midY)
            )
        }
    }

    private func drawVirtualDoubleCourses(ctx: inout GraphicsContext, now: TimeInterval, tuning: InstrumentTuning, luth: LuthierColors, palette p: SayrPalette) {
        let courses = tuning.openQuarterTones.count
        let endHH = vHalfHeightAt(x: vNeckEndX)

        // Integrated sculptural bridge/anchor rail at neck termination (strings terminate cleanly here)
        let bridgeRect = CGRect(x: vNeckEndX - 3.5, y: vCenterY - endHH + 3, width: 7.0, height: endHH * 2 - 6)
        ctx.fill(
            Path(roundedRect: bridgeRect, cornerRadius: 3.0),
            with: .linearGradient(
                Gradient(colors: [luth.ebonyDark.opacity(0.92), luth.ebonyLight.opacity(0.85), p.brass.opacity(0.42)]),
                startPoint: CGPoint(x: bridgeRect.minX, y: bridgeRect.midY),
                endPoint: CGPoint(x: bridgeRect.maxX, y: bridgeRect.midY)
            )
        )
        ctx.stroke(Path(roundedRect: bridgeRect, cornerRadius: 3.0), with: .color(p.brass.opacity(0.45)), lineWidth: 0.8)

        var peakVibEnergy: Double = 0.0
        for c in 0..<courses {
            let isBass = c >= courses - 2
            let baseColor = isBass ? luth.bassString : luth.trebleString
            let thickness: CGFloat = isBass ? 2.1 : 1.45
            let pairGap: CGFloat = isBass ? 3.8 : 2.8
            let vib = state.oudVibrations.first { $0.stringIndex == c && (now - $0.startedAt) < 2.5 }
            if let v = vib {
                let decay = max(0.0, 1.0 - (now - v.startedAt) / 1.4) * v.amplitude
                peakVibEnergy = max(peakVibEnergy, decay)
            }

            for sub in [-0.5, 0.5] as [CGFloat] {
                let yNut = vStringY(courseIdx: c, totalCourses: courses, atX: vNutX) + sub * pairGap
                let yEnd = vStringY(courseIdx: c, totalCourses: courses, atX: vNeckEndX) + sub * pairGap

                // Clean saddle anchor pin on the integrated bridge rail
                ctx.fill(Path(ellipseIn: CGRect(x: vNeckEndX - 1.4, y: yEnd - 1.4, width: 2.8, height: 2.8)), with: .color(p.brass.opacity(0.78)))

                if let v = vib {
                    let dt = now - v.startedAt
                    let xStart = (v.isSympathetic || v.stepIndex == 0) ? vNutX : vXForQuarterStep(Double(v.stepIndex))
                    let yStart = vStringY(courseIdx: c, totalCourses: courses, atX: xStart) + sub * pairGap
                    let visualFreq = (v.isSympathetic ? 18.0 : 26.0) + Double(courses - c) * 5.0
                    SayrDreamLuthierPrimitives.drawDreamMultiHarmonicString(
                        ctx: &ctx,
                        xNut: vNutX,
                        yNut: yNut,
                        xStart: xStart,
                        yStart: yStart,
                        xEnd: vNeckEndX,
                        yEnd: yEnd,
                        xAnchor: vNeckEndX,
                        thickness: thickness,
                        isBass: isBass,
                        baseColor: baseColor,
                        dt: dt,
                        amplitude: v.amplitude,
                        isSympathetic: v.isSympathetic,
                        visualFreq: visualFreq,
                        phaseOffset: Double(sub) * 0.45,
                        drawNodesAndSparks: sub > 0,
                        palette: p
                    )
                } else {
                    // Soft caustic shadow onto dream-silk fingerboard
                    var shadowPath = Path()
                    shadowPath.move(to: CGPoint(x: vNutX, y: yNut + 2.5))
                    shadowPath.addLine(to: CGPoint(x: vNeckEndX, y: yEnd + 2.5))
                    ctx.stroke(shadowPath, with: .color(Color.black.opacity(0.36)), lineWidth: thickness + 0.6)

                    // Spun-starlight / burnished dream filament body
                    var restPath = Path()
                    restPath.move(to: CGPoint(x: vNutX, y: yNut))
                    restPath.addLine(to: CGPoint(x: vNeckEndX, y: yEnd))
                    ctx.stroke(restPath, with: .color(baseColor.opacity(0.94)), lineWidth: thickness)

                    // Luminous specular filament core
                    var specPath = Path()
                    specPath.move(to: CGPoint(x: vNutX, y: yNut - 0.45))
                    specPath.addLine(to: CGPoint(x: vNeckEndX, y: yEnd - 0.45))
                    ctx.stroke(specPath, with: .color(Color.white.opacity(isBass ? 0.42 : 0.56)), lineWidth: max(0.5, thickness * 0.30))
                }
            }
        }

        // Acoustic resonance transfer: concentric ripple on rosette without strings crossing the abstract body
        let ambientSymp = state.droneEnabled ? 0.24 : (state.sympatheticResonance > 0.15 ? state.sympatheticResonance * 0.22 : 0.0)
        let shimmerEnergy = max(peakVibEnergy, ambientSymp * (0.65 + 0.35 * sin(now * 2.1)))
        if shimmerEnergy > 0.03 {
            let r1 = vFocalR * (0.95 + CGFloat(1.0 - shimmerEnergy) * 0.68)
            let r2 = vFocalR * (1.18 + CGFloat(1.0 - shimmerEnergy) * 1.02)
            ctx.stroke(
                Path(ellipseIn: CGRect(x: vRosetteX - r1, y: vCenterY - r1, width: r1 * 2, height: r1 * 2)),
                with: .color(p.brass.opacity(shimmerEnergy * 0.42)),
                lineWidth: 1.4
            )
            ctx.stroke(
                Path(ellipseIn: CGRect(x: vRosetteX - r2, y: vCenterY - r2, width: r2 * 2, height: r2 * 2)),
                with: .color(p.micro.opacity(shimmerEnergy * 0.24)),
                lineWidth: 0.9
            )
        }
    }

    private func buildOpenStringScaleStates(
        entity: ActiveEntitySnapshot,
        tuning: InstrumentTuning
    ) -> [SayrOpenStringScaleState] {
        guard entity.mode != .free, state.oudClarityMode != .free else { return [] }
        let courses = tuning.openQuarterTones.count
        let scaleSteps = Set(entity.steps24)
        let targetSteps = (state.showIntiqalOverlay && entity.mode == .maqam) ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
        let ghammazRel = entity.steps24.contains(entity.ghammazQ) ? entity.ghammazQ : (entity.steps24.contains(14) ? 14 : (entity.steps24.contains(10) ? 10 : -1))
        let posRange = state.oudPositionMode.rangeQ(boxAnchorQ: state.oudBoxAnchorQ)

        var firstOctaveBaseQ: Int? = nil
        if state.oudClarityMode == .firstOctave {
            for c in (0..<courses).reversed() {
                let openQ = tuning.openQuarterTones[c]
                for q in 0...8 {
                    let absQ = openQ + q
                    let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                    if relQ == entity.activeRootOffsetQ {
                        if firstOctaveBaseQ == nil || absQ < firstOctaveBaseQ! {
                            firstOctaveBaseQ = absQ
                        }
                    }
                }
            }
        }

        return (0..<courses).map { c in
            let absQ = tuning.openQuarterTones[c]
            let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
            let inCurrent = scaleSteps.contains(relQ)
            let inTarget = targetSteps.contains(relQ)
            let isRoot = (relQ == entity.activeRootOffsetQ)
            let isGhammaz = (relQ == ghammazRel && !isRoot)
            let isMicro = (relQ % 2 != 0)
            let pcQ = ((absQ % 24) + 24) % 24

            let inFocus: Bool
            switch state.oudClarityMode {
            case .free: inFocus = false
            case .position: inFocus = posRange.contains(0)
            case .firstOctave:
                if let base = firstOctaveBaseQ {
                    inFocus = (absQ >= base && absQ <= base + 24)
                } else {
                    inFocus = true
                }
            case .fullNeck: inFocus = true
            }

            let isPivot = state.showIntiqalOverlay && entity.mode == .maqam && inCurrent && inTarget
            let isSympathetic = (state.oudLastPluckedPitchClassQ == pcQ)
            let isChordTone = inCurrent && (state.highlightedChordSteps.contains(relQ) || entity.mode == .chord || entity.mode == .cadence)
            let badge: String? = (inCurrent && state.neckLabelMode != .notes)
                ? formattedMarkerLabel(absQ: absQ, relQ: relQ, entity: entity)
                : nil

            return SayrOpenStringScaleState(
                scaleActive: true,
                inScale: inCurrent,
                inFocus: inFocus,
                isRoot: isRoot,
                isGhammaz: isGhammaz,
                isMicro: isMicro,
                isIntiqalTarget: inTarget,
                isPivot: isPivot,
                isChordTone: isChordTone,
                isSympathetic: isSympathetic,
                isVoicingMatch: false,
                badgeText: badge,
                clarityOpacity: 1.0
            )
        }
    }

    private func drawVirtualInlays(
        ctx: inout GraphicsContext,
        now: TimeInterval,
        entity: ActiveEntitySnapshot,
        tuning: InstrumentTuning,
        luth: LuthierColors,
        palette p: SayrPalette
    ) {
        guard entity.mode != .free, state.oudClarityMode != .free else { return }
        let courses = tuning.openQuarterTones.count
        let openStates = buildOpenStringScaleStates(entity: entity, tuning: tuning)
        let scaleSteps = Set(entity.steps24)
        let targetSteps = (state.showIntiqalOverlay && entity.mode == .maqam) ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
        let ghammazRel = entity.steps24.contains(entity.ghammazQ) ? entity.ghammazQ : (entity.steps24.contains(14) ? 14 : (entity.steps24.contains(10) ? 10 : -1))
        let posRange = state.oudPositionMode.rangeQ(boxAnchorQ: state.oudBoxAnchorQ)

        // For "1ª Oitava" clarity mode: find lowest tonic occurrence in 1ª Posição (0..8q)
        var firstOctaveBaseQ: Int? = nil
        if state.oudClarityMode == .firstOctave {
            for c in (0..<courses).reversed() {
                let openQ = tuning.openQuarterTones[c]
                for q in 0...8 {
                    let absQ = openQ + q
                    let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                    if relQ == entity.activeRootOffsetQ {
                        if firstOctaveBaseQ == nil || absQ < firstOctaveBaseQ! {
                            firstOctaveBaseQ = absQ
                        }
                    }
                }
            }
        }

        for c in 0..<courses {
            let openQ = tuning.openQuarterTones[c]
            let unisonStepQ: Int? = (c > 0) ? (tuning.openQuarterTones[c - 1] - openQ) : nil

            for q in 0...maxQuarterSteps {
                if q == 0 {
                    if c < openStates.count {
                        let yOpen = vStringY(courseIdx: c, totalCourses: courses, atX: vNutX)
                        var openRipple: CGFloat? = nil
                        if let vib = state.oudVibrations.first(where: { $0.stringIndex == c && $0.stepIndex == 0 }) {
                            let dt = now - vib.startedAt
                            if dt >= 0 && dt < 0.85 { openRipple = CGFloat(dt / 0.85) }
                        }
                        SayrFretboardCanvasHelpers.drawOpenStringNutJewel(
                            ctx: &ctx,
                            center: CGPoint(x: vNutX, y: yOpen),
                            state: openStates[c],
                            colorblindActive: state.colorblindMode.isEnabled,
                            luth: luth,
                            palette: p,
                            scale: 1.0,
                            rippleProgress: openRipple
                        )
                    }
                    continue
                }

                let absQ = openQ + q
                let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                let inCurrent = scaleSteps.contains(relQ)
                let inTarget = targetSteps.contains(relQ)
                guard inCurrent || inTarget else { continue }

                let pcQ = ((absQ % 24) + 24) % 24
                let x = vXForQuarterStep(Double(q))
                let y = vStringY(courseIdx: c, totalCourses: courses, atX: max(vNutX, x))
                let center = CGPoint(x: x, y: y)

                let isRoot = (relQ == entity.activeRootOffsetQ)
                let isGhammaz = (relQ == ghammazRel && !isRoot)
                let isMicro = (relQ % 2 != 0)

                // Determine whether this note is inside the active pedagogical focus window
                let inFocus: Bool
                switch state.oudClarityMode {
                case .free:
                    inFocus = false
                case .position:
                    inFocus = posRange.contains(q)
                case .firstOctave:
                    if let base = firstOctaveBaseQ {
                        inFocus = (absQ >= base && absQ <= base + 24 && q <= 10)
                    } else {
                        inFocus = q <= 8
                    }
                case .fullNeck:
                    inFocus = true
                }

                if !inFocus {
                    if inCurrent {
                        SayrFretboardCanvasHelpers.drawGhostDot(
                            ctx: &ctx,
                            center: center,
                            isRoot: isRoot,
                            isGhammaz: isGhammaz,
                            isMicro: isMicro,
                            luth: luth,
                            scale: 1.0
                        )
                    }
                    continue
                }

                if !inCurrent && inTarget {
                    let r: CGFloat = 11.5
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.24)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.95)), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                    drawUnflippedText(ctx: &ctx, text: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ), font: .system(size: 10.5, weight: .bold, design: .monospaced), color: p.accentBlue, at: center)
                    continue
                }

                let isPivot = state.showIntiqalOverlay && entity.mode == .maqam && inCurrent && inTarget
                let isSympathetic = (state.oudLastPluckedPitchClassQ == pcQ)
                let isChordTone = state.highlightedChordSteps.contains(relQ) || entity.mode == .chord || entity.mode == .cadence
                let isUnisonBridge = (unisonStepQ != nil && q == unisonStepQ! && q > 0)
                let shiftBadge: String? = (q == 4) ? "⇄P2" : (q == 10 ? "⇄P3" : nil)

                // Dotted pedagogical ring for Shift Pivot (gold) or Unison Bridge (lavender)
                if isUnisonBridge {
                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: center.x - 16.5, y: center.y - 16.5, width: 33, height: 33)),
                        with: .color(p.micro.opacity(0.90)),
                        style: StrokeStyle(lineWidth: 1.6, dash: [2.5, 2.5])
                    )
                } else if shiftBadge != nil {
                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: center.x - 16.5, y: center.y - 16.5, width: 33, height: 33)),
                        with: .color(p.brass.opacity(0.86)),
                        style: StrokeStyle(lineWidth: 1.5, dash: [2.5, 2.5])
                    )
                }

                if let vib = state.oudVibrations.first(where: { $0.stringIndex == c && $0.stepIndex == q }) {
                    let dt = now - vib.startedAt
                    if dt < 0.85 {
                        let t = CGFloat(dt / 0.85)
                        let r1 = 15 + t * 34
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)), with: .color((isMicro ? p.micro : p.brass).opacity(Double(1.0 - t) * 0.82)), lineWidth: 2.5)
                    }
                }

                if isPivot {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 18.5, y: center.y - 18.5, width: 37, height: 37)), with: .color(p.statusOk.opacity(0.88)), lineWidth: 2.2)
                }

                if isChordTone {
                    let dr: CGFloat = 20.0
                    var diamond = Path()
                    diamond.move(to: CGPoint(x: center.x, y: center.y - dr))
                    diamond.addLine(to: CGPoint(x: center.x + dr, y: center.y))
                    diamond.addLine(to: CGPoint(x: center.x, y: center.y + dr))
                    diamond.addLine(to: CGPoint(x: center.x - dr, y: center.y))
                    diamond.closeSubpath()
                    ctx.stroke(diamond, with: .color(p.accentBlue), lineWidth: 2.4)
                }

                if isSympathetic {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 19.5, y: center.y - 19.5, width: 39, height: 39)), with: .color(p.brass.opacity(0.68)), lineWidth: 2.0)
                }

                // Unified Atelier Marquetry Cabochon Jewel (1:1 shared with FretLab)
                SayrFretboardCanvasHelpers.drawAtelierNoteJewel(
                    ctx: &ctx,
                    center: center,
                    isRoot: isRoot,
                    isGhammaz: isGhammaz,
                    isMicro: isMicro,
                    isOpen: q == 0,
                    colorblindActive: state.colorblindMode.isEnabled,
                    luth: luth,
                    scale: 0.94
                )

                let lbl = formattedMarkerLabel(absQ: absQ, relQ: relQ, entity: entity)
                drawUnflippedText(
                    ctx: &ctx,
                    text: lbl,
                    font: .system(size: state.neckLabelMode == .cents ? 9.2 : 11.2, weight: .bold, design: .monospaced),
                    color: Color(hex: 0xFFFDF8),
                    at: center
                )

                // Top-left Pedagogical Badge: =Nª Unison Bridge (lavender) or ⇄P2 / ⇄P3 Shift Pivot (gold)
                if isUnisonBridge {
                    let bCenter = CGPoint(x: center.x - 14.0, y: center.y - 16.0)
                    let bRect = CGRect(x: bCenter.x - 14.0, y: bCenter.y - 7.5, width: 28.0, height: 15.0)
                    ctx.fill(Path(roundedRect: bRect, cornerRadius: 4.5), with: .color(p.micro.opacity(0.92)))
                    drawUnflippedText(ctx: &ctx, text: "=\(c)ª", font: .system(size: 8.2, weight: .heavy, design: .monospaced), color: Color(hex: 0xFFFDF8), at: bCenter)
                } else if let sBadge = shiftBadge, state.showNeckGuides {
                    let bCenter = CGPoint(x: center.x - 14.0, y: center.y - 16.0)
                    let bRect = CGRect(x: bCenter.x - 14.0, y: bCenter.y - 7.5, width: 28.0, height: 15.0)
                    ctx.fill(Path(roundedRect: bRect, cornerRadius: 4.5), with: .color(p.ground.opacity(0.90)))
                    ctx.stroke(Path(roundedRect: bRect, cornerRadius: 4.5), with: .color(p.brass.opacity(0.85)), lineWidth: 0.9)
                    drawUnflippedText(ctx: &ctx, text: sBadge, font: .system(size: 8.0, weight: .bold, design: .monospaced), color: p.brass, at: bCenter)
                }

                if state.showOudFingering {
                    let f = fingerIndex(forStepQ: q)
                    let badgeCenter = CGPoint(x: center.x + 12.5, y: center.y - 12.0)
                    let badgeRect = CGRect(x: badgeCenter.x - 7.0, y: badgeCenter.y - 7.0, width: 14.0, height: 14.0)
                    ctx.fill(Path(ellipseIn: badgeRect), with: .color(p.brass))
                    drawUnflippedText(ctx: &ctx, text: "\(f)", font: .system(size: 9.0, weight: .heavy, design: .monospaced), color: p.ground, at: badgeCenter)
                }

                // Atlas de Uníssonos & Equivalências (=4ª / ⇄P2) diretamente no espelho
                if state.oudStringAtlasEnabled && (q == 4 || q == 8 || q == 10) {
                    let tag = (q == 10) ? "=4ª" : (q == 4 ? "⇄P2" : "=2ª")
                    let aCenter = CGPoint(x: center.x - 13.5, y: center.y - 13.0)
                    let aRect = CGRect(x: aCenter.x - 12.0, y: aCenter.y - 5.5, width: 24.0, height: 11.0)
                    ctx.fill(Path(roundedRect: aRect, cornerRadius: 4.0), with: .color(p.accentBlue.opacity(0.92)))
                    drawUnflippedText(ctx: &ctx, text: tag, font: .system(size: 7.5, weight: .heavy, design: .monospaced), color: Color.white, at: aCenter)
                }
            }
        }

        // Fase 2: Projeção do Ouvido Global (Melograph YIN) ao vivo no braço do Oud
        if state.micListening, let live = state.pitchHistory.last {
            let liveQ = live.quarterTone
            let cents = live.centsDeviation
            let liveCol = abs(cents) <= 15.0 ? p.statusOk : (abs(cents) <= 30.0 ? p.brass : p.micro)
            var bestPos: (c: Int, stepQ: Double)? = nil
            var bestDist = Double.greatestFiniteMagnitude
            for c in 0..<courses {
                let openQ = Double(tuning.openQuarterTones[c])
                let step = liveQ - openQ
                if step >= -0.4 && step <= Double(maxQuarterSteps) + 0.4 {
                    let dist = abs(step - 4.0)
                    if dist < bestDist {
                        bestDist = dist
                        bestPos = (c, max(0.0, min(Double(maxQuarterSteps), step)))
                    }
                }
            }
            if let hit = bestPos {
                let px = vXForQuarterStep(hit.stepQ)
                let py = vStringY(courseIdx: hit.c, totalCourses: courses, atX: max(vNutX, px))
                let pt = CGPoint(x: px, y: py)
                let rHalo: CGFloat = 22.0 + CGFloat(sin(now * 6.0)) * 2.5
                ctx.fill(
                    Path(ellipseIn: CGRect(x: pt.x - rHalo, y: pt.y - rHalo, width: rHalo * 2, height: rHalo * 2)),
                    with: .radialGradient(Gradient(colors: [liveCol.opacity(0.45), Color.clear]), center: pt, startRadius: 3, endRadius: rHalo)
                )
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: pt.x - 15.5, y: pt.y - 15.5, width: 31, height: 31)),
                    with: .color(liveCol),
                    lineWidth: 2.2
                )
                let badgePt = CGPoint(x: pt.x, y: pt.y - 23.0)
                let badgeRect = CGRect(x: badgePt.x - 22, y: badgePt.y - 7.5, width: 44, height: 15)
                ctx.fill(Path(roundedRect: badgeRect, cornerRadius: 7.5), with: .color(p.ground.opacity(0.92)))
                ctx.stroke(Path(roundedRect: badgeRect, cornerRadius: 7.5), with: .color(liveCol.opacity(0.85)), lineWidth: 1.0)
                drawUnflippedText(ctx: &ctx, text: String(format: "%+.0f¢", cents), font: .system(size: 8.5, weight: .bold, design: .monospaced), color: liveCol, at: badgePt)
            }
        }
    }

    private func formattedMarkerLabel(absQ: Int, relQ: Int, entity: ActiveEntitySnapshot) -> String {
        switch state.neckLabelMode {
        case .notes: return MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
        case .degrees:
            return entity.degreeLabel(forRelativeQ: relQ) ?? "•"
        case .cents: return "\(relQ * 50)"
        case .intervals: return MicrotonalTheory.intervalShortLabel(forRelativeQ: relQ)
        }
    }

    private func drawUnflippedText(ctx: inout GraphicsContext, text: String, font: Font, color: Color, at pt: CGPoint) {
        if state.leftHandedMode {
            ctx.drawLayer { layer in
                layer.translateBy(x: pt.x, y: pt.y)
                layer.scaleBy(x: -1, y: 1)
                layer.draw(Text(text).font(font).foregroundStyle(color), at: .zero)
            }
        } else {
            ctx.draw(Text(text).font(font).foregroundStyle(color), at: pt)
        }
    }

    private func octagonPath(center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        for i in 0..<8 {
            let angle = (Double(i) * .pi / 4.0) + (.pi / 8.0)
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func octagramPath(center: CGPoint, outerR: CGFloat, innerR: CGFloat) -> Path {
        var path = Path()
        for i in 0..<16 {
            let angle = Double(i) * (.pi / 8.0)
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private enum LegendShape { case octagon, circle, star, ring, diamond }

    private func legendBadge(shape: LegendShape, color: Color, label: String, palette p: SayrPalette) -> some View {
        HStack(spacing: 4) {
            Group {
                switch shape {
                case .octagon: RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 8.5, height: 8.5).rotationEffect(.degrees(22.5))
                case .circle: Circle().fill(color).frame(width: 8.5, height: 8.5)
                case .star: Image(systemName: "star.fill").font(.system(size: 8.5)).foregroundStyle(color)
                case .ring: Circle().stroke(color, lineWidth: 1.6).frame(width: 8.5, height: 8.5)
                case .diamond: Rectangle().stroke(color, lineWidth: 1.6).frame(width: 8, height: 8).rotationEffect(.degrees(45))
                }
            }
            Text(label).font(.system(size: 10, weight: .medium)).foregroundStyle(p.muted)
        }
    }
}
