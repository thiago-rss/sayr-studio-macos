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
        let maqam = state.currentMaqam
        let tuning = state.currentGuitarTuning
        let activeFormId = state.effectiveGuitarFormId
        let formOption = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(spacing: 7) {
            // Compact Editorial Title Strip + Separate Staff & Theory Toggles
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Sayr FretLab · \(maqam.name) (\(state.currentRoot.label))")
                        .font(.system(size: 17, weight: .semibold, design: arch.headingDesign))
                        .tracking(arch.titleTracking * 0.5)
                        .foregroundStyle(p.ink)
                    Text("Escala trastejada 12-TET · CAGED, bends -50¢ e física 60fps · Forma \(formOption.label)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.showStaffAboveNeck.toggle()
                    }
                } label: {
                    Label(state.showStaffAboveNeck ? "Pauta" : "Mostrar Pauta", systemImage: "music.quarternote.3")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.showStaffAboveNeck ? p.brass.opacity(0.20) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.showStaffAboveNeck ? p.brass.opacity(0.62) : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.workbenchOpen.toggle()
                    }
                } label: {
                    Label(state.workbenchOpen ? "Teoria" : "Abrir Teoria", systemImage: "rectangle.bottomthird.inset.filled")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.workbenchOpen ? p.accentBlue.opacity(0.20) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.workbenchOpen ? p.accentBlue.opacity(0.62) : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)

            // Central 4-Selector Floating Command Capsule (Web Parity)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "tuningfork", kicker: "Afinação & Tônica", value: "\(tuning.name) · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: "Escala & Modo", value: state.showIntiqalOverlay ? "\(maqam.name) → \(state.intiqalTargetMaqam.name)" : maqam.name),
                    SayrCommandSegment(id: 2, icon: "sparkles", kicker: "Braço & Forma", value: "\(formOption.label) · \(positionLabel)"),
                    SayrCommandSegment(id: 3, icon: "metronome", kicker: "Ritmo & Som", value: "\(state.currentIqa.name) · \(state.bpm) BPM")
                ],
                controller: capsule
            ) { idx in
                fretPopoverContent(index: idx, palette: p)
            }
            .padding(.horizontal, 16)

            // Separated Interactive Musical Staff (above the guitar neck)
            if state.showStaffAboveNeck {
                MusicalStaffView(state: state)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .frame(height: 118)
                    .background(
                        RoundedRectangle(cornerRadius: max(8, arch.cardRadius * 0.75))
                            .fill(p.panel.opacity(0.84))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: max(8, arch.cardRadius * 0.75))
                            .stroke(p.brass.opacity(0.26), lineWidth: 1)
                    )
                    .padding(.horizontal, 14)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Recessed Stage Well — Exact 1:1 Web SVG 1120×430 Scaled Canvas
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
                                maqam: maqam,
                                tuning: tuning,
                                formId: activeFormId
                            )
                        }
                        .shadow(color: p.stageShadow, radius: 18, y: 10)
                        .contentShape(Rectangle())
                        .onContinuousHover { phase in
                            switch phase {
                            case .active(let loc):
                                ui.hoverPoint = loc
                                let vPt = screenToVirtual(loc, in: geo.size)
                                ui.hoverInfo = computeHoverInfo(at: vPt, tuning: tuning, maqam: maqam)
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
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.elevated.opacity(0.96)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 1))
                        .shadow(color: p.stageShadow, radius: 8, y: 4)
                        .position(
                            x: min(max(130, ui.hoverPoint.x), max(130, geo.size.width - 130)),
                            y: max(22, ui.hoverPoint.y - 28)
                        )
                        .allowsHitTesting(false)
                    }
                }
            }
            .frame(minHeight: 220)
            .sayrStageWell(palette: p, arch: arch)
            .padding(.horizontal, 14)

            HStack(spacing: 12) {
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
                if state.showIntiqalOverlay {
                    HStack(spacing: 4) {
                        Circle().fill(p.statusOk).frame(width: 8, height: 8)
                        Text("Nota Pivô").font(.system(size: 10)).foregroundStyle(p.muted)
                    }
                    HStack(spacing: 4) {
                        Circle().stroke(p.accentBlue, lineWidth: 1.5).frame(width: 8, height: 8)
                        Text("Destino (\(state.intiqalTargetMaqam.name))").font(.system(size: 10)).foregroundStyle(p.muted)
                    }
                }
                if !state.highlightedChordSteps.isEmpty {
                    HStack(spacing: 4) {
                        Rectangle().stroke(p.accentBlue, lineWidth: 1.6).frame(width: 8, height: 8).rotationEffect(.degrees(45))
                        Text("Acorde Ativo").font(.system(size: 10)).foregroundStyle(p.muted)
                    }
                }
                Spacer()
                Text("Clique em casas, tarraxas ou abertura focal · Física 60fps")
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, state.workbenchOpen ? 0 : 8)

            if state.workbenchOpen {
                workbenchResizeHandle(palette: p)
                StudioWorkbenchView(state: state, instrumentKind: .fretlab)
            }
        }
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

    // MARK: - 4-Selector Popover Contents (Expanded Database)

    @ViewBuilder
    private func fretPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Afinação & Tônica
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Afinação da Guitarra (\(MicrotonalTheory.guitarTunings.count))", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 165), spacing: 6)], spacing: 6) {
                        ForEach(MicrotonalTheory.guitarTunings) { t in
                            SayrPopoverChip(t.name, isActive: state.guitarTuningId == t.id, palette: p) {
                                state.guitarTuningId = t.id
                                state.persistPrefs()
                            }
                        }
                    }
                }
                SayrPopoverSection("Nota Tônica", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 6)], spacing: 6) {
                        ForEach(MicrotonalTheory.roots) { r in
                            SayrPopoverChip(r.label, isActive: state.rootQ == r.id, palette: p) {
                                state.rootQ = r.id
                                state.syncDrone()
                            }
                        }
                    }
                }
            }

        case 1: // Escala & Modo (5 EntityModes)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 5) {
                    ForEach(EntityMode.allCases) { mode in
                        SayrPopoverChip(mode.label, isActive: state.entityMode == mode, palette: p, accent: p.accentBlue) {
                            state.entityMode = mode
                        }
                    }
                    Spacer()
                    SayrPopoverChip("Ouvir", isActive: false, palette: p) {
                        state.playSayrPreview()
                    }
                }

                ScrollView {
                    switch state.entityMode {
                    case .maqam:
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 122), spacing: 6)], spacing: 6) {
                            ForEach(state.allMaqamat) { m in
                                SayrPopoverChip(m.name, isActive: state.maqamId == m.id, palette: p) {
                                    state.maqamId = m.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                }
                            }
                        }
                    case .jins:
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 6)], spacing: 6) {
                            ForEach(MicrotonalTheory.ajnasList) { j in
                                SayrPopoverChip(j.name, isActive: state.selectedJinsId == j.id, palette: p) {
                                    state.selectedJinsId = j.id
                                    state.whisper("\(j.name) — \(j.degrees.joined(separator: " · "))")
                                }
                            }
                        }
                    case .scale:
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 165), spacing: 6)], spacing: 6) {
                            ForEach(MicrotonalTheory.scalesCatalog) { sc in
                                SayrPopoverChip(sc.name, isActive: state.selectedScaleId == sc.id, palette: p) {
                                    state.selectedScaleId = sc.id
                                    if state.allMaqamat.contains(where: { $0.id == sc.bridgeMaqamId }) {
                                        state.maqamId = sc.bridgeMaqamId
                                    }
                                    state.whisper("\(sc.name) → ponte \(sc.bridgeText)")
                                }
                            }
                        }
                    case .chord:
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 6)], spacing: 6) {
                            ForEach(MicrotonalTheory.chordsCatalog) { ch in
                                SayrPopoverChip(ch.name, isActive: state.selectedChordId == ch.id, palette: p) {
                                    state.selectedChordId = ch.id
                                    state.highlightedChordId = ch.id
                                    state.highlightedChordSteps = Set(ch.intervalsQ.map { $0 % 24 })
                                    let voicing = ModalChord(id: ch.id, degreeRoman: ch.shortSymbol, name: ch.name, quality: ch.name, relSteps24: ch.intervalsQ, voicingOffsets: ch.intervalsQ)
                                    state.playChordArpeggio(voicing)
                                }
                            }
                        }
                    case .cadence:
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 195), spacing: 6)], spacing: 6) {
                            ForEach(MicrotonalTheory.cadencesCatalog) { cad in
                                SayrPopoverChip(cad.name, isActive: state.selectedCadenceId == cad.id, palette: p) {
                                    state.selectedCadenceId = cad.id
                                    if state.allMaqamat.contains(where: { $0.id == cad.bridgeMaqamId }) {
                                        state.maqamId = cad.bridgeMaqamId
                                    }
                                    state.whisper("\(cad.name): \(cad.steps.map(\.roman).joined(separator: " → "))")
                                }
                            }
                        }
                    }
                }
                .frame(maxHeight: 165)

                HStack(spacing: 12) {
                    SayrPopoverChip(
                        state.showIntiqalOverlay ? "Modulação Visual: Ativa" : "Ativar Modulação Visual",
                        isActive: state.showIntiqalOverlay,
                        palette: p,
                        accent: p.statusOk
                    ) {
                        state.showIntiqalOverlay.toggle()
                        state.persistPrefs()
                    }
                    if state.showIntiqalOverlay {
                        Picker("Destino", selection: $state.intiqalTargetMaqamId) {
                            ForEach(state.allMaqamat) { m in
                                Text("Destino: \(m.name)").tag(m.id)
                            }
                        }
                        .frame(width: 185)
                    }
                    Spacer()
                }
            }

        case 2: // Braço & Forma (16 Forms + CAGED)
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Forma Escultural do Instrumento (16 Estilos SVG da Web)", palette: p) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            SayrPopoverChip("Automática (Tema)", isActive: state.artisticFormOverride == "auto", palette: p, accent: p.accentBlue) {
                                state.artisticFormOverride = "auto"
                                state.persistPrefs()
                            }
                            ForEach(SayrArtisticFormCatalog.forms) { form in
                                SayrPopoverChip(form.label, isActive: state.artisticFormOverride == form.id, palette: p) {
                                    state.artisticFormOverride = form.id
                                    state.persistPrefs()
                                }
                            }
                        }
                    }
                }
                HStack(spacing: 16) {
                    SayrPopoverSection("Região CAGED", palette: p) {
                        HStack(spacing: 5) {
                            ForEach([(0, "Todo"), (1, "I (0–4)"), (2, "II (4–8)"), (3, "III (7–11)"), (4, "IV (10–15)")], id: \.0) { pair in
                                SayrPopoverChip(pair.1, isActive: state.fretPositionFilter == pair.0, palette: p) {
                                    state.fretPositionFilter = pair.0
                                }
                            }
                        }
                    }
                    SayrPopoverSection("Rótulos & Braço", palette: p) {
                        HStack(spacing: 5) {
                            ForEach(NeckLabelMode.allCases) { mode in
                                SayrPopoverChip(mode.label, isActive: state.neckLabelMode == mode, palette: p) {
                                    state.neckLabelMode = mode
                                    state.persistPrefs()
                                }
                            }
                            SayrPopoverChip("Canhoto", isActive: state.leftHandedMode, palette: p, accent: p.micro) {
                                state.leftHandedMode.toggle()
                                state.persistPrefs()
                            }
                        }
                    }
                }
            }

        default: // Ritmo & Som (19 Rhythms + 7 Cultural Regions)
            VStack(alignment: .leading, spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(MicrotonalTheory.culturalRegions) { reg in
                            SayrPopoverChip(reg.label, isActive: state.rhythmRegionFilter == reg.id, palette: p, accent: p.accentBlue) {
                                state.rhythmRegionFilter = reg.id
                            }
                        }
                    }
                }
                SayrPopoverSection("Ciclo Rítmico (\(state.filteredIqaPatterns.count) de \(MicrotonalTheory.iqaPatterns.count))", palette: p) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(state.filteredIqaPatterns) { pat in
                                SayrPopoverChip("\(pat.name) (\(pat.meterLabel))", isActive: state.iqaId == pat.id, palette: p) {
                                    state.selectIqa(pat.id)
                                }
                            }
                        }
                    }
                }
                HStack(spacing: 14) {
                    SayrPopoverChip(state.transportRunning ? "Pausar Ritmo" : "Tocar Ritmo", isActive: state.transportRunning, palette: p, accent: p.statusOk) {
                        state.toggleTransport()
                    }
                    SayrPopoverChip(state.droneEnabled ? "Drone 3:2 Ativo" : "Ativar Drone 3:2", isActive: state.droneEnabled, palette: p, accent: p.accentBlue) {
                        state.toggleDrone()
                    }
                    HStack(spacing: 6) {
                        Text("\(state.bpm) BPM")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ink)
                        Slider(value: Binding(get: { Double(state.bpm) }, set: { state.bpm = Int($0); state.rescheduleTransportIfRunning() }), in: 40...220, step: 1)
                            .frame(width: 140)
                    }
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

    // MARK: - Hit Testing & Hover in Virtual 1120×430 Space

    private func computeHoverInfo(at pt: CGPoint, tuning: InstrumentTuning, maqam: MaqamDefinition) -> FretHoverInfo? {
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
        let steps24 = Set(maqam.steps24)
        let role: String
        if relQ == 0 { role = "Tônica" }
        else if steps24.contains(relQ) { role = "Escala" }
        else if steps24.contains((relQ + 1) % 24) { role = "Bend -50¢" }
        else if state.showIntiqalOverlay && state.intiqalTargetMaqam.contains(quarterToneFromRoot: relQ) { role = "Destino" }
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
        maqam: MaqamDefinition,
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
        let steps24 = Set(maqam.steps24)
        let targetSteps24 = state.showIntiqalOverlay ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
        let ghammazRel = maqam.steps24.contains(maqam.ghammazQ) ? maqam.ghammazQ : (maqam.steps24.contains(14) ? 14 : (maqam.steps24.contains(10) ? 10 : -1))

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

                let isRoot = (relQ == 0)
                let isGhammaz = (relQ == ghammazRel)
                let isPivot = state.showIntiqalOverlay && inCurrent && inTarget
                let isSympathetic = (state.fretLastPluckedPitchClass == pc12)
                let isChordTone = state.highlightedChordSteps.contains(relQ)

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

                let lbl = formattedLabel(absQ: absQ, relQ: relQ, maqam: maqam, isBend: microBendMatch)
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

    private func formattedLabel(absQ: Int, relQ: Int, maqam: MaqamDefinition, isBend: Bool) -> String {
        switch state.neckLabelMode {
        case .notes:
            let base = MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ)
            return isBend ? "\(base)↓" : base
        case .degrees:
            let targetRel = isBend ? (relQ + 1) % 24 : relQ
            if let idx = maqam.degreeIndex(forRelativeQ: targetRel) { return "\(idx + 1)" + (isBend ? "-" : "") }
            return "•"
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
