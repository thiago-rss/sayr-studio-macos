import SwiftUI

struct MelographPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var capsule = SayrCapsuleController()

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let maqam = state.currentMaqam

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

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isOffline
                         ? "ANÁLISE OFFLINE YIN (\(state.offlineAnalysis?.fileName.uppercased() ?? ""))"
                         : "ANALISADOR DE ENTONAÇÃO YIN EM TEMPO REAL (SUB-CENT)")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(p.brass)
                    Text("Sayr Melograph · Corredores ±15¢ de \(maqam.name) em \(state.currentRoot.label)")
                        .font(.system(size: 18, weight: .semibold, design: arch.headingDesign))
                        .tracking(arch.titleTracking)
                        .foregroundStyle(p.ink)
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
                        Label(state.micListening ? "Mic Ativo" : "Microfone", systemImage: state.micListening ? "mic.fill" : "mic")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.28) : p.elevated))
                            .overlay(Capsule().stroke(state.micListening ? p.statusDanger : p.brass.opacity(0.5), lineWidth: 1))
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
                    SayrCommandSegment(id: 0, icon: "music.note.list", kicker: "Escala & Tônica", value: "\(maqam.name) · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 1, icon: "tuningfork", kicker: "Sistema & A4", value: "\(state.temperament.name) · \(Int(state.a4Hz))Hz"),
                    SayrCommandSegment(id: 2, icon: "mic", kicker: "Captura & Análise", value: isOffline ? "Áudio Offline" : (state.micListening ? "Microfone Ativo" : "Em Espera")),
                    SayrCommandSegment(id: 3, icon: "square.and.arrow.up", kicker: "Drone & Exportar", value: state.droneEnabled ? "Drone Ativo" : "PDF / PNG / WAV")
                ],
                controller: capsule
            ) { idx in
                melographPopoverContent(index: idx, isOffline: isOffline, palette: p)
            }

            // Telemetry Strip Card
            HStack(spacing: 14) {
                centsGauge(cents: cents, palette: p)
                    .frame(width: 118, height: 60)

                VStack(alignment: .leading, spacing: 2) {
                    Text("NOTA")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(cursorSample?.noteLabel ?? state.lastPlayedLabel)
                        .font(.system(size: 22, weight: .bold, design: arch.headingDesign))
                        .foregroundStyle(p.brass)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("FREQUÊNCIA")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(cursorSample != nil ? String(format: "%.2f Hz", cursorSample!.frequencyHz) : (state.lastPlayedHz > 0 ? String(format: "%.2f Hz", state.lastPlayedHz) : "— Hz"))
                        .font(.system(size: 14.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("DESVIO")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(String(format: "%+.1f ¢", cents))
                        .font(.system(size: 14.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(abs(cents) <= 12 ? p.statusOk : p.micro)
                }

                Divider().frame(height: 36).overlay(p.line)

                VStack(alignment: .leading, spacing: 2) {
                    Text("PRECISÃO (±15¢)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(samplesCount > 0 ? "\(accuracyPct)%" : "—")
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundStyle(accuracyPct >= 75 ? p.statusOk : p.brass)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("ERRO MÉDIO")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(samplesCount > 0 ? String(format: "±%.1f ¢", avgAbsCents) : "—")
                        .font(.system(size: 14.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                }

                Spacer()

                if isOffline || state.melographFrozen {
                    VStack(alignment: .trailing, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(String(format: "Zoom %.1fx", state.melographZoom))
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.muted)
                            Slider(value: $state.melographZoom, in: 1.0...6.0)
                                .frame(width: 88)
                                .tint(p.brass)
                        }
                        if state.melographZoom > 1.05 {
                            HStack(spacing: 6) {
                                Text("Janela")
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(p.muted)
                                Slider(value: $state.melographScroll, in: 0.0...1.0)
                                    .frame(width: 88)
                                    .tint(p.micro)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .sayrCardSurface(palette: p, arch: arch, highlighted: false, showPurfling: true)

            // Recessed Pitch Plot Stage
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
                        guard maqam.contains(quarterToneFromRoot: rel) else { continue }
                        let normY = (Double(qInt) - minQ) / (maxQ - minQ)
                        let y = padV + plotH * CGFloat(1.0 - normY)
                        let isRoot = rel == 0
                        let isMicro = rel % 2 != 0

                        let corridor = Path(CGRect(x: padL, y: y - bandH / 2, width: plotW, height: bandH))
                        ctx.fill(corridor, with: .color((isRoot ? p.brass : (isMicro ? p.micro : p.accentBlue)).opacity(p.isLight ? 0.13 : 0.09)))

                        var line = Path()
                        line.move(to: CGPoint(x: padL, y: y))
                        line.addLine(to: CGPoint(x: padL + plotW, y: y))
                        ctx.stroke(
                            line,
                            with: .color(isRoot ? p.brass.opacity(0.70) : (isMicro ? p.micro.opacity(0.48) : p.ink.opacity(0.18))),
                            style: StrokeStyle(lineWidth: isRoot ? 1.5 : 1, dash: isMicro ? [4, 4] : [])
                        )

                        ctx.draw(
                            Text(MicrotonalTheory.noteLabel(forQuarterTone: qInt))
                                .font(.system(size: 9.5, weight: isRoot ? .bold : .medium, design: .monospaced))
                                .foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.muted)),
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
            .frame(minHeight: 220)
            .sayrStageWell(palette: p, arch: arch)

            if isOffline {
                Text("Clique ou arraste sobre o traçado para posicionar o cursor e ouvir a frequência exata detectada")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
        }
        .padding(16)
    }

    @ViewBuilder
    private func melographPopoverContent(index: Int, isOffline: Bool, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Escala & Tônica
            VStack(alignment: .leading, spacing: 12) {
                SayrPopoverSection("Corredores de Maqam", palette: p) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 6)], spacing: 6) {
                        ForEach(state.allMaqamat) { m in
                            SayrPopoverChip(m.name, isActive: state.maqamId == m.id, palette: p) {
                                state.maqamId = m.id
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
        case 1: // Sistema & A4
            HStack(spacing: 16) {
                SayrPopoverSection("Temperamento", palette: p) {
                    HStack(spacing: 6) {
                        ForEach(TemperamentProfile.allCases) { prof in
                            SayrPopoverChip(prof.name, isActive: state.temperament == prof, palette: p) {
                                state.selectTemperament(prof)
                            }
                        }
                    }
                }
                SayrPopoverSection("Calibração A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                    Slider(value: $state.a4Hz, in: 415...446, step: 1)
                        .frame(width: 160)
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                }
            }
        case 2: // Captura & Análise
            HStack(spacing: 10) {
                SayrPopoverChip(state.micListening ? "Pausar Microfone" : "Ativar Microfone", isActive: state.micListening, palette: p, accent: p.statusDanger) {
                    state.toggleMic()
                }
                SayrPopoverChip(state.melographFrozen ? "Retomar Traçado" : "Congelar Traçado", isActive: state.melographFrozen, palette: p, accent: p.accentBlue) {
                    state.melographFrozen.toggle()
                }
                SayrPopoverChip("Importar Áudio (.wav/.mp3/.m4a)", isActive: isOffline, palette: p) {
                    state.importAudioForMelographPanel()
                }
                if state.lastTake != nil {
                    SayrPopoverChip("Analisar Último Take", isActive: false, palette: p) {
                        state.analyzeLatestTakeInMelograph()
                    }
                }
                SayrPopoverChip("Limpar Traçado", isActive: false, palette: p) {
                    state.pitchHistory.removeAll()
                }
            }
        default: // Drone & Exportar
            HStack(spacing: 10) {
                SayrPopoverChip(state.droneEnabled ? "Drone 3:2 Ativo" : "Ativar Drone 3:2", isActive: state.droneEnabled, palette: p, accent: p.accentBlue) {
                    state.toggleDrone()
                }
                SayrPopoverChip("Exportar PDF de Estudo", isActive: false, palette: p) {
                    state.exportVectorPDFPanel()
                }
                SayrPopoverChip("Exportar PNG Alta Res.", isActive: false, palette: p) {
                    state.exportSnapshotPNGPanel()
                }
                if state.lastTake != nil {
                    SayrPopoverChip("Exportar Take WAV", isActive: false, palette: p) {
                        state.exportWavPanel()
                    }
                }
            }
        }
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

    private func centsGauge(cents: Double, palette p: SayrPalette) -> some View {
        Canvas { ctx, sz in
            let cx = sz.width / 2
            let cy = sz.height - 6
            let r = min(sz.width * 0.45, sz.height * 0.85)

            var arc = Path()
            arc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            ctx.stroke(arc, with: .color(p.line), lineWidth: 6)

            var okArc = Path()
            okArc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(248), endAngle: .degrees(292), clockwise: false)
            ctx.stroke(okArc, with: .color(p.statusOk.opacity(0.78)), lineWidth: 6)

            let clamped = max(-50.0, min(50.0, cents))
            let deg = 270.0 + (clamped / 50.0) * 82.0
            let rad = deg * Double.pi / 180.0
            var needle = Path()
            needle.move(to: CGPoint(x: cx, y: cy))
            needle.addLine(to: CGPoint(x: cx + cos(rad) * (r - 4), y: cy + sin(rad) * (r - 4)))
            ctx.stroke(needle, with: .color(abs(clamped) <= 12 ? p.statusOk : p.brass), lineWidth: 2.4)

            let pivot = Path(ellipseIn: CGRect(x: cx - 4, y: cy - 4, width: 8, height: 8))
            ctx.fill(pivot, with: .color(p.brass))
        }
    }
}
