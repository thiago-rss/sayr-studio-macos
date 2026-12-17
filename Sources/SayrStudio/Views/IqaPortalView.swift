import SwiftUI

struct IqaPortalView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let iqa = state.currentIqa

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL V · RODA RÍTMICA CIRCULAR 360°")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Text("Sayr Iqa' Studio · \(iqa.name) (\(iqa.meterLabel))")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Picker("Iqa'", selection: $state.iqaId) {
                    ForEach(MicrotonalTheory.iqaPatterns) { pat in
                        Text("\(pat.name) (\(pat.meterLabel))").tag(pat.id)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 190)
            }

            GeometryReader { geo in
                let size = min(geo.size.width, geo.size.height) * 0.90
                HStack {
                    Spacer()
                    ZStack {
                        Canvas { ctx, sz in
                            let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                            let radius = min(sz.width, sz.height) * 0.37
                            let beats = iqa.beats
                            let count = max(1, beats.count)

                            // Main geometric ring
                            let ring = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                            ctx.stroke(ring, with: .color(p.brass.opacity(0.45)), lineWidth: 2)

                            let innerR = radius * 0.56
                            let innerRing = Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
                            ctx.stroke(innerRing, with: .color(p.micro.opacity(0.25)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                            // Active playhead ray
                            if state.transportRunning {
                                let stepIdx = state.currentIqaStep % count
                                let angle = -Double.pi / 2.0 + (Double(stepIdx) / Double(count)) * 2.0 * Double.pi
                                var ray = Path()
                                ray.move(to: center)
                                ray.addLine(to: CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius))
                                ctx.stroke(ray, with: .color(p.brass), lineWidth: 2.5)
                            }

                            // Beats around 360°
                            for (idx, kind) in beats.enumerated() {
                                let angle = -Double.pi / 2.0 + (Double(idx) / Double(count)) * 2.0 * Double.pi
                                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                                let isActive = state.transportRunning && (state.currentIqaStep % count == idx)
                                let r: CGFloat = isActive ? 20 : (kind == .dum ? 16 : (kind == .tak ? 13 : (kind == .ka ? 11 : 7)))

                                let fill: Color = {
                                    switch kind {
                                    case .dum: return p.brass
                                    case .tak: return p.micro
                                    case .ka: return p.accentBlue
                                    case .rest: return p.elevated
                                    }
                                }()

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

                            // Center meter badge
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
                        .frame(width: max(220, size), height: max(220, size))
                    }
                    Spacer()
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
