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

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MÓDULO III · DIAGRAMA POLAR 360°, EDITOR EDO/CENTS & TECLADO 24-TET")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(p.brass)
                    Text("Sayr MicroLab · \(maqam.name) (\(maqam.arabicName)) em \(state.currentRoot.label)")
                        .font(.system(size: 18.5, weight: .semibold, design: arch.headingDesign))
                        .tracking(arch.titleTracking)
                        .foregroundStyle(p.ink)
                }
                Spacer()
                HStack(spacing: 5) {
                    Button {
                        state.useCustomCentsMode.toggle()
                    } label: {
                        Label(state.useCustomCentsMode ? "Editor EDO Ativo" : "Editor EDO/Cents", systemImage: "slider.horizontal.3")
                            .font(.system(size: 10.5, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 7).fill(state.useCustomCentsMode ? p.micro.opacity(0.24) : p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(state.useCustomCentsMode ? p.micro : p.lineStrong, lineWidth: 1))
                            .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)

                    Button("Imp .scl") { state.importScalaPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("Exp .scl") { state.exportScalaPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("Imp .kbm") { state.importKbmPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("Exp .kbm") { state.exportKbmPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("−8ª") { state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Text(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ))
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Button("+8ª") { state.microOctaveBaseQ = min(144, state.microOctaveBaseQ + 24) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }

            GeometryReader { geo in
                let polarH = max(172, min(geo.size.height * (state.useCustomCentsMode ? 0.44 : 0.49), 260))
                VStack(spacing: 10) {
                    HStack(spacing: 16) {
                        polarDiagramView(size: polarH - 16, palette: p, maqam: maqam)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("ESTRUTURA MODAL · \(maqam.ajnas.uppercased())")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.3)
                                .foregroundStyle(p.brass)
                            Text(maqam.character)
                                .font(.system(size: 12))
                                .foregroundStyle(p.ink)
                                .lineLimit(2)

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

                            VStack(alignment: .leading, spacing: 5) {
                                Text("COMPARADOR A/B DE TEMPERAMENTO · DÍADE TÔNICA + GRAU CARACTERÍSTICO")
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
                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(12)
                    .frame(height: polarH)
                    .sayrStageWell(palette: p, arch: arch)

                    if state.useCustomCentsMode {
                        customEdoEditorStrip(palette: p, arch: arch)
                    }

                    sculpturalMicrotonalKeyboard(palette: p, maqam: maqam, arch: arch)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .shadow(color: p.stageShadow, radius: 18, y: 8)
                }
            }
        }
        .padding(16)
    }

    private func customEdoEditorStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text("EDITOR DE ESCALA AO VIVO (EDO / CENTS) · EXPORTÁVEL EM .SCL")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.micro)

                ForEach([19, 24, 31, 53], id: \.self) { edo in
                    let active = state.customEdoDivisions == edo
                    Button {
                        state.applyEdoPreset(edo)
                    } label: {
                        Text("\(edo)-EDO")
                            .font(.system(size: 10, weight: active ? .bold : .medium, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(active ? p.brass : p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? p.brass : p.line, lineWidth: 1))
                            .foregroundStyle(active ? p.ground : p.ink)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Text("A4 \(Int(state.a4Hz))Hz · .kbm \(state.kbmMapping.mapSize) teclas")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(p.muted)
            }

            HStack(spacing: 8) {
                ForEach(state.customCentsTable.indices, id: \.self) { idx in
                    let val = state.customCentsTable[idx]
                    VStack(spacing: 3) {
                        Button {
                            state.playCustomCents(val)
                        } label: {
                            Text("G\(idx + 1)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(p.brass.opacity(0.20)))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)

                        Slider(
                            value: Binding(
                                get: { state.customCentsTable[idx] },
                                set: { state.customCentsTable[idx] = $0 }
                            ),
                            in: 0...1200
                        )
                        .tint(p.micro)

                        Text(String(format: "%.0f¢", val))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.ink)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .sayrCardSurface(palette: p, arch: arch, highlighted: true, showPurfling: true)
    }

    private func sculpturalMicrotonalKeyboard(palette p: SayrPalette, maqam: MaqamDefinition, arch: SayrArchitecture) -> some View {
        GeometryReader { geo in
            let w = max(360, geo.size.width)
            let h = max(130, geo.size.height)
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
                        let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 15), y: center.y + sin(angle) * (radius + 15))
                        let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                        ctx.draw(
                            Text(lbl).font(.system(size: 9.5, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)),
                            at: lblPt
                        )
                    }
                }

                ctx.draw(
                    Text(maqam.arabicName).font(.system(size: 18, weight: .bold)).foregroundStyle(p.brass),
                    at: CGPoint(x: center.x, y: center.y - 7)
                )
                ctx.draw(
                    Text(state.useCustomCentsMode ? "\(state.customEdoDivisions)-EDO" : "24-TET")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted),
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
