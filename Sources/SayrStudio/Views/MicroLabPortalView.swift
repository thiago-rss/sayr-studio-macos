import SwiftUI

struct MicroLabPortalView: View {
    @ObservedObject var state: StudioState

    var body: some View {
        let p = state.palette
        let maqam = state.currentMaqam

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PORTAL III · ASTROLÁBIO 360° & TECLADO 24-TET")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(p.brass)
                    Text("Sayr MicroLab · \(maqam.name) em \(state.currentRoot.label)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                HStack(spacing: 6) {
                    Button("Importar .scl") { state.importScalaPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("Exportar .scl") { state.exportScalaPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("−8ª") { state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Text("Base: \(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ + state.rootQ))")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Button("+8ª") { state.microOctaveBaseQ = min(144, state.microOctaveBaseQ + 24) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }

            GeometryReader { geo in
                let isCompact = geo.size.width < 620
                let astrolabeSize = min(isCompact ? geo.size.height * 0.52 : geo.size.height * 0.88, isCompact ? geo.size.width * 0.85 : geo.size.width * 0.44)

                Group {
                    if isCompact {
                        VStack(spacing: 14) {
                            astrolabeView(size: max(150, astrolabeSize), palette: p, maqam: maqam)
                            ribbonKeyboard(palette: p, maqam: maqam)
                        }
                    } else {
                        HStack(spacing: 20) {
                            astrolabeView(size: max(180, astrolabeSize), palette: p, maqam: maqam)
                            ribbonKeyboard(palette: p, maqam: maqam)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(18)
    }

    private func astrolabeView(size: CGFloat, palette p: SayrPalette, maqam: MaqamDefinition) -> some View {
        Canvas { ctx, sz in
            let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
            let radius = min(sz.width, sz.height) * 0.40

            // Outer celestial rings
            let outer = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            ctx.stroke(outer, with: .color(p.brass.opacity(0.45)), style: StrokeStyle(lineWidth: 1.4, dash: [4, 4]))

            let innerR = radius * 0.65
            let inner = Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
            ctx.stroke(inner, with: .color(p.micro.opacity(0.28)), lineWidth: 1)

            // Connect Maqam polygon
            var poly = Path()
            for (idx, step) in maqam.steps24.enumerated() {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
            }
            poly.closeSubpath()
            ctx.fill(poly, with: .color(p.brass.opacity(0.11)))
            ctx.stroke(poly, with: .color(p.brass.opacity(0.75)), lineWidth: 1.6)

            // 24 Quarter-Tone nodes around the circle
            for step in 0..<24 {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                let inScale = maqam.contains(quarterToneFromRoot: step)
                let isRoot = step == 0
                let isMicro = step % 2 != 0
                let r: CGFloat = isRoot ? 8.5 : (inScale ? 6.5 : 3.0)
                let dot = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                ctx.fill(dot, with: .color(isRoot ? p.brass : (inScale ? (isMicro ? p.micro : p.ink) : p.muted.opacity(0.3))))

                if inScale {
                    let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 18), y: center.y + sin(angle) * (radius + 18))
                    let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                    ctx.draw(
                        Text(lbl).font(.system(size: 10, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)),
                        at: lblPt
                    )
                }
            }

            ctx.draw(
                Text(maqam.arabicName).font(.system(size: 20, weight: .bold)).foregroundStyle(p.brass),
                at: CGPoint(x: center.x, y: center.y - 8)
            )
            ctx.draw(
                Text("24-TET").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(p.muted),
                at: CGPoint(x: center.x, y: center.y + 14)
            )
        }
        .frame(width: size, height: size)
    }

    private func ribbonKeyboard(palette p: SayrPalette, maqam: MaqamDefinition) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TECLADO DE QUARTOS DE TOM (0¢ A 1200¢)")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.3)
                .foregroundStyle(p.muted)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 6)], spacing: 6) {
                ForEach(0...24, id: \.self) { step in
                    let q = state.microOctaveBaseQ + state.rootQ + step
                    let inScale = maqam.contains(quarterToneFromRoot: step)
                    let isRoot = step == 0 || step == 24
                    let isMicro = step % 2 != 0
                    let cents = step * 50

                    Button {
                        state.playNote(quarterTone: q)
                    } label: {
                        VStack(spacing: 2) {
                            Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(isRoot ? p.ground : (inScale ? p.ink : p.muted))
                            Text("\(cents)¢")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(isRoot ? p.ground.opacity(0.8) : p.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(isRoot ? p.brass : (inScale ? (isMicro ? p.micro.opacity(0.28) : p.elevated) : p.panel.opacity(0.55)))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(isRoot ? p.brass : (inScale ? (isMicro ? p.micro : p.brass.opacity(0.45)) : p.line), lineWidth: inScale ? 1.3 : 0.7)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
