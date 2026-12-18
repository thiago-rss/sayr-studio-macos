import Combine
import SwiftUI

private enum MicroKeyboardLayout: String, CaseIterable, Identifiable {
    case piano12 = "12-TET"
    case piano24 = "24-TET"
    case keyboard32 = "32-TET"
    case keyboard53 = "53-TET"
    case isomorphic = "Isomórfico"
    case dynamicEDO = "N-EDO"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .piano12: return "pianokeys.inverse"
        case .piano24: return "pianokeys"
        case .keyboard32: return "square.grid.3x2.fill"
        case .keyboard53: return "square.grid.4x3.fill"
        case .isomorphic: return "hexagon.fill"
        case .dynamicEDO: return "dial.medium.fill"
        }
    }
    var edoDivisions: Int {
        switch self {
        case .piano12: return 12
        case .piano24, .isomorphic, .dynamicEDO: return 24
        case .keyboard32: return 32
        case .keyboard53: return 53
        }
    }
}

private final class MicroLabPortalUI: ObservableObject {
    @Published var focusKeyboard: Bool = false
    @Published var showStaff: Bool = false
    @Published var showDeck: Bool = false
    @Published var keyboardLayout: MicroKeyboardLayout = .piano24
    @Published var visualLabTab: Int = 0 // 0 = Polar 360°, 1 = Série Harmônica 1–16, 2 = Comparador A/B, 3 = Curva Microtonal, 4 = Lições & Base Teórica
    @Published var activeHarmonic: Int = 0
    @Published var curveCompare24TET: Bool = false
    @Published var pressedKeyId: String? = nil
    @Published var koma53Bank: Int = 0 // 0 = 0K-17K, 1 = 18K-35K, 2 = 36K-53K
    @Published var showQwertyEditor: Bool = false
    @Published var theorySubTab: Int = 0 // 0 = Ouvir & Ver, 1 = Currículo, 2 = Glossário, 3 = Bibliografia
    var activeQwertyHzByKey: [String: Double] = [:]

    func pulseKeyPress(_ id: String) {
        withAnimation(.spring(response: 0.14, dampingFraction: 0.62)) {
            pressedKeyId = id
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { [weak self] in
            guard let self, self.pressedKeyId == id else { return }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                self.pressedKeyId = nil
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
                    SayrCommandSegment(id: 2, icon: "pianokeys", kicker: "Teclado, QWERTY & Scala", value: "\(ui.keyboardLayout.rawValue) · \(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)) · \(state.qwertyPlayEnabled ? state.microLabQwertyProfile.shortLabel : "QWERTY Off")"),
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
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 2) {
                                    labTabPill("Polar 360°", icon: "circle.dashed", active: ui.visualLabTab == 0, palette: p) { ui.visualLabTab = 0 }
                                    labTabPill("Série Harmônica 1–16", icon: "chart.bar.xaxis", active: ui.visualLabTab == 1, palette: p) { ui.visualLabTab = 1 }
                                    labTabPill("Comparador A/B", icon: "arrow.left.arrow.right", active: ui.visualLabTab == 2, palette: p) { ui.visualLabTab = 2 }
                                    labTabPill("Curva Microtonal", icon: "slider.horizontal.below.rectangle", active: ui.visualLabTab == 3, palette: p) { ui.visualLabTab = 3 }
                                    labTabPill("Tonnetz 2D", icon: "triangle", active: ui.visualLabTab == 6, palette: p) { ui.visualLabTab = 6 }
                                    labTabPill("Rugosidade", icon: "waveform.path.ecg", active: ui.visualLabTab == 7, palette: p) { ui.visualLabTab = 7 }
                                    labTabPill("Acordes 24-TET", icon: "pianokeys", active: ui.visualLabTab == 8, palette: p) { ui.visualLabTab = 8 }
                                    labTabPill("Batimentos & .scl", icon: "tuningfork", active: ui.visualLabTab == 9, palette: p) { ui.visualLabTab = 9 }
                                    labTabPill("Lições & Teoria", icon: "books.vertical", active: ui.visualLabTab == 4, palette: p) { ui.visualLabTab = 4 }
                                    labTabPill("Pro Lab & FX", icon: "slider.horizontal.3", active: ui.visualLabTab == 5, palette: p) { ui.visualLabTab = 5 }
                                }
                                .padding(2)
                                .sayrSmokeGlass(
                                    palette: p,
                                    cornerRadius: 999,
                                    material: .hudWindow,
                                    tintOpacity: p.isLight ? 0.54 : 0.42,
                                    shadowRadius: 8
                                )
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
                                case 4:
                                    webDatabaseLabView(palette: p)
                                case 5:
                                    ScrollView {
                                        VStack(spacing: 8) {
                                            SayrMicrotonalProLabPanel(state: state)
                                            SayrFXRackAndAtmospherePanel(state: state)
                                        }
                                        .padding(.horizontal, 8)
                                    }
                                case 6:
                                    MicroLabTonnetz2DView(state: state)
                                case 7:
                                    MicroLabRoughnessCurveView(state: state)
                                case 8:
                                    MicroLabChordBuilderView(state: state)
                                case 9:
                                    MicroLabBeatsAndScalaExportView(state: state)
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

                    if ui.showQwertyEditor {
                        qwertyCustomEditorStrip(palette: p, arch: arch)
                    }

                    // Floating Stage Clarity + Legend Pill
                    HStack(spacing: 10) {
                        HStack(spacing: 4) {
                            Button("−8ª") { state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24) }
                                .buttonStyle(.plain)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(p.ink)
                            ForEach([72, 96, 120, 144, 168], id: \.self) { octQ in
                                let active = state.microOctaveBaseQ == octQ
                                Button(MicrotonalTheory.noteLabel(forQuarterTone: octQ)) {
                                    state.microOctaveBaseQ = octQ
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 9.5, weight: active ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(active ? p.brass : Color.clear))
                                .foregroundStyle(active ? p.ground : p.muted)
                            }
                            Button("+8ª") { state.microOctaveBaseQ = min(168, state.microOctaveBaseQ + 24) }
                                .buttonStyle(.plain)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(p.ink)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                        .overlay(Capsule().stroke(p.line.opacity(0.35), lineWidth: 0.7))

                        togglePill("Foco Teclado", icon: "arrow.up.left.and.arrow.down.right", active: ui.focusKeyboard, palette: p) {
                            withAnimation(.easeInOut(duration: 0.16)) { ui.focusKeyboard.toggle() }
                        }
                        togglePill("Pauta", icon: "music.note", active: ui.showStaff, palette: p) {
                            withAnimation(.easeInOut(duration: 0.16)) { ui.showStaff.toggle() }
                        }
                        togglePill("Sustentar", icon: "waveform.path.ecg", active: state.microLabSustainEnabled, palette: p) {
                            state.toggleMicroLabSustain()
                        }
                        .help("Pedal Sustain DSP (atalho: Barra de Espaço no MicroLab)")

                        Spacer()

                        legendDot("Tônica", color: p.luthier.rootGem, palette: p)
                        legendDot("Escala", color: p.accentBlue, palette: p)
                        legendDot(ui.keyboardLayout == .piano12 ? "Semitom" : (ui.keyboardLayout == .keyboard53 ? "Koma" : (ui.keyboardLayout == .keyboard32 ? "37.5¢" : (ui.keyboardLayout == .dynamicEDO ? (state.useCustomCentsMode && !state.customCentsTable.isEmpty ? "Scala" : "\(state.customEdoDivisions)-EDO") : "¼ Tom"))), color: p.luthier.microGem, palette: p)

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

                    // Borderless Sculptural Keyboards: 12-TET, 24-TET, 32-TET, 53-TET Holdrian, Isomorphic & Dynamic N-EDO/Scala
                    Group {
                        switch ui.keyboardLayout {
                        case .piano12:
                            sculptural12TETKeyboard(palette: p, entity: entity)
                        case .piano24:
                            sculpturalMicrotonalKeyboard(palette: p, entity: entity)
                        case .keyboard32:
                            sculptural32TETKeyboard(palette: p, entity: entity)
                        case .keyboard53:
                            sculptural53TETKeyboard(palette: p, entity: entity)
                        case .isomorphic:
                            isomorphicWickiHaydenKeyboard(palette: p, entity: entity)
                        case .dynamicEDO:
                            sculpturalDynamicEDOKeyboard(palette: p, entity: entity)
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
        .onAppear { installMicroLabQwertyHandler() }
        .onDisappear {
            state.microLabKeyHandler = nil
            state.microLabModifierKeyHandler = nil
            state.microLabKeyUpHandler = nil
        }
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

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TemperamentProfile.allCases) { prof in
                        let active = state.temperament == prof
                        let offset = prof.centsOffset(forRelativeQ: targetStep)
                        Button {
                            state.selectTemperament(prof)
                            state.playNote(quarterTone: baseQ, velocity: 0.78, recordToMotif: false)
                            state.playNote(quarterTone: baseQ + targetStep, velocity: 0.88, recordToMotif: false)
                        } label: {
                            VStack(alignment: .leading, spacing: 3.5) {
                                Text(prof.name)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(active ? p.ground : p.ink)
                                    .lineLimit(1)
                                Text(String(format: "Desvio: %+.1f¢", offset))
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(active ? p.ground.opacity(0.85) : p.micro)
                                if let wolf = prof.wolfInterval {
                                    Text("Lobo: \(wolf)")
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(active ? p.ground.opacity(0.90) : p.statusDanger)
                                        .lineLimit(1)
                                } else {
                                    Text("Sem Quinta do Lobo")
                                        .font(.system(size: 8.5))
                                        .foregroundStyle(active ? p.ground.opacity(0.75) : p.muted)
                                }
                            }
                            .padding(10)
                            .frame(width: 152, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(active ? p.brass : p.panel.opacity(0.55)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? p.brass : p.line.opacity(0.45), lineWidth: 0.9))
                        }
                        .buttonStyle(.plain)
                    }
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

    // MARK: - Visual Lab 4: Web MicroLab Pedagogical & Theoretical Database (Ouvir & Ver · Currículo · Glossário · Bibliografia)

    private func webDatabaseLabView(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                ForEach([
                    (0, "Ouvir & Ver (\(MicroLabWebDatabase.listenSeeLessons.count))"),
                    (1, "Currículo (\(MicroLabWebDatabase.curriculumChapters.count) Cap.)"),
                    (2, "Glossário (\(MicroLabWebDatabase.glossaryTerms.count))"),
                    (3, "Bibliografia (\(MicroLabWebDatabase.bibliographyEntries.count))")
                ], id: \.0) { item in
                    let active = ui.theorySubTab == item.0
                    Button(item.1) {
                        ui.theorySubTab = item.0
                    }
                    .font(.system(size: 9.5, weight: active ? .bold : .medium))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(active ? p.brass.opacity(0.24) : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                    .overlay(Capsule().stroke(active ? p.brass.opacity(0.65) : p.line.opacity(0.35), lineWidth: 0.8))
                    .foregroundStyle(active ? p.brass : p.ink)
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("Base Teórica Completa · MicroLab Web → macOS")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.muted)
            }

            if ui.theorySubTab == 0 {
                // 10 Interactive "Ouvir & Ver" Lessons
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MicroLabWebDatabase.listenSeeLessons) { lesson in
                            Button {
                                applyListenSeeWithLayout(lesson)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(lesson.badge)
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(p.brass.opacity(0.20)))
                                            .foregroundStyle(p.brass)
                                        Spacer()
                                        Image(systemName: "play.circle.fill")
                                            .font(.system(size: 12))
                                            .foregroundStyle(p.brass)
                                    }
                                    Text(lesson.title)
                                        .font(.system(size: 11, weight: .bold, design: .serif))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(2)
                                    Text(lesson.summary)
                                        .font(.system(size: 9.2))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(3)
                                    Spacer(minLength: 0)
                                }
                                .padding(9)
                                .frame(width: 214, height: 118, alignment: .topLeading)
                                .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.65 : 0.45)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.brass.opacity(0.28), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else if ui.theorySubTab == 1 {
                // 5 Chapters / 15 Curriculum Lessons
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 9) {
                        ForEach(MicroLabWebDatabase.curriculumChapters) { ch in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("CAP. \(ch.romanNumeral) · \(ch.title.uppercased())")
                                    .font(.system(size: 8.2, weight: .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(p.brass)
                                    .lineLimit(1)
                                ForEach(ch.lessons) { les in
                                    Button {
                                        applyCurriculumLesson(les)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "play.fill")
                                                .font(.system(size: 7.5))
                                                .foregroundStyle(p.micro)
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(les.title)
                                                    .font(.system(size: 9.8, weight: .semibold))
                                                    .foregroundStyle(p.ink)
                                                    .lineLimit(1)
                                                Text(les.summary)
                                                    .font(.system(size: 8.3))
                                                    .foregroundStyle(p.muted)
                                                    .lineLimit(1)
                                            }
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 4)
                                        .background(RoundedRectangle(cornerRadius: 7).fill(p.ink.opacity(p.isLight ? 0.04 : 0.07)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(8)
                            .frame(width: 256, height: 118, alignment: .topLeading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.62 : 0.42)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line.opacity(0.40), lineWidth: 0.8))
                        }
                    }
                }
            } else if ui.theorySubTab == 2 {
                // 16 Glossary Terms
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MicroLabWebDatabase.glossaryTerms) { item in
                            Button {
                                if let raw = item.temperamentRaw, let prof = TemperamentProfile(rawValue: raw) {
                                    state.selectTemperament(prof)
                                    let q = state.microOctaveBaseQ + (item.rootPc ?? 0) * 2
                                    state.playNote(quarterTone: q, velocity: 0.84, recordToMotif: false)
                                } else {
                                    state.whisper("\(item.term): \(item.definition)")
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.category.uppercased())
                                        .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.micro)
                                    Text(item.term)
                                        .font(.system(size: 11, weight: .bold, design: .serif))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Text(item.definition)
                                        .font(.system(size: 9.2))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(4)
                                    Spacer(minLength: 0)
                                }
                                .padding(9)
                                .frame(width: 210, height: 118, alignment: .topLeading)
                                .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.65 : 0.45)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.micro.opacity(0.28), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else {
                // 39 Academic Bibliography Entries
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MicroLabWebDatabase.bibliographyEntries) { entry in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(entry.domainLabel.uppercased())
                                    .font(.system(size: 7.5, weight: .bold))
                                    .foregroundStyle(p.accentBlue)
                                    .lineLimit(1)
                                Text(entry.title)
                                    .font(.system(size: 10.5, weight: .bold, design: .serif))
                                    .foregroundStyle(p.ink)
                                    .lineLimit(2)
                                Text("\(entry.authors) (\(entry.year)) · \(entry.publisher)")
                                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(p.brass)
                                    .lineLimit(1)
                                Text(entry.note)
                                    .font(.system(size: 8.8))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(3)
                                Spacer(minLength: 0)
                            }
                            .padding(9)
                            .frame(width: 248, height: 118, alignment: .topLeading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.65 : 0.45)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.accentBlue.opacity(0.28), lineWidth: 0.85))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private func applyListenSeeWithLayout(_ lesson: MicroLabListenSeeLesson) {
        withAnimation(.easeInOut(duration: 0.16)) {
            if lesson.edo == 53 {
                ui.keyboardLayout = .keyboard53
            } else if lesson.edo == 32 {
                ui.keyboardLayout = .keyboard32
            } else if lesson.visualModel == "isomorphic" {
                ui.keyboardLayout = .isomorphic
            } else if lesson.visualModel == "piano12" {
                ui.keyboardLayout = .piano12
            } else {
                ui.keyboardLayout = .piano24
            }
        }
        state.applyMicroLabListenSeeLesson(lesson)
    }

    private func applyCurriculumLesson(_ lesson: MicroLabCurriculumLesson) {
        if let prof = TemperamentProfile(rawValue: lesson.temperamentRaw) {
            state.selectTemperament(prof)
        }
        state.rootQ = (lesson.rootPc * 2) % 24
        if let sid = lesson.scaleId {
            if sid.hasPrefix("maqam_") {
                let mid = String(sid.dropFirst("maqam_".count))
                if state.allMaqamat.contains(where: { $0.id == mid }) {
                    state.entityMode = .maqam
                    state.maqamId = mid
                }
            } else if let match = MicrotonalTheory.scalesCatalog.first(where: { $0.id == sid || $0.id == "scale_\(sid)" }) {
                state.entityMode = .scale
                state.selectedScaleId = match.id
            }
        }
        withAnimation(.easeInOut(duration: 0.16)) {
            if lesson.temperamentRaw == "edo32" {
                ui.keyboardLayout = .keyboard32
            } else if lesson.temperamentRaw == "istanbul53" {
                ui.keyboardLayout = .keyboard53
            } else if lesson.id == "cur_31edo" {
                ui.keyboardLayout = .isomorphic
            }
        }
        state.syncDrone()
        for (i, midi) in lesson.demoMidis.enumerated() {
            let delay = Double(i) * 0.22
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                let q = (midi - 60) * 2 + 120
                state.playNote(quarterTone: q, velocity: i == 0 ? 0.88 : 0.78, recordToMotif: false)
            }
        }
        state.whisper("Currículo: \(lesson.title)")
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
                        set: { newEdo in
                            state.applyEdoPreset(newEdo)
                            if newEdo == 12 {
                                ui.keyboardLayout = .piano12
                            } else if newEdo == 32 {
                                ui.keyboardLayout = .keyboard32
                            } else if newEdo == 53 {
                                ui.keyboardLayout = .keyboard53
                            } else if newEdo == 24 {
                                if ui.keyboardLayout == .piano12 || ui.keyboardLayout == .keyboard32 || ui.keyboardLayout == .keyboard53 || ui.keyboardLayout == .dynamicEDO {
                                    ui.keyboardLayout = .piano24
                                }
                            } else {
                                ui.keyboardLayout = .dynamicEDO
                            }
                        }
                    )) {
                        Text("12-TET (Clássico)").tag(12)
                        Text("19-EDO").tag(19)
                        Text("24-TET (Padrão)").tag(24)
                        Text("31-EDO").tag(31)
                        Text("32-TET (37.5¢)").tag(32)
                        Text("53-TET (Holdriano)").tag(53)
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
        case 2: // Teclado, Oitava, QWERTY & Scala (.scl / .kbm / .tun)
            VStack(alignment: .leading, spacing: 11) {
                // 1. Modelo de Teclado + Seletor de Oitavas
                HStack(spacing: 14) {
                    SayrPopoverField("Modelo de Teclado", palette: p) {
                        HStack(spacing: 3) {
                            ForEach(MicroKeyboardLayout.allCases) { mode in
                                let active = ui.keyboardLayout == mode
                                Button {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        ui.keyboardLayout = mode
                                        if mode == .piano12 {
                                            state.customEdoDivisions = 12
                                        } else if mode == .keyboard32 {
                                            state.customEdoDivisions = 32
                                        } else if mode == .keyboard53 {
                                            state.customEdoDivisions = 53
                                        } else if mode == .dynamicEDO {
                                            if state.customEdoDivisions < 5 { state.customEdoDivisions = 19 }
                                        } else if state.customEdoDivisions == 12 || state.customEdoDivisions == 32 || state.customEdoDivisions == 53 {
                                            state.customEdoDivisions = 24
                                        }
                                    }
                                } label: {
                                    Label(mode.rawValue, systemImage: mode.icon)
                                        .font(.system(size: 9.8, weight: active ? .bold : .medium))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4.5)
                                        .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                        .foregroundStyle(active ? p.ground : p.ink)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    SayrPopoverField("Oitava Base (\(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)))", palette: p) {
                        HStack(spacing: 3) {
                            Button("−8ª") { state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24) }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            ForEach([72, 96, 120, 144, 168], id: \.self) { octQ in
                                let active = state.microOctaveBaseQ == octQ
                                Button(MicrotonalTheory.noteLabel(forQuarterTone: octQ)) {
                                    state.microOctaveBaseQ = octQ
                                }
                                .font(.system(size: 10, weight: active ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                                .foregroundStyle(active ? p.ground : p.ink)
                                .buttonStyle(.plain)
                            }
                            Button("+8ª") { state.microOctaveBaseQ = min(168, state.microOctaveBaseQ + 24) }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        }
                    }
                }

                // 2. Controles QWERTY, Fileira Inicial (P1) & Mapeamento
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 10) {
                        Toggle("Teclado QWERTY", isOn: Binding(
                            get: { state.qwertyPlayEnabled },
                            set: {
                                state.qwertyPlayEnabled = $0
                                state.whisper($0 ? "QWERTY ativo (\(state.microLabQwertyProfile.shortLabel) · Espaço = Sustain)" : "QWERTY desativado")
                            }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)

                        HStack(spacing: 4) {
                            Text("Fileira P1:")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(p.muted)
                            ForEach([MicroLabQwertyProfile.rowZ, .rowA, .rowQ, .row1], id: \.self) { rowProf in
                                let active = state.microLabQwertyProfile == rowProf
                                Button(rowProf.shortLabel) {
                                    state.qwertyPlayEnabled = true
                                    state.setMicroLabQwertyProfile(rowProf)
                                }
                                .font(.system(size: 9.8, weight: active ? .bold : .semibold, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                                .overlay(Capsule().stroke(active ? p.brass : p.line.opacity(0.35), lineWidth: 0.7))
                                .foregroundStyle(active ? p.ground : p.ink)
                                .buttonStyle(.plain)
                            }
                        }

                        Spacer()

                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                ui.showQwertyEditor.toggle()
                                if !ui.showQwertyEditor {
                                    state.microLabQwertyLearnStep = nil
                                }
                            }
                            capsule.close()
                        } label: {
                            Label(ui.showQwertyEditor ? "Fechar Editor" : "Personalizar Teclas...", systemImage: "slider.horizontal.3")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    HStack(spacing: 10) {
                        SayrPopoverField("Perfil Completo QWERTY", palette: p) {
                            Picker("Perfil QWERTY", selection: Binding(
                                get: { state.microLabQwertyProfile },
                                set: { state.setMicroLabQwertyProfile($0) }
                            )) {
                                ForEach(MicroLabQwertyProfile.allCases) { prof in
                                    Text(prof.label).tag(prof)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }
                        Text(state.microLabQwertyProfile.summary)
                            .font(.system(size: 9.5))
                            .foregroundStyle(p.muted)
                            .frame(maxWidth: 270, alignment: .leading)
                            .lineLimit(2)
                    }
                }

                // 3. Scala (.scl / .kbm / .tun) & Referência A4
                HStack(spacing: 8) {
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
            }
        default: // Timbre & Som
            HStack(spacing: 14) {
                Toggle("Drone 3:2", isOn: Binding(
                    get: { state.droneEnabled },
                    set: { _ in state.toggleDrone() }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                SayrPopoverField("Timbre Acústico (\(AcousticTimbre.allCases.count) Modelos)", palette: p) {
                    HStack(spacing: 6) {
                        Picker("Timbre", selection: Binding(
                            get: { state.acousticTimbre },
                            set: {
                                state.acousticTimbre = $0
                                state.syncAcousticModel()
                                state.playNote(quarterTone: state.microOctaveBaseQ + state.rootQ, velocity: 0.84, recordToMotif: false)
                            }
                        )) {
                            ForEach(AcousticTimbre.allCases) { t in
                                Text(t.name).tag(t)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        Button {
                            state.playNote(quarterTone: state.microOctaveBaseQ + state.rootQ, velocity: 0.88, recordToMotif: false)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .help("Ouvir timbre atual")
                    }
                }

                SayrPopoverField("Palheta / Brilho (\(Int(state.rishaPosition * 100))%)", palette: p) {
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
            HStack(spacing: 5) {
                if let custom = SayrIconKind.fromLegacySymbol(icon) {
                    SayrIcon(
                        custom,
                        size: 12,
                        primary: active ? p.ground : p.ink.opacity(0.84),
                        accent: active ? p.ground.opacity(0.85) : p.brass,
                        active: active
                    )
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 10.5, weight: active ? .bold : .medium))
                }
                Text(title)
                    .font(.system(size: 10.5, weight: active ? .bold : .medium))
            }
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

    // MARK: - Computer QWERTY Engine (7 Selectable Profiles + Custom Key-Rebinding + ABNT2)

    private let qwertyRowZ: [String] = ["z", "x", "c", "v", "b", "n", "m", ",", ".", "/"]
    private let qwertyRowA: [String] = ["a", "s", "d", "f", "g", "h", "j", "k", "l", ";"]
    private let qwertyRowQ: [String] = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private let qwertyRow1: [String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]

    private var linear4RowSequence: [String] {
        qwertyRowZ + qwertyRowA + qwertyRowQ + qwertyRow1
    }

    private func rowAnchoredSequence(for profile: MicroLabQwertyProfile) -> [String]? {
        switch profile {
        case .rowZ: return qwertyRowZ + qwertyRowA + qwertyRowQ + qwertyRow1
        case .rowA: return qwertyRowA + qwertyRowQ + qwertyRow1 + qwertyRowZ
        case .rowQ: return qwertyRowQ + qwertyRow1 + qwertyRowA + qwertyRowZ
        case .row1: return qwertyRow1 + qwertyRowQ + qwertyRowA + qwertyRowZ
        default: return nil
        }
    }

    private func activeDynamicEntries() -> [(step: Int, cents: Double, label: String)] {
        if state.useCustomCentsMode && !state.customCentsTable.isEmpty {
            var entries: [(Int, Double, String)] = state.customCentsTable.enumerated().map { idx, c in
                (idx, c, "G\(idx + 1)")
            }
            if let last = state.customCentsTable.last, last < 1199.0 {
                entries.append((entries.count, 1200.0, "2:1"))
            }
            return entries
        }
        let n = max(5, min(72, state.customEdoDivisions))
        return (0...n).map { step in
            (step, (Double(step) / Double(n)) * 1200.0, step == 0 ? "1:1" : (step == n ? "2:1" : "\(step)/\(n)"))
        }
    }

    private func presetQwertyMap(for profile: MicroLabQwertyProfile, layout: MicroKeyboardLayout) -> [Int: String] {
        let effective: MicroLabQwertyProfile
        if profile == .auto {
            switch layout {
            case .piano12: effective = .pianoHomeRow
            case .piano24: effective = .pianoHomeRow
            case .keyboard32: effective = .linear4Row
            case .keyboard53: effective = .linear4Row
            case .isomorphic: effective = .isomorphic4Row
            case .dynamicEDO: effective = .linear4Row
            }
        } else {
            effective = profile
        }

        var map: [Int: String] = [:]

        // Quick row-anchor presets (P1 = Z, P1 = A, P1 = Q, P1 = 1) work across all 6 keyboard models
        if let seq = rowAnchoredSequence(for: effective) {
            let maxCount: Int
            switch layout {
            case .piano12: maxCount = 25
            case .piano24: maxCount = 40
            case .keyboard32: maxCount = 33
            case .keyboard53: maxCount = 18
            case .isomorphic: maxCount = 30
            case .dynamicEDO: maxCount = min(40, activeDynamicEntries().count)
            }
            for (i, k) in seq.prefix(maxCount).enumerated() { map[i] = k }
            return map
        }

        switch layout {
        case .piano12:
            // Steps 0...24 (semitone offsets in 2 octaves)
            switch effective {
            case .piano2Row:
                let pairs: [(Int, String)] = [
                    (0, "z"), (1, "s"), (2, "x"), (3, "d"), (4, "c"), (5, "v"), (6, "g"), (7, "b"), (8, "h"), (9, "n"), (10, "j"), (11, "m"),
                    (12, "q"), (13, "2"), (14, "w"), (15, "3"), (16, "e"), (17, "r"), (18, "5"), (19, "t"), (20, "6"), (21, "y"), (22, "7"), (23, "u"), (24, "i")
                ]
                for (st, k) in pairs { map[st] = k }
            case .linear4Row:
                for (i, k) in linear4RowSequence.prefix(25).enumerated() { map[i] = k }
            case .abnt2:
                let pairs: [(Int, String)] = [
                    (0, "a"), (1, "w"), (2, "s"), (3, "e"), (4, "d"), (5, "f"), (6, "t"), (7, "g"), (8, "y"), (9, "h"), (10, "u"), (11, "j"),
                    (12, "k"), (13, "o"), (14, "l"), (15, "p"), (16, "ç"), (17, "~"), (18, "]")
                ]
                for (st, k) in pairs { map[st] = k }
            default: // pianoHomeRow / isomorphic4Row
                let pairs: [(Int, String)] = [
                    (0, "a"), (1, "w"), (2, "s"), (3, "e"), (4, "d"), (5, "f"), (6, "t"), (7, "g"), (8, "y"), (9, "h"), (10, "u"), (11, "j"),
                    (12, "k"), (13, "o"), (14, "l"), (15, "p"), (16, ";"), (17, "'")
                ]
                for (st, k) in pairs { map[st] = k }
            }

        case .piano24:
            // Quarter-tone offsets 0...47
            switch effective {
            case .linear4Row:
                for (i, k) in linear4RowSequence.prefix(36).enumerated() { map[i] = k }
            case .piano2Row:
                let pairs: [(Int, String)] = [
                    (0, "z"), (2, "s"), (4, "x"), (6, "d"), (8, "c"), (10, "v"), (12, "g"), (14, "b"), (16, "h"), (18, "n"), (20, "j"), (22, "m"),
                    (24, "q"), (26, "2"), (28, "w"), (30, "3"), (32, "e"), (34, "r"), (36, "5"), (38, "t"), (40, "6"), (42, "y"), (44, "7"), (46, "u"),
                    (1, "1"), (3, "4"), (5, "8"), (7, "9"), (9, "0"), (11, "-"), (13, "=")
                ]
                for (st, k) in pairs { map[st] = k }
            case .abnt2:
                let whites: [(Int, String)] = [(0,"a"),(4,"s"),(8,"d"),(10,"f"),(14,"g"),(18,"h"),(22,"j"),(24,"k"),(28,"l"),(32,"ç"),(34,"~")]
                let blacks: [(Int, String)] = [(2,"w"),(6,"e"),(12,"t"),(16,"y"),(20,"u"),(26,"o"),(30,"p")]
                let quarters: [(Int, String)] = [(1,"1"),(3,"2"),(5,"3"),(7,"4"),(9,"5"),(11,"6"),(13,"7"),(15,"8"),(17,"9"),(19,"0"),(21,"-"),(23,"=")]
                for (st, k) in whites + blacks + quarters { map[st] = k }
            default: // pianoHomeRow
                let whites: [(Int, String)] = [(0,"a"),(4,"s"),(8,"d"),(10,"f"),(14,"g"),(18,"h"),(22,"j"),(24,"k"),(28,"l"),(32,";"),(34,"'")]
                let blacks: [(Int, String)] = [(2,"w"),(6,"e"),(12,"t"),(16,"y"),(20,"u"),(26,"o"),(30,"p")]
                let quarters: [(Int, String)] = [(1,"1"),(3,"2"),(5,"3"),(7,"4"),(9,"5"),(11,"6"),(13,"7"),(15,"8"),(17,"9"),(19,"0"),(21,"-"),(23,"=")]
                for (st, k) in whites + blacks + quarters { map[st] = k }
            }

        case .keyboard32:
            // Steps 0...32
            if effective == .linear4Row {
                for (i, k) in linear4RowSequence.prefix(33).enumerated() { map[i] = k }
            } else {
                let evens = effective == .abnt2
                    ? ["a","s","d","f","g","h","j","k","l","ç","~"]
                    : ["a","s","d","f","g","h","j","k","l",";","'"]
                let odds = ["q","w","e","r","t","y","u","i","o","p"]
                let highs = ["1","2","3","4","5","6","7","8","9","0","-"]
                for (i, k) in evens.enumerated() { map[i * 2] = k }
                for (i, k) in odds.enumerated() { map[i * 2 + 1] = k }
                for (i, k) in highs.enumerated() { map[22 + i] = k }
            }

        case .keyboard53:
            // 18 steps in active bank (0...17)
            let seq = effective == .linear4Row
                ? ["a","s","d","f","g","h","j","k","l","q","w","e","r","t","y","u","i","o"]
                : ["q","w","e","r","t","y","u","i","o","a","s","d","f","g","h","j","k","l"]
            for (i, k) in seq.enumerated() { map[i] = k }

        case .isomorphic:
            // 3 rows x 10 cols => index = row * 10 + col
            let row0 = effective == .abnt2 ? ["a","s","d","f","g","h","j","k","l","ç"] : ["a","s","d","f","g","h","j","k","l",";"]
            let row1 = ["q","w","e","r","t","y","u","i","o","p"]
            let row2 = ["1","2","3","4","5","6","7","8","9","0"]
            for (c, k) in row0.enumerated() { map[c] = k }
            for (c, k) in row1.enumerated() { map[10 + c] = k }
            for (c, k) in row2.enumerated() { map[20 + c] = k }

        case .dynamicEDO:
            let count = min(40, activeDynamicEntries().count)
            for (i, k) in linear4RowSequence.prefix(count).enumerated() { map[i] = k }
        }
        return map
    }

    private func activeQwertyStepMap() -> [Int: String] {
        let base = presetQwertyMap(for: state.microLabQwertyProfile == .custom ? .auto : state.microLabQwertyProfile, layout: ui.keyboardLayout)
        if state.microLabQwertyProfile == .custom && !state.microLabCustomQwertyBindings.isEmpty {
            return state.microLabCustomQwertyBindings
        }
        return base
    }

    private func qwertyBadgeLabel(forStep step: Int) -> String? {
        guard state.qwertyPlayEnabled else { return nil }
        guard let raw = activeQwertyStepMap()[step], !raw.isEmpty else { return nil }
        return raw.uppercased()
    }

    private func qwertyKeyBadge(_ label: String, darkSurface: Bool, palette p: SayrPalette) -> some View {
        Text(label)
            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
            .foregroundStyle(darkSurface ? Color(hex: 0xFFFDF8).opacity(0.88) : p.luthier.ebonyDark.opacity(0.75))
            .padding(.horizontal, 4)
            .padding(.vertical, 1.5)
            .background(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .fill(darkSurface ? Color.white.opacity(0.14) : Color.black.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .stroke(darkSurface ? Color.white.opacity(0.24) : Color.black.opacity(0.16), lineWidth: 0.5)
            )
    }

    private func qwertyLabelFor32Step(_ step: Int) -> String? {
        qwertyBadgeLabel(forStep: step)
    }

    private func qwertyLabelFor53Koma(_ koma: Int) -> String? {
        let bankBase = ui.koma53Bank * 18
        let offset = koma - bankBase
        guard offset >= 0 && offset < 18 else { return nil }
        return qwertyBadgeLabel(forStep: offset)
    }

    private func qwertyLabelForIso(row: Int, col: Int) -> String? {
        guard row >= 0 && row < 3 && col >= 0 && col < 10 else { return nil }
        return qwertyBadgeLabel(forStep: row * 10 + col)
    }

    private func qwertyCustomEditorStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let activeMap = activeQwertyStepMap()
        let stepCount: Int
        switch ui.keyboardLayout {
        case .piano12: stepCount = 18
        case .piano24: stepCount = 24
        case .keyboard32: stepCount = 33
        case .keyboard53: stepCount = 18
        case .isomorphic: stepCount = 20
        case .dynamicEDO: stepCount = min(36, max(12, activeDynamicEntries().count))
        }

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("EDITOR QWERTY (\(state.microLabQwertyProfile.label.uppercased()))")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                if let learn = state.microLabQwertyLearnStep {
                    Text("AGUARDANDO TECLA PARA PASSO \(learn + 1)... (ESC CANCELA)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.micro)
                } else {
                    Text("Clique em qualquer passo abaixo e pressione a tecla física desejada · Barra de Espaço = Sustain")
                        .font(.system(size: 9))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                Button("Clonar Preset") {
                    state.clonePresetToCustomQwertyBindings(presetQwertyMap(for: state.microLabQwertyProfile == .custom ? .auto : state.microLabQwertyProfile, layout: ui.keyboardLayout))
                }
                .font(.system(size: 9.5, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(p.brass.opacity(0.18)))
                .foregroundStyle(p.brass)
                .buttonStyle(.plain)

                Button("Restaurar Padrão") {
                    state.resetCustomQwertyBindings()
                    state.setMicroLabQwertyProfile(.auto)
                }
                .font(.system(size: 9.5, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(p.ink.opacity(0.08)))
                .foregroundStyle(p.ink)
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        ui.showQwertyEditor = false
                        state.microLabQwertyLearnStep = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(0..<stepCount, id: \.self) { step in
                        let isLearning = state.microLabQwertyLearnStep == step
                        let assigned = activeMap[step]?.uppercased() ?? "—"
                        Button {
                            state.microLabQwertyLearnStep = isLearning ? nil : step
                        } label: {
                            VStack(spacing: 2) {
                                Text("P\(step + 1)")
                                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(isLearning ? p.ground : p.muted)
                                Text(isLearning ? "..." : assigned)
                                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(isLearning ? p.ground : p.ink)
                            }
                            .frame(width: 40, height: 34)
                            .background(RoundedRectangle(cornerRadius: 8).fill(isLearning ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isLearning ? p.brass : p.line.opacity(0.45), lineWidth: 0.9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .sayrCardSurface(palette: p, arch: arch, highlighted: true, showPurfling: false)
    }

    private func installMicroLabQwertyHandler() {
        state.microLabKeyHandler = { ch in
            let keyStr = String(ch)
            let altStr: String = (ch == "ç") ? ";" : keyStr
            let activeMap = activeQwertyStepMap()

            // First check if the pressed key is explicitly mapped in the active profile/custom map
            if let matchedStep = activeMap.first(where: { $0.value == keyStr || ($0.value == altStr && state.microLabQwertyProfile != .abnt2 && state.microLabQwertyProfile != .custom) })?.key {
                switch ui.keyboardLayout {
                case .piano12:
                    let q = state.microOctaveBaseQ + matchedStep * 2
                    ui.pulseKeyPress("12-\(q)")
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    state.playNote(quarterTone: q)
                    return true
                case .piano24:
                    let q = state.microOctaveBaseQ + matchedStep
                    ui.pulseKeyPress("24-\(q)")
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    state.playNote(quarterTone: q)
                    return true
                case .keyboard32:
                    let step = min(32, max(0, matchedStep))
                    let hz = playEdoStep(step, divisions: 32, keyId: "32-\(step)", milestone: milestone32Label(for: step))
                    ui.activeQwertyHzByKey[keyStr] = hz
                    return true
                case .keyboard53:
                    let koma = min(53, ui.koma53Bank * 18 + matchedStep)
                    let hz = playEdoStep(koma, divisions: 53, keyId: "53-\(koma)", milestone: milestone53Label(for: koma))
                    ui.activeQwertyHzByKey[keyStr] = hz
                    return true
                case .isomorphic:
                    let row = matchedStep / 10
                    let col = matchedStep % 10
                    let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                    let q = state.microOctaveBaseQ + stepOffset
                    ui.pulseKeyPress("iso-\(row)-\(col)")
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    state.playNote(quarterTone: q)
                    return true
                case .dynamicEDO:
                    let entries = activeDynamicEntries()
                    guard matchedStep >= 0 && matchedStep < entries.count else { return false }
                    let entry = entries[matchedStep]
                    let hz = playDynamicEntry(entry)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    return true
                }
            }

            // Global MicroLab octave shift (Z / X when not bound by profile, or '-' / '=' / '[' / ']')
            if ch == "z" {
                state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24)
                state.whisper("MicroLab −8ª (\(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)))")
                return true
            }
            if ch == "x" {
                state.microOctaveBaseQ = min(168, state.microOctaveBaseQ + 24)
                state.whisper("MicroLab +8ª (\(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)))")
                return true
            }
            if ui.keyboardLayout == .keyboard53 {
                if ch == "[" {
                    ui.koma53Bank = max(0, ui.koma53Bank - 1)
                    let labels = ["0K–17K", "18K–35K", "36K–53K"]
                    state.whisper("53-TET Banco QWERTY: \(labels[ui.koma53Bank])")
                    return true
                }
                if ch == "]" {
                    ui.koma53Bank = min(2, ui.koma53Bank + 1)
                    let labels = ["0K–17K", "18K–35K", "36K–53K"]
                    state.whisper("53-TET Banco QWERTY: \(labels[ui.koma53Bank])")
                    return true
                }
            }
            return false
        }

        state.microLabModifierKeyHandler = { ch, vel, extraCents in
            let keyStr = String(ch)
            let altStr: String = (ch == "ç") ? ";" : keyStr
            let activeMap = activeQwertyStepMap()
            guard let matchedStep = activeMap.first(where: { $0.value == keyStr || ($0.value == altStr && state.microLabQwertyProfile != .abnt2 && state.microLabQwertyProfile != .custom) })?.key else {
                return false
            }
            let bendFactor = pow(2.0, extraCents / 1200.0)
            let baseQ = state.microOctaveBaseQ + state.rootQ
            let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
            switch ui.keyboardLayout {
            case .piano12:
                let q = state.microOctaveBaseQ + matchedStep * 2
                ui.pulseKeyPress("12-\(q)")
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz) * bendFactor
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = MicrotonalTheory.noteLabel(forQuarterTone: q) + (extraCents > 0 ? " (+¼t)" : "")
                state.lastPlayedHz = hz
                return true
            case .piano24:
                let q = state.microOctaveBaseQ + matchedStep
                ui.pulseKeyPress("24-\(q)")
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz) * bendFactor
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = MicrotonalTheory.noteLabel(forQuarterTone: q) + (extraCents > 0 ? " (+¼t)" : "")
                state.lastPlayedHz = hz
                return true
            case .keyboard32:
                let step = min(32, max(0, matchedStep))
                ui.pulseKeyPress("32-\(step)")
                let cents = (Double(step) / 32.0) * 1200.0 + extraCents
                let hz = rootHz * pow(2.0, cents / 1200.0)
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = String(format: "%d/32 (%.0f¢)", step, cents)
                state.lastPlayedHz = hz
                return true
            case .keyboard53:
                let koma = min(53, ui.koma53Bank * 18 + matchedStep)
                ui.pulseKeyPress("53-\(koma)")
                let cents = (Double(koma) / 53.0) * 1200.0 + extraCents
                let hz = rootHz * pow(2.0, cents / 1200.0)
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = String(format: "%dK (%.0f¢)", koma, cents)
                state.lastPlayedHz = hz
                return true
            case .isomorphic:
                let row = matchedStep / 10
                let col = matchedStep % 10
                let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                let q = state.microOctaveBaseQ + stepOffset
                ui.pulseKeyPress("iso-\(row)-\(col)")
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz) * bendFactor
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = MicrotonalTheory.noteLabel(forQuarterTone: q) + (extraCents > 0 ? " (+¼t)" : "")
                state.lastPlayedHz = hz
                return true
            case .dynamicEDO:
                let entries = activeDynamicEntries()
                guard matchedStep >= 0 && matchedStep < entries.count else { return false }
                let entry = entries[matchedStep]
                let cents = entry.cents + extraCents
                let hz = rootHz * pow(2.0, cents / 1200.0)
                ui.pulseKeyPress("dyn-\(entry.step)")
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = String(format: "%@ (%.0f¢)", entry.label, cents)
                state.lastPlayedHz = hz
                return true
            }
        }

        state.microLabKeyUpHandler = { ch in
            let keyStr = String(ch)
            if let exactHz = ui.activeQwertyHzByKey.removeValue(forKey: keyStr) {
                state.noteOff(frequencyHz: exactHz)
                return
            }
            let altStr: String = (ch == "ç") ? ";" : keyStr
            let activeMap = activeQwertyStepMap()
            guard let matchedStep = activeMap.first(where: { $0.value == keyStr || ($0.value == altStr && state.microLabQwertyProfile != .abnt2 && state.microLabQwertyProfile != .custom) })?.key else {
                return
            }
            let baseQ = state.microOctaveBaseQ + state.rootQ
            let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
            let hz: Double
            switch ui.keyboardLayout {
            case .piano12:
                let q = state.microOctaveBaseQ + matchedStep * 2
                hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            case .piano24:
                let q = state.microOctaveBaseQ + matchedStep
                hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            case .keyboard32:
                let step = min(32, max(0, matchedStep))
                hz = rootHz * pow(2.0, (Double(step) / 32.0))
            case .keyboard53:
                let koma = min(53, ui.koma53Bank * 18 + matchedStep)
                hz = rootHz * pow(2.0, (Double(koma) / 53.0))
            case .isomorphic:
                let row = matchedStep / 10
                let col = matchedStep % 10
                let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                let q = state.microOctaveBaseQ + stepOffset
                hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            case .dynamicEDO:
                let entries = activeDynamicEntries()
                guard matchedStep >= 0 && matchedStep < entries.count else { return }
                hz = rootHz * pow(2.0, entries[matchedStep].cents / 1200.0)
            }
            state.noteOff(frequencyHz: hz)
        }
    }

    /// Teclado Tradicional 12-TET de Concerto (15 teclas brancas seda-alabastro + 10 pretas obsidiana lapidada, zero ¼-tom)
    private func sculptural12TETKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rmsEnergy = min(1.0, Double(state.dspRmsLevel) * 2.2)
        return VStack(spacing: 0) {
            // Liquid-Obsidian & Spun-Brass Concert Keybed Rail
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
                            colors: [p.brass.opacity(0.25), p.luthier.sadaf.opacity(0.82), p.brass.opacity(0.68), p.accentBlue.opacity(0.35)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(height: 1.3)
                    }
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [p.luthier.rootGemDark, p.brass.opacity(0.88), p.luthier.rootGem, p.luthier.rootGemDark],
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
                let blackW = keyW * 0.60
                let blackH = h * 0.62

                ZStack(alignment: .topLeading) {
                    // 15 Translucent Alabaster-Silk Natural Keys (2 full octaves C..C)
                    HStack(spacing: 2) {
                        ForEach(Array(whiteOffsets.enumerated()), id: \.offset) { idx, off in
                            let q = state.microOctaveBaseQ + off
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            let inScale = entity.contains(quarterToneFromRoot: rel)
                            let isRoot = rel == entity.activeRootOffsetQ
                            let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                            let isPressed = ui.pressedKeyId == "12-\(q)"
                            let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (off / 2) : off)

                            Button {
                                ui.pulseKeyPress("12-\(q)")
                                state.playNote(quarterTone: q)
                            } label: {
                                VStack(spacing: 4) {
                                    Spacer()
                                    if inScale {
                                        ZStack {
                                            Circle()
                                                .fill((isRoot ? p.luthier.rootGem : p.accentBlue).opacity(isLastPlayed ? 0.42 : 0.24))
                                                .frame(width: isRoot ? 20 : 15, height: isRoot ? 20 : 15)
                                            Circle()
                                                .fill(
                                                    RadialGradient(
                                                        colors: [Color.white.opacity(0.78), isRoot ? p.luthier.rootGem : p.accentBlue, isRoot ? p.luthier.rootGemDark : p.accentBlue.opacity(0.80)],
                                                        center: .topLeading,
                                                        startRadius: 0.4,
                                                        endRadius: 8
                                                    )
                                                )
                                                .frame(width: isRoot ? 12.5 : 9.0, height: isRoot ? 12.5 : 9.0)
                                        }
                                    }
                                    if let keycap {
                                        qwertyKeyBadge(keycap, darkSurface: false, palette: p)
                                    }
                                    Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                        .font(.system(size: 11, weight: isRoot || isLastPlayed ? .heavy : .bold))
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
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.34), Color.clear, p.brass.opacity(inScale ? 0.08 : 0.02)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                        VStack {
                                            LinearGradient(
                                                colors: [Color.black.opacity(isPressed ? 0.32 : 0.20), Color.clear],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                            .frame(height: 11)
                                            Spacer()
                                        }
                                        UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 0)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.70), Color(hex: 0xC8B9A3), Color(hex: 0xA8967D)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .frame(height: isPressed ? 3.0 : (isLastPlayed ? 5.0 : 8.5))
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

                    // 10 Faceted Obsidian-Glass Semitone Black Keys
                    ForEach(Array(blackKeys.enumerated()), id: \.offset) { idx, bk in
                        let q = state.microOctaveBaseQ + bk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == entity.activeRootOffsetQ
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyId == "12-\(q)"
                        let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (bk.q / 2) : bk.q)

                        Button {
                            ui.pulseKeyPress("12-\(q)")
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 4) {
                                Spacer()
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: true, palette: p)
                                }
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
                                        .frame(width: isRoot ? 10 : 8.2, height: isRoot ? 10 : 8.2)
                                        .shadow(color: (isRoot ? p.luthier.rootGem : p.luthier.sadaf).opacity(0.65), radius: 3.5)
                                        .padding(.bottom, 10)
                                } else {
                                    Spacer().frame(height: 8)
                                }
                            }
                            .frame(width: blackW, height: blackH)
                            .background(
                                ZStack(alignment: .top) {
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                        .fill(LinearGradient(colors: [Color(hex: 0x26222B), p.luthier.ebonyDark, Color(hex: 0x070609)], startPoint: .top, endPoint: .bottom))
                                    UnevenRoundedRectangle(topLeadingRadius: 1.5, bottomLeadingRadius: 5, bottomTrailingRadius: 5, topTrailingRadius: 1.5)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.24), p.luthier.ebonyLight.opacity(0.92), p.luthier.ebony],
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
                }
            }

            HStack(spacing: 12) {
                Text("TECLADO 12-TET CLÁSSICO · 100¢ / SEMITOM (2 OITAVAS)")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass.opacity(0.88))
                Text(state.qwertyPlayEnabled ? "QWERTY: Brancas A–L, ;/' · Pretas W, E, T, Y, U, O, P · Oitava Z / X" : "Ative QWERTY acima para tocar pelo teclado do computador")
                    .font(.system(size: 8.5, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.top, 4)
        }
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
                        let keyId = "iso-\(row)-\(col)"
                        let isPressed = ui.pressedKeyId == keyId
                        let keycap = state.qwertyPlayEnabled ? qwertyLabelForIso(row: row, col: col) : nil

                        Button {
                            ui.pulseKeyPress(keyId)
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 1.5) {
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: isRoot || isMicro || !p.isLight, palette: p)
                                }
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
                                            isPressed ? p.brass
                                            : (isRoot ? p.luthier.rootGem
                                               : (inScale && isMicro ? p.luthier.microGem
                                                  : (inScale ? p.accentBlue.opacity(p.isLight ? 0.22 : 0.28)
                                                     : p.panel.opacity(p.isLight ? 0.55 : 0.34))))
                                        )
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(isRoot || inScale ? 0.16 : 0.05), Color.clear],
                                                startPoint: .top,
                                                endPoint: .center
                                            )
                                        )
                                    if isLastPlayed && !isPressed {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(p.brass.opacity(0.28))
                                    }
                                }
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        isLastPlayed || isPressed ? p.brass : (isRoot ? p.brass : (inScale ? (isMicro ? p.luthier.sadaf : p.accentBlue.opacity(0.65)) : p.line.opacity(0.32))),
                                        lineWidth: isLastPlayed || isPressed ? 2.1 : (isRoot ? 1.8 : (inScale ? 1.1 : 0.6))
                                    )
                            )
                            .shadow(color: isLastPlayed || isPressed ? p.brass.opacity(0.42) : Color.clear, radius: 8)
                            .scaleEffect(isPressed ? 0.95 : 1.0)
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
                Text(state.qwertyPlayEnabled ? "QWERTY: A–; (Linha 1) · Q–P (Linha 2) · 1–0 (Linha 3) · Z/X Oitava" : "→ +2q (Semitom) · ↗ +1q (¼ Tom) · ↑ +10q (4ª Justa)")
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
                        ForEach(Array(whiteOffsets.enumerated()), id: \.offset) { idx, off in
                            let q = state.microOctaveBaseQ + off
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            let inScale = entity.contains(quarterToneFromRoot: rel)
                            let isRoot = rel == entity.activeRootOffsetQ
                            let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                            let isPressed = ui.pressedKeyId == "24-\(q)"
                            let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (off / 2) : off)

                            Button {
                                ui.pulseKeyPress("24-\(q)")
                                state.playNote(quarterTone: q)
                            } label: {
                                VStack(spacing: 3.5) {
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
                                    if let keycap {
                                        qwertyKeyBadge(keycap, darkSurface: false, palette: p)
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
                    ForEach(Array(blackKeys.enumerated()), id: \.offset) { idx, bk in
                        let q = state.microOctaveBaseQ + bk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == entity.activeRootOffsetQ
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyId == "24-\(q)"
                        let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (bk.q / 2) : bk.q)

                        Button {
                            ui.pulseKeyPress("24-\(q)")
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 3) {
                                Spacer()
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: true, palette: p)
                                }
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
                                        .padding(.bottom, 8)
                                } else {
                                    Spacer().frame(height: 6)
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
                    ForEach(Array(quarterKeys.enumerated()), id: \.offset) { idx, mk in
                        let q = state.microOctaveBaseQ + mk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyId == "24-\(q)"
                        let keycap = qwertyBadgeLabel(forStep: mk.q)

                        Button {
                            ui.pulseKeyPress("24-\(q)")
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 1) {
                                if let keycap {
                                    Text(keycap)
                                        .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color(hex: 0xFFFDF8).opacity(0.85))
                                        .padding(.top, 3)
                                }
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

    // MARK: - 32-TET & 53-TET Projection + Playback Helpers

    private func projectedEdoSteps(for entity: ActiveEntitySnapshot, divisions: Int) -> Set<Int> {
        var out = Set<Int>()
        for step24 in entity.steps24 {
            let exactCents = Double(step24 * 50) + state.temperament.centsOffset(forRelativeQ: step24)
            let mapped = Int(round((exactCents / 1200.0) * Double(divisions))) % divisions
            out.insert((mapped + divisions) % divisions)
        }
        return out
    }

    @discardableResult
    private func playEdoStep(_ step: Int, divisions: Int, keyId: String, milestone: String? = nil) -> Double {
        ui.pulseKeyPress(keyId)
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
        let cents = (Double(step) / Double(divisions)) * 1200.0
        let freq = rootHz * pow(2.0, cents / 1200.0)
        state.audio.playPluck(frequencyHz: freq, velocity: 0.88)
        let suffix = divisions == 53 ? "\(step)K" : "\(step)/\(divisions)"
        if let milestone, !milestone.isEmpty {
            state.lastPlayedLabel = "\(milestone) · \(suffix)"
        } else {
            state.lastPlayedLabel = String(format: "%@ (%.0f¢)", suffix, cents)
        }
        state.lastPlayedHz = freq
        return freq
    }

    @discardableResult
    private func playDynamicEntry(_ entry: (step: Int, cents: Double, label: String)) -> Double {
        ui.pulseKeyPress("dyn-\(entry.step)")
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
        let freq = rootHz * pow(2.0, entry.cents / 1200.0)
        state.audio.playPluck(frequencyHz: freq, velocity: 0.88)
        state.lastPlayedLabel = String(format: "%@ (%.0f¢)", entry.label, entry.cents)
        state.lastPlayedHz = freq
        return freq
    }

    private func milestone32Label(for step: Int) -> String? {
        switch step {
        case 0: return "1:1"
        case 5: return "2ªn"
        case 8: return "3ªm"
        case 10: return "3ªn"
        case 13: return "4ªJ"
        case 16: return "√2"
        case 19: return "5ªJ"
        case 24: return "6ªM"
        case 27: return "7ªh"
        case 32: return "2:1"
        default: return nil
        }
    }

    private func milestone53Label(for step: Int) -> String? {
        switch step {
        case 0: return "Karar"
        case 4: return "Bakiye"
        case 5: return "K.Müc"
        case 8: return "B.Müc"
        case 9: return "Tanini"
        case 14: return "3ªm"
        case 16: return "Segâh"
        case 17: return "3ªM"
        case 22: return "4ª 4:3"
        case 26: return "Trít"
        case 31: return "5ª 3:2"
        case 36: return "6ªm"
        case 39: return "6ªn"
        case 40: return "6ªM"
        case 44: return "7ªm"
        case 48: return "7ªM"
        case 53: return "8ª 2:1"
        default: return nil
        }
    }

    /// Teclado 32-TET em Matéria dos Sonhos (37.5¢/passo · Híbrido 7-limit & 11-limit · 2 fileiras escalonadas 0–32)
    private func sculptural32TETKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rmsEnergy = min(1.0, Double(state.dspRmsLevel) * 2.2)
        let activeSteps = projectedEdoSteps(for: entity, divisions: 32)
        let evenSteps = Array(stride(from: 0, through: 32, by: 2))
        let oddSteps = Array(stride(from: 1, through: 31, by: 2))

        return VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 10)
                    .fill(LinearGradient(colors: [p.luthier.ebonyLight, p.luthier.ebony, p.luthier.ebonyDark], startPoint: .top, endPoint: .bottom))
                Rectangle()
                    .fill(LinearGradient(colors: [p.accentBlue.opacity(0.65), p.brass, p.luthier.microGem, p.accentBlue.opacity(0.65)], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 2.8)
                    .shadow(color: p.brass.opacity(0.35 + rmsEnergy * 0.45), radius: 5, y: 1)
            }
            .frame(height: 12)

            VStack(spacing: 6) {
                // Upper tier: 16 crystalline odd steps (1, 3, 5 ... 31) — 37.5¢ offset
                HStack(spacing: 4) {
                    ForEach(oddSteps, id: \.self) { step in
                        let inScale = activeSteps.contains(step)
                        let milestone = milestone32Label(for: step)
                        let keyId = "32-\(step)"
                        let isPressed = ui.pressedKeyId == keyId
                        let cents = Double(step) * 37.5
                        let keycap = state.qwertyPlayEnabled ? qwertyLabelFor32Step(step) : nil

                        Button {
                            playEdoStep(step, divisions: 32, keyId: keyId, milestone: milestone)
                        } label: {
                            VStack(spacing: 2) {
                                if let milestone {
                                    Text(milestone)
                                        .font(.system(size: 7.5, weight: .heavy, design: .monospaced))
                                        .foregroundStyle(p.brass)
                                }
                                Spacer(minLength: 0)
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: true, palette: p)
                                }
                                Text("\(step)")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0xFFFDF8))
                                Text(String(format: "%.0f¢", cents))
                                    .font(.system(size: 7, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0xFFFDF8).opacity(0.76))
                            }
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(
                                ZStack(alignment: .top) {
                                    UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 8, bottomTrailingRadius: 8, topTrailingRadius: 3)
                                        .fill(
                                            LinearGradient(
                                                colors: isPressed
                                                    ? [Color(hex: 0xFFF6D6), p.brass]
                                                    : (inScale
                                                        ? [p.luthier.microGem, p.luthier.microGemDark]
                                                        : [Color(hex: 0x26222B), p.luthier.ebonyDark]),
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 2)
                                        .fill(LinearGradient(colors: [Color.white.opacity(inScale ? 0.34 : 0.14), Color.clear], startPoint: .top, endPoint: .bottom))
                                        .padding(.horizontal, 2)
                                        .padding(.top, 2)
                                        .padding(.bottom, 10)
                                }
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 8, bottomTrailingRadius: 8, topTrailingRadius: 3)
                                    .stroke(isPressed ? Color(hex: 0xFFFDF8) : (inScale ? p.luthier.sadaf : p.brass.opacity(milestone != nil ? 0.55 : 0.22)), lineWidth: isPressed ? 1.8 : (inScale ? 1.3 : 0.7))
                            )
                            .shadow(color: isPressed ? p.brass.opacity(0.55) : (inScale ? p.luthier.microGem.opacity(0.32) : .black.opacity(0.35)), radius: isPressed ? 2.5 : 4.5, y: isPressed ? 1.2 : 3.2)
                            .scaleEffect(y: isPressed ? 0.96 : 1.0, anchor: .top)
                            .offset(y: isPressed ? 2.2 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .frame(maxHeight: .infinity)

                // Lower tier: 17 alabaster-silk even steps (0, 2, 4 ... 32)
                HStack(spacing: 3) {
                    ForEach(evenSteps, id: \.self) { step in
                        let norm = step % 32
                        let isRoot = (step == 0 || step == 32)
                        let inScale = isRoot || activeSteps.contains(norm)
                        let milestone = milestone32Label(for: step)
                        let keyId = "32-\(step)"
                        let isPressed = ui.pressedKeyId == keyId
                        let cents = Double(step) * 37.5
                        let keycap = state.qwertyPlayEnabled ? qwertyLabelFor32Step(step) : nil

                        Button {
                            playEdoStep(step, divisions: 32, keyId: keyId, milestone: milestone)
                        } label: {
                            VStack(spacing: 2.5) {
                                if let milestone {
                                    Text(milestone)
                                        .font(.system(size: 8, weight: .heavy, design: .monospaced))
                                        .foregroundStyle(isRoot ? p.luthier.rootGemDark : p.brass)
                                        .padding(.top, 5)
                                }
                                Spacer(minLength: 0)
                                if inScale {
                                    Circle()
                                        .fill(isRoot ? p.luthier.rootGem : p.accentBlue)
                                        .frame(width: isRoot ? 9.5 : 7.2, height: isRoot ? 9.5 : 7.2)
                                }
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: false, palette: p)
                                }
                                Text("\(step)")
                                    .font(.system(size: 10.5, weight: isRoot ? .heavy : .bold, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0x241C14))
                                Text(String(format: "%.0f¢", cents))
                                    .font(.system(size: 7.5, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0x5A4C3C))
                                    .padding(.bottom, isPressed ? 6 : 9)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(
                                ZStack(alignment: .bottom) {
                                    UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 3)
                                        .fill(LinearGradient(colors: [Color(hex: 0xECE6DC), Color(hex: 0xFCF9F4), Color(hex: 0xE8DEC9)], startPoint: .top, endPoint: .bottom))
                                    UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 0)
                                        .fill(LinearGradient(colors: [Color.white.opacity(0.65), Color(hex: 0xC6B79F)], startPoint: .top, endPoint: .bottom))
                                        .frame(height: isPressed ? 2.5 : 6.5)
                                    if isPressed {
                                        UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 3)
                                            .fill(p.brass.opacity(0.36))
                                    }
                                }
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 3)
                                    .stroke(isPressed ? p.brass : (isRoot ? p.luthier.rootGem : (inScale ? p.accentBlue.opacity(0.65) : Color.black.opacity(0.18))), lineWidth: isPressed || isRoot ? 2.0 : (inScale ? 1.2 : 0.7))
                            )
                            .scaleEffect(y: isPressed ? 0.98 : 1.0, anchor: .top)
                            .offset(y: isPressed ? 2.4 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxHeight: .infinity)

                HStack(spacing: 12) {
                    Text("TECLADO 32-TET · 37.5¢ / PASSO (HÍBRIDO 7-LIMIT & 11-LIMIT)")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(p.brass.opacity(0.88))
                    Text("10/32 (3ª Neutra 375¢) · 13/32 (4ª 487.5¢) · 19/32 (5ª 712.5¢) · 27/32 (7ª Harmônica 1012.5¢)")
                        .font(.system(size: 8.5, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
                .padding(.top, 2)
            }
            .padding(.top, 6)
        }
    }

    /// Teclado 53-TET Holdriano (Koma Otomano-Turco · 22.6415¢/koma · 3 fileiras em terraço 0K–53K)
    private func sculptural53TETKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rmsEnergy = min(1.0, Double(state.dspRmsLevel) * 2.2)
        let activeSteps = projectedEdoSteps(for: entity, divisions: 53)
        let rows: [[Int]] = [
            Array(0...17),
            Array(18...35),
            Array(36...53)
        ]

        return VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 10)
                    .fill(LinearGradient(colors: [p.luthier.ebonyLight, p.luthier.ebony, p.luthier.ebonyDark], startPoint: .top, endPoint: .bottom))
                Rectangle()
                    .fill(LinearGradient(colors: [p.luthier.rootGem, p.brass, p.luthier.sadaf, p.luthier.microGem, p.luthier.rootGem], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 2.8)
                    .shadow(color: p.brass.opacity(0.38 + rmsEnergy * 0.45), radius: 5, y: 1)
            }
            .frame(height: 11)

            VStack(spacing: 5) {
                ForEach(Array(rows.enumerated()), id: \.offset) { rowIdx, rowSteps in
                    HStack(spacing: 3) {
                        ForEach(rowSteps, id: \.self) { koma in
                            let norm = koma % 53
                            let isRoot = (koma == 0 || koma == 53)
                            let inScale = isRoot || activeSteps.contains(norm)
                            let milestone = milestone53Label(for: koma)
                            let isLandmark = milestone != nil
                            let keyId = "53-\(koma)"
                            let isPressed = ui.pressedKeyId == keyId
                            let cents = Double(koma) * (1200.0 / 53.0)
                            let keycap = state.qwertyPlayEnabled ? qwertyLabelFor53Koma(koma) : nil

                            Button {
                                playEdoStep(koma, divisions: 53, keyId: keyId, milestone: milestone)
                            } label: {
                                VStack(spacing: 1.5) {
                                    if let milestone {
                                        Text(milestone)
                                            .font(.system(size: 7.0, weight: .heavy, design: .monospaced))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                            .foregroundStyle(isRoot ? Color(hex: 0xFFFDF8) : p.brass)
                                    }
                                    Spacer(minLength: 0)
                                    if let keycap {
                                        qwertyKeyBadge(keycap, darkSurface: isRoot || inScale || !p.isLight, palette: p)
                                    }
                                    Text("\(koma)K")
                                        .font(.system(size: 9.5, weight: isRoot || inScale ? .heavy : .semibold, design: .monospaced))
                                        .foregroundStyle(
                                            isRoot || inScale
                                                ? Color(hex: 0xFFFDF8)
                                                : (isLandmark ? p.ink : p.muted.opacity(0.85))
                                        )
                                    Text(String(format: "%.0f¢", cents))
                                        .font(.system(size: 6.8, design: .monospaced))
                                        .foregroundStyle(
                                            isRoot || inScale
                                                ? Color(hex: 0xFFFDF8).opacity(0.82)
                                                : p.muted.opacity(0.68)
                                        )
                                }
                                .padding(.vertical, 4)
                                .padding(.horizontal, 1.5)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(
                                                isPressed
                                                    ? p.brass
                                                    : (isRoot
                                                        ? p.luthier.rootGem
                                                        : (inScale
                                                            ? p.luthier.microGem
                                                            : (isLandmark
                                                                ? p.panel.opacity(p.isLight ? 0.85 : 0.56)
                                                                : p.panel.opacity(p.isLight ? 0.50 : 0.28))))
                                            )
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(LinearGradient(colors: [Color.white.opacity(isRoot || inScale ? 0.22 : 0.08), Color.clear], startPoint: .top, endPoint: .center))
                                    }
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(
                                            isPressed ? Color(hex: 0xFFFDF8) : (isRoot ? p.brass : (inScale ? p.luthier.sadaf : (isLandmark ? p.brass.opacity(0.45) : p.line.opacity(0.28)))),
                                            lineWidth: isPressed || isRoot ? 1.8 : (inScale ? 1.2 : 0.65)
                                        )
                                )
                                .shadow(color: isPressed ? p.brass.opacity(0.55) : (inScale ? p.luthier.microGem.opacity(0.28) : Color.clear), radius: isPressed ? 4 : 3)
                                .scaleEffect(y: isPressed ? 0.95 : 1.0, anchor: .top)
                                .offset(y: isPressed ? 1.8 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, CGFloat(rowIdx) * 3)
                    .frame(maxHeight: .infinity)
                }

                HStack(spacing: 10) {
                    Text("TECLADO 53-TET HOLDRIANO (22.64¢ / KOMA)")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(p.brass.opacity(0.88))
                    if state.qwertyPlayEnabled {
                        HStack(spacing: 3) {
                            ForEach(Array(["0K–17K", "18K–35K", "36K–53K"].enumerated()), id: \.offset) { bIdx, bLabel in
                                let active = ui.koma53Bank == bIdx
                                Button(bLabel) {
                                    ui.koma53Bank = bIdx
                                }
                                .font(.system(size: 8, weight: active ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(active ? p.brass : p.ink.opacity(0.08)))
                                .foregroundStyle(active ? p.ground : p.ink)
                                .buttonStyle(.plain)
                            }
                        }
                        Text("QWERTY: Q–O / A–L · [ / ] Banco · Z/X Oitava")
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundStyle(p.muted)
                    } else {
                        Text("Bakiye 4K · K.Müc 5K · B.Müc 8K · Tanini 9K · Segâh 16K · 4ª (4:3) 22K · 5ª (3:2) 31K")
                            .font(.system(size: 8.5, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                }
                .padding(.top, 1)
            }
            .padding(.top, 5)
        }
    }

    /// Teclado Dinâmico N-EDO / Scala (.scl) em Matéria dos Sonhos (qualquer divisão 5–72 EDO ou tabela de cents importada)
    private func sculpturalDynamicEDOKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rmsEnergy = min(1.0, Double(state.dspRmsLevel) * 2.2)
        let entries = activeDynamicEntries()
        let isCustomScala = state.useCustomCentsMode && !state.customCentsTable.isEmpty
        let divisions = max(5, min(72, isCustomScala ? state.customCentsTable.count : state.customEdoDivisions))
        let activeSteps = projectedEdoSteps(for: entity, divisions: divisions)
        let rowCount = entries.count <= 14 ? 1 : (entries.count <= 28 ? 2 : 3)
        let perRow = Int(ceil(Double(entries.count) / Double(rowCount)))
        let rows: [[(step: Int, cents: Double, label: String)]] = (0..<rowCount).map { r in
            let start = r * perRow
            let end = min(entries.count, start + perRow)
            return start < end ? Array(entries[start..<end]) : []
        }.filter { !$0.isEmpty }

        return VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 10)
                    .fill(LinearGradient(colors: [p.luthier.ebonyLight, p.luthier.ebony, p.luthier.ebonyDark], startPoint: .top, endPoint: .bottom))
                Rectangle()
                    .fill(LinearGradient(colors: [p.accentBlue, p.brass, p.micro, p.accentBlue], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 2.8)
                    .shadow(color: p.brass.opacity(0.38 + rmsEnergy * 0.45), radius: 5, y: 1)
            }
            .frame(height: 11)

            VStack(spacing: 5) {
                ForEach(Array(rows.enumerated()), id: \.offset) { rowIdx, rowEntries in
                    HStack(spacing: 3.5) {
                        ForEach(rowEntries, id: \.step) { entry in
                            let isRoot = (entry.step == 0 || entry.cents >= 1199.0)
                            let inScale = isRoot || isCustomScala || activeSteps.contains(entry.step % divisions)
                            let keyId = "dyn-\(entry.step)"
                            let isPressed = ui.pressedKeyId == keyId
                            let keycap = qwertyBadgeLabel(forStep: entry.step)

                            Button {
                                playDynamicEntry(entry)
                            } label: {
                                VStack(spacing: 2) {
                                    Spacer(minLength: 0)
                                    if let keycap {
                                        qwertyKeyBadge(keycap, darkSurface: isRoot || inScale || !p.isLight, palette: p)
                                    }
                                    Text(entry.label)
                                        .font(.system(size: entries.count > 36 ? 8.8 : 10.2, weight: isRoot || inScale ? .heavy : .semibold, design: .monospaced))
                                        .foregroundStyle(isRoot || inScale ? Color(hex: 0xFFFDF8) : p.ink)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                    Text(String(format: "%.0f¢", entry.cents))
                                        .font(.system(size: 7.4, design: .monospaced))
                                        .foregroundStyle(isRoot || inScale ? Color(hex: 0xFFFDF8).opacity(0.84) : p.muted)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 5)
                                .padding(.horizontal, 2)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .fill(
                                                isPressed
                                                    ? p.brass
                                                    : (isRoot
                                                        ? p.luthier.rootGem
                                                        : (inScale
                                                            ? p.luthier.microGem
                                                            : p.panel.opacity(p.isLight ? 0.62 : 0.34)))
                                            )
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .fill(LinearGradient(colors: [Color.white.opacity(isRoot || inScale ? 0.22 : 0.08), Color.clear], startPoint: .top, endPoint: .center))
                                    }
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(isPressed ? Color(hex: 0xFFFDF8) : (isRoot ? p.brass : (inScale ? p.luthier.sadaf : p.line.opacity(0.32))), lineWidth: isPressed || isRoot ? 1.8 : (inScale ? 1.2 : 0.7))
                                )
                                .shadow(color: isPressed ? p.brass.opacity(0.55) : (inScale ? p.luthier.microGem.opacity(0.28) : Color.clear), radius: isPressed ? 4 : 3)
                                .scaleEffect(y: isPressed ? 0.96 : 1.0, anchor: .top)
                                .offset(y: isPressed ? 1.8 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, CGFloat(rowIdx) * 3)
                    .frame(maxHeight: .infinity)
                }

                HStack(spacing: 10) {
                    Text(isCustomScala ? "TECLADO DINÂMICO SCALA / CENTS (\(state.customCentsTable.count) GRAUS)" : "TECLADO DINÂMICO \(divisions)-EDO (\(String(format: "%.2f", 1200.0 / Double(divisions)))¢ / PASSO)")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(p.brass.opacity(0.88))
                    Text(state.qwertyPlayEnabled ? "QWERTY: 4 fileiras lineares · Shift = Forte · Option = +50¢ · Espaço = Sustain" : "Ative QWERTY ou ajuste o EDO / importe um arquivo .scl")
                        .font(.system(size: 8.3, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
                .padding(.top, 1)
            }
            .padding(.top, 5)
        }
    }

    private func polarDiagramView(size: CGFloat, palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let divisions = (ui.keyboardLayout == .dynamicEDO)
            ? max(5, min(72, state.useCustomCentsMode && !state.customCentsTable.isEmpty ? state.customCentsTable.count : state.customEdoDivisions))
            : ui.keyboardLayout.edoDivisions
        let projectedSet = projectedEdoSteps(for: entity, divisions: divisions)
        let sortedProjected = projectedSet.sorted()

        return TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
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

                // Perimeter graduation ticks (adaptive to 12, 24, 32, or 53 divisions)
                for tick in 0..<divisions {
                    let a = -Double.pi / 2.0 + (Double(tick) / Double(divisions)) * 2.0 * Double.pi
                    let isMajor: Bool
                    if divisions == 12 {
                        isMajor = true
                    } else if divisions == 24 {
                        isMajor = (tick % 2 == 0)
                    } else if divisions == 32 {
                        isMajor = (tick % 4 == 0) || milestone32Label(for: tick) != nil
                    } else {
                        isMajor = milestone53Label(for: tick) != nil
                    }
                    let r0 = radius + (isMajor ? 2.0 : 3.5)
                    let r1 = radius + (isMajor ? 7.5 : 5.2)
                    var tp = Path()
                    tp.move(to: CGPoint(x: center.x + cos(a) * r0, y: center.y + sin(a) * r0))
                    tp.addLine(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
                    ctx.stroke(tp, with: .color((isMajor ? p.brass : p.micro).opacity(isMajor ? 0.56 : 0.28)), lineWidth: isMajor ? 1.1 : 0.65)
                }

                // Active scale polygon
                var poly = Path()
                if divisions == 24 {
                    for (idx, step) in entity.steps24.enumerated() {
                        let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                        let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                        if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
                    }
                } else {
                    for (idx, step) in sortedProjected.enumerated() {
                        let angle = -Double.pi / 2.0 + (Double(step) / Double(divisions)) * 2.0 * Double.pi
                        let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                        if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
                    }
                }
                poly.closeSubpath()
                ctx.fill(poly, with: .color(p.brass.opacity(0.15)))
                ctx.stroke(poly, with: .color(p.brass.opacity(0.88)), lineWidth: 1.7)

                // Degree nodes
                for step in 0..<divisions {
                    let angle = -Double.pi / 2.0 + (Double(step) / Double(divisions)) * 2.0 * Double.pi
                    let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    let inScale: Bool
                    let isRoot: Bool
                    let isMicro: Bool
                    let lbl: String
                    if divisions == 12 {
                        inScale = projectedSet.contains(step)
                        isRoot = (step == 0)
                        isMicro = false
                        lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step * 2)
                    } else if divisions == 24 {
                        inScale = entity.contains(quarterToneFromRoot: step)
                        isRoot = step == entity.activeRootOffsetQ
                        isMicro = step % 2 != 0
                        lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                    } else {
                        inScale = projectedSet.contains(step)
                        isRoot = (step == 0)
                        isMicro = (divisions == 32 ? step % 2 != 0 : milestone53Label(for: step) == nil)
                        lbl = divisions == 53 ? "\(step)K" : "\(step)"
                    }

                    let isPlaying = state.lastPlayedHz > 0 && state.lastPlayedLabel.contains(lbl)
                    let r: CGFloat = isRoot ? 8.0 : (inScale ? (divisions == 53 ? 5.0 : 5.8) : (divisions == 53 ? 1.6 : 2.3))
                    if isPlaying && inScale {
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: pt.x - 13, y: pt.y - 13, width: 26, height: 26)),
                            with: .radialGradient(Gradient(colors: [p.brass.opacity(0.45), Color.clear]), center: pt, startRadius: 2, endRadius: 13)
                        )
                    }
                    let dot = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                    ctx.fill(dot, with: .color(isRoot ? p.luthier.rootGem : (inScale ? (isMicro ? p.luthier.microGem : p.ink) : p.muted.opacity(0.24))))
                    if isRoot || isPlaying {
                        ctx.stroke(dot, with: .color(p.brass), lineWidth: 1.4)
                    }

                    if inScale {
                        let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 17), y: center.y + sin(angle) * (radius + 17))
                        ctx.draw(
                            Text(lbl).font(.system(size: divisions == 53 ? 8.5 : 9.5, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)),
                            at: lblPt
                        )
                    }
                }

                ctx.draw(
                    Text(entity.shortName).font(.system(size: 13.5, weight: .bold, design: .serif)).foregroundStyle(p.brass),
                    at: CGPoint(x: center.x, y: center.y - 7)
                )
                ctx.draw(
                    Text("\(divisions)-TET")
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
                        let step = Int(round((angle / (2.0 * Double.pi)) * Double(divisions))) % divisions
                        if divisions == 12 {
                            let q = state.microOctaveBaseQ + state.rootQ + step * 2
                            ui.pulseKeyPress("12-\(q)")
                            state.playNote(quarterTone: q)
                        } else if divisions == 24 {
                            let q = state.microOctaveBaseQ + state.rootQ + step
                            ui.pulseKeyPress("24-\(q)")
                            state.playNote(quarterTone: q)
                        } else {
                            let ms = divisions == 32 ? milestone32Label(for: step) : milestone53Label(for: step)
                            playEdoStep(step, divisions: divisions, keyId: "\(divisions)-\(step)", milestone: ms)
                        }
                    }
            )
        }
    }
}
