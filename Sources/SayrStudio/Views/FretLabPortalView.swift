import SwiftUI

private struct FretHoverInfo {
    let note: String
    let fret: Int
    let hz: Double
    let role: String
}

private final class FretPortalUIState: ObservableObject {
    @Published var hoverInfo: FretHoverInfo? = nil
    @Published var hoverPoint: CGPoint = .zero
    var workbenchDragStartH: CGFloat? = nil
}

struct FretLabPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = FretPortalUIState()
    @StateObject private var capsule = SayrCapsuleController()

    private let fretCount = 15

    // Exact 1:1 Web SVG Virtual Coordinate Frame (1120 × 430)
    private let vW: CGFloat = 1120.0
    private let vH: CGFloat = 430.0
    private let vNutX: CGFloat = 175.0
    private let vNeckEndX: CGFloat = 955.0
    private let vTopY: CGFloat = 112.0
    private let vBottomY: CGFloat = 328.0
    private let vCenterY: CGFloat = 220.0
    private let vTaperNutScale: CGFloat = 0.80
    private let vTaperEndScale: CGFloat = 1.02
    private let vFarX: CGFloat = 1118.0
    private let vPickupX: CGFloat = 1034.0
    private let vFocalR: CGFloat = 36.0
    private let vMaxHalfPerp: CGFloat = 174.0
    private let vNodeRadius: CGFloat = 15.2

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
                    SayrCommandSegment(id: 0, icon: "tuningfork", kicker: "Afinação & Tônica", value: "\(tuning.name) · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: entity.mode.label, value: state.showIntiqalOverlay && entity.mode == .maqam ? "\(entity.shortName) → \(state.intiqalTargetMaqam.name)" : entity.shortName),
                    SayrCommandSegment(id: 2, icon: "sparkles", kicker: "Braço & Forma", value: "\(formOption.label) · \(positionLabel)"),
                    SayrCommandSegment(id: 3, icon: "metronome", kicker: "Ritmo & Som", value: "\(state.currentIqa.name) · \(state.bpm) BPM")
                ],
                controller: capsule
            ) { idx in
                fretPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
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

                    // Open-Air Guitar Protagonist — Exact 1:1 Web SVG 1120×430 Scaled Canvas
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
                                    drawVirtualGuitar(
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
                                        .onEnded { val in
                                            let vPt = screenToVirtual(val.location, in: geo.size)
                                            handleTap(at: vPt, tuning: tuning, formId: activeFormId)
                                        }
                                )
                            }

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
                    .frame(height: 378)
                    .sayrStageWell(palette: p, arch: arch)
                    .padding(.horizontal, 14)

                    // Floating Stage Clarity Toolbar Pill (1:1 Web .sa-stage-toolbar)
                    HStack(spacing: 6) {
                        stageToolbarPill("Pauta", icon: "music.quarternote.3", active: state.showStaffAboveNeck, palette: p) {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { state.showStaffAboveNeck.toggle() }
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

                    // Quiet Centered Legend Strip
                    HStack(spacing: 14) {
                        HStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 2).fill(p.luthier.rootGem).frame(width: 8.5, height: 8.5).rotationEffect(.degrees(22.5))
                            Text("Tônica").font(.system(size: 10)).foregroundStyle(p.muted)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(p.luthier.ghammazGem).frame(width: 8.5, height: 8.5)
                            Text("Dominante (5ª)").font(.system(size: 10)).foregroundStyle(p.muted)
                        }
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill").font(.system(size: 8.5)).foregroundStyle(p.luthier.microGem)
                            Text("Bend -50¢").font(.system(size: 10)).foregroundStyle(p.muted)
                        }
                        if state.showIntiqalOverlay && entity.mode == .maqam {
                            HStack(spacing: 4) {
                                Circle().fill(p.statusOk).frame(width: 8, height: 8)
                                Text("Nota Pivô").font(.system(size: 10)).foregroundStyle(p.muted)
                            }
                            HStack(spacing: 4) {
                                Circle().stroke(p.accentBlue, lineWidth: 1.5).frame(width: 8, height: 8)
                                Text("Destino (\(state.intiqalTargetMaqam.name))").font(.system(size: 10)).foregroundStyle(p.muted)
                            }
                        }
                        if !state.highlightedChordSteps.isEmpty || entity.mode == .chord {
                            HStack(spacing: 4) {
                                Rectangle().stroke(p.accentBlue, lineWidth: 1.6).frame(width: 8, height: 8).rotationEffect(.degrees(45))
                                Text("Acorde Ativo").font(.system(size: 10)).foregroundStyle(p.muted)
                            }
                        }
                    }
                    .opacity(0.76)
                    .padding(.horizontal, 18)

                    // Floating Bottom Deck: Expanded Editorial Sheet OR Compact Collapsed Pill
                    if state.workbenchOpen {
                        workbenchResizeHandle(palette: p)
                        StudioWorkbenchView(state: state, instrumentKind: .fretlab)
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

    private var positionLabel: String {
        switch state.fretPositionFilter {
        case 1: return "Pos I"
        case 2: return "Pos II"
        case 3: return "Pos III"
        case 4: return "Pos IV"
        default: return "Braço Todo"
        }
    }

    // MARK: - Virtual Frame Transform (Exact 1120 × 430)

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

    private func vFretX(_ fret: Int) -> CGFloat {
        if fret <= 0 { return vNutX }
        let ratio = (1.0 - pow(2.0, -Double(fret) / 12.0)) / (1.0 - pow(2.0, -Double(fretCount) / 12.0))
        return vNutX + CGFloat(ratio) * (vNeckEndX - vNutX)
    }

    private func vFretCenterX(_ fret: Int) -> CGFloat {
        if fret <= 0 { return vNutX - 10 }
        return (vFretX(fret - 1) + vFretX(fret)) * 0.5
    }

    private func vHalfH(atX x: CGFloat) -> CGFloat {
        let t = max(0, min(1, (x - vNutX) / max(1, vNeckEndX - vNutX)))
        let halfSpan = (vBottomY - vTopY) * 0.5
        let scale = vTaperNutScale + (vTaperEndScale - vTaperNutScale) * t
        return halfSpan * scale
    }

    private func vStringY(index: Int, total: Int, atX x: CGFloat) -> CGFloat {
        let hh = vHalfH(atX: x) * 0.80
        let frac = total > 1 ? CGFloat(index) / CGFloat(total - 1) : 0.5
        return vCenterY - hh + frac * (hh * 2.0)
    }

    // MARK: - 4-Selector Popover Contents (Web-Parity Clean Dropdowns · Zero Button Clutter)

    @ViewBuilder
    private func fretPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Afinação & Tônica (Web Panel 0)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    SayrPopoverField("Afinação da Guitarra", palette: p) {
                        Picker("Afinação", selection: Binding(
                            get: { state.guitarTuningId },
                            set: { state.guitarTuningId = $0; state.persistPrefs() }
                        )) {
                            ForEach(MicrotonalTheory.guitarTunings) { t in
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

                SayrPopoverField("Referência A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                    Slider(value: $state.a4Hz, in: 415...446, step: 1)
                        .tint(p.brass)
                        .frame(maxWidth: 260)
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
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

        case 2: // Braço & Forma (Web Panel 2 · Clean Dropdowns + Toggle)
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

                    SayrPopoverField("Região CAGED", palette: p) {
                        Picker("Região", selection: $state.fretPositionFilter) {
                            Text("Braço Todo (0–15)").tag(0)
                            Text("Posição I (0–4)").tag(1)
                            Text("Posição II (4–8)").tag(2)
                            Text("Posição III (7–11)").tag(3)
                            Text("Posição IV (10–15)").tag(4)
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
                }

                HStack(spacing: 16) {
                    Toggle("Modo Canhoto", isOn: Binding(
                        get: { state.leftHandedMode },
                        set: { state.leftHandedMode = $0; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.ink)

                    Spacer()
                }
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
                            .frame(width: 140)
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

    private func fretInPositionRange(_ fret: Int) -> Bool {
        switch state.fretPositionFilter {
        case 1: return fret <= 4
        case 2: return fret >= 4 && fret <= 8
        case 3: return fret >= 7 && fret <= 11
        case 4: return fret >= 10 && fret <= 15
        default: return true
        }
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

    private func computeHoverInfo(at pt: CGPoint, tuning: InstrumentTuning, entity: ActiveEntitySnapshot) -> FretHoverInfo? {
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

    private func handleTap(at pt: CGPoint, tuning: InstrumentTuning, formId: String) {
        let count = tuning.openQuarterTones.count
        guard count > 0 else { return }

        let nutHH = vHalfH(atX: vNutX)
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
            nodeRadius: vNodeRadius
        )
        for node in nodes where node.slotIndex < count {
            if hypot(pt.x - node.nodeCenter.x, pt.y - node.nodeCenter.y) < vNodeRadius * 1.45 {
                state.triggerGuitarPluck(stringIndex: node.slotIndex, fret: 0, quarterTone: tuning.openQuarterTones[node.slotIndex])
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

        let pitchQ = tuning.openQuarterTones[bestStr] + chosenFret * 2
        state.triggerGuitarPluck(stringIndex: bestStr, fret: chosenFret, quarterTone: pitchQ)
    }

    // MARK: - Exact 1:1 Web SVG Abstract Guitar Renderer (1120 × 430)

    private func drawVirtualGuitar(
        ctx: inout GraphicsContext,
        now: TimeInterval,
        palette p: SayrPalette,
        entity: ActiveEntitySnapshot,
        tuning: InstrumentTuning,
        formId: String
    ) {
        let luth = p.luthier
        let count = tuning.openQuarterTones.count
        let nutHH = vHalfH(atX: vNutX)
        let endHH = vHalfH(atX: vNeckEndX)

        let recentVib = state.guitarVibrations.map { max(0.0, 1.0 - (now - $0.startedAt) / 1.4) }.max() ?? 0.0
        let pulseEnergy = state.droneEnabled ? max(recentVib, 0.25 + 0.14 * sin(now * 2.4)) : recentVib

        // 1. Exact Web Soundboard + Sculptural Focal Aperture
        let body = SculpturalBodyFrame(
            dir: 1.0,
            axisOrigin: vNeckEndX,
            farAxis: vFarX,
            centerPerp: vCenterY,
            neckHalfEnd: endHH,
            maxHalfPerp: vMaxHalfPerp,
            rosetteU: vPickupX - vNeckEndX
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
        let stringNutYs = (0..<count).map { vStringY(index: $0, total: count, atX: vNutX) }
        let stringLabels = (0..<count).map { MicrotonalTheory.pitchClassLabel(forQuarterTone: tuning.openQuarterTones[$0]) }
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
            isDoubleCourse: false,
            activeIndex: recentVib > 0.15 ? state.fretLastPluckedString : -1,
            nodeRadius: vNodeRadius
        )

        // 3. Detailed Tapered Fretted Fingerboard
        var fb = Path()
        fb.move(to: CGPoint(x: vNutX, y: vCenterY - nutHH))
        fb.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY - endHH))
        fb.addLine(to: CGPoint(x: vNeckEndX, y: vCenterY + endHH))
        fb.addLine(to: CGPoint(x: vNutX, y: vCenterY + nutHH))
        fb.closeSubpath()
        ctx.fill(
            fb,
            with: .linearGradient(
                Gradient(colors: [luth.ebonyDark, luth.ebonyLight, luth.ebony, luth.ebonyDark]),
                startPoint: CGPoint(x: vNutX, y: vCenterY - endHH),
                endPoint: CGPoint(x: vNutX, y: vCenterY + endHH)
            )
        )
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

        // Fretboard pearl dot inlays
        for dotFret in [3, 5, 7, 9, 12, 15] {
            let cx = vFretCenterX(dotFret)
            if dotFret == 12 {
                let off = vHalfH(atX: cx) * 0.44
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 5.2, y: vCenterY - off - 5.2, width: 10.4, height: 10.4)), with: .color(luth.sadaf.opacity(0.50)))
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 5.2, y: vCenterY + off - 5.2, width: 10.4, height: 10.4)), with: .color(luth.sadaf.opacity(0.50)))
            } else {
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 5.5, y: vCenterY - 5.5, width: 11.0, height: 11.0)), with: .color(luth.sadaf.opacity(0.50)))
            }
        }

        // Ivory Nut & Fret Wires
        ctx.fill(
            Path(roundedRect: CGRect(x: vNutX - 8, y: vCenterY - nutHH - 2, width: 10, height: nutHH * 2 + 4), cornerRadius: 3),
            with: .color(luth.inlayStripe)
        )
        for f in 1...fretCount {
            let fx = vFretX(f)
            let hh = vHalfH(atX: fx)
            var wire = Path()
            wire.move(to: CGPoint(x: fx, y: vCenterY - hh + 2))
            wire.addLine(to: CGPoint(x: fx, y: vCenterY + hh - 2))
            ctx.stroke(wire, with: .color(Color(hex: 0xD8E0E8, alpha: 0.72)), lineWidth: 2.3)

            if [3, 5, 7, 9, 12, 15].contains(f) {
                drawUnflippedText(
                    ctx: &ctx,
                    text: "\(f)",
                    font: .system(size: 12, weight: .bold, design: .monospaced),
                    color: p.muted,
                    at: CGPoint(x: vFretCenterX(f), y: vCenterY + hh + 18)
                )
            }
        }

        // Strings with 60fps vibration
        for i in 0..<count {
            let isWound = i >= 3
            let baseColor = isWound ? luth.bassString : luth.trebleString
            let thick: CGFloat = isWound ? (2.1 + CGFloat(i - 3) * 0.45) : (1.25 + CGFloat(i) * 0.25)
            let yNut = vStringY(index: i, total: count, atX: vNutX)
            let yEnd = vStringY(index: i, total: count, atX: vNeckEndX)

            if let vib = state.guitarVibrations.first(where: { $0.stringIndex == i && (now - $0.startedAt) < 2.5 }) {
                let dt = now - vib.startedAt
                let decay = exp(-dt * 2.3)
                let xStart = vib.stepIndex == 0 ? vNutX : vFretX(vib.stepIndex)
                let yStart = vStringY(index: i, total: count, atX: xStart)

                if xStart > vNutX + 1 {
                    var staticSeg = Path()
                    staticSeg.move(to: CGPoint(x: vNutX, y: yNut))
                    staticSeg.addLine(to: CGPoint(x: xStart, y: yStart))
                    ctx.stroke(staticSeg, with: .color(baseColor.opacity(0.78)), lineWidth: thick)
                }

                let visFreq = 28.0 + Double(count - i) * 5.0
                let maxAmp: CGFloat = (isWound ? 7.8 : 5.4) * CGFloat(decay * vib.amplitude)
                let phase = sin(2.0 * .pi * visFreq * dt)

                var wave = Path()
                for s in 0...36 {
                    let u = CGFloat(s) / 36.0
                    let px = xStart + (vPickupX - xStart) * u
                    let baseY = yStart + (yEnd - yStart) * u
                    let dy = CGFloat(sin(.pi * Double(u)) * phase) * maxAmp
                    let pt = CGPoint(x: px, y: baseY + dy)
                    if s == 0 { wave.move(to: pt) } else { wave.addLine(to: pt) }
                }
                ctx.stroke(wave, with: .color(p.brass.opacity(0.42 * decay)), lineWidth: thick + 4.8)
                ctx.stroke(wave, with: .color(baseColor), lineWidth: thick + 0.4)
            } else {
                var rest = Path()
                rest.move(to: CGPoint(x: vNutX, y: yNut))
                rest.addLine(to: CGPoint(x: vNeckEndX, y: yEnd))
                ctx.stroke(rest, with: .color(baseColor.opacity(0.86)), lineWidth: thick)
            }
        }

        // Larger, Crisp Note Markers
        let steps24 = Set(entity.steps24)
        let targetSteps24 = (state.showIntiqalOverlay && entity.mode == .maqam) ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
        let ghammazRel = entity.steps24.contains(entity.ghammazQ) ? entity.ghammazQ : (entity.steps24.contains(14) ? 14 : (entity.steps24.contains(10) ? 10 : -1))

        for i in 0..<count {
            let openQ = tuning.openQuarterTones[i]
            for f in 0...fretCount {
                guard fretInPositionRange(f) else { continue }
                let absQ = openQ + f * 2
                let relQ = ((absQ - state.rootQ) % 24 + 24) % 24
                let exactInScale = steps24.contains(relQ)
                let microBendMatch = !exactInScale && steps24.contains((relQ + 1) % 24)
                let inCurrent = exactInScale || microBendMatch
                let inTarget = targetSteps24.contains(relQ) || targetSteps24.contains((relQ + 1) % 24)
                guard inCurrent || inTarget else { continue }

                let pc12 = (((absQ / 2) % 12) + 12) % 12
                let cx = vFretCenterX(f)
                let cy = vStringY(index: i, total: count, atX: max(vNutX, cx))
                let center = CGPoint(x: cx, y: cy)

                if !inCurrent && inTarget {
                    let r: CGFloat = 10.6
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.22)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.92)), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                    drawUnflippedText(ctx: &ctx, text: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ), font: .system(size: 10.0, weight: .bold, design: .monospaced), color: p.accentBlue, at: center)
                    continue
                }

                let isRoot = (relQ == entity.activeRootOffsetQ)
                let isGhammaz = (relQ == ghammazRel && !isRoot)
                let isPivot = state.showIntiqalOverlay && entity.mode == .maqam && inCurrent && inTarget
                let isSympathetic = (state.fretLastPluckedPitchClass == pc12)
                let isChordTone = state.highlightedChordSteps.contains(relQ) || entity.mode == .chord || entity.mode == .cadence

                if let vib = state.guitarVibrations.first(where: { $0.stringIndex == i && $0.stepIndex == f }) {
                    let dt = now - vib.startedAt
                    if dt < 0.85 {
                        let t = CGFloat(dt / 0.85)
                        let r1 = 14 + t * 32
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)), with: .color((microBendMatch ? p.micro : p.brass).opacity(Double(1.0 - t) * 0.82)), lineWidth: 2.4)
                    }
                }

                if isPivot {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 17.5, y: center.y - 17.5, width: 35, height: 35)), with: .color(p.statusOk.opacity(0.88)), lineWidth: 2.0)
                }

                if isChordTone {
                    let dr: CGFloat = 18.8
                    var diamond = Path()
                    diamond.move(to: CGPoint(x: center.x, y: center.y - dr))
                    diamond.addLine(to: CGPoint(x: center.x + dr, y: center.y))
                    diamond.addLine(to: CGPoint(x: center.x, y: center.y + dr))
                    diamond.addLine(to: CGPoint(x: center.x - dr, y: center.y))
                    diamond.closeSubpath()
                    ctx.stroke(diamond, with: .color(p.accentBlue), lineWidth: 2.4)
                }

                if isSympathetic {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 18.5, y: center.y - 18.5, width: 37, height: 37)), with: .color(p.brass.opacity(0.65)), lineWidth: 2.0)
                }

                drawThemedFretNode(ctx: &ctx, center: center, isRoot: isRoot, isGhammaz: isGhammaz, isBend: microBendMatch, shape: p.fretNodeShape, luth: luth)

                let lbl = formattedLabel(absQ: absQ, relQ: relQ, entity: entity, isBend: microBendMatch)
                drawUnflippedText(
                    ctx: &ctx,
                    text: lbl,
                    font: .system(size: state.neckLabelMode == .cents ? 9.0 : 11.2, weight: .bold, design: .monospaced),
                    color: Color(hex: 0xFFFDF8),
                    at: center
                )
            }
        }
    }

    private func drawThemedFretNode(ctx: inout GraphicsContext, center: CGPoint, isRoot: Bool, isGhammaz: Bool, isBend: Bool, shape: FretNodeShape, luth: LuthierColors) {
        if isRoot {
            let r: CGFloat = 14.2
            let path = polygonPath(center: center, radius: r, sides: shape == .bauhaus || shape == .hanko ? 4 : (shape == .hex ? 6 : 8), rotation: .pi / 8.0)
            ctx.fill(path, with: .linearGradient(Gradient(colors: [luth.rootGem, luth.rootGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
            ctx.stroke(path, with: .color(luth.rosetteRing), lineWidth: 1.9)
        } else if isBend {
            let r: CGFloat = 14.8
            var star = Path()
            for k in 0..<16 {
                let a = Double(k) * .pi / 8.0
                let rad = (k % 2 == 0) ? r : r * 0.65
                let pt = CGPoint(x: center.x + CGFloat(cos(a)) * rad, y: center.y + CGFloat(sin(a)) * rad)
                if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.fill(star, with: .linearGradient(Gradient(colors: [luth.microGem, luth.microGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
            ctx.stroke(star, with: .color(luth.sadaf.opacity(0.90)), lineWidth: 1.4)
        } else if isGhammaz {
            let r: CGFloat = 13.5
            let path: Path
            switch shape {
            case .hex: path = polygonPath(center: center, radius: r, sides: 6, rotation: 0)
            case .bauhaus, .hanko: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: shape == .hanko ? 5 : 2.5)
            default: path = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            ctx.fill(path, with: .linearGradient(Gradient(colors: [luth.ghammazGem, luth.ghammazGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
            ctx.stroke(path, with: .color(luth.rosetteRing), lineWidth: 1.9)
        } else {
            let r: CGFloat = 11.4
            let path: Path
            switch shape {
            case .hex: path = polygonPath(center: center, radius: r, sides: 6, rotation: 0)
            case .bauhaus: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: 2.0)
            case .hanko: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: 4.5)
            case .ceramic: path = polygonPath(center: center, radius: r + 0.8, sides: 8, rotation: .pi / 8.0)
            default: path = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            ctx.fill(path, with: .color(luth.ebonyDark.opacity(0.94)))
            ctx.stroke(path, with: .color(shape == .brassRing ? luth.rosetteRing : luth.sadaf.opacity(0.95)), lineWidth: 1.9)
        }
    }

    private func polygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: Double) -> Path {
        var path = Path()
        for k in 0..<sides {
            let a = Double(k) * (2.0 * .pi / Double(sides)) + rotation
            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * radius, y: center.y + CGFloat(sin(a)) * radius)
            if k == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func formattedLabel(absQ: Int, relQ: Int, entity: ActiveEntitySnapshot, isBend: Bool) -> String {
        switch state.neckLabelMode {
        case .notes:
            let base = MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
            return isBend ? "\(base)↓" : base
        case .degrees:
            let targetRel = isBend ? (relQ + 1) % 24 : relQ
            return entity.degreeLabel(forRelativeQ: targetRel) ?? "•"
        case .cents: return "\((isBend ? relQ + 1 : relQ) * 50)"
        case .intervals: return MicrotonalTheory.intervalShortLabel(forRelativeQ: isBend ? (relQ + 1) % 24 : relQ)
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
}
