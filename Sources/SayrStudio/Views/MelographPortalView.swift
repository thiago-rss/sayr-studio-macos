import SwiftUI

struct MelographPortalView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam
        let latest = state.pitchHistory.last
        let cents = latest?.centsDeviation ?? 0.0

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL IV · OBSERVATÓRIO DE ENTONAÇÃO YIN (SUB-CENT)")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(p.brass)
                    Text("Sayr Melograph · Corredores ±15¢ de \(maqam.name) em \(state.currentRoot.label)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Button {
                    state.toggleMic()
                } label: {
                    Label(state.micListening ? "Microfone YIN Ativo" : "Escutar Microfone", systemImage: state.micListening ? "mic.fill" : "mic")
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
                .controlSize(.small)
            }

            // Analog-Digital Cents Gauge + Live Pitch Readout
            HStack(spacing: 18) {
                centsGauge(cents: cents, palette: p)
                    .frame(width: 136, height: 68)

                VStack(alignment: .leading, spacing: 2) {
                    Text("NOTA")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(p.muted)
                    Text(latest?.noteLabel ?? state.lastPlayedLabel)
                        .font(.system(size: 26, weight: .bold, design: .serif))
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
                    Text(String(format: "%+.1f ¢", cents))
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .foregroundStyle(abs(cents) <= 12 ? Color.green : p.micro)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(p.panel.opacity(0.90)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.brass.opacity(0.28), lineWidth: 1))

            // Illuminated Pitch Contour Ribbon Canvas with Shaded ±15¢ Maqam Corridors
            Canvas { ctx, size in
                let rect = CGRect(origin: .zero, size: size)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 14), with: .color(p.ground.opacity(0.94)))
                ctx.stroke(Path(roundedRect: rect, cornerRadius: 14), with: .color(p.brass.opacity(0.32)), lineWidth: 1)

                let minQ = 96.0 + Double(state.rootQ)
                let maxQ = minQ + 36.0
                let padL: CGFloat = 54
                let padR: CGFloat = 14
                let padV: CGFloat = 18
                let plotW = max(10, size.width - padL - padR)
                let plotH = max(10, size.height - padV * 2)
                let bandH = max(4, plotH * CGFloat(0.6 / (maxQ - minQ))) // ±15¢ corridor

                // Maqam tolerance corridors + gridlines
                for qInt in Int(minQ)...Int(maxQ) {
                    let rel = ((qInt - state.rootQ) % 24 + 24) % 24
                    guard maqam.contains(quarterToneFromRoot: rel) else { continue }
                    let normY = (Double(qInt) - minQ) / (maxQ - minQ)
                    let y = padV + plotH * CGFloat(1.0 - normY)
                    let isRoot = rel == 0
                    let isMicro = rel % 2 != 0

                    let corridor = Path(CGRect(x: padL, y: y - bandH / 2, width: plotW, height: bandH))
                    ctx.fill(corridor, with: .color((isRoot ? p.brass : (isMicro ? p.micro : p.accentBlue)).opacity(0.08)))

                    var line = Path()
                    line.move(to: CGPoint(x: padL, y: y))
                    line.addLine(to: CGPoint(x: padL + plotW, y: y))
                    ctx.stroke(
                        line,
                        with: .color(isRoot ? p.brass.opacity(0.65) : (isMicro ? p.micro.opacity(0.45) : p.ink.opacity(0.18))),
                        style: StrokeStyle(lineWidth: isRoot ? 1.5 : 1, dash: isMicro ? [4, 4] : [])
                    )

                    ctx.draw(
                        Text(MicrotonalTheory.noteLabel(forQuarterTone: qInt))
                            .font(.system(size: 9.5, weight: isRoot ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.muted)),
                        at: CGPoint(x: 26, y: y)
                    )
                }

                // Glowing pitch ribbon
                let pts = state.pitchHistory
                guard pts.count >= 1 else { return }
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
                    Gradient(colors: [p.brass.opacity(0.22), Color.clear]),
                    startPoint: CGPoint(x: 0, y: padV),
                    endPoint: CGPoint(x: 0, y: padV + plotH)
                ))
                ctx.stroke(curve, with: .color(p.brass.opacity(0.32)), lineWidth: 6.5)
                ctx.stroke(curve, with: .color(p.brass), lineWidth: 2.3)

                if let last = pts.last {
                    let x = padL + plotW
                    let clampedQ = max(minQ, min(maxQ, last.quarterTone))
                    let y = padV + plotH * CGFloat(1.0 - (clampedQ - minQ) / (maxQ - minQ))
                    let head = Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10))
                    ctx.fill(head, with: .color(Color.white))
                    ctx.stroke(head, with: .color(p.brass), lineWidth: 2)
                }
            }
            .frame(minHeight: 220)
        }
        .padding(16)
    }

    private func centsGauge(cents: Double, palette p: SayrPalette) -> some View {
        Canvas { ctx, sz in
            let cx = sz.width / 2
            let cy = sz.height - 6
            let r = min(sz.width * 0.45, sz.height * 0.85)

            // Outer arc (-50¢ .. +50¢)
            var arc = Path()
            arc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            ctx.stroke(arc, with: .color(p.line), lineWidth: 6)

            // Green ±12¢ sanctuary zone
            var okArc = Path()
            okArc.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .degrees(248), endAngle: .degrees(292), clockwise: false)
            ctx.stroke(okArc, with: .color(Color.green.opacity(0.75)), lineWidth: 6)

            // Needle
            let clamped = max(-50.0, min(50.0, cents))
            let deg = 270.0 + (clamped / 50.0) * 82.0
            let rad = deg * Double.pi / 180.0
            var needle = Path()
            needle.move(to: CGPoint(x: cx, y: cy))
            needle.addLine(to: CGPoint(x: cx + cos(rad) * (r - 4), y: cy + sin(rad) * (r - 4)))
            ctx.stroke(needle, with: .color(abs(clamped) <= 12 ? Color.green : p.brass), lineWidth: 2.4)

            let pivot = Path(ellipseIn: CGRect(x: cx - 4, y: cy - 4, width: 8, height: 8))
            ctx.fill(pivot, with: .color(p.brass))
        }
    }
}
