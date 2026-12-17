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
    var dragOriginY: CGFloat? = nil
    var lastVibratoBucket: Int = 0
    var workbenchDragStartH: CGFloat? = nil
}

struct OudPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = OudPortalUIState()
    @StateObject private var capsule = SayrCapsuleController()

    private let maxQuarterSteps = 12 // 10q–12q exact web Oud fingerboard range

    // Exact 1:1 Web SVG Horizontal Coordinate Frame (App-Oud-Visualizer)
    private let vW: CGFloat = 1120.0
    private let vH: CGFloat = 430.0
    private let vNutX: CGFloat = 175.0
    private let vNeckEndX: CGFloat = 965.0
    private let vTopY: CGFloat = 106.0
    private let vBottomY: CGFloat = 334.0
    private let vCenterY: CGFloat = 220.0
    private let vTaperNutScale: CGFloat = 0.80
    private let vTaperEndScale: CGFloat = 1.02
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
                    SayrCommandSegment(id: 0, icon: "tuningfork", kicker: "Afinação & Tônica", value: "\(tuning.name) · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: entity.mode.label, value: state.showIntiqalOverlay && entity.mode == .maqam ? "\(entity.shortName) → \(state.intiqalTargetMaqam.name)" : entity.shortName),
                    SayrCommandSegment(id: 2, icon: "sparkles", kicker: "Braço & Forma", value: "\(formOption.label) · \(state.neckLabelMode.label)"),
                    SayrCommandSegment(id: 3, icon: "metronome", kicker: "Ritmo & Som", value: "\(state.currentIqa.name) · \(state.bpm) BPM")
                ],
                controller: capsule
            ) { idx in
                oudPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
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

                    // Open-Air Instrument Protagonist — Exact 1:1 Web SVG 1120×430 Scaled Canvas
                    GeometryReader { geo in
                        ZStack(alignment: .topLeading) {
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
                                    drawVirtualOud(
                                        ctx: &ctx,
                                        now: now,
                                        palette: p,
                                        entity: entity,
                                        tuning: tuning,
                                        formId: activeFormId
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
                                            if ui.dragOriginY == nil {
                                                ui.dragOriginY = val.location.y
                                                ui.lastVibratoBucket = 0
                                            }
                                            let dy = (ui.dragOriginY ?? val.location.y) - val.location.y
                                            let extraCents = max(-45.0, min(45.0, Double(dy) * 1.1))
                                            let vPt = screenToVirtual(val.location, in: geo.size)
                                            handleInteractiveTouch(at: vPt, tuning: tuning, formId: activeFormId, isDrag: true, extraCents: extraCents)
                                        }
                                        .onEnded { val in
                                            ui.dragOriginY = nil
                                            ui.lastVibratoBucket = 0
                                            let vPt = screenToVirtual(val.location, in: geo.size)
                                            handleInteractiveTouch(at: vPt, tuning: tuning, formId: activeFormId, isDrag: false, extraCents: 0.0)
                                        }
                                )
                            }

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
                    .frame(height: 378)
                    .sayrStageWell(palette: p, arch: arch)
                    .padding(.horizontal, 14)

                    // Floating Stage Clarity Toolbar Pill (1:1 Web .sa-stage-toolbar)
                    HStack(spacing: 6) {
                        stageToolbarPill("Pauta", icon: "music.quarternote.3", active: state.showStaffAboveNeck, palette: p) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { state.showStaffAboveNeck.toggle() }
                        }
                        stageToolbarPill("Guias 24-TET", icon: "ruler", active: state.showNeckGuides, palette: p) {
                            state.showNeckGuides.toggle()
                        }
                        stageToolbarPill("Dedilhado", icon: "hand.point.up.left", active: state.showOudFingering, palette: p) {
                            state.showOudFingering.toggle(); state.persistPrefs()
                        }
                        stageToolbarPill("Canhoto", icon: "arrow.left.and.right", active: state.leftHandedMode, palette: p) {
                            state.leftHandedMode.toggle(); state.persistPrefs()
                        }
                        stageToolbarPill(state.workbenchOpen ? "Ocultar Teoria" : "Teoria", icon: "book", active: state.workbenchOpen, palette: p) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { state.workbenchOpen.toggle() }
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

                    // Inline Interactive Cadence Step Bar (when entityMode == .cadence)
                    if entity.mode == .cadence, let cad = entity.cadence {
                        cadenceStepBar(cadence: cad, palette: p)
                            .padding(.horizontal, 18)
                    }

                    // Quiet Centered Legend Strip (1:1 Web opacity 0.72)
                    HStack(spacing: 14) {
                        legendBadge(shape: .octagon, color: p.luthier.rootGem, label: "Tônica", palette: p)
                        legendBadge(shape: .circle, color: p.luthier.ghammazGem, label: "Dominante (5ª)", palette: p)
                        legendBadge(shape: .star, color: p.luthier.microGem, label: "Quarto de Tom (-50¢)", palette: p)
                        legendBadge(shape: .ring, color: p.luthier.sadaf, label: "Escala", palette: p)
                        if state.showIntiqalOverlay && entity.mode == .maqam {
                            legendBadge(shape: .circle, color: p.statusOk, label: "Nota Pivô", palette: p)
                            legendBadge(shape: .ring, color: p.accentBlue, label: "Destino (\(state.intiqalTargetMaqam.name))", palette: p)
                        }
                        if !state.highlightedChordSteps.isEmpty || entity.mode == .chord {
                            legendBadge(shape: .diamond, color: p.accentBlue, label: "Acorde", palette: p)
                        }
                    }
                    .opacity(0.76)
                    .padding(.horizontal, 18)

                    // Floating Bottom Deck: Expanded Editorial Sheet OR Compact Collapsed Pill (#studio-deck.is-collapsed)
                    if state.workbenchOpen {
                        workbenchResizeHandle(palette: p)
                        StudioWorkbenchView(state: state, instrumentKind: .oud)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else {
                        Button {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                state.workbenchOpen = true
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Text("Sobre a Escala · Acordes · Dossiês")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(p.ink)
                                Text("· \(entity.title) (\(state.currentRoot.label))")
                                    .font(.system(size: 11.5, design: .serif))
                                    .italic()
                                    .foregroundStyle(p.muted)
                                Image(systemName: "chevron.up")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(p.brass)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .sayrSmokeGlass(
                                palette: p,
                                cornerRadius: 999,
                                material: .hudWindow,
                                tintOpacity: p.isLight ? 0.60 : 0.48,
                                borderAccent: p.brass.opacity(0.36),
                                shadowRadius: 14
                            )
                        }
                        .buttonStyle(.plain)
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
        let clamped = max(0.0, min(Double(maxQuarterSteps), q))
        // Web Oud uses generous proportional spacing along 790px neck
        let ratio = (1.0 - pow(2.0, -clamped / 24.0)) / (1.0 - pow(2.0, -Double(maxQuarterSteps) / 24.0))
        return vNutX + CGFloat(ratio) * (vNeckEndX - vNutX)
    }

    private func vHalfHeightAt(x: CGFloat) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        let halfSpan = (vBottomY - vTopY) * 0.5
        let scale = vTaperNutScale + (vTaperEndScale - vTaperNutScale) * t
        return halfSpan * scale
    }

    private func vStringY(courseIdx: Int, totalCourses: Int, atX x: CGFloat) -> CGFloat {
        let hh = vHalfHeightAt(x: x) * 0.80
        let frac = totalCourses > 1 ? CGFloat(courseIdx) / CGFloat(totalCourses - 1) : 0.5
        return vCenterY - hh + frac * (hh * 2.0)
    }

    // MARK: - 4-Selector Popover Contents (Web-Parity Clean Dropdowns · Zero Button Clutter)

    @ViewBuilder
    private func oudPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Afinação & Tônica (Web Panel 0)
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

                    SayrPopoverField("Nota Tônica", palette: p) {
                        HStack(spacing: 6) {
                            Picker("Tônica", selection: Binding(
                                get: { state.rootQ },
                                set: { state.rootQ = $0; state.syncDrone() }
                            )) {
                                ForEach(MicrotonalTheory.roots) { r in
                                    Text(r.label).tag(r.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Button("Tradicional") {
                                state.rootQ = state.activeEntity.traditionalRootQ
                                state.syncDrone()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .help("Voltar à tônica tradicional da entidade atual")
                        }
                    }
                }

                HStack(spacing: 12) {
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

                    SayrPopoverField("Referência A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                        Slider(value: $state.a4Hz, in: 415...446, step: 1)
                            .tint(p.brass)
                            .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                    }
                }
            }

        case 1: // Escala & Modo (Web Panel 1 · Segmented Mode + Single Native Picker)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 5) {
                    ForEach(EntityMode.allCases) { mode in
                        SayrPopoverChip(mode.label, isActive: state.entityMode == mode, palette: p, accent: p.accentBlue) {
                            state.entityMode = mode
                        }
                    }
                    Spacer()
                    Button {
                        state.playSayrPreview()
                    } label: {
                        Label("Ouvir", systemImage: "play.fill")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 7).fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 12) {
                    SayrPopoverField("Selecionar \(state.entityMode.label)", palette: p) {
                        switch state.entityMode {
                        case .maqam:
                            Picker("Maqam", selection: Binding(
                                get: { state.maqamId },
                                set: { state.maqamId = $0; state.clearChordHighlight(); state.persistPrefs() }
                            )) {
                                ForEach(state.allMaqamat) { m in
                                    Text("\(m.name) — \(m.lowerJins)").tag(m.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        case .jins:
                            Picker("Bloco", selection: Binding(
                                get: { state.selectedJinsId },
                                set: { id in
                                    state.selectedJinsId = id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    if let j = MicrotonalTheory.ajnasList.first(where: { $0.id == id }) {
                                        state.whisper("\(j.name) — \(j.degrees.joined(separator: " · "))")
                                    }
                                }
                            )) {
                                ForEach(MicrotonalTheory.ajnasList) { j in
                                    Text("\(j.name) (\(j.degrees.joined(separator: " ")))").tag(j.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        case .scale:
                            Picker("Escala", selection: Binding(
                                get: { state.selectedScaleId },
                                set: { id in
                                    state.selectedScaleId = id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    if let sc = MicrotonalTheory.scalesCatalog.first(where: { $0.id == id }) {
                                        state.whisper("\(sc.name) · \(sc.degrees.joined(separator: " "))")
                                    }
                                }
                            )) {
                                ForEach(MicrotonalTheory.scalesCatalog) { sc in
                                    Text(sc.name).tag(sc.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        case .chord:
                            Picker("Acorde", selection: Binding(
                                get: { state.selectedChordId },
                                set: { id in
                                    state.selectedChordId = id
                                    state.persistPrefs()
                                    if let ch = MicrotonalTheory.chordsCatalog.first(where: { $0.id == id }) {
                                        state.highlightedChordId = ch.id
                                        state.highlightedChordSteps = Set(ch.intervalsQ.map { $0 % 24 })
                                        let voicing = ModalChord(id: ch.id, degreeRoman: ch.shortSymbol, name: ch.name, quality: ch.name, relSteps24: ch.intervalsQ, voicingOffsets: ch.intervalsQ)
                                        state.playChordArpeggio(voicing)
                                    }
                                }
                            )) {
                                ForEach(MicrotonalTheory.chordsCatalog) { ch in
                                    Text("\(ch.name) (\(ch.shortSymbol))").tag(ch.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        case .cadence:
                            Picker("Cadência", selection: Binding(
                                get: { state.selectedCadenceId },
                                set: { id in
                                    state.selectedCadenceId = id
                                    state.selectCadenceStep(0, play: false)
                                    state.persistPrefs()
                                    if let cad = MicrotonalTheory.cadencesCatalog.first(where: { $0.id == id }) {
                                        state.whisper("\(cad.name): \(cad.steps.map(\.roman).joined(separator: " → "))")
                                    }
                                }
                            )) {
                                ForEach(MicrotonalTheory.cadencesCatalog) { cad in
                                    Text("\(cad.name) · \(cad.steps.map(\.roman).joined(separator: "–"))").tag(cad.id)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        }
                    }

                    SayrPopoverField("Modulação Visual", palette: p) {
                        HStack(spacing: 8) {
                            Toggle("Comparar", isOn: Binding(
                                get: { state.showIntiqalOverlay },
                                set: { state.showIntiqalOverlay = $0; state.persistPrefs() }
                            ))
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .foregroundStyle(p.ink)

                            if state.showIntiqalOverlay {
                                Picker("Destino", selection: $state.intiqalTargetMaqamId) {
                                    ForEach(state.allMaqamat) { m in
                                        Text(m.name).tag(m.id)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                                .frame(maxWidth: 150)
                            }
                        }
                    }
                }
            }

        case 2: // Braço & Forma (Web Panel 2 · Clean Dropdowns + Toggles)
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

                    SayrPopoverField("Timbre Acústico", palette: p) {
                        Picker("Timbre", selection: Binding(
                            get: { state.acousticTimbre },
                            set: { state.acousticTimbre = $0; state.syncAcousticModel() }
                        )) {
                            ForEach(AcousticTimbre.allCases) { t in
                                Text(t.name).tag(t)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }
                }

                HStack(spacing: 16) {
                    Toggle("Dedilhado (0–4)", isOn: Binding(
                        get: { state.showOudFingering },
                        set: { state.showOudFingering = $0; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    Toggle("Guias 24-TET", isOn: $state.showNeckGuides)
                        .toggleStyle(.switch)
                        .controlSize(.small)

                    Toggle("Modo Canhoto", isOn: Binding(
                        get: { state.leftHandedMode },
                        set: { state.leftHandedMode = $0; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    Spacer()
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(p.ink)
            }

        default: // Ritmo & Som (Web Panel 3 · Region + Rhythm Dropdowns + Controls)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    SayrPopoverField("Região Cultural", palette: p) {
                        Picker("Região", selection: $state.rhythmRegionFilter) {
                            ForEach(MicrotonalTheory.culturalRegions) { reg in
                                Text(reg.label).tag(reg.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }

                    SayrPopoverField("Ciclo Rítmico (\(state.filteredIqaPatterns.count) de \(MicrotonalTheory.iqaPatterns.count))", palette: p) {
                        Picker("Ciclo Rítmico", selection: Binding(
                            get: { state.iqaId },
                            set: { state.selectIqa($0) }
                        )) {
                            ForEach(state.filteredIqaPatterns) { pat in
                                Text("\(pat.name) (\(pat.meterLabel))").tag(pat.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }
                }

                HStack(spacing: 14) {
                    Button {
                        state.toggleTransport()
                    } label: {
                        Label(state.transportRunning ? "Pausar" : "Tocar Ritmo", systemImage: state.transportRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 7).fill(state.transportRunning ? p.statusOk : p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)

                    Toggle("Drone 3:2", isOn: Binding(
                        get: { state.droneEnabled },
                        set: { _ in state.toggleDrone() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.ink)

                    HStack(spacing: 6) {
                        Text("\(state.bpm) BPM")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ink)
                            .frame(width: 56, alignment: .leading)
                        Slider(value: Binding(get: { Double(state.bpm) }, set: { state.bpm = Int($0); state.rescheduleTransportIfRunning() }), in: 40...220, step: 1)
                            .tint(p.brass)
                            .frame(width: 120)
                    }

                    HStack(spacing: 6) {
                        Text("Palheta")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                        Slider(value: $state.rishaPosition, in: 0.1...0.9)
                            .tint(p.accentBlue)
                            .frame(width: 86)
                            .onChange(of: state.rishaPosition) { _, _ in state.syncAcousticModel() }
                    }
                    Spacer()
                }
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

    private func handleInteractiveTouch(at pt: CGPoint, tuning: InstrumentTuning, formId: String, isDrag: Bool, extraCents: Double) {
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
            let nodes = SayrArtisticFormRenderer.computeCourseTuners(
                formId: formId,
                head: head,
                stringNutYs: stringNutYs,
                nodeRadius: vNodeRadius
            )
            for node in nodes where node.slotIndex < courses {
                if hypot(pt.x - node.nodeCenter.x, pt.y - node.nodeCenter.y) < vNodeRadius * 1.45 {
                    state.triggerOudPluck(courseIndex: node.slotIndex, stepQ: 0, quarterTone: tuning.openQuarterTones[node.slotIndex])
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
        var bestXDist = abs(pt.x - (vNutX - 10))
        for q in 0...maxQuarterSteps {
            let qx = vXForQuarterStep(Double(q))
            let d = abs(pt.x - qx)
            if d < bestXDist { bestXDist = d; bestQ = q }
        }

        let vibBucket = Int(round(extraCents / 15.0))
        if isDrag && bestCourse == state.oudLastPluckedCourse && bestQ == state.oudLastPluckedStep {
            if abs(vibBucket - ui.lastVibratoBucket) >= 1 && abs(extraCents) >= 12.0 {
                ui.lastVibratoBucket = vibBucket
                let pitchQ = tuning.openQuarterTones[bestCourse] + bestQ
                state.triggerOudPluck(courseIndex: bestCourse, stepQ: bestQ, quarterTone: pitchQ, extraCents: extraCents)
            }
            return
        }

        ui.lastVibratoBucket = vibBucket
        let pitchQ = tuning.openQuarterTones[bestCourse] + bestQ
        state.triggerOudPluck(courseIndex: bestCourse, stepQ: bestQ, quarterTone: pitchQ, extraCents: isDrag ? extraCents : 0.0)
    }

    private func fingerIndex(forStepQ q: Int) -> Int {
        if q == 0 { return 0 }
        if q <= 3 { return 1 }
        if q <= 6 { return 2 }
        if q <= 8 { return 3 }
        return 4
    }

    // MARK: - Exact 1:1 Web SVG Abstract Oud Renderer (1120 × 430)

    private func drawVirtualOud(
        ctx: inout GraphicsContext,
        now: TimeInterval,
        palette p: SayrPalette,
        entity: ActiveEntitySnapshot,
        tuning: InstrumentTuning,
        formId: String
    ) {
        let luth = p.luthier
        let courses = tuning.openQuarterTones.count
        let nutHH = vHalfHeightAt(x: vNutX)
        let endHH = vHalfHeightAt(x: vNeckEndX)

        let recentVib = state.oudVibrations.map { max(0.0, 1.0 - (now - $0.startedAt) / 1.4) }.max() ?? 0.0
        let pulseEnergy = state.droneEnabled ? max(recentVib, 0.25 + 0.14 * sin(now * 2.4)) : recentVib

        // 1. Exact Web Soundboard + Acoustic Focal Aperture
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
            pulseEnergy: pulseEnergy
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
        _ = SayrArtisticFormRenderer.drawArtisticPegbox(
            ctx: &ctx,
            formId: formId,
            palette: p,
            head: head,
            stringNutYs: stringNutYs,
            stringLabels: stringLabels,
            isDoubleCourse: true,
            activeIndex: recentVib > 0.15 ? state.oudLastPluckedCourse : -1,
            nodeRadius: vNodeRadius
        )

        // 3. Detailed Tapered Ebony Fingerboard (1120 × 430 proportions)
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

        // Sculptural Neck Purfling & 10q Liquid Dissolution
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

        // Ivory ANF Nut
        let nutRect = CGRect(x: vNutX - 8, y: vCenterY - nutHH - 2, width: 10, height: nutHH * 2 + 4)
        ctx.fill(
            Path(roundedRect: nutRect, cornerRadius: 3),
            with: .linearGradient(
                Gradient(colors: [luth.inlayStripe, luth.sadaf.opacity(0.92)]),
                startPoint: CGPoint(x: nutRect.minX, y: nutRect.minY),
                endPoint: CGPoint(x: nutRect.maxX, y: nutRect.maxY)
            )
        )

        // 4. Quarter-tone Guides & Position Labels
        if state.showNeckGuides {
            drawVirtualGuides(ctx: &ctx, luth: luth, palette: p)
        }

        // 5. Vibrating Double Courses (60fps physics)
        drawVirtualDoubleCourses(ctx: &ctx, now: now, tuning: tuning, luth: luth, palette: p)

        // 6. Crisp, Large, Highly Readable Marquetry Inlays
        drawVirtualInlays(ctx: &ctx, now: now, entity: entity, tuning: tuning, luth: luth, palette: p)

        if state.micListening, let live = state.pitchHistory.last {
            for c in 0..<courses {
                let rel = live.quarterTone - Double(tuning.openQuarterTones[c])
                if rel >= 0 && rel <= Double(maxQuarterSteps) {
                    let x = vXForQuarterStep(rel)
                    let y = vStringY(courseIdx: c, totalCourses: courses, atX: x)
                    let pt = CGPoint(x: x, y: y)
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 18, y: pt.y - 18, width: 36, height: 36)), with: .color(p.statusOk.opacity(0.32)))
                    ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 8, y: pt.y - 8, width: 16, height: 16)), with: .color(p.statusOk))
                    ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - 8, y: pt.y - 8, width: 16, height: 16)), with: .color(.white), lineWidth: 2.0)
                    break
                }
            }
        }
    }

    private func drawVirtualGuides(ctx: inout GraphicsContext, luth: LuthierColors, palette p: SayrPalette) {
        let starSteps: Set<Int> = [4, 6, 8, 10, 12]
        for q in 1...maxQuarterSteps {
            let x = vXForQuarterStep(Double(q))
            let hh = vHalfHeightAt(x: x)
            var line = Path()
            line.move(to: CGPoint(x: x, y: vCenterY - hh + 3))
            line.addLine(to: CGPoint(x: x, y: vCenterY + hh - 3))
            if q % 2 == 0 {
                ctx.stroke(line, with: .color(luth.rosetteRing.opacity(q == 10 || q == 12 ? 0.42 : 0.24)), lineWidth: 1.1)
                drawUnflippedText(
                    ctx: &ctx,
                    text: "\(q / 2) st",
                    font: .system(size: 10.5, weight: .semibold, design: .monospaced),
                    color: p.muted.opacity(0.85),
                    at: CGPoint(x: x, y: vCenterY + hh + 16)
                )
            } else {
                ctx.stroke(line, with: .color(p.micro.opacity(0.22)), style: StrokeStyle(lineWidth: 0.9, dash: [4, 5]))
            }
            if starSteps.contains(q) {
                ctx.fill(octagramPath(center: CGPoint(x: x, y: vCenterY - hh - 10), outerR: 5.0, innerR: 2.2), with: .color(luth.sadaf.opacity(0.88)))
            }
        }
    }

    private func drawVirtualDoubleCourses(ctx: inout GraphicsContext, now: TimeInterval, tuning: InstrumentTuning, luth: LuthierColors, palette p: SayrPalette) {
        let courses = tuning.openQuarterTones.count
        for c in 0..<courses {
            let isBass = c >= courses - 2
            let baseColor = isBass ? luth.bassString : luth.trebleString
            let thickness: CGFloat = isBass ? 2.1 : 1.45
            let pairGap: CGFloat = isBass ? 3.8 : 2.8
            let vib = state.oudVibrations.first { $0.stringIndex == c && (now - $0.startedAt) < 2.5 }

            for sub in [-0.5, 0.5] as [CGFloat] {
                let yNut = vStringY(courseIdx: c, totalCourses: courses, atX: vNutX) + sub * pairGap
                let yEnd = vStringY(courseIdx: c, totalCourses: courses, atX: vNeckEndX) + sub * pairGap

                if let v = vib {
                    let dt = now - v.startedAt
                    let decay = exp(-dt * 2.35)
                    let xStart = vXForQuarterStep(Double(v.stepIndex))
                    let yStart = vStringY(courseIdx: c, totalCourses: courses, atX: xStart) + sub * pairGap

                    if xStart > vNutX + 1 {
                        var staticSeg = Path()
                        staticSeg.move(to: CGPoint(x: vNutX, y: yNut))
                        staticSeg.addLine(to: CGPoint(x: xStart, y: yStart))
                        ctx.stroke(staticSeg, with: .color(baseColor.opacity(0.80)), lineWidth: thickness)
                    }

                    let visualFreq = 26.0 + Double(courses - c) * 5.0
                    let maxAmp: CGFloat = (isBass ? 8.0 : 5.8) * CGFloat(decay * v.amplitude)
                    let phase = sin(2.0 * .pi * visualFreq * dt + Double(sub) * 0.45)

                    var wavePath = Path()
                    for s in 0...36 {
                        let u = CGFloat(s) / 36.0
                        let px = xStart + (vRosetteX - xStart) * u
                        let baseY = yStart + (yEnd - yStart) * u
                        let dy = CGFloat(sin(.pi * Double(u)) * phase) * maxAmp
                        let pt = CGPoint(x: px, y: baseY + dy)
                        if s == 0 { wavePath.move(to: pt) } else { wavePath.addLine(to: pt) }
                    }
                    ctx.stroke(wavePath, with: .color(p.brass.opacity(0.42 * decay)), lineWidth: thickness + 5.0)
                    ctx.stroke(wavePath, with: .color(baseColor), lineWidth: thickness + 0.4)
                } else {
                    var restPath = Path()
                    restPath.move(to: CGPoint(x: vNutX, y: yNut))
                    restPath.addLine(to: CGPoint(x: vNeckEndX, y: yEnd))
                    ctx.stroke(restPath, with: .color(baseColor.opacity(0.86)), lineWidth: thickness)
                }
            }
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
        let courses = tuning.openQuarterTones.count
        let scaleSteps = Set(entity.steps24)
        let targetSteps = (state.showIntiqalOverlay && entity.mode == .maqam) ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
        let ghammazRel = entity.steps24.contains(entity.ghammazQ) ? entity.ghammazQ : (entity.steps24.contains(14) ? 14 : (entity.steps24.contains(10) ? 10 : -1))

        for c in 0..<courses {
            let openQ = tuning.openQuarterTones[c]
            for q in 0...maxQuarterSteps {
                let absQ = openQ + q
                let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                let inCurrent = scaleSteps.contains(relQ)
                let inTarget = targetSteps.contains(relQ)
                guard inCurrent || inTarget else { continue }

                let pcQ = ((absQ % 24) + 24) % 24
                let x = q == 0 ? (vNutX - 3.0) : vXForQuarterStep(Double(q))
                let y = vStringY(courseIdx: c, totalCourses: courses, atX: max(vNutX, x))
                let center = CGPoint(x: x, y: y)

                if !inCurrent && inTarget {
                    let r: CGFloat = 11.5
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.24)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.95)), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                    drawUnflippedText(ctx: &ctx, text: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ), font: .system(size: 10.5, weight: .bold, design: .monospaced), color: p.accentBlue, at: center)
                    continue
                }

                let isRoot = (relQ == entity.activeRootOffsetQ)
                let isGhammaz = (relQ == ghammazRel && !isRoot)
                let isMicro = (relQ % 2 != 0)
                let isPivot = state.showIntiqalOverlay && entity.mode == .maqam && inCurrent && inTarget
                let isSympathetic = (state.oudLastPluckedPitchClassQ == pcQ)
                let isChordTone = state.highlightedChordSteps.contains(relQ) || entity.mode == .chord || entity.mode == .cadence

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

                if isRoot {
                    let r: CGFloat = 15.2
                    ctx.fill(octagonPath(center: center, radius: r + 2.4), with: .color(luth.ebonyDark))
                    let gem = octagonPath(center: center, radius: r)
                    ctx.fill(gem, with: .linearGradient(Gradient(colors: [luth.rootGem, luth.rootGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                    ctx.stroke(gem, with: .color(luth.rosetteRing), lineWidth: 2.0)
                } else if isMicro {
                    let r: CGFloat = 15.8
                    let star = octagramPath(center: center, outerR: r, innerR: r * 0.68)
                    ctx.fill(star, with: .linearGradient(Gradient(colors: [luth.microGem, luth.microGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
                    ctx.stroke(star, with: .color(luth.sadaf.opacity(0.92)), lineWidth: 1.5)
                } else if isGhammaz {
                    let r: CGFloat = 14.2
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .linearGradient(Gradient(colors: [luth.ghammazGem, luth.ghammazGemDark]), startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(luth.rosetteRing), lineWidth: 2.0)
                } else {
                    let r: CGFloat = 12.2
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(luth.ebonyDark.opacity(0.94)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(luth.sadaf.opacity(0.95)), style: q == 0 ? StrokeStyle(lineWidth: 2.0, dash: [4, 3]) : StrokeStyle(lineWidth: 2.0))
                }

                let lbl = formattedMarkerLabel(absQ: absQ, relQ: relQ, entity: entity)
                drawUnflippedText(
                    ctx: &ctx,
                    text: lbl,
                    font: .system(size: state.neckLabelMode == .cents ? 9.5 : 11.8, weight: .bold, design: .monospaced),
                    color: Color(hex: 0xFFFDF8),
                    at: center
                )

                if state.showOudFingering {
                    let f = fingerIndex(forStepQ: q)
                    let badgeCenter = CGPoint(x: center.x + 12.5, y: center.y - 12.0)
                    let badgeRect = CGRect(x: badgeCenter.x - 7.0, y: badgeCenter.y - 7.0, width: 14.0, height: 14.0)
                    ctx.fill(Path(ellipseIn: badgeRect), with: .color(p.brass))
                    drawUnflippedText(ctx: &ctx, text: "\(f)", font: .system(size: 9.0, weight: .heavy, design: .monospaced), color: p.ground, at: badgeCenter)
                }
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
