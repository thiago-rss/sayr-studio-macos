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

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let maqam = state.currentMaqam
        let tuning = state.currentGuitarTuning
        let activeFormId = state.effectiveGuitarFormId
        let formOption = SayrArtisticFormCatalog.option(for: activeFormId)

        VStack(spacing: 8) {
            // Minimalist Editorial Title Strip
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sayr FretLab · \(maqam.name) (\(state.currentRoot.label))")
                        .font(.system(size: 18, weight: .semibold, design: arch.headingDesign))
                        .tracking(arch.titleTracking)
                        .foregroundStyle(p.ink)
                    Text("Escala trastejada 12-TET · CAGED, modulação visual e bends -50¢ · Forma \(formOption.label)")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    state.playSayrPreview()
                } label: {
                    Label("Ouvir Escala", systemImage: "waveform")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).fill(p.brass.opacity(0.18)))
                        .overlay(RoundedRectangle(cornerRadius: arch.controlRadius == 999 ? 16 : arch.controlRadius).stroke(p.brass.opacity(0.55), lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.workbenchOpen.toggle()
                    }
                } label: {
                    Label(state.workbenchOpen ? "Bancada" : "Abrir Bancada", systemImage: "rectangle.bottomthird.inset.filled")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(state.workbenchOpen ? p.accentBlue.opacity(0.22) : p.elevated))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.workbenchOpen ? p.accentBlue : p.line, lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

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

            // Recessed Stage Well with 16 Post-Skeuomorphic Abstract Guitar Forms
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    Ellipse()
                        .fill(
                            RadialGradient(
                                colors: [p.stageSpot, p.stageSpot.opacity(0.22), Color.clear],
                                center: .center,
                                startRadius: 20,
                                endRadius: max(geo.size.width, geo.size.height) * 0.56
                            )
                        )
                        .frame(width: geo.size.width * 0.96, height: geo.size.height * 0.90)
                        .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                        .allowsHitTesting(false)

                    TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                        let now = timeline.date.timeIntervalSinceReferenceDate
                        Canvas { ctx, size in
                            if state.leftHandedMode {
                                ctx.translateBy(x: size.width, y: 0)
                                ctx.scaleBy(x: -1, y: 1)
                            }
                            drawAbstractGuitar(
                                ctx: &ctx,
                                size: size,
                                now: now,
                                palette: p,
                                maqam: maqam,
                                tuning: tuning,
                                formId: activeFormId
                            )
                        }
                        .shadow(color: p.stageShadow, radius: 22, y: 12)
                        .contentShape(Rectangle())
                        .onContinuousHover { phase in
                            switch phase {
                            case .active(let loc):
                                ui.hoverPoint = loc
                                let pt = state.leftHandedMode ? CGPoint(x: geo.size.width - loc.x, y: loc.y) : loc
                                ui.hoverInfo = computeHoverInfo(at: pt, in: geo.size, tuning: tuning, maqam: maqam)
                            case .ended:
                                ui.hoverInfo = nil
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onEnded { val in
                                    let pt = state.leftHandedMode ? CGPoint(x: geo.size.width - val.location.x, y: val.location.y) : val.location
                                    handleTap(at: pt, in: geo.size, tuning: tuning, formId: activeFormId)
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
            .sayrStageWell(palette: p, arch: arch)
            .padding(.horizontal, 12)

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
                Text("Clique em casas, tarraxas ou captador focal · Física 60fps")
                    .font(.system(size: 10, design: .monospaced))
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

    // MARK: - 4-Selector Popover Contents

    @ViewBuilder
    private func fretPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Afinação & Tônica
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Afinação da Guitarra", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 6)], spacing: 6) {
                        ForEach(MicrotonalTheory.guitarTunings) { t in
                            SayrPopoverChip(t.name, isActive: state.guitarTuningId == t.id, palette: p) {
                                state.guitarTuningId = t.id
                                state.persistPrefs()
                            }
                        }
                    }
                }
                SayrPopoverSection("Nota Tônica", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 6)], spacing: 6) {
                        ForEach(MicrotonalTheory.roots) { r in
                            SayrPopoverChip(r.label, isActive: state.rootQ == r.id, palette: p) {
                                state.rootQ = r.id
                                state.syncDrone()
                            }
                        }
                    }
                }
            }

        case 1: // Escala & Modo
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Maqam / Modo Ativo", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 6)], spacing: 6) {
                        ForEach(state.allMaqamat) { m in
                            SayrPopoverChip(m.name, isActive: state.maqamId == m.id, palette: p) {
                                state.maqamId = m.id
                                state.clearChordHighlight()
                                state.persistPrefs()
                            }
                        }
                    }
                }
                HStack(spacing: 12) {
                    SayrPopoverChip(
                        state.showIntiqalOverlay ? "Sobreposição de Modulação: Ativa" : "Ativar Sobreposição de Modulação",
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
                    SayrPopoverChip("Ouvir Escala", isActive: false, palette: p) {
                        state.playSayrPreview()
                    }
                }
            }

        case 2: // Braço & Forma (16 Formas Abstratas + CAGED)
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Forma Escultural do Instrumento (16 Estilos)", palette: p) {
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

        default: // Ritmo & Som
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Ciclo Rítmico (Iqa')", palette: p) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(MicrotonalTheory.iqaPatterns) { pat in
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
            Rectangle().fill(Color.clear).frame(height: 10)
            Capsule().fill(p.brass.opacity(0.45)).frame(width: 44, height: 3)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { val in
                    if ui.workbenchDragStartH == nil { ui.workbenchDragStartH = state.workbenchHeight }
                    let proposed = (ui.workbenchDragStartH ?? state.workbenchHeight) - val.translation.height
                    state.workbenchHeight = min(440, max(175, proposed))
                }
                .onEnded { _ in
                    ui.workbenchDragStartH = nil
                    state.persistPrefs()
                }
        )
        .help("Arraste para redimensionar a Bancada")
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

    private struct GuitarLayout {
        let headLeft: CGFloat
        let nutX: CGFloat
        let neckEndX: CGFloat
        let bridgeX: CGFloat
        let bodyRight: CGFloat
        let centerY: CGFloat
        let nutHalfH: CGFloat
        let neckEndHalfH: CGFloat
        let bodyHalfH: CGFloat
        let pickupCenter: CGPoint
        let pickupR: CGFloat
        let scaleLen: CGFloat

        func fretX(_ fret: Int) -> CGFloat {
            if fret <= 0 { return nutX }
            let ratio = 1.0 - pow(2.0, -Double(fret) / 12.0)
            return nutX + CGFloat(ratio) * scaleLen
        }

        func fretCenterX(_ fret: Int) -> CGFloat {
            if fret <= 0 { return nutX - 10 }
            return (fretX(fret - 1) + fretX(fret)) * 0.5
        }

        func halfH(atX x: CGFloat) -> CGFloat {
            let t = max(0, min(1, (x - nutX) / max(1, neckEndX - nutX)))
            return nutHalfH + (neckEndHalfH - nutHalfH) * t
        }

        func stringY(index: Int, total: Int, atX x: CGFloat) -> CGFloat {
            let hh = halfH(atX: x) * 0.80
            let frac = total > 1 ? CGFloat(index) / CGFloat(total - 1) : 0.5
            return centerY - hh + frac * (hh * 2.0)
        }
    }

    private func computeLayout(size: CGSize) -> GuitarLayout {
        let w = max(560, size.width)
        let h = max(210, size.height)
        let padX: CGFloat = 18
        let headLeft = padX
        let nutX = padX + w * 0.115
        let bridgeX = w - padX - w * 0.08
        let scaleLen = bridgeX - nutX
        let neckEndX = nutX + scaleLen * (1.0 - pow(2.0, -15.0 / 12.0)) + 6
        let bodyRight = w - padX
        let centerY = h * 0.52
        let nutHalfH = min(h * 0.16, 50)
        let neckEndHalfH = min(h * 0.215, 72)
        let bodyHalfH = min(h * 0.44, 168)
        let pickupCenter = CGPoint(x: neckEndX + (bridgeX - neckEndX) * 0.45, y: centerY)
        let pickupR = min(bodyHalfH * 0.34, 46)

        return GuitarLayout(
            headLeft: headLeft, nutX: nutX, neckEndX: neckEndX, bridgeX: bridgeX, bodyRight: bodyRight,
            centerY: centerY, nutHalfH: nutHalfH, neckEndHalfH: neckEndHalfH, bodyHalfH: bodyHalfH,
            pickupCenter: pickupCenter, pickupR: pickupR, scaleLen: scaleLen
        )
    }

    private func computeHoverInfo(at pt: CGPoint, in size: CGSize, tuning: InstrumentTuning, maqam: MaqamDefinition) -> FretHoverInfo? {
        let L = computeLayout(size: size)
        guard pt.x >= L.nutX - 18 && pt.x <= L.neckEndX + 8 else { return nil }
        let count = tuning.openQuarterTones.count
        guard count > 0 else { return nil }

        let cx = max(L.nutX, min(L.bridgeX, pt.x))
        var bestStr = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for i in 0..<count {
            let sy = L.stringY(index: i, total: count, atX: cx)
            let d = abs(pt.y - sy)
            if d < bestDist { bestDist = d; bestStr = i }
        }
        guard bestDist < 20 else { return nil }

        var chosenFret = 0
        if pt.x > L.nutX {
            for f in 1...fretCount {
                if pt.x <= L.fretX(f) { chosenFret = f; break }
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

    private func handleTap(at pt: CGPoint, in size: CGSize, tuning: InstrumentTuning, formId: String) {
        let L = computeLayout(size: size)
        let count = tuning.openQuarterTones.count
        guard count > 0 else { return }

        // 1. Clickable Sculptural Tuning Jewels
        let headLayout = SayrArtisticFormRenderer.headstockLayout(
            formId: formId,
            nutX: L.nutX,
            headLeftX: L.headLeft,
            neckTop: L.centerY - L.nutHalfH,
            neckBottom: L.centerY + L.nutHalfH,
            stringCount: count,
            isLeftHanded: false
        )
        for (idx, nodePt) in headLayout.tuningNodes.enumerated() where idx < count {
            if hypot(pt.x - nodePt.x, pt.y - nodePt.y) < 16 {
                state.triggerGuitarPluck(stringIndex: idx, fret: 0, quarterTone: tuning.openQuarterTones[idx])
                return
            }
        }

        // 2. Clickable Acoustic Focal Pickup
        if hypot(pt.x - L.pickupCenter.x, pt.y - L.pickupCenter.y) < L.pickupR * 1.1 {
            state.playSayrPreview()
            return
        }

        let cx = max(L.nutX, min(L.bridgeX, pt.x))
        var bestStr = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for i in 0..<count {
            let sy = L.stringY(index: i, total: count, atX: cx)
            let d = abs(pt.y - sy)
            if d < bestDist { bestDist = d; bestStr = i }
        }
        guard bestDist < 38 else { return }

        var chosenFret = 0
        if pt.x > L.nutX {
            for f in 1...fretCount {
                if pt.x <= L.fretX(f) { chosenFret = f; break }
                chosenFret = fretCount
            }
        }

        let pitchQ = tuning.openQuarterTones[bestStr] + chosenFret * 2
        state.triggerGuitarPluck(stringIndex: bestStr, fret: chosenFret, quarterTone: pitchQ)
    }

    // MARK: - Post-Skeuomorphic Abstract Guitar Renderer

    private func drawAbstractGuitar(
        ctx: inout GraphicsContext,
        size: CGSize,
        now: TimeInterval,
        palette p: SayrPalette,
        maqam: MaqamDefinition,
        tuning: InstrumentTuning,
        formId: String
    ) {
        let L = computeLayout(size: size)
        let luth = p.luthier
        let count = tuning.openQuarterTones.count

        let recentVib = state.guitarVibrations.map { max(0.0, 1.0 - (now - $0.startedAt) / 1.4) }.max() ?? 0.0
        let pulseEnergy = state.droneEnabled ? max(recentVib, 0.25 + 0.15 * sin(now * 2.4)) : recentVib

        // 1. 16 Post-Skeuomorphic Floating Negative-Space Guitar Body + Sculptural Focal Pickup
        SayrArtisticFormRenderer.drawAbstractInstrumentBody(
            ctx: &ctx,
            formId: formId,
            isGuitar: true,
            palette: p,
            center: L.pickupCenter,
            radiusX: (L.bodyRight - L.fretX(12)) * 0.56,
            radiusY: L.bodyHalfH * 0.92,
            neckJoinX: L.neckEndX,
            neckTop: L.centerY - L.neckEndHalfH,
            neckBottom: L.centerY + L.neckEndHalfH,
            pulseEnergy: pulseEnergy,
            isLeftHanded: false
        )

        // Minimalist sculptural bridge bar
        let brRect = CGRect(x: L.bridgeX - 5, y: L.centerY - L.neckEndHalfH * 1.10, width: 10, height: L.neckEndHalfH * 2.20)
        ctx.fill(Path(roundedRect: brRect, cornerRadius: 4), with: .color(luth.ebonyDark.opacity(0.86)))
        ctx.stroke(Path(roundedRect: brRect, cornerRadius: 4), with: .color(p.brass.opacity(0.75)), lineWidth: 1.0)

        // 2. 4 Open Sculptural Headstock Topologies + 6 Clickable Tuning Jewels
        let stringNutYs = (0..<count).map { L.stringY(index: $0, total: count, atX: L.nutX) }
        _ = SayrArtisticFormRenderer.drawOpenHeadstock(
            ctx: &ctx,
            formId: formId,
            palette: p,
            nutX: L.nutX,
            headLeftX: L.headLeft,
            neckTop: L.centerY - L.nutHalfH,
            neckBottom: L.centerY + L.nutHalfH,
            stringYs: stringNutYs,
            activeStringIndex: recentVib > 0.15 ? state.fretLastPluckedString : -1,
            isLeftHanded: false
        )

        // 3. Precision Fretted Fingerboard
        var fb = Path()
        fb.move(to: CGPoint(x: L.nutX, y: L.centerY - L.nutHalfH))
        fb.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY - L.neckEndHalfH))
        fb.addLine(to: CGPoint(x: L.neckEndX, y: L.centerY + L.neckEndHalfH))
        fb.addLine(to: CGPoint(x: L.nutX, y: L.centerY + L.nutHalfH))
        fb.closeSubpath()
        ctx.fill(fb, with: .linearGradient(Gradient(colors: [luth.ebonyDark, luth.ebonyLight, luth.ebony, luth.ebonyDark]), startPoint: CGPoint(x: L.nutX, y: L.centerY - L.neckEndHalfH), endPoint: CGPoint(x: L.nutX, y: L.centerY + L.neckEndHalfH)))
        ctx.stroke(fb, with: .color(luth.inlayStripe.opacity(0.72)), lineWidth: 1.6)

        for dotFret in [3, 5, 7, 9, 12, 15] {
            let cx = L.fretCenterX(dotFret)
            if dotFret == 12 {
                let off = L.halfH(atX: cx) * 0.44
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 3.6, y: L.centerY - off - 3.6, width: 7.2, height: 7.2)), with: .color(luth.sadaf.opacity(0.55)))
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 3.6, y: L.centerY + off - 3.6, width: 7.2, height: 7.2)), with: .color(luth.sadaf.opacity(0.55)))
            } else {
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 3.8, y: L.centerY - 3.8, width: 7.6, height: 7.6)), with: .color(luth.sadaf.opacity(0.55)))
            }
        }

        ctx.fill(Path(roundedRect: CGRect(x: L.nutX - 4, y: L.centerY - L.nutHalfH, width: 6.5, height: L.nutHalfH * 2), cornerRadius: 2), with: .color(luth.inlayStripe))
        for f in 1...fretCount {
            let fx = L.fretX(f)
            let hh = L.halfH(atX: fx)
            var wire = Path()
            wire.move(to: CGPoint(x: fx, y: L.centerY - hh + 1))
            wire.addLine(to: CGPoint(x: fx, y: L.centerY + hh - 1))
            ctx.stroke(wire, with: .color(Color(hex: 0xD8E0E8, alpha: 0.72)), lineWidth: 1.8)

            if [3, 5, 7, 9, 12, 15].contains(f) {
                drawUnflippedText(ctx: &ctx, text: "\(f)", font: .system(size: 9.5, weight: .bold, design: .monospaced), color: p.muted, at: CGPoint(x: L.fretCenterX(f), y: L.centerY + hh + 13))
            }
        }

        for i in 0..<count {
            let isWound = i >= 3
            let baseColor = isWound ? luth.bassString : luth.trebleString
            let thick: CGFloat = isWound ? (1.6 + CGFloat(i - 3) * 0.35) : (0.95 + CGFloat(i) * 0.2)
            let yNut = L.stringY(index: i, total: count, atX: L.nutX)
            let yBridge = L.stringY(index: i, total: count, atX: L.bridgeX)

            if let vib = state.guitarVibrations.first(where: { $0.stringIndex == i && (now - $0.startedAt) < 2.5 }) {
                let dt = now - vib.startedAt
                let decay = exp(-dt * 2.3)
                let xStart = vib.stepIndex == 0 ? L.nutX : L.fretX(vib.stepIndex)
                let yStart = L.stringY(index: i, total: count, atX: xStart)

                if xStart > L.nutX + 1 {
                    var staticSeg = Path()
                    staticSeg.move(to: CGPoint(x: L.nutX, y: yNut))
                    staticSeg.addLine(to: CGPoint(x: xStart, y: yStart))
                    ctx.stroke(staticSeg, with: .color(baseColor.opacity(0.75)), lineWidth: thick)
                }

                let visFreq = 28.0 + Double(count - i) * 5.0
                let maxAmp: CGFloat = (isWound ? 6.0 : 4.2) * CGFloat(decay * vib.amplitude)
                let phase = sin(2.0 * .pi * visFreq * dt)

                var wave = Path()
                for s in 0...32 {
                    let u = CGFloat(s) / 32.0
                    let px = xStart + (L.bridgeX - xStart) * u
                    let baseY = yStart + (yBridge - yStart) * u
                    let dy = CGFloat(sin(.pi * Double(u)) * phase) * maxAmp
                    let pt = CGPoint(x: px, y: baseY + dy)
                    if s == 0 { wave.move(to: pt) } else { wave.addLine(to: pt) }
                }
                ctx.stroke(wave, with: .color(p.brass.opacity(0.45 * decay)), lineWidth: thick + 4.0)
                ctx.stroke(wave, with: .color(baseColor), lineWidth: thick + 0.35)
            } else {
                var rest = Path()
                rest.move(to: CGPoint(x: L.nutX, y: yNut))
                rest.addLine(to: CGPoint(x: L.bridgeX, y: yBridge))
                ctx.stroke(rest, with: .color(baseColor.opacity(0.85)), lineWidth: thick)
            }
        }

        let steps24 = Set(maqam.steps24)
        let targetSteps24 = state.showIntiqalOverlay ? Set(state.intiqalTargetMaqam.steps24) : Set<Int>()
        let ghammazRel = maqam.steps24.contains(14) ? 14 : (maqam.steps24.contains(10) ? 10 : -1)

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
                let cx = L.fretCenterX(f)
                let cy = L.stringY(index: i, total: count, atX: max(L.nutX, cx))
                let center = CGPoint(x: cx, y: cy)

                if !inCurrent && inTarget {
                    let r: CGFloat = 7.0
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.22)))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(p.accentBlue.opacity(0.90)), style: StrokeStyle(lineWidth: 1.3, dash: [3, 2]))
                    drawUnflippedText(ctx: &ctx, text: MicrotonalTheory.pitchClassLabel(forQuarterTone: absQ), font: .system(size: 6.8, weight: .bold, design: .monospaced), color: p.accentBlue, at: center)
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
                        let r1 = 10 + t * 26
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r1, y: center.y - r1, width: r1 * 2, height: r1 * 2)), with: .color((microBendMatch ? p.micro : p.brass).opacity(Double(1.0 - t) * 0.78)), lineWidth: 2.0)
                    }
                }

                if isPivot {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 12, y: center.y - 12, width: 24, height: 24)), with: .color(p.statusOk.opacity(0.85)), lineWidth: 1.5)
                }

                if isChordTone {
                    let dr: CGFloat = 13.0
                    var diamond = Path()
                    diamond.move(to: CGPoint(x: center.x, y: center.y - dr))
                    diamond.addLine(to: CGPoint(x: center.x + dr, y: center.y))
                    diamond.addLine(to: CGPoint(x: center.x, y: center.y + dr))
                    diamond.addLine(to: CGPoint(x: center.x - dr, y: center.y))
                    diamond.closeSubpath()
                    ctx.stroke(diamond, with: .color(p.accentBlue), lineWidth: 2.0)
                }

                if isSympathetic {
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - 13, y: center.y - 13, width: 26, height: 26)), with: .color(p.brass.opacity(0.62)), lineWidth: 1.5)
                }

                drawThemedFretNode(ctx: &ctx, center: center, isRoot: isRoot, isGhammaz: isGhammaz, isBend: microBendMatch, shape: p.fretNodeShape, luth: luth)

                let lbl = formattedLabel(absQ: absQ, relQ: relQ, maqam: maqam, isBend: microBendMatch)
                drawUnflippedText(ctx: &ctx, text: lbl, font: .system(size: state.neckLabelMode == .cents ? 6.5 : 7.5, weight: .bold, design: .monospaced), color: Color(hex: 0xFFFDF8), at: center)
            }
        }
    }

    private func drawThemedFretNode(ctx: inout GraphicsContext, center: CGPoint, isRoot: Bool, isGhammaz: Bool, isBend: Bool, shape: FretNodeShape, luth: LuthierColors) {
        if isRoot {
            let r: CGFloat = 9.5
            let path = polygonPath(center: center, radius: r, sides: shape == .bauhaus || shape == .hanko ? 4 : (shape == .hex ? 6 : 8), rotation: .pi / 8.0)
            ctx.fill(path, with: .linearGradient(Gradient(colors: [luth.rootGem, luth.rootGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
            ctx.stroke(path, with: .color(luth.rosetteRing), lineWidth: 1.4)
        } else if isBend {
            let r: CGFloat = 9.6
            var star = Path()
            for k in 0..<16 {
                let a = Double(k) * .pi / 8.0
                let rad = (k % 2 == 0) ? r : r * 0.65
                let pt = CGPoint(x: center.x + CGFloat(cos(a)) * rad, y: center.y + CGFloat(sin(a)) * rad)
                if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.fill(star, with: .linearGradient(Gradient(colors: [luth.microGem, luth.microGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
            ctx.stroke(star, with: .color(luth.sadaf.opacity(0.85)), lineWidth: 1.0)
        } else if isGhammaz {
            let r: CGFloat = 9.0
            let path: Path
            switch shape {
            case .hex: path = polygonPath(center: center, radius: r, sides: 6, rotation: 0)
            case .bauhaus, .hanko: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: shape == .hanko ? 4 : 2)
            default: path = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            ctx.fill(path, with: .linearGradient(Gradient(colors: [luth.ghammazGem, luth.ghammazGemDark]), startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)))
            ctx.stroke(path, with: .color(luth.rosetteRing), lineWidth: 1.4)
        } else {
            let r: CGFloat = 7.6
            let path: Path
            switch shape {
            case .hex: path = polygonPath(center: center, radius: r, sides: 6, rotation: 0)
            case .bauhaus: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: 1.5)
            case .hanko: path = Path(roundedRect: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2), cornerRadius: 3.5)
            case .ceramic: path = polygonPath(center: center, radius: r + 0.6, sides: 8, rotation: .pi / 8.0)
            default: path = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            ctx.fill(path, with: .color(luth.ebonyDark.opacity(0.92)))
            ctx.stroke(path, with: .color(shape == .brassRing ? luth.rosetteRing : luth.sadaf.opacity(0.92)), lineWidth: 1.5)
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
