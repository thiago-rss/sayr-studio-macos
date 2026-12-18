import Combine
import SwiftUI

private final class MicroLabPortalUI: ObservableObject {
    @Published var focusKeyboard: Bool = false
    @Published var showStaff: Bool = false
    @Published var showDeck: Bool = false
    @Published var isomorphicMode: Bool = false
    @Published var visualLabTab: Int = 0 // 0 = Polar 360°, 1 = Série Harmônica 1–16, 2 = Comparador A/B, 3 = Curva Microtonal
    @Published var activeHarmonic: Int = 0
    @Published var curveCompare24TET: Bool = false
    @Published var pressedKeyQ: Int? = nil

    func pulseKeyPress(_ q: Int) {
        withAnimation(.spring(response: 0.14, dampingFraction: 0.62)) {
            pressedKeyQ = q
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { [weak self] in
            guard let self, self.pressedKeyQ == q else { return }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                self.pressedKeyQ = nil
            }
        }
    }
}

struct MicroLabPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var capsule = SayrCapsuleController()
    @StateObject private var ui = MicroLabPortalUI()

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
        let entity = state.activeEntity

        VStack(alignment: .center, spacing: 10) {
            // Central 4-Selector Floating Command Capsule (Zero redundant stacked header)
            SayrCommandCapsuleBar(
                palette: p,
                architecture: arch,
                segments: [
                    SayrCommandSegment(id: 0, icon: "hexagon", kicker: "Sistema & EDO", value: state.useCustomCentsMode ? "\(state.customEdoDivisions)-EDO" : state.temperament.name),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: "\(entity.mode.label) & Tônica", value: "\(entity.shortName) · \(state.currentRoot.label)"),
                    SayrCommandSegment(id: 2, icon: "doc.text", kicker: "Scala (.scl/.kbm)", value: "A4 \(Int(state.a4Hz))Hz · \(state.kbmMapping.mapSize) teclas"),
                    SayrCommandSegment(id: 3, icon: "waveform", kicker: "Timbre & Som", value: state.droneEnabled ? "Drone Ativo" : state.acousticTimbre.name)
                ],
                controller: capsule
            ) { idx in
                microPopoverContent(index: idx, palette: p)
            }
            .zIndex(50)

            // Separated Smoke & Mirrors Musical Staff
            if ui.showStaff {
                MusicalStaffView(state: state)
                    .zIndex(15)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Open-Air Protagonist Stage (Zero Square Boxes)
            GeometryReader { geo in
                let labH = max(168, min(geo.size.height * (state.useCustomCentsMode ? 0.38 : 0.46), 244))
                VStack(spacing: 10) {
                    if !ui.focusKeyboard {
                        VStack(spacing: 8) {
                            // Floating Lab Switcher Pill
                            HStack(spacing: 8) {
                                HStack(spacing: 2) {
                                    labTabPill("Polar 360°", icon: "circle.dashed", active: ui.visualLabTab == 0, palette: p) { ui.visualLabTab = 0 }
                                    labTabPill("Série Harmônica 1–16", icon: "chart.bar.xaxis", active: ui.visualLabTab == 1, palette: p) { ui.visualLabTab = 1 }
                                    labTabPill("Comparador A/B", icon: "arrow.left.arrow.right", active: ui.visualLabTab == 2, palette: p) { ui.visualLabTab = 2 }
                                    labTabPill("Curva Microtonal", icon: "slider.horizontal.below.rectangle", active: ui.visualLabTab == 3, palette: p) { ui.visualLabTab = 3 }
                                }
                                .padding(2)
                                .sayrSmokeGlass(
                                    palette: p,
                                    cornerRadius: 999,
                                    material: .hudWindow,
                                    tintOpacity: p.isLight ? 0.54 : 0.42,
                                    shadowRadius: 8
                                )

                                Spacer()
                            }

                            // Active Visual Lab Canvas (Open-Air, Zero Box)
                            Group {
                                switch ui.visualLabTab {
                                case 1:
                                    harmonicSeriesLabView(palette: p)
                                case 2:
                                    temperamentComparatorView(palette: p, entity: entity)
                                case 3:
                                    temperamentCurveEditorView(palette: p, entity: entity)
                                default:
                                    polarStructureLabView(height: labH - 36, palette: p, entity: entity)
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        .frame(height: labH)
                        .sayrStageWell(palette: p, arch: arch)
                    }

                    if state.useCustomCentsMode {
                        customEdoEditorStrip(palette: p, arch: arch)
                    }

                    // Floating Stage Clarity + Legend Pill
                    HStack(spacing: 10) {
                        HStack(spacing: 5) {
                            Button("−8ª") { state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24) }
                                .buttonStyle(.plain)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(p.ink)
                            Text(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ))
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)
                            Button("+8ª") { state.microOctaveBaseQ = min(144, state.microOctaveBaseQ + 24) }
                                .buttonStyle(.plain)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(p.ink)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))

                        togglePill(ui.isomorphicMode ? "Isomórfico" : "Piano 24-TET", icon: ui.isomorphicMode ? "hexagon.fill" : "pianokeys", active: ui.isomorphicMode, palette: p) {
                            withAnimation(.easeInOut(duration: 0.16)) { ui.isomorphicMode.toggle() }
                        }
                        togglePill("Foco Teclado", icon: "arrow.up.left.and.arrow.down.right", active: ui.focusKeyboard, palette: p) {
                            withAnimation(.easeInOut(duration: 0.16)) { ui.focusKeyboard.toggle() }
                        }
                        togglePill("Pauta", icon: "music.note", active: ui.showStaff, palette: p) {
                            withAnimation(.easeInOut(duration: 0.16)) { ui.showStaff.toggle() }
                        }

                        Spacer()

                        legendDot("Tônica", color: p.luthier.rootGem, palette: p)
                        legendDot("Escala", color: p.accentBlue, palette: p)
                        legendDot("¼ Tom", color: p.luthier.microGem, palette: p)

                        HStack(spacing: 5) {
                            Text(state.lastPlayedLabel)
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(p.brass)
                            if state.lastPlayedHz > 0 {
                                Text(String(format: "%.1f Hz", state.lastPlayedHz))
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(p.muted)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5.5)
                    .sayrSmokeGlass(
                        palette: p,
                        cornerRadius: 999,
                        material: .hudWindow,
                        tintOpacity: p.isLight ? 0.56 : 0.44,
                        shadowRadius: 10
                    )

                    // Borderless Sculptural 24-TET Concert Keyboard OR Isomorphic Wicki-Hayden Lattice
                    Group {
                        if ui.isomorphicMode {
                            isomorphicWickiHaydenKeyboard(palette: p, entity: entity)
                        } else {
                            sculpturalMicrotonalKeyboard(palette: p, entity: entity)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .shadow(color: p.stageShadow.opacity(0.75), radius: 22, y: 12)
                }
            }
            .zIndex(5)

            // Collapsible Smoke & Mirrors Theory Deck OR Compact Collapsed Pill
            if ui.showDeck {
                StudioWorkbenchView(state: state, instrumentKind: .microlab) {
                    ui.showDeck = false
                }
                .frame(height: 224)
                .zIndex(10)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                StudioWorkbenchCollapsedPill(state: state) { tab in
                    state.activeWorkbenchTab = tab
                    if tab == .earTrainer && state.earQuestion == nil {
                        state.nextEarQuestion()
                    }
                    ui.showDeck = true
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 2)
        .padding(.bottom, 12)
    }

    // MARK: - Visual Lab 0: Open-Air Polar 360° + Active Entity Degrees

    private func polarStructureLabView(height: CGFloat, palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        HStack(spacing: 18) {
            polarDiagramView(size: max(136, height), palette: p, entity: entity)

            VStack(alignment: .leading, spacing: 9) {
                Text("\(entity.mode.label.uppercased()) · \(entity.title.uppercased())")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(p.brass)
                Text(entity.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(p.ink)
                    .lineLimit(2)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(entity.steps24, id: \.self) { step in
                            let q = state.microOctaveBaseQ + state.rootQ + step
                            let isRoot = step == entity.activeRootOffsetQ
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
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(isRoot ? p.luthier.rootGem : (isMicro ? p.luthier.microGem : p.panel.opacity(0.62))))
                                .overlay(Capsule().stroke(isRoot ? p.brass : (isMicro ? p.micro : p.line.opacity(0.55)), lineWidth: 0.9))
                                .foregroundStyle((isRoot || isMicro) ? Color(hex: 0xFFFDF8) : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if entity.mode == .cadence, let cad = entity.cadence {
                    HStack(spacing: 6) {
                        ForEach(Array(cad.steps.enumerated()), id: \.offset) { idx, step in
                            let active = state.activeCadenceStepIndex == idx
                            Button {
                                state.selectCadenceStep(idx, play: true)
                            } label: {
                                Text(step.roman)
                                    .font(.system(size: 10.5, weight: .bold, design: .serif))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(active ? p.brass : p.panel.opacity(0.55)))
                                    .overlay(Capsule().stroke(active ? p.brass : p.line.opacity(0.45), lineWidth: 0.8))
                                    .foregroundStyle(active ? p.ground : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                        Button {
                            state.playActiveCadence()
                        } label: {
                            Label("Progressão", systemImage: "play.fill")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(p.brass.opacity(0.18)))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Visual Lab 1: Interactive Harmonic Series (1–16) (Web Parity)

    private func harmonicSeriesLabView(palette p: SayrPalette) -> some View {
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let f0 = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SÉRIE HARMÔNICA PURA (1–16) · FUNDAMENTAL \(MicrotonalTheory.noteLabel(forQuarterTone: baseQ)) (\(String(format: "%.1f Hz", f0)))")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)
                Spacer()
                Text("Clique em qualquer parcial para ouvir a razão pura vs. 12-TET")
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
            }

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(1...16, id: \.self) { n in
                    let freq = f0 * Double(n)
                    let exactSemis = 12.0 * log2(Double(n))
                    let devCents = (exactSemis - round(exactSemis)) * 100.0
                    let isMicroPartial = abs(devCents) >= 18.0
                    let isSelected = ui.activeHarmonic == n
                    let barFrac = max(0.24, 1.0 - (Double(n - 1) / 18.0) * 0.72)

                    Button {
                        ui.activeHarmonic = n
                        state.audio.playPluck(frequencyHz: freq, velocity: 0.86)
                        state.lastPlayedLabel = "H\(n) (\(n):1)"
                        state.lastPlayedHz = freq
                    } label: {
                        VStack(spacing: 3) {
                            Text(String(format: "%+.0f¢", devCents))
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .foregroundStyle(isMicroPartial ? p.micro : p.muted)

                            RoundedRectangle(cornerRadius: 5)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            isSelected ? p.brass : (isMicroPartial ? p.luthier.microGem : p.accentBlue),
                                            (isSelected ? p.brass : (isMicroPartial ? p.luthier.microGemDark : p.accentBlue)).opacity(0.45)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(isSelected ? p.ink : Color.clear, lineWidth: 1.2)
                                )
                                .frame(height: max(22, 86 * barFrac))

                            Text("\(n)")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(isSelected ? p.brass : p.ink)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Visual Lab 2: Temperament A/B Comparator

    private func temperamentComparatorView(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let targetStep = entity.steps24.first { $0 % 2 != 0 } ?? (entity.steps24.count > 2 ? entity.steps24[2] : 7)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("COMPARADOR A/B DE TEMPERAMENTO · DÍADE TÔNICA + GRAU CARACTERÍSTICO")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)
                Spacer()
            }

            HStack(spacing: 8) {
                ForEach(TemperamentProfile.allCases) { prof in
                    let active = state.temperament == prof
                    let offset = prof.centsOffset(forRelativeQ: targetStep)
                    Button {
                        state.selectTemperament(prof)
                        state.playNote(quarterTone: baseQ, velocity: 0.78, recordToMotif: false)
                        state.playNote(quarterTone: baseQ + targetStep, velocity: 0.88, recordToMotif: false)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(prof.name)
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(active ? p.ground : p.ink)
                            Text(String(format: "Desvio: %+.1f¢", offset))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(active ? p.ground.opacity(0.85) : p.micro)
                            Text("Clique para ouvir díade")
                                .font(.system(size: 9))
                                .foregroundStyle(active ? p.ground.opacity(0.75) : p.muted)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(active ? p.brass : p.panel.opacity(0.55)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? p.brass : p.line.opacity(0.45), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Visual Lab 3: Interactive Visual Temperament Curve Editor (v20.0) — Cents, Holdrian Komas & Beat Hz

    private func temperamentCurveEditorView(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
        let degreeCount = min(7, max(state.customCentsTable.count, entity.steps24.count))

        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text("CURVA DE ENTONAÇÃO · CENTS / KOMAS HOLDRIANOS (¢/22.64) / BATIMENTOS HZ")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.micro)
                Spacer()
                Button(ui.curveCompare24TET ? "A/B: 24-TET" : "A/B: Curva Custom") {
                    ui.curveCompare24TET.toggle()
                }
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(ui.curveCompare24TET ? p.accentBlue.opacity(0.22) : p.micro.opacity(0.22)))
                .foregroundStyle(ui.curveCompare24TET ? p.accentBlue : p.micro)
                .buttonStyle(.plain)

                ForEach([("Al-Farabi", "al_farabi"), ("Safi", "safi_al_din"), ("53-TET", "istanbul53"), ("Just 5-L", "just5")], id: \.1) { preset in
                    Button(preset.0) {
                        state.applyHistoricalTemperamentPreset(preset.1)
                        state.useCustomCentsMode = true
                        ui.curveCompare24TET = false
                    }
                    .font(.system(size: 8.5, weight: .semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                    .foregroundStyle(p.ink)
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 7) {
                ForEach(0..<degreeCount, id: \.self) { idx in
                    let stepQ = idx < entity.steps24.count ? entity.steps24[idx] : idx * 4
                    let ref24Cents = Double(stepQ * 50)
                    let currentCents = idx < state.customCentsTable.count ? state.customCentsTable[idx] : ref24Cents
                    let deltaCents = currentCents - ref24Cents
                    let komas = deltaCents / 22.6415
                    let hzRef = rootHz * pow(2.0, ref24Cents / 1200.0)
                    let hzCur = rootHz * pow(2.0, currentCents / 1200.0)
                    let beatHz = abs(hzCur - hzRef)
                    let activeCents = ui.curveCompare24TET ? ref24Cents : currentCents

                    VStack(spacing: 3) {
                        Button {
                            state.audio.playPluck(frequencyHz: rootHz, velocity: 0.62)
                            state.playCustomCents(activeCents)
                        } label: {
                            Text("G\(idx + 1) · \(MicrotonalTheory.pitchClassLabel(forQuarterTone: baseQ + stepQ))")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(abs(deltaCents) > 1.5 ? p.micro.opacity(0.22) : p.brass.opacity(0.18)))
                                .foregroundStyle(abs(deltaCents) > 1.5 ? p.micro : p.brass)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Ouvir grau \(idx + 1) com \(Int(round(activeCents))) cents")

                        Slider(
                            value: Binding(
                                get: { idx < state.customCentsTable.count ? (state.customCentsTable[idx] - ref24Cents) : 0.0 },
                                set: { newDelta in
                                    if state.customCentsTable.count <= idx {
                                        state.customCentsTable = (0..<degreeCount).map { i in
                                            Double((i < entity.steps24.count ? entity.steps24[i] : i * 4) * 50)
                                        }
                                    }
                                    state.customCentsTable[idx] = max(0, min(1200, ref24Cents + newDelta))
                                    state.useCustomCentsMode = true
                                }
                            ),
                            in: -55...55
                        )
                        .tint(p.micro)

                        Text(String(format: "%.0f¢ (%+.0f¢)", currentCents, deltaCents))
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ink)
                        Text(String(format: "%+.1fK · %.1fHz", komas, beatHz))
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    .padding(6)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(abs(deltaCents) > 1.5 ? p.micro.opacity(0.45) : p.ink.opacity(0.08), lineWidth: 0.8))
                }
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - 4 Floating Popovers (5-Entity Parity, Contemporary Portuguese)

    @ViewBuilder
    private func microPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Sistema & EDO
            HStack(spacing: 14) {
                SayrPopoverField("Perfil de Temperamento", palette: p) {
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
                SayrPopoverField("Divisão de Oitava (EDO)", palette: p) {
                    Picker("EDO", selection: Binding(
                        get: { state.customEdoDivisions },
                        set: { state.applyEdoPreset($0) }
                    )) {
                        Text("19-EDO").tag(19)
                        Text("24-TET (Padrão)").tag(24)
                        Text("31-EDO").tag(31)
                        Text("53-EDO").tag(53)
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Editor de Cents ao Vivo", isOn: $state.useCustomCentsMode)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    Toggle("MIDI MPE (±48st)", isOn: Binding(
                        get: { state.midiMpeEnabled },
                        set: {
                            state.midiMpeEnabled = $0
                            state.midi.mpeEnabled = $0
                            state.whisper($0 ? "MIDI MPE ativo (±48st + Aftertouch + CC74)" : "MIDI padrão (±2st)")
                        }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    Toggle("MIDI Out Virtual (14-bit)", isOn: Binding(
                        get: { state.midiVirtualOutEnabled },
                        set: {
                            state.midiVirtualOutEnabled = $0
                            state.midi.virtualOutEnabled = $0
                            state.whisper($0 ? "Porta 'Sayr Studio Virtual Out' ativa para DAWs" : "MIDI Out Virtual desativado")
                        }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }
                .padding(.top, 6)
            }
        case 1: // Catálogo de Entidades (5 modos) & Tônica
            SayrEntityCatalogBrowser(
                state: state,
                showModulation: false,
                showRootControls: true,
                onSelect: { capsule.close() }
            )
        case 2: // Scala (.scl / .kbm)
            HStack(spacing: 10) {
                Button("Importar .scl") { capsule.close(); state.importScalaPanel() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Exportar .scl") { capsule.close(); state.exportScalaPanel() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Importar .kbm") { capsule.close(); state.importKbmPanel() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Exportar .kbm") { capsule.close(); state.exportKbmPanel() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Exportar .tun") { capsule.close(); state.exportTunPanel() }
                    .buttonStyle(.borderedProminent)
                    .tint(p.brass)
                    .controlSize(.small)
                Spacer()
                HStack(spacing: 6) {
                    Text("A4 \(Int(state.a4Hz)) Hz")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.ink)
                    Slider(value: $state.a4Hz, in: 415...446, step: 1)
                        .frame(width: 115)
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                }
            }
        default: // Timbre & Som
            HStack(spacing: 14) {
                Toggle("Drone 3:2", isOn: Binding(
                    get: { state.droneEnabled },
                    set: { _ in state.toggleDrone() }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                SayrPopoverField("Timbre Acústico", palette: p) {
                    Picker("Timbre", selection: Binding(
                        get: { state.acousticTimbre },
                        set: { state.acousticTimbre = $0; state.syncAcousticModel() }
                    )) {
                        ForEach(AcousticTimbre.allCases) { t in
                            Text(t.name).tag(t)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }

                SayrPopoverField("Palheta (\(Int(state.rishaPosition * 100))%)", palette: p) {
                    Slider(value: $state.rishaPosition, in: 0.1...0.9)
                        .onChange(of: state.rishaPosition) { _, _ in state.syncAcousticModel() }
                }

                SayrPopoverField("Sala (\(Int(state.roomAmbience * 100))%)", palette: p) {
                    Slider(value: $state.roomAmbience, in: 0.0...0.85)
                        .onChange(of: state.roomAmbience) { _, _ in state.syncAcousticModel() }
                }
            }
        }
    }

    // MARK: - Helpers & Sculptural Borderless 24-TET Keyboard

    private func togglePill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(active ? p.brass.opacity(0.22) : p.panel.opacity(p.isLight ? 0.56 : 0.42)))
                .overlay(Capsule().stroke(active ? p.brass.opacity(0.75) : p.line.opacity(0.45), lineWidth: 0.8))
                .foregroundStyle(active ? p.brass : p.ink)
        }
        .buttonStyle(.plain)
    }

    private func labTabPill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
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

    private func legendDot(_ label: String, color: Color, palette p: SayrPalette) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(p.muted)
        }
    }

    private func customEdoEditorStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text("EDITOR DE ESCALA AO VIVO (EDO / CENTS) · EXPORTÁVEL EM .SCL")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(p.micro)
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
        .sayrCardSurface(palette: p, arch: arch, highlighted: true, showPurfling: false)
    }

    /// Teclado Isomórfico Microtonal (grade Wicki-Hayden 24-TET: +2q/+1q horizontal, +10q vertical)
    private func isomorphicWickiHaydenKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rows = 5
        let cols = 12
        return VStack(spacing: 5) {
            ForEach((0..<rows).reversed(), id: \.self) { row in
                let stagger: CGFloat = (row % 2 == 1) ? 18 : 0
                HStack(spacing: 5) {
                    ForEach(0..<cols, id: \.self) { col in
                        let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                        let q = state.microOctaveBaseQ + stepOffset
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == entity.activeRootOffsetQ
                        let isMicro = rel % 2 != 0
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel

                        Button {
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 1.5) {
                                Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                    .font(.system(size: 10.5, weight: isRoot || inScale || isLastPlayed ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(isRoot || isMicro ? Color(hex: 0xFFFDF8) : (inScale ? p.ink : p.muted.opacity(0.65)))
                                Text(isMicro ? "½" : "\(rel * 50)¢")
                                    .font(.system(size: 7.5, design: .monospaced))
                                    .foregroundStyle(isRoot || isMicro ? Color(hex: 0xFFFDF8).opacity(0.84) : p.muted.opacity(0.68))
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(
                                            isRoot ? p.luthier.rootGem
                                            : (inScale && isMicro ? p.luthier.microGem
                                               : (inScale ? p.accentBlue.opacity(p.isLight ? 0.22 : 0.28)
                                                  : p.panel.opacity(p.isLight ? 0.55 : 0.34)))
                                        )
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(isRoot || inScale ? 0.16 : 0.05), Color.clear],
                                                startPoint: .top,
                                                endPoint: .center
                                            )
                                        )
                                    if isLastPlayed {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(p.brass.opacity(0.28))
                                    }
                                }
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        isLastPlayed ? p.brass : (isRoot ? p.brass : (inScale ? (isMicro ? p.luthier.sadaf : p.accentBlue.opacity(0.65)) : p.line.opacity(0.32))),
                                        lineWidth: isLastPlayed ? 2.1 : (isRoot ? 1.8 : (inScale ? 1.1 : 0.6))
                                    )
                            )
                            .shadow(color: isLastPlayed ? p.brass.opacity(0.42) : Color.clear, radius: 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.leading, stagger)
                .padding(.trailing, 18 - stagger)
            }

            HStack(spacing: 12) {
                Text("GRADE ISOMÓRFICA WICKI-HAYDEN 24-TET")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass.opacity(0.85))
                Text("→ +2q (Semitom) · ↗ +1q (¼ Tom) · ↑ +10q (4ª Justa)")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
    }

    /// Fase 4D: Teclado 24-TET em Matéria dos Sonhos (seda-alabastro translúcida, obsidiana lapidada, cristais ½-tom e depressão física por mola)
    private func sculpturalMicrotonalKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rmsEnergy = min(1.0, Double(state.dspRmsLevel) * 2.2)
        return VStack(spacing: 0) {
            // Liquid-Obsidian & Spun-Brass Dream Keybed Rail with Luminous Harmonic Filament
            ZStack(alignment: .bottom) {
                UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [p.luthier.ebonyLight, p.luthier.ebony, p.luthier.ebonyDark],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(alignment: .top) {
                        LinearGradient(
                            colors: [p.brass.opacity(0.25), p.luthier.sadaf.opacity(0.80), p.brass.opacity(0.65), p.accentBlue.opacity(0.35)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(height: 1.3)
                    }
                // Luminous crimson-gold energy filament reacting to audio RMS
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [p.luthier.rootGemDark, p.luthier.rootGem, p.brass.opacity(0.85), p.luthier.rootGemDark],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 3.0)
                    .shadow(color: p.brass.opacity(0.35 + rmsEnergy * 0.45), radius: 5, y: 1)
            }
            .frame(height: 13)

            GeometryReader { geo in
                let w = max(360, geo.size.width)
                let h = max(120, geo.size.height)
                let whiteCount = CGFloat(whiteOffsets.count)
                let keyW = w / whiteCount
                let blackW = keyW * 0.56
                let blackH = h * 0.58
                let microW = keyW * 0.34
                let microH = h * 0.36

                ZStack(alignment: .topLeading) {
                    // Translucent Alabaster-Silk Natural Keys with spring depression & celestial degree orbs
                    HStack(spacing: 2) {
                        ForEach(whiteOffsets, id: \.self) { off in
                            let q = state.microOctaveBaseQ + off
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            let inScale = entity.contains(quarterToneFromRoot: rel)
                            let isRoot = rel == entity.activeRootOffsetQ
                            let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                            let isPressed = ui.pressedKeyQ == q

                            Button {
                                ui.pulseKeyPress(q)
                                state.playNote(quarterTone: q)
                            } label: {
                                VStack(spacing: 4) {
                                    Spacer()
                                    if inScale {
                                        ZStack {
                                            Circle()
                                                .fill((isRoot ? p.luthier.rootGem : p.accentBlue).opacity(isLastPlayed ? 0.42 : 0.24))
                                                .frame(width: isRoot ? 19 : 14, height: isRoot ? 19 : 14)
                                            Circle()
                                                .fill(
                                                    RadialGradient(
                                                        colors: [Color.white.opacity(0.75), isRoot ? p.luthier.rootGem : p.accentBlue, isRoot ? p.luthier.rootGemDark : p.accentBlue.opacity(0.80)],
                                                        center: .topLeading,
                                                        startRadius: 0.4,
                                                        endRadius: 8
                                                    )
                                                )
                                                .frame(width: isRoot ? 12 : 8.5, height: isRoot ? 12 : 8.5)
                                        }
                                    }
                                    Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                        .font(.system(size: 10.5, weight: isRoot || isLastPlayed ? .heavy : .bold))
                                        .foregroundStyle(isLastPlayed ? p.luthier.rootGemDark : Color(hex: 0x261E16))
                                        .padding(.bottom, isPressed ? 9 : 12)
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(
                                    ZStack(alignment: .bottom) {
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color(hex: 0xEAE4DA), Color(hex: 0xFCF9F4), Color(hex: 0xF3ECE1), Color(hex: 0xE2D6C5)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                        // Subtle opalescent silk sheen across key face
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.32), Color.clear, p.brass.opacity(inScale ? 0.08 : 0.02)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                        // Top cast shadow under the luminous rail
                                        VStack {
                                            LinearGradient(
                                                colors: [Color.black.opacity(isPressed ? 0.32 : 0.22), Color.clear],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                            .frame(height: 11)
                                            Spacer()
                                        }
                                        // Sculpted alabaster-glass front lip bevel (compresses on press)
                                        UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 0)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.68), Color(hex: 0xC8B9A3), Color(hex: 0xA8967D)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .frame(height: isPressed ? 3.0 : (isLastPlayed ? 5.0 : 8.0))
                                        if isLastPlayed || isPressed {
                                            UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                                .fill(LinearGradient(colors: [p.brass.opacity(isPressed ? 0.44 : 0.30), p.brass.opacity(0.10)], startPoint: .top, endPoint: .bottom))
                                        }
                                    }
                                )
                                .overlay(
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                        .stroke(isLastPlayed || isPressed ? p.brass : (isRoot ? p.luthier.rootGem : Color.black.opacity(0.20)), lineWidth: isLastPlayed || isPressed ? 2.2 : (isRoot ? 2.0 : 0.7))
                                )
                                .scaleEffect(y: isPressed ? 0.985 : 1.0, anchor: .top)
                                .offset(y: isPressed ? 2.8 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Faceted Obsidian-Glass Black Keys with opalescent top plane & physical spring depression
                    ForEach(blackKeys, id: \.q) { bk in
                        let q = state.microOctaveBaseQ + bk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == entity.activeRootOffsetQ
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyQ == q

                        Button {
                            ui.pulseKeyPress(q)
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack {
                                Spacer()
                                if inScale {
                                    Circle()
                                        .fill(
                                            RadialGradient(
                                                colors: [Color.white.opacity(0.75), isRoot ? p.luthier.rootGem : p.luthier.sadaf],
                                                center: .topLeading,
                                                startRadius: 0.4,
                                                endRadius: 6
                                            )
                                        )
                                        .frame(width: isRoot ? 9.5 : 7.8, height: isRoot ? 9.5 : 7.8)
                                        .shadow(color: (isRoot ? p.luthier.rootGem : p.luthier.sadaf).opacity(0.65), radius: 3.5)
                                        .padding(.bottom, 10)
                                }
                            }
                            .frame(width: blackW, height: blackH)
                            .background(
                                ZStack(alignment: .top) {
                                    // Outer obsidian-glass body
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                        .fill(LinearGradient(colors: [Color(hex: 0x26222B), p.luthier.ebonyDark, Color(hex: 0x070609)], startPoint: .top, endPoint: .bottom))
                                    // Inner carved opalescent prism facet
                                    UnevenRoundedRectangle(topLeadingRadius: 1.5, bottomLeadingRadius: 5, bottomTrailingRadius: 5, topTrailingRadius: 1.5)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.22), p.luthier.ebonyLight.opacity(0.92), p.luthier.ebony],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .padding(.horizontal, 3.2)
                                        .padding(.top, 2)
                                        .padding(.bottom, isPressed ? 7 : 10)
                                    if isLastPlayed || isPressed {
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                            .fill(p.brass.opacity(isPressed ? 0.42 : 0.30))
                                    }
                                }
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                    .stroke(isLastPlayed || isPressed ? p.brass : (isRoot ? p.luthier.rosetteRing : Color.white.opacity(0.20)), lineWidth: isLastPlayed || isPressed ? 2.0 : (isRoot ? 1.8 : 0.7))
                            )
                            .shadow(color: isLastPlayed || isPressed ? p.brass.opacity(0.55) : .black.opacity(0.56), radius: isPressed ? 2.5 : 6, x: isPressed ? 0.6 : 1.5, y: isPressed ? 2.0 : 5.2)
                            .scaleEffect(y: isPressed ? 0.975 : 1.0, anchor: .top)
                        }
                        .buttonStyle(.plain)
                        .offset(x: bk.pos * keyW, y: isPressed ? 2.4 : 0)
                    }

                    // Luminous Opalescent Crystal Quarter-Tone (½) Keys with internal caustic glow
                    ForEach(quarterKeys, id: \.q) { mk in
                        let q = state.microOctaveBaseQ + mk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyQ == q

                        Button {
                            ui.pulseKeyPress(q)
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack {
                                Spacer()
                                Text("½")
                                    .font(.system(size: 8.5, weight: .heavy))
                                    .foregroundStyle(Color(hex: 0xFFFDF8))
                                    .padding(.bottom, 4)
                            }
                            .frame(width: microW, height: microH)
                            .background(
                                ZStack(alignment: .top) {
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 2)
                                        .fill(
                                            LinearGradient(
                                                colors: isLastPlayed || isPressed
                                                    ? [Color(hex: 0xFFF6D6), p.brass, p.brass.opacity(0.82)]
                                                    : (inScale
                                                        ? [p.luthier.microGem, p.luthier.microGemDark]
                                                        : [p.luthier.ebonyLight.opacity(0.90), p.luthier.ebonyDark.opacity(0.95)]),
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                    // Top crystal refraction facet
                                    UnevenRoundedRectangle(topLeadingRadius: 1.5, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 1.5)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(inScale || isLastPlayed || isPressed ? 0.44 : 0.16), Color.clear],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .padding(.horizontal, 2)
                                        .padding(.top, 1.5)
                                        .padding(.bottom, isPressed ? 7 : 10)
                                }
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 2)
                                    .stroke(isLastPlayed || isPressed ? Color(hex: 0xFFFDF8) : (inScale ? p.luthier.sadaf : p.micro.opacity(0.48)), lineWidth: isLastPlayed || isPressed ? 1.7 : (inScale ? 1.25 : 0.7))
                            )
                            .shadow(color: isLastPlayed || isPressed ? p.brass.opacity(0.65) : (inScale ? p.luthier.microGem.opacity(0.35) : .black.opacity(0.42)), radius: isPressed ? 2.0 : 4.2, x: 0.8, y: isPressed ? 1.2 : 2.8)
                            .scaleEffect(y: isPressed ? 0.96 : 1.0, anchor: .top)
                        }
                        .buttonStyle(.plain)
                        .offset(x: mk.pos * keyW, y: isPressed ? 2.2 : 0)
                    }
                }
            }
        }
    }

    private func polarDiagramView(size: CGFloat, palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let pulse = state.droneEnabled ? CGFloat(1.0 + 0.025 * sin(now * 2.4)) : 1.0
            Canvas { ctx, sz in
                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                let radius = min(sz.width, sz.height) * 0.40 * pulse

                // Ambient compass aura
                ctx.fill(
                    Path(ellipseIn: CGRect(x: center.x - radius * 1.18, y: center.y - radius * 1.18, width: radius * 2.36, height: radius * 2.36)),
                    with: .radialGradient(
                        Gradient(colors: [p.brass.opacity(0.14), p.stageSpot.opacity(0.12), Color.clear]),
                        center: center,
                        startRadius: radius * 0.12,
                        endRadius: radius * 1.18
                    )
                )

                // Subtle cardinal crosshairs
                var cross = Path()
                cross.move(to: CGPoint(x: center.x - radius * 0.92, y: center.y))
                cross.addLine(to: CGPoint(x: center.x + radius * 0.92, y: center.y))
                cross.move(to: CGPoint(x: center.x, y: center.y - radius * 0.92))
                cross.addLine(to: CGPoint(x: center.x, y: center.y + radius * 0.92))
                ctx.stroke(cross, with: .color(p.line.opacity(0.24)), style: StrokeStyle(lineWidth: 0.7, dash: [3, 4]))

                let outer = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                ctx.stroke(outer, with: .color(p.brass.opacity(0.68)), style: StrokeStyle(lineWidth: 1.4, dash: [4, 4]))

                let innerR = radius * 0.65
                let inner = Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
                ctx.stroke(inner, with: .color(p.micro.opacity(0.34)), lineWidth: 1)

                // 24-TET perimeter graduation ticks (12-TET major vs 24-TET minor)
                for tick in 0..<24 {
                    let a = -Double.pi / 2.0 + (Double(tick) / 24.0) * 2.0 * Double.pi
                    let isSemi = (tick % 2 == 0)
                    let r0 = radius + (isSemi ? 2.0 : 3.5)
                    let r1 = radius + (isSemi ? 7.5 : 5.5)
                    var tp = Path()
                    tp.move(to: CGPoint(x: center.x + cos(a) * r0, y: center.y + sin(a) * r0))
                    tp.addLine(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
                    ctx.stroke(tp, with: .color((isSemi ? p.brass : p.micro).opacity(isSemi ? 0.52 : 0.30)), lineWidth: isSemi ? 1.1 : 0.7)
                }

                var poly = Path()
                for (idx, step) in entity.steps24.enumerated() {
                    let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                    let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
                }
                poly.closeSubpath()
                ctx.fill(poly, with: .color(p.brass.opacity(0.15)))
                ctx.stroke(poly, with: .color(p.brass.opacity(0.88)), lineWidth: 1.7)

                for step in 0..<24 {
                    let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                    let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    let inScale = entity.contains(quarterToneFromRoot: step)
                    let isRoot = step == entity.activeRootOffsetQ
                    let isMicro = step % 2 != 0
                    let pcLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                    let isPlaying = state.lastPlayedHz > 0 && state.lastPlayedLabel.hasPrefix(pcLbl)
                    let r: CGFloat = isRoot ? 8.2 : (inScale ? 6.0 : 2.6)
                    if isPlaying && inScale {
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: pt.x - 13, y: pt.y - 13, width: 26, height: 26)),
                            with: .radialGradient(Gradient(colors: [p.brass.opacity(0.45), Color.clear]), center: pt, startRadius: 2, endRadius: 13)
                        )
                    }
                    let dot = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                    ctx.fill(dot, with: .color(isRoot ? p.luthier.rootGem : (inScale ? (isMicro ? p.luthier.microGem : p.ink) : p.muted.opacity(0.28))))
                    if isRoot || isPlaying {
                        ctx.stroke(dot, with: .color(p.brass), lineWidth: 1.4)
                    }

                    if inScale {
                        let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 17), y: center.y + sin(angle) * (radius + 17))
                        ctx.draw(
                            Text(pcLbl).font(.system(size: 9.5, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)),
                            at: lblPt
                        )
                    }
                }

                ctx.draw(
                    Text(entity.shortName).font(.system(size: 13.5, weight: .bold, design: .serif)).foregroundStyle(p.brass),
                    at: CGPoint(x: center.x, y: center.y - 7)
                )
                ctx.draw(
                    Text(state.useCustomCentsMode ? "\(state.customEdoDivisions)-EDO" : "24-TET")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted),
                    at: CGPoint(x: center.x, y: center.y + 12)
                )
            }
            .drawingGroup()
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
