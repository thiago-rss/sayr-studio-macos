import SwiftUI

struct MelographPortalView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam
        let latest = state.pitchHistory.last

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL IV · ANÁLISE DE ENTONAÇÃO EM TEMPO REAL")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Text("Sayr Melograph · Grade \(maqam.name) em \(state.currentRoot.label)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Button {
                    state.toggleMic()
                } label: {
                    Label(state.micListening ? "Microfone Ativo" : "Escutar Microfone", systemImage: state.micListening ? "mic.fill" : "mic")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(state.micListening ? Color.red.opacity(0.32) : p.elevated))
                        .overlay(Capsule().stroke(state.micListening ? Color.red.opacity(0.8) : p.brass.opacity(0.5), lineWidth: 1))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button("Limpar") {
                    state.pitchHistory.removeAll()
                }
                .buttonStyle(.bordered)
            }

            // Live pitch readout bar
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("NOTA DETECTADA")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(latest?.noteLabel ?? state.lastPlayedLabel)
                        .font(.system(size: 24, weight: .bold, design: .serif))
                        .foregroundStyle(p.brass)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("FREQUÊNCIA")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(latest != nil ? String(format: "%.2f Hz", latest!.frequencyHz) : (state.lastPlayedHz > 0 ? String(format: "%.2f Hz", state.lastPlayedHz) : "— Hz"))
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("DESVIO")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    let cents = latest?.centsDeviation ?? 0
                    Text(String(format: "%+.1f ¢", cents))
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .foregroundStyle(abs(cents) < 12 ? Color.green : p.micro)
                }
                Spacer()
                Text("Toque no Oud/MicroLab ou ative o microfone para traçar o contorno")
                    .font(.system(size: 11))
                    .foregroundStyle(p.muted)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(0.88)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line, lineWidth: 1))

            // Real-time Pitch Contour Canvas
            Canvas { ctx, size in
                let rect = CGRect(origin: .zero, size: size)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 14), with: .color(p.ground.opacity(0.92)))
                ctx.stroke(Path(roundedRect: rect, cornerRadius: 14), with: .color(p.brass.opacity(0.28)), lineWidth: 1)

                let minQ = 96.0 + Double(state.rootQ) // C3 + root
                let maxQ = minQ + 36.0 // 1.5 octaves span
                let padL: CGFloat = 52
                let padR: CGFloat = 14
                let padV: CGFloat = 18
                let plotW = max(10, size.width - padL - padR)
                let plotH = max(10, size.height - padV * 2)

                // Horizontal Maqam gridlines
                for qInt in Int(minQ)...Int(maxQ) {
                    let rel = ((qInt - state.rootQ) % 24 + 24) % 24
                    guard maqam.contains(quarterToneFromRoot: rel) else { continue }
                    let normY = (Double(qInt) - minQ) / (maxQ - minQ)
                    let y = padV + plotH * CGFloat(1.0 - normY)
                    let isRoot = rel == 0
                    let isMicro = rel % 2 != 0

                    var line = Path()
                    line.move(to: CGPoint(x: padL, y: y))
                    line.addLine(to: CGPoint(x: padL + plotW, y: y))
                    ctx.stroke(
                        line,
                        with: .color(isRoot ? p.brass.opacity(0.55) : (isMicro ? p.micro.opacity(0.35) : p.ink.opacity(0.14))),
                        style: StrokeStyle(lineWidth: isRoot ? 1.5 : 1, dash: isMicro ? [4, 4] : [])
                    )

                    ctx.draw(
                        Text(MicrotonalTheory.noteLabel(forQuarterTone: qInt))
                            .font(.system(size: 9.5, weight: isRoot ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.muted)),
                        at: CGPoint(x: 24, y: y)
                    )
                }

                // Pitch contour curve
                let pts = state.pitchHistory
                guard pts.count >= 1 else { return }
                var curve = Path()
                for (i, sample) in pts.enumerated() {
                    let x = padL + plotW * CGFloat(i) / CGFloat(max(1, pts.count - 1))
                    let clampedQ = max(minQ, min(maxQ, sample.quarterTone))
                    let y = padV + plotH * CGFloat(1.0 - (clampedQ - minQ) / (maxQ - minQ))
                    if i == 0 { curve.move(to: CGPoint(x: x, y: y)) } else { curve.addLine(to: CGPoint(x: x, y: y)) }

                    let dot = Path(ellipseIn: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7))
                    ctx.fill(dot, with: .color(p.brass))
                }
                ctx.stroke(curve, with: .color(p.brass), lineWidth: 2.2)
            }
            .frame(minHeight: 200)
        }
        .padding(18)
    }
}
