import SwiftUI

struct MicroLabPortalView: View {
    @ObservedObject var state: StudioState

    private let whiteOffsets: [Int] = [0, 4, 8, 10, 14, 18, 22, 24, 28, 32, 34, 38, 42, 46, 48]
    private let blackKeys: [(q: Int, pos: CGFloat)] = [
        (2, 0.70), (6, 1.70), (12, 3.70), (16, 4.70), (20, 5.70),
        (26, 7.70), (30, 8.70), (36, 10.70), (40, 11.70), (44, 12.70)
    ]
    private let quarterKeys: [(q: Int, pos: CGFloat)] = [
        (1, 0.36), (3, 1.02), (5, 1.36), (7, 2.02), (9, 2.68),
        (11, 3.36), (13, 4.02), (15, 4.36), (17, 5.02), (19, 5.36), (21, 6.02), (23, 6.68),
        (25, 7.36), (27, 8.02), (29, 8.36), (31, 9.02), (33, 9.68),
        (35, 10.36), (37, 11.02), (39, 11.36), (41, 12.02), (43, 12.36), (45, 13.02), (47, 13.68)
    ]

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let maqam = state.currentMaqam

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MÓDULO III · DIAGRAMA POLAR 360° & TECLADO 24-TET")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(p.brass)
                    Text("Sayr MicroLab · \(maqam.name) (\(maqam.arabicName)) em \(state.currentRoot.label)")
                        .font(.system(size: 19, weight: .semibold, design: .serif))
                        .tracking(arch.titleTracking)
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
                    Text("Base: \(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ))")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Button("+8ª") { state.microOctaveBaseQ = min(144, state.microOctaveBaseQ + 24) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }

            GeometryReader { geo in
                let polarH = max(170, min(geo.size.height * 0.48, 265))
                VStack(spacing: 14) {
                    HStack(spacing: 18) {
                        polarDiagramView(size: polarH, palette: p, maqam: maqam)
                        VStack(alignment: .leading, spacing: 9) {
                            Text("ESTRUTURA MODAL · \(maqam.ajnas.uppercased())")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.3)
                                .foregroundStyle(p.brass)
                            Text(maqam.character)
                                .font(.system(size: 12.5))
                                .foregroundStyle(p.ink)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(maqam.steps24, id: \.self) { step in
                                        let q = state.microOctaveBaseQ + state.rootQ + step
                                        let isRoot = step == 0
                                        let isMicro = step % 2 != 0
                                        let adjCents = Double(step * 50) + state.temperament.centsOffset(forRelativeQ: step)
                                        Button {
                                            state.playNote(quarterTone: q)
                                        } label: {
                                            VStack(spacing: 2) {
                                                Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                                    .font(.system(size: 12, weight: .bold))
                                                Text(String(format: "%.0f¢", adjCents))
                                                    .font(.system(size: 9, design: .monospaced))
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(RoundedRectangle(cornerRadius: arch.cardRadius * 0.65).fill(isRoot ? p.luthier.rootGem : (isMicro ? p.luthier.microGem : p.elevated)))
                                            .overlay(RoundedRectangle(cornerRadius: arch.cardRadius * 0.65).stroke(isRoot ? p.brass : (isMicro ? p.micro : p.line), lineWidth: 1))
                                            .foregroundStyle((isRoot || isMicro) ? Color(hex: 0xFFFDF8) : p.ink)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            // A/B Temperament Comparator & Dyad Audition
                            VStack(alignment: .leading, spacing: 6) {
                                Text("COMPARADOR A/B DE TEMPERAMENTO (OUVIR DÍADE TÔNICA + GRAU CARACTERÍSTICO)")
                                    .font(.system(size: 9, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(p.muted)

                                HStack(spacing: 6) {
                                    ForEach(TemperamentProfile.allCases) { prof in
                                        let active = state.temperament == prof
                                        Button {
                                            state.selectTemperament(prof)
                                            let baseQ = state.microOctaveBaseQ + state.rootQ
                                            let targetStep = maqam.steps24.first { $0 % 2 != 0 } ?? (maqam.steps24.count > 2 ? maqam.steps24[2] : 7)
                                            state.playNote(quarterTone: baseQ, velocity: 0.78, recordToMotif: false)
                                            state.playNote(quarterTone: baseQ + targetStep, velocity: 0.88, recordToMotif: false)
                                        } label: {
                                            Text(prof.name)
                                                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 5)
                                                .background(RoundedRectangle(cornerRadius: 7).fill(active ? p.micro : p.elevated))
                                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? p.micro : p.line, lineWidth: 1))
                                                .foregroundStyle(active ? Color(hex: 0xFFFDF8) : p.ink)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.top, 2)
                            Spacer()
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: polarH)

                    sculpturalMicrotonalKeyboard(palette: p, maqam: maqam, arch: arch)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .shadow(color: p.stageShadow, radius: 18, y: 8)
                }
            }
        }
        .padding(16)
    }

    private func sculpturalMicrotonalKeyboard(palette p: SayrPalette, maqam: MaqamDefinition, arch: SayrArchitecture) -> some View {
        GeometryReader { geo in
            let w = max(360, geo.size.width)
            let h = max(140, geo.size.height)
            let whiteCount = CGFloat(whiteOffsets.count)
            let keyW = w / whiteCount
            let blackW = keyW * 0.56
            let blackH = h * 0.58
            let microW = keyW * 0.34
            let microH = h * 0.36

            ZStack(alignment: .topLeading) {
                HStack(spacing: 1) {
                    ForEach(whiteOffsets, id: \.self) { off in
                        let q = state.microOctaveBaseQ + off
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = maqam.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == 0

                        Button {
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack {
                                Spacer()
                                if inScale {
                                    Circle()
                                        .fill(isRoot ? p.luthier.rootGem : p.accentBlue)
                                        .frame(width: isRoot ? 11 : 8, height: isRoot ? 11 : 8)
                                }
                                Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(Color(hex: 0x261E16))
                                    .padding(.bottom, 8)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(
                                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 8, bottomTrailingRadius: 8, topTrailingRadius: 3)
                                    .fill(LinearGradient(colors: [Color(hex: 0xF7F2E8), Color(hex: 0xDFD6C5)], startPoint: .top, endPoint: .bottom))
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 8, bottomTrailingRadius: 8, topTrailingRadius: 3)
                                    .stroke(isRoot ? p.luthier.rootGem : Color.black.opacity(0.28), lineWidth: isRoot ? 2.2 : 0.8)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                ForEach(blackKeys, id: \.q) { bk in
                    let q = state.microOctaveBaseQ + bk.q
                    let rel = ((q - state.rootQ) % 24 + 24) % 24
                    let inScale = maqam.contains(quarterToneFromRoot: rel)
                    let isRoot = rel == 0

                    Button {
                        state.playNote(quarterTone: q)
                    } label: {
                        VStack {
                            Spacer()
                            if inScale {
                                Circle()
                                    .fill(isRoot ? p.luthier.rootGem : p.luthier.sadaf)
                                    .frame(width: 7.5, height: 7.5)
                                    .padding(.bottom, 6)
                            }
                        }
                        .frame(width: blackW, height: blackH)
                        .background(
                            UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 2)
                                .fill(LinearGradient(colors: [p.luthier.ebonyLight, p.luthier.ebonyDark], startPoint: .top, endPoint: .bottom))
                        )
                        .overlay(
                            UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 2)
                                .stroke(isRoot ? p.luthier.rosetteRing : Color.white.opacity(0.14), lineWidth: isRoot ? 1.8 : 0.8)
                        )
                        .shadow(color: .black.opacity(0.42), radius: 4, y: 3)
                    }
                    .buttonStyle(.plain)
                    .offset(x: bk.pos * keyW, y: 0)
                }

                ForEach(quarterKeys, id: \.q) { mk in
                    let q = state.microOctaveBaseQ + mk.q
                    let rel = ((q - state.rootQ) % 24 + 24) % 24
                    let inScale = maqam.contains(quarterToneFromRoot: rel)

                    Button {
                        state.playNote(quarterTone: q)
                    } label: {
                        VStack {
                            Spacer()
                            Text("½")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(Color(hex: 0xFFFDF8))
                                .padding(.bottom, 3)
                        }
                        .frame(width: microW, height: microH)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(inScale ? p.luthier.microGem : p.luthier.ebony.opacity(0.86))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(inScale ? p.luthier.sadaf : p.micro.opacity(0.45), lineWidth: inScale ? 1.4 : 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                    .offset(x: mk.pos * keyW, y: 0)
                }
            }
            .padding(6)
            .background(RoundedRectangle(cornerRadius: arch.cardRadius).fill(p.luthier.ebonyDark))
            .overlay(RoundedRectangle(cornerRadius: arch.cardRadius).stroke(p.luthier.rosetteRing.opacity(0.55), lineWidth: 1.2))
        }
    }

    private func polarDiagramView(size: CGFloat, palette p: SayrPalette, maqam: MaqamDefinition) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let pulse = state.droneEnabled ? CGFloat(1.0 + 0.025 * sin(now * 2.4)) : 1.0
            Canvas { ctx, sz in
                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                let radius = min(sz.width, sz.height) * 0.40 * pulse

                let outer = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                ctx.stroke(outer, with: .color(p.brass.opacity(0.62)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

                let innerR = radius * 0.65
                let inner = Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
                ctx.stroke(inner, with: .color(p.micro.opacity(0.36)), lineWidth: 1)

                var poly = Path()
                for (idx, step) in maqam.steps24.enumerated() {
                    let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                    let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
                }
                poly.closeSubpath()
                ctx.fill(poly, with: .color(p.brass.opacity(0.15)))
                ctx.stroke(poly, with: .color(p.brass.opacity(0.85)), lineWidth: 1.8)

                for step in 0..<24 {
                    let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                    let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    let inScale = maqam.contains(quarterToneFromRoot: step)
                    let isRoot = step == 0
                    let isMicro = step % 2 != 0
                    let r: CGFloat = isRoot ? 8.0 : (inScale ? 6.0 : 2.8)
                    let dot = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                    ctx.fill(dot, with: .color(isRoot ? p.luthier.rootGem : (inScale ? (isMicro ? p.luthier.microGem : p.ink) : p.muted.opacity(0.3))))

                    if inScale {
                        let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 16), y: center.y + sin(angle) * (radius + 16))
                        let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                        ctx.draw(
                            Text(lbl).font(.system(size: 9.5, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)),
                            at: lblPt
                        )
                    }
                }

                ctx.draw(
                    Text(maqam.arabicName).font(.system(size: 19, weight: .bold)).foregroundStyle(p.brass),
                    at: CGPoint(x: center.x, y: center.y - 7)
                )
                ctx.draw(
                    Text("24-TET").font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundStyle(p.muted),
                    at: CGPoint(x: center.x, y: center.y + 13)
                )
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { val in
                        let center = CGPoint(x: size / 2, y: size / 2)
                        let dx = val.location.x - center.x
                        let dy = val.location.y - center.y
                        guard hypot(dx, dy) > size * 0.14 else { return }
                        var angle = atan2(dy, dx) + Double.pi / 2.0
                        if angle < 0 { angle += 2.0 * Double.pi }
                        let step = Int(round((angle / (2.0 * Double.pi)) * 24.0)) % 24
                        state.playNote(quarterTone: state.microOctaveBaseQ + state.rootQ + step)
                    }
            )
        }
    }
}
