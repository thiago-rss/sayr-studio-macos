import SwiftUI

struct IqaPortalView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let iqa = state.currentIqa
        let beats = state.activeIqaBeats

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL V · RODA RÍTMICA CIRCULAR 360° EDITÁVEL")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Text("Sayr Iqa' Studio · \(iqa.name) (\(iqa.meterLabel))")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Picker("Iqa'", selection: Binding(
                    get: { state.iqaId },
                    set: { state.selectIqa($0) }
                )) {
                    ForEach(MicrotonalTheory.iqaPatterns) { pat in
                        Text("\(pat.name) (\(pat.meterLabel))").tag(pat.id)
                    }
                }
                .labelsHidden()
                .frame(width: 190)

                Button("Restaurar") {
                    state.resetIqaPattern()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            GeometryReader { geo in
                let size = min(geo.size.width, geo.size.height) * 0.92
                HStack {
                    Spacer()
                    Canvas { ctx, sz in
                        let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                        let radius = min(sz.width, sz.height) * 0.37
                        let count = max(1, beats.count)

                        let ring = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                        ctx.stroke(ring, with: .color(p.brass.opacity(0.45)), lineWidth: 2)

                        let innerR = radius * 0.56
                        let innerRing = Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
                        ctx.stroke(innerRing, with: .color(p.micro.opacity(0.25)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                        if state.transportRunning {
                            let stepIdx = state.currentIqaStep % count
                            let angle = -Double.pi / 2.0 + (Double(stepIdx) / Double(count)) * 2.0 * Double.pi
                            var ray = Path()
                            ray.move(to: center)
                            ray.addLine(to: CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius))
                            ctx.stroke(ray, with: .color(p.brass), lineWidth: 2.5)
                        }

                        for (idx, kind) in beats.enumerated() {
                            let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                            let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                            let isActive = state.transportRunning && (state.currentIqaStep % count == idx)
                            let r: CGFloat = isActive ? 20 : (kind == .dum ? 16 : (kind == .tak ? 13 : (kind == .ka ? 11 : 7)))

                            let fill: Color = beatColor(kind, palette: p)
                            let bead = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                            ctx.fill(bead, with: .color(fill.opacity(kind == .rest ? 0.65 : 1.0)))
                            ctx.stroke(bead, with: .color(isActive ? Color.white : p.ink.opacity(0.45)), lineWidth: isActive ? 2.6 : 1.2)

                            if kind != .rest {
                                ctx.draw(
                                    Text(kind.rawValue)
                                        .font(.system(size: isActive ? 13 : 11, weight: .bold))
                                        .foregroundStyle(p.ground),
                                    at: pt
                                )
                            }
                        }

                        ctx.draw(
                            Text("\(state.bpm)")
                                .font(.system(size: 28, weight: .bold, design: .serif))
                                .foregroundStyle(p.brass),
                            at: CGPoint(x: center.x, y: center.y - 8)
                        )
                        ctx.draw(
                            Text("BPM · \(iqa.meterLabel)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.muted),
                            at: CGPoint(x: center.x, y: center.y + 16)
                        )
                    }
                    .frame(width: max(200, size), height: max(200, size))
                    Spacer()
                }
            }

            // Interactive Step Sequencer Strip (click any step to cycle Dum -> Tak -> Ka -> Es)
            VStack(alignment: .leading, spacing: 5) {
                Text("EDITOR DE PASSOS (CLIQUE PARA ALTERNAR DUM · TAK · KA · PAUSA)")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.muted)
                HStack(spacing: 5) {
                    ForEach(Array(beats.enumerated()), id: \.offset) { idx, kind in
                        let isNow = state.transportRunning && (state.currentIqaStep % max(1, beats.count) == idx)
                        Button {
                            state.cycleIqaBeat(at: idx)
                        } label: {
                            VStack(spacing: 2) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .foregroundStyle(p.muted)
                                Text(kind.rawValue)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(kind == .rest ? p.muted : p.ground)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(beatColor(kind, palette: p).opacity(kind == .rest ? 0.5 : 1.0)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isNow ? Color.white : p.line, lineWidth: isNow ? 2 : 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Manual audition pads
            HStack(spacing: 10) {
                auditionPad(title: "Dum", kind: .dum, color: p.brass, ground: p.ground)
                auditionPad(title: "Tak", kind: .tak, color: p.micro, ground: p.ground)
                auditionPad(title: "Ka", kind: .ka, color: p.accentBlue, ground: p.ground)
                Spacer()
                Button(state.transportRunning ? "Pausar Ciclo" : "Iniciar Ciclo Sync") {
                    state.toggleTransport()
                }
                .buttonStyle(.borderedProminent)
                .tint(p.brass)
                .foregroundStyle(p.ground)
            }
        }
        .padding(18)
    }

    private func beatColor(_ kind: IqaBeatKind, palette p: SayrPalette) -> Color {
        switch kind {
        case .dum: return p.brass
        case .tak: return p.micro
        case .ka: return p.accentBlue
        case .rest: return p.elevated
        }
    }

    private func auditionPad(title: String, kind: IqaBeatKind, color: Color, ground: Color) -> some View {
        Button {
            state.audio.triggerDrum(kind)
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 9).fill(color))
                .foregroundStyle(ground)
        }
        .buttonStyle(.plain)
    }
}
