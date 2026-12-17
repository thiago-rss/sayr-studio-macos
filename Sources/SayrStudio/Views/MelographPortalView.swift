import Combine
import SwiftUI

private final class MelographPortalUI: ObservableObject {
    @Published var lens: Int = 0 // 0 = Linear, 1 = Polar 360°, 2 = Microscópio ±105¢
    @Published var dockMode: Int = 0 // 0 = Ao Vivo, 1 = Treino (Ouvir e Cravar)
    @Published var targetStepQ: Int = 0
    @Published var targetHits: Int = 0
}

struct MelographPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var capsule = SayrCapsuleController()
    @StateObject private var ui = MelographPortalUI()

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let entity = state.activeEntity

        let isOffline = (state.offlineAnalysis != nil)
        let activeSamples: [PitchSample] = state.offlineAnalysis?.samples ?? state.pitchHistory
        let cursorSample: PitchSample? = {
            if let off = state.offlineAnalysis, !off.samples.isEmpty {
                return off.samples.min(by: { abs($0.timestamp - state.melographCursorSec) < abs($1.timestamp - state.melographCursorSec) })
            }
            return state.pitchHistory.last
        }()

        let cents = cursorSample?.centsDeviation ?? 0.0
        let samplesCount = activeSamples.count
        let inTuneCount = activeSamples.filter { abs($0.centsDeviation) <= 15.0 }.count
        let accuracyPct = samplesCount > 0 ? Int(round(Double(inTuneCount) / Double(samplesCount) * 100.0)) : 0
        let avgAbsCents = samplesCount > 0
            ? activeSamples.reduce(0.0) { $0 + abs($1.centsDeviation) } / Double(samplesCount)
            : 0.0
        let showIdleOverlay = activeSamples.isEmpty && !state.micListening && !isOffline && ui.dockMode == 0

        let targetAbsQ = 96 + state.rootQ + ui.targetStepQ
        let targetNoteLabel = MicrotonalTheory.noteLabel(forQuarterTone: targetAbsQ)
        let targetLocked: Bool = {
            guard ui.dockMode == 1, let cur = cursorSample else { return false }
            let diffQ = abs(cur.quarterTone - Double(targetAbsQ))
            return diffQ <= 0.30 // ±15 cents
        }()

        VStack(alignment: .leading, spacing: 10) {
            // Compact Editorial Header
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isOffline
                         ? "ANÁLISE OFFLINE YIN · \(state.offlineAnalysis?.fileName.uppercased() ?? "")"
                         : "SAYR MELOGRAPH · CORREDORES ±15¢ DE \(entity.title.uppercased()) EM \(state.currentRoot.label.uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                    Text("Detector sub-cent YIN em tempo real e offline · 3 lentes ópticas")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                if isOffline {
                    Button("Voltar ao Vivo") { state.clearOfflineMelograph() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                } else {
                    Button {
                        state.toggleMic()
                    } label: {
                        Label(state.micListening ? "Mic Ativo" : "Ativar Mic", systemImage: state.micListening ? "mic.fill" : "mic")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.24) : p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                            .overlay(Capsule().stroke(state.micListening ? p.statusDanger : p.brass.opacity(0.50), lineWidth: 0.9))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Central 4-Selector Floating Command Capsule
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "music.note.list", kicker: entity.mode.label, value: "\(entity.shortName) · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 1, icon: "tuningfork", kicker: "Sistema & A4", value: "\(state.temperament.name) · \(Int(state.a4Hz))Hz"),
                    SayrCommandSegment(id: 2, icon: "mic", kicker: "Captura & Análise", value: isOffline ? "Áudio Offline" : (state.micListening ? "Microfone Ativo" : "Em Espera")),
                    SayrCommandSegment(id: 3, icon: "square.and.arrow.up", kicker: "Drone & Exportar", value: state.droneEnabled ? "Drone Ativo" : "PDF / PNG / WAV")
                ],
                controller: capsule
            ) { idx in
                melographPopoverContent(index: idx, isOffline: isOffline, palette: p)
            }
            .zIndex(50)

            // Floating Smoked-Mirror Strobe Deviation HUD Pill (Zero Heavy Square Box)
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("NOTA")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(cursorSample?.noteLabel ?? state.lastPlayedLabel)
                        .font(.system(size: 20, weight: .bold, design: arch.headingDesign))
                        .foregroundStyle(p.brass)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("FREQUÊNCIA")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(cursorSample != nil ? String(format: "%.2f Hz", cursorSample!.frequencyHz) : (state.lastPlayedHz > 0 ? String(format: "%.2f Hz", state.lastPlayedHz) : "— Hz"))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("DESVIO")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(String(format: "%+.1f ¢", cents))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(abs(cents) <= 12 ? p.statusOk : p.micro)
                }

                // Strobe Deviation Ribbon (Web #strobe-hud parity)
                strobeDeviationRibbon(cents: cents, active: cursorSample != nil, palette: p)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)

                Rectangle().fill(p.line.opacity(0.45)).frame(width: 0.8, height: 28)

                VStack(alignment: .leading, spacing: 1) {
                    Text("PRECISÃO ±15¢")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(samplesCount > 0 ? "\(accuracyPct)%" : "—")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(accuracyPct >= 75 ? p.statusOk : p.brass)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text("ERRO MÉDIO")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(samplesCount > 0 ? String(format: "±%.1f¢", avgAbsCents) : "—")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.62 : 0.48)))
            .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))
            .zIndex(10)

            // Call & Lock ("Ouvir e Cravar") Active Training Banner
            if ui.dockMode == 1 {
                HStack(spacing: 12) {
                    Label("OUVIR E CRAVAR", systemImage: "target")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)

                    Text("Alvo atual: \(targetNoteLabel)")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(targetLocked ? p.statusOk : p.ink)

                    if targetLocked {
                        Text("CRAVADO ±15¢")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(p.statusOk.opacity(0.24)))
                            .foregroundStyle(p.statusOk)
                    }

                    Spacer()

                    Button {
                        state.playNote(quarterTone: targetAbsQ, velocity: 0.88, recordToMotif: false)
                    } label: {
                        Label("Ouvir Alvo", systemImage: "speaker.wave.2.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(p.brass.opacity(0.18)))
                            .foregroundStyle(p.brass)
                    }
                    .buttonStyle(.plain)

                    Button {
                        pickNextCallAndLockTarget(entity: entity)
                    } label: {
                        Label("Próxima Nota", systemImage: "forward.fill")
                            .font(.system(size: 10.5, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.58 : 0.44)))
                .overlay(Capsule().stroke(targetLocked ? p.statusOk : p.brass.opacity(0.45), lineWidth: 0.9))
            }

            // Edge-to-Edge Borderless Optical Stage (Zero Square Box)
            ZStack {
                Group {
                    switch ui.lens {
                    case 1:
                        polarLensView(entity: entity, activeSamples: activeSamples, cursorSample: cursorSample, palette: p)
                    case 2:
                        microscopeLensView(activeSamples: activeSamples, cursorSample: cursorSample, palette: p)
                    default:
                        linearLensView(
                            entity: entity,
                            activeSamples: activeSamples,
                            isOffline: isOffline,
                            highlightedTargetQ: ui.dockMode == 1 ? targetAbsQ : nil,
                            palette: p
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Floating Astrolabe Idle Overlay (Web #sayr-idle-astrolabe parity)
                if showIdleOverlay {
                    VStack(spacing: 12) {
                        SayrBrandMedallionView(palette: p, size: 46, animateFloat: true)

                        Text("PRONTO PARA MEDIÇÃO SUB-CENT")
                            .font(.system(size: 10.5, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(p.brass)

                        Text("Ative o microfone, ouça a escala de referência ou importe um arquivo de áudio para inspecionar a entonação nos corredores de \(entity.title).")
                            .font(.system(size: 12))
                            .foregroundStyle(p.muted)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 400)

                        HStack(spacing: 10) {
                            Button {
                                state.toggleMic()
                            } label: {
                                Label("Ativar Microfone", systemImage: "mic.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 6.5)
                                    .background(Capsule().fill(p.brass))
                                    .foregroundStyle(p.ground)
                            }
                            .buttonStyle(.plain)

                            Button {
                                state.playSayrPreview()
                            } label: {
                                Label("Ouvir Escala", systemImage: "play.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6.5)
                                    .background(Capsule().fill(p.panel.opacity(0.65)))
                                    .overlay(Capsule().stroke(p.line.opacity(0.55), lineWidth: 0.8))
                                    .foregroundStyle(p.ink)
                            }
                            .buttonStyle(.plain)

                            Button {
                                state.importAudioForMelographPanel()
                            } label: {
                                Label("Importar Áudio", systemImage: "waveform.badge.plus")
                                    .font(.system(size: 11, weight: .semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6.5)
                                    .background(Capsule().fill(p.panel.opacity(0.65)))
                                    .overlay(Capsule().stroke(p.line.opacity(0.55), lineWidth: 0.8))
                                    .foregroundStyle(p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 26)
                    .padding(.vertical, 20)
                    .background(RoundedRectangle(cornerRadius: 22).fill(p.panel.opacity(p.isLight ? 0.78 : 0.66)))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(p.brass.opacity(0.35), lineWidth: 0.9))
                    .shadow(color: p.stageShadow.opacity(0.45), radius: 22, y: 10)
                }
            }
            .frame(minHeight: 230, maxHeight: .infinity)
            .sayrStageWell(palette: p, arch: arch)
            .zIndex(5)

            // Bottom Floating Liquid-Glass Dock (Web #glass-dock parity)
            HStack(spacing: 10) {
                // 3 Optical Lens Switcher
                HStack(spacing: 2) {
                    lensPill("Linear", icon: "waveform.path.ecg", active: ui.lens == 0, palette: p) { ui.lens = 0 }
                    lensPill("Polar 360°", icon: "circle.dashed", active: ui.lens == 1, palette: p) { ui.lens = 1 }
                    lensPill("Microscópio ±105¢", icon: "scope", active: ui.lens == 2, palette: p) { ui.lens = 2 }
                }
                .padding(3)
                .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))

                // Mode Switcher (Ao Vivo vs Treino Ouvir e Cravar)
                HStack(spacing: 2) {
                    lensPill("Ao Vivo", icon: "waveform", active: ui.dockMode == 0, palette: p) {
                        ui.dockMode = 0
                    }
                    lensPill("Ouvir e Cravar", icon: "target", active: ui.dockMode == 1, palette: p) {
                        ui.dockMode = 1
                        pickNextCallAndLockTarget(entity: entity)
                    }
                }
                .padding(3)
                .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))

                Spacer()

                if ui.lens == 0 && (isOffline || state.melographFrozen) {
                    HStack(spacing: 6) {
                        Text(String(format: "Zoom %.1fx", state.melographZoom))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Slider(value: $state.melographZoom, in: 1.0...6.0)
                            .frame(width: 78)
                            .tint(p.brass)
                        if state.melographZoom > 1.05 {
                            Slider(value: $state.melographScroll, in: 0.0...1.0)
                                .frame(width: 68)
                                .tint(p.micro)
                        }
                    }
                }

                Button {
                    state.melographFrozen.toggle()
                } label: {
                    Label(state.melographFrozen ? "Retomar" : "Congelar", systemImage: state.melographFrozen ? "play.fill" : "pause.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(state.melographFrozen ? p.accentBlue.opacity(0.24) : p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                        .overlay(Capsule().stroke(state.melographFrozen ? p.accentBlue : p.line.opacity(0.45), lineWidth: 0.8))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.pitchHistory.removeAll()
                } label: {
                    Label("Limpar", systemImage: "trash")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5.5)
                        .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                        .overlay(Capsule().stroke(p.line.opacity(0.45), lineWidth: 0.8))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
    }

    private func pickNextCallAndLockTarget(entity: ActiveEntitySnapshot) {
        let candidates = entity.steps24.filter { $0 != ui.targetStepQ }
        let chosen = candidates.randomElement() ?? (entity.steps24.first ?? 0)
        ui.targetStepQ = chosen
        let targetQ = 96 + state.rootQ + chosen
        state.playNote(quarterTone: targetQ, velocity: 0.88, recordToMotif: false)
    }

    // MARK: - Lens 0: Linear Corridors

    private func linearLensView(
        entity: ActiveEntitySnapshot,
        activeSamples: [PitchSample],
        isOffline: Bool,
        highlightedTargetQ: Int?,
        palette p: SayrPalette
    ) -> some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                let minQ = 96.0 + Double(state.rootQ)
                let maxQ = minQ + 36.0
                let padL: CGFloat = 54
                let padR: CGFloat = 14
                let padV: CGFloat = 18
                let plotW = max(10, size.width - padL - padR)
                let plotH = max(10, size.height - padV * 2)
                let bandH = max(4, plotH * CGFloat(0.6 / (maxQ - minQ)))

                for qInt in Int(minQ)...Int(maxQ) {
                    let rel = ((qInt - state.rootQ) % 24 + 24) % 24
                    guard entity.contains(quarterToneFromRoot: rel) else { continue }
                    let normY = (Double(qInt) - minQ) / (maxQ - minQ)
                    let y = padV + plotH * CGFloat(1.0 - normY)
                    let isRoot = rel == entity.activeRootOffsetQ
                    let isMicro = rel % 2 != 0
                    let isTarget = (highlightedTargetQ == qInt)

                    let corridorColor = isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.accentBlue))
                    let corridor = Path(CGRect(x: padL, y: y - bandH / 2, width: plotW, height: bandH))
                    ctx.fill(corridor, with: .color(corridorColor.opacity(isTarget ? 0.24 : (p.isLight ? 0.13 : 0.09))))

                    var line = Path()
                    line.move(to: CGPoint(x: padL, y: y))
                    line.addLine(to: CGPoint(x: padL + plotW, y: y))
                    ctx.stroke(
                        line,
                        with: .color(isTarget ? p.statusOk : (isRoot ? p.brass.opacity(0.70) : (isMicro ? p.micro.opacity(0.48) : p.ink.opacity(0.18)))),
                        style: StrokeStyle(lineWidth: (isTarget || isRoot) ? 1.6 : 1, dash: isMicro ? [4, 4] : [])
                    )

                    ctx.draw(
                        Text(MicrotonalTheory.noteLabel(forQuarterTone: qInt))
                            .font(.system(size: 9.5, weight: (isRoot || isTarget) ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.muted))),
                        at: CGPoint(x: 26, y: y)
                    )
                }

                let totalCount = activeSamples.count
                guard totalCount >= 1 else { return }
                let visibleCount = max(2, Int(round(Double(totalCount) / max(1.0, state.melographZoom))))
                let maxStart = max(0, totalCount - visibleCount)
                let startIdx = Int(round(Double(maxStart) * state.melographScroll))
                let endIdx = min(totalCount, startIdx + visibleCount)
                let pts = Array(activeSamples[startIdx..<endIdx])
                guard !pts.isEmpty else { return }

                var curve = Path()
                var area = Path()
                for (i, sample) in pts.enumerated() {
                    let x = padL + plotW * CGFloat(i) / CGFloat(max(1, pts.count - 1))
                    let clampedQ = max(minQ, min(maxQ, sample.quarterTone))
                    let y = padV + plotH * CGFloat(1.0 - (clampedQ - minQ) / (maxQ - minQ))
                    if i == 0 {
                        curve.move(to: CGPoint(x: x, y: y))
                        area.move(to: CGPoint(x: x, y: padV + plotH))
                        area.addLine(to: CGPoint(x: x, y: y))
                    } else {
                        curve.addLine(to: CGPoint(x: x, y: y))
                        area.addLine(to: CGPoint(x: x, y: y))
                    }
                    if i == pts.count - 1 {
                        area.addLine(to: CGPoint(x: x, y: padV + plotH))
                        area.closeSubpath()
                    }
                }
                ctx.fill(area, with: .linearGradient(
                    Gradient(colors: [p.brass.opacity(0.24), Color.clear]),
                    startPoint: CGPoint(x: 0, y: padV),
                    endPoint: CGPoint(x: 0, y: padV + plotH)
                ))
                ctx.stroke(curve, with: .color(p.brass.opacity(0.32)), lineWidth: 6.5)
                ctx.stroke(curve, with: .color(p.brass), lineWidth: 2.3)

                if isOffline, let firstT = pts.first?.timestamp, let lastT = pts.last?.timestamp, lastT > firstT {
                    let normC = (state.melographCursorSec - firstT) / (lastT - firstT)
                    if normC >= 0.0 && normC <= 1.0 {
                        let cx = padL + plotW * CGFloat(normC)
                        var curLine = Path()
                        curLine.move(to: CGPoint(x: cx, y: padV))
                        curLine.addLine(to: CGPoint(x: cx, y: padV + plotH))
                        ctx.stroke(curLine, with: .color(p.micro), style: StrokeStyle(lineWidth: 1.6, dash: [4, 3]))
                        ctx.draw(
                            Text(String(format: "%.2fs", state.melographCursorSec))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.micro),
                            at: CGPoint(x: min(size.width - 28, max(padL + 24, cx)), y: 10)
                        )
                    }
                } else if let last = pts.last {
                    let x = padL + plotW
                    let clampedQ = max(minQ, min(maxQ, last.quarterTone))
                    let y = padV + plotH * CGFloat(1.0 - (clampedQ - minQ) / (maxQ - minQ))
                    let head = Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10))
                    ctx.fill(head, with: .color(p.ink))
                    ctx.stroke(head, with: .color(p.brass), lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        handleCanvasScrub(at: val.location, in: geo.size, samples: activeSamples, audition: false)
                    }
                    .onEnded { val in
                        handleCanvasScrub(at: val.location, in: geo.size, samples: activeSamples, audition: true)
                    }
            )
        }
    }

    // MARK: - Lens 1: Polar 360° 24-TET Optical Compass

    private func polarLensView(
        entity: ActiveEntitySnapshot,
        activeSamples: [PitchSample],
        cursorSample: PitchSample?,
        palette p: SayrPalette
    ) -> some View {
        Canvas { ctx, sz in
            let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
            let radius = min(sz.width, sz.height) * 0.39

            for frac in [0.55, 0.78, 1.0] {
                let r = radius * frac
                let ring = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                ctx.stroke(ring, with: .color(p.lineStrong.opacity(frac == 1.0 ? 0.85 : 0.35)), style: StrokeStyle(lineWidth: frac == 1.0 ? 1.5 : 1, dash: frac < 1.0 ? [4, 4] : []))
            }

            var poly = Path()
            for (idx, step) in entity.steps24.enumerated() {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
            }
            poly.closeSubpath()
            ctx.fill(poly, with: .color(p.brass.opacity(0.10)))
            ctx.stroke(poly, with: .color(p.brass.opacity(0.60)), lineWidth: 1.4)

            for step in 0..<24 {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                let inScale = entity.contains(quarterToneFromRoot: step)
                let isRoot = step == entity.activeRootOffsetQ
                let isMicro = step % 2 != 0
                let dotR: CGFloat = isRoot ? 7.5 : (inScale ? 5.5 : 2.5)
                let dot = Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2))
                ctx.fill(dot, with: .color(isRoot ? p.luthier.rootGem : (inScale ? (isMicro ? p.luthier.microGem : p.ink) : p.muted.opacity(0.32))))

                if inScale {
                    let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 18), y: center.y + sin(angle) * (radius + 18))
                    let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                    ctx.draw(Text(lbl).font(.system(size: 10, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)), at: lblPt)
                }
            }

            for (idx, s) in activeSamples.suffix(24).enumerated() {
                let relQ = (s.quarterTone - Double(state.rootQ)).truncatingRemainder(dividingBy: 24.0)
                let normQ = relQ < 0 ? relQ + 24.0 : relQ
                let angle = -Double.pi / 2.0 + (normQ / 24.0) * 2.0 * Double.pi
                let rTrail = radius * (0.62 + 0.30 * CGFloat(idx) / 24.0)
                let pt = CGPoint(x: center.x + cos(angle) * rTrail, y: center.y + sin(angle) * rTrail)
                let alpha = Double(idx + 1) / 25.0
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 3, y: pt.y - 3, width: 6, height: 6)), with: .color(p.brass.opacity(alpha * 0.7)))
            }

            if let cur = cursorSample {
                let relQ = (cur.quarterTone - Double(state.rootQ)).truncatingRemainder(dividingBy: 24.0)
                let normQ = relQ < 0 ? relQ + 24.0 : relQ
                let angle = -Double.pi / 2.0 + (normQ / 24.0) * 2.0 * Double.pi
                let tip = CGPoint(x: center.x + cos(angle) * (radius * 0.94), y: center.y + sin(angle) * (radius * 0.94))
                let inTune = abs(cur.centsDeviation) <= 15.0

                var ray = Path()
                ray.move(to: center)
                ray.addLine(to: tip)
                ctx.stroke(ray, with: .color(inTune ? p.statusOk : p.micro), lineWidth: 2.6)
                ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 6, y: tip.y - 6, width: 12, height: 12)), with: .color(inTune ? p.statusOk : p.micro))
            }

            ctx.draw(
                Text(cursorSample?.noteLabel ?? entity.shortName)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundStyle(p.brass),
                at: CGPoint(x: center.x, y: center.y - 7)
            )
            ctx.draw(
                Text(cursorSample != nil ? String(format: "%+.1f¢", cursorSample!.centsDeviation) : "POLAR 24-TET")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted),
                at: CGPoint(x: center.x, y: center.y + 13)
            )
        }
    }

    // MARK: - Lens 2: Sub-Cent Microscope (±105¢ Scope)

    private func microscopeLensView(
        activeSamples: [PitchSample],
        cursorSample: PitchSample?,
        palette p: SayrPalette
    ) -> some View {
        Canvas { ctx, sz in
            let padL: CGFloat = 56
            let padR: CGFloat = 18
            let padV: CGFloat = 22
            let plotW = max(10, sz.width - padL - padR)
            let plotH = max(10, sz.height - padV * 2)
            let maxRange = 105.0

            let yTop15 = padV + plotH * CGFloat(0.5 - 15.0 / (2.0 * maxRange))
            let yBot15 = padV + plotH * CGFloat(0.5 + 15.0 / (2.0 * maxRange))
            ctx.fill(
                Path(CGRect(x: padL, y: yTop15, width: plotW, height: yBot15 - yTop15)),
                with: .color(p.statusOk.opacity(p.isLight ? 0.16 : 0.12))
            )

            for tick in [100.0, 50.0, 15.0, 0.0, -15.0, -50.0, -100.0] {
                let y = padV + plotH * CGFloat(0.5 - tick / (2.0 * maxRange))
                var line = Path()
                line.move(to: CGPoint(x: padL, y: y))
                line.addLine(to: CGPoint(x: padL + plotW, y: y))
                let isZero = tick == 0.0
                let isTol = abs(tick) == 15.0
                ctx.stroke(
                    line,
                    with: .color(isZero ? p.statusOk : (isTol ? p.statusOk.opacity(0.45) : p.line)),
                    style: StrokeStyle(lineWidth: isZero ? 1.8 : 1, dash: isZero ? [] : [4, 4])
                )
                ctx.draw(
                    Text(String(format: "%+.0f¢", tick))
                        .font(.system(size: 9.5, weight: isZero ? .bold : .medium, design: .monospaced))
                        .foregroundStyle(isZero ? p.statusOk : p.muted),
                    at: CGPoint(x: 28, y: y)
                )
            }

            let pts = Array(activeSamples.suffix(80))
            guard !pts.isEmpty else { return }

            var path = Path()
            for (i, sample) in pts.enumerated() {
                let x = padL + plotW * CGFloat(i) / CGFloat(max(1, pts.count - 1))
                let clamped = max(-maxRange, min(maxRange, sample.centsDeviation))
                let y = padV + plotH * CGFloat(0.5 - clamped / (2.0 * maxRange))
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(path, with: .color(p.brass.opacity(0.30)), lineWidth: 6)
            ctx.stroke(path, with: .color(p.brass), lineWidth: 2.3)

            if let cur = cursorSample {
                let clamped = max(-maxRange, min(maxRange, cur.centsDeviation))
                let y = padV + plotH * CGFloat(0.5 - clamped / (2.0 * maxRange))
                let inTune = abs(cur.centsDeviation) <= 15.0
                let head = Path(ellipseIn: CGRect(x: padL + plotW - 6, y: y - 6, width: 12, height: 12))
                ctx.fill(head, with: .color(inTune ? p.statusOk : p.micro))
                ctx.stroke(head, with: .color(p.ink), lineWidth: 1.5)
            }
        }
    }

    // MARK: - Strobe Deviation Ribbon

    private func strobeDeviationRibbon(cents: Double, active: Bool, palette p: SayrPalette) -> some View {
        Canvas { ctx, sz in
            let w = sz.width
            let h = sz.height
            let midX = w / 2
            let trackRect = CGRect(x: 8, y: h * 0.36, width: max(20, w - 16), height: h * 0.28)
            ctx.fill(Path(roundedRect: trackRect, cornerRadius: 4), with: .color(p.control.opacity(0.75)))

            let tolW = trackRect.width * (30.0 / 100.0)
            let tolRect = CGRect(x: midX - tolW / 2, y: trackRect.minY, width: tolW, height: trackRect.height)
            ctx.fill(Path(roundedRect: tolRect, cornerRadius: 3), with: .color(p.statusOk.opacity(0.28)))

            var midLine = Path()
            midLine.move(to: CGPoint(x: midX, y: 4))
            midLine.addLine(to: CGPoint(x: midX, y: h - 4))
            ctx.stroke(midLine, with: .color(p.statusOk.opacity(0.85)), lineWidth: 1.6)

            if active {
                let clamped = max(-50.0, min(50.0, cents))
                let nx = midX + CGFloat(clamped / 50.0) * (trackRect.width / 2)
                let inTune = abs(clamped) <= 15.0
                let glow = Path(ellipseIn: CGRect(x: nx - 7, y: h / 2 - 7, width: 14, height: 14))
                ctx.fill(glow, with: .color((inTune ? p.statusOk : p.micro).opacity(0.32)))
                let dot = Path(ellipseIn: CGRect(x: nx - 4.5, y: h / 2 - 4.5, width: 9, height: 9))
                ctx.fill(dot, with: .color(inTune ? p.statusOk : p.micro))
            }

            ctx.draw(Text("-50¢").font(.system(size: 8, design: .monospaced)).foregroundStyle(p.muted), at: CGPoint(x: 18, y: h - 6))
            ctx.draw(Text("0¢").font(.system(size: 8, weight: .bold, design: .monospaced)).foregroundStyle(p.statusOk), at: CGPoint(x: midX, y: 6))
            ctx.draw(Text("+50¢").font(.system(size: 8, design: .monospaced)).foregroundStyle(p.muted), at: CGPoint(x: w - 18, y: h - 6))
        }
    }

    // MARK: - 4 Floating Popovers (5-Entity Parity, Contemporary Portuguese)

    @ViewBuilder
    private func melographPopoverContent(index: Int, isOffline: Bool, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Entidade (5 modos) & Tônica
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
                            .background(Capsule().fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 12) {
                    SayrPopoverField("Corredores de \(state.entityMode.label)", palette: p) {
                        switch state.entityMode {
                        case .maqam:
                            Picker("Maqam", selection: Binding(
                                get: { state.maqamId },
                                set: { state.maqamId = $0; state.persistPrefs() }
                            )) {
                                ForEach(state.allMaqamat) { m in
                                    Text(m.name).tag(m.id)
                                }
                            }
                            .labelsHidden()
                        case .jins:
                            Picker("Bloco", selection: Binding(
                                get: { state.selectedJinsId },
                                set: { state.selectedJinsId = $0; state.persistPrefs() }
                            )) {
                                ForEach(MicrotonalTheory.ajnasList) { j in
                                    Text("\(j.name) (\(j.degrees.joined(separator: " ")))").tag(j.id)
                                }
                            }
                            .labelsHidden()
                        case .scale:
                            Picker("Escala", selection: Binding(
                                get: { state.selectedScaleId },
                                set: { state.selectedScaleId = $0; state.persistPrefs() }
                            )) {
                                ForEach(MicrotonalTheory.scalesCatalog) { sc in
                                    Text(sc.name).tag(sc.id)
                                }
                            }
                            .labelsHidden()
                        case .chord:
                            Picker("Acorde", selection: Binding(
                                get: { state.selectedChordId },
                                set: { state.selectedChordId = $0; state.persistPrefs() }
                            )) {
                                ForEach(MicrotonalTheory.chordsCatalog) { ch in
                                    Text("\(ch.name) (\(ch.shortSymbol))").tag(ch.id)
                                }
                            }
                            .labelsHidden()
                        case .cadence:
                            Picker("Cadência", selection: Binding(
                                get: { state.selectedCadenceId },
                                set: { state.selectedCadenceId = $0; state.selectCadenceStep(0, play: false); state.persistPrefs() }
                            )) {
                                ForEach(MicrotonalTheory.cadencesCatalog) { cad in
                                    Text(cad.name).tag(cad.id)
                                }
                            }
                            .labelsHidden()
                        }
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

                            Button("Tradicional") {
                                state.rootQ = state.activeEntity.traditionalRootQ
                                state.syncDrone()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            }
        case 1: // Sistema & A4
            HStack(spacing: 14) {
                SayrPopoverField("Temperamento", palette: p) {
                    Picker("Temperamento", selection: Binding(
                        get: { state.temperament },
                        set: { state.selectTemperament($0) }
                    )) {
                        ForEach(TemperamentProfile.allCases) { prof in
                            Text(prof.name).tag(prof)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }
                SayrPopoverField("Calibração A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                    Slider(value: $state.a4Hz, in: 415...446, step: 1)
                        .tint(p.brass)
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                }
            }
        case 2: // Captura & Análise
            HStack(spacing: 12) {
                Toggle("Microfone YIN", isOn: Binding(
                    get: { state.micListening },
                    set: { _ in state.toggleMic() }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                Toggle("Congelar Traçado", isOn: $state.melographFrozen)
                    .toggleStyle(.switch)
                    .controlSize(.small)

                Spacer()

                Button("Importar Áudio...") {
                    capsule.close()
                    state.importAudioForMelographPanel()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                if state.lastTake != nil {
                    Button("Analisar Último Take") {
                        capsule.close()
                        state.analyzeLatestTakeInMelograph()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Button("Limpar") {
                    state.pitchHistory.removeAll()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        default: // Drone & Exportar
            HStack(spacing: 12) {
                Toggle("Drone 3:2", isOn: Binding(
                    get: { state.droneEnabled },
                    set: { _ in state.toggleDrone() }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                Spacer()

                Button("PDF de Estudo") { capsule.close(); state.exportVectorPDFPanel() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("PNG Alta Res.") { capsule.close(); state.exportSnapshotPNGPanel() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                if state.lastTake != nil {
                    Button("Take WAV") { capsule.close(); state.exportWavPanel() }
                        .buttonStyle(.borderedProminent)
                        .tint(p.brass)
                        .controlSize(.small)
                }
            }
        }
    }

    private func lensPill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(active ? p.brass : Color.clear))
                .foregroundStyle(active ? p.ground : p.ink)
        }
        .buttonStyle(.plain)
    }

    private func handleCanvasScrub(at loc: CGPoint, in size: CGSize, samples: [PitchSample], audition: Bool) {
        guard !samples.isEmpty else { return }
        let padL: CGFloat = 54
        let padR: CGFloat = 14
        let plotW = max(10, size.width - padL - padR)
        let normX = max(0.0, min(1.0, Double((loc.x - padL) / plotW)))

        let totalCount = samples.count
        let visibleCount = max(2, Int(round(Double(totalCount) / max(1.0, state.melographZoom))))
        let maxStart = max(0, totalCount - visibleCount)
        let startIdx = Int(round(Double(maxStart) * state.melographScroll))
        let targetIdx = min(totalCount - 1, startIdx + Int(round(normX * Double(visibleCount - 1))))
        let sample = samples[targetIdx]
        state.melographCursorSec = sample.timestamp
        if audition {
            state.audio.playPluck(frequencyHz: sample.frequencyHz, velocity: 0.80)
        }
    }
}
