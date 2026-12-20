import SwiftUI

struct OudHoverNoteInfo {
    let note: String
    let hz: Double
    let cents: Double
    let role: String
    let courseLabel: String
    let stepQ: Int
}

final class OudPortalUIState: ObservableObject {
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
    @StateObject var ui = OudPortalUIState()
    @StateObject private var capsule = SayrCapsuleController()

    let maxQuarterSteps = 24 // 24q (SOLTA..S12, 1 oitava acústica completa): S2/D em ~21.8% e junção 10q em ~50.2%

    // Exact 1:1 Web SVG Horizontal Coordinate Frame (App-Oud-Visualizer — Refined Proportions)
    let vW: CGFloat = 1120.0
    let vH: CGFloat = 446.0
    let vNutX: CGFloat = 175.0
    let vNeckEndX: CGFloat = 965.0
    let vTopY: CGFloat = 106.0
    let vBottomY: CGFloat = 334.0
    let vCenterY: CGFloat = 226.0
    let vFarX: CGFloat = 1118.0
    let vRosetteX: CGFloat = 1036.0
    let vFocalR: CGFloat = 38.0
    let vMaxHalfPerp: CGFloat = 178.0
    let vNodeRadius: CGFloat = 15.2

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

    func oudGuideTogglePill(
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

    func vXForQuarterStep(_ q: Double) -> CGFloat {
        if q <= 0 { return vNutX }
        let clamped = min(Double(maxQuarterSteps), q)
        // Exact 1:1 Web App-Oud-Visualizer logarithmic string division along 16 quarter-tones (S1–S8)
        let ratio = (1.0 - pow(2.0, -clamped / 24.0)) / (1.0 - pow(2.0, -Double(maxQuarterSteps) / 24.0))
        return vNutX + CGFloat(ratio) * (vNeckEndX - vNutX)
    }

    /// Realistic Oud string spread (half-span 86px at nut → 114px at body joint, no double-compression)
    func vStringHalfSpanAt(x: CGFloat) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        return 86.0 + (114.0 - 86.0) * t
    }

    /// Realistic trapezoidal Oud fingerboard width (half-height 98px at nut → 136px at body joint, ~1.39× flare)
    func vHalfHeightAt(x: CGFloat) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        return vStringHalfSpanAt(x: x) + 12.0 + 10.0 * t
    }

    func vStringY(courseIdx: Int, totalCourses: Int, atX x: CGFloat) -> CGFloat {
        let hh = vStringHalfSpanAt(x: x)
        let frac = totalCourses > 1 ? CGFloat(courseIdx) / CGFloat(totalCourses - 1) : 0.5
        return vCenterY - hh + frac * (hh * 2.0)
    }

    // MARK: - 4-Selector Popover Contents (Web-Parity Clean Dropdowns · Zero Button Clutter)

    @ViewBuilder
    func oudPopoverContent(index: Int, palette p: SayrPalette) -> some View {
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

    func computeHoverInfo(at pt: CGPoint, tuning: InstrumentTuning, entity: ActiveEntitySnapshot) -> OudHoverNoteInfo? {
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

    func handleInteractiveTouch(at pt: CGPoint, tuning: InstrumentTuning, formId: String, isDrag: Bool, extraCents: Double, velocity: Double = 0.88) {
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

    func fingerIndex(forStepQ q: Int) -> Int {
        if q == 0 { return 0 }
        let anchor = state.oudPositionMode.finger1AnchorQ(boxAnchorQ: state.oudBoxAnchorQ)
        let delta = q - anchor
        if delta <= 1 { return 1 }
        if delta <= 3 { return 2 }
        if delta <= 5 { return 3 }
        return 4
    }

}
