import Combine
import SwiftUI
import UniformTypeIdentifiers

enum MicroKeyboardLayout: String, CaseIterable, Identifiable {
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

final class MicroLabPortalUI: ObservableObject {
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
    @StateObject var capsule = SayrCapsuleController()
    @StateObject var ui = MicroLabPortalUI()

    let whiteOffsets: [Int] = [0, 4, 8, 10, 14, 18, 22, 24, 28, 32, 34, 38, 42, 46, 48]
    let blackKeys: [(q: Int, pos: CGFloat)] = [
        (2, 0.70), (6, 1.70), (12, 3.70), (16, 4.70), (20, 5.70),
        (26, 7.70), (30, 8.70), (36, 10.70), (40, 11.70), (44, 12.70)
    ]
    let quarterKeys: [(q: Int, pos: CGFloat)] = [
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
                    SayrCommandSegment(id: 0, icon: "hexagon", kicker: SayrStrings.t("capsule.microlab.system", lang: state.appLanguage), value: state.useCustomCentsMode ? "\(state.customEdoDivisions)-EDO" : state.temperament.name, popoverWidth: 520, popoverMaxHeight: 360),
                    SayrCommandSegment(id: 1, icon: "music.note.list", kicker: "\(entity.mode.label) & \(SayrStrings.t("label.root", lang: state.appLanguage))", value: "\(entity.shortName) · \(state.currentRoot.label)", popoverWidth: 720, popoverMaxHeight: 620),
                    SayrCommandSegment(id: 2, icon: "pianokeys", kicker: SayrStrings.t("capsule.microlab.keyboard", lang: state.appLanguage), value: "\(ui.keyboardLayout.rawValue) · \(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)) · \(state.qwertyPlayEnabled ? state.microLabQwertyProfile.shortLabel : "QWERTY Off")", popoverWidth: 600, popoverMaxHeight: 520),
                    SayrCommandSegment(id: 3, icon: "slider.horizontal.3", kicker: SayrStrings.t("capsule.timbre_fx", lang: state.appLanguage), value: state.droneEnabled ? "\(state.acousticTimbre.name) · Drone" : state.acousticTimbre.name, popoverWidth: 460, popoverMaxHeight: 520)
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
                let labH = ui.visualLabTab == 0
                    ? max(142, min(geo.size.height * (state.useCustomCentsMode ? 0.30 : 0.34), 182))
                    : max(168, min(geo.size.height * (state.useCustomCentsMode ? 0.38 : 0.44), 232))
                VStack(spacing: 10) {
                    if !ui.focusKeyboard {
                        VStack(spacing: 8) {
                            // Floating Lab Switcher Pill (Centered when it fits, scrollable when narrow)
                            let labSwitcher = HStack(spacing: 2) {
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
                            ViewThatFits(in: .horizontal) {
                                labSwitcher
                                    .frame(maxWidth: .infinity, alignment: .center)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    labSwitcher
                                }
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

                    // Floating Stage Clarity + Legend Pill (Centered when it fits, scrollable when narrow)
                    let midStageBar = HStack(spacing: 10) {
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

                        Divider().frame(height: 15).overlay(p.line)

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
                    ViewThatFits(in: .horizontal) {
                        midStageBar
                            .frame(maxWidth: .infinity, alignment: .center)
                        ScrollView(.horizontal, showsIndicators: false) {
                            midStageBar
                        }
                    }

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
            .clipped()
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
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .onAppear { installMicroLabQwertyHandler() }
        .onDisappear {
            state.microLabKeyHandler = nil
            state.microLabModifierKeyHandler = nil
            state.microLabKeyUpHandler = nil
        }
    }

    // MARK: - Helpers & Sculptural Borderless 24-TET Keyboard

    func togglePill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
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

    func labTabPill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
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

    func legendDot(_ label: String, color: Color, palette p: SayrPalette) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(p.muted)
        }
    }

    func customEdoEditorStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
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

    // MARK: - 32-TET & 53-TET Projection + Playback Helpers

    func projectedEdoSteps(for entity: ActiveEntitySnapshot, divisions: Int) -> Set<Int> {
        var out = Set<Int>()
        for step24 in entity.steps24 {
            let exactCents = Double(step24 * 50) + state.temperament.centsOffset(forRelativeQ: step24)
            let mapped = Int(round((exactCents / 1200.0) * Double(divisions))) % divisions
            out.insert((mapped + divisions) % divisions)
        }
        return out
    }

    @discardableResult
    func playEdoStep(_ step: Int, divisions: Int, keyId: String, milestone: String? = nil) -> Double {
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
    func playDynamicEntry(_ entry: (step: Int, cents: Double, label: String)) -> Double {
        ui.pulseKeyPress("dyn-\(entry.step)")
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
        let freq = rootHz * pow(2.0, entry.cents / 1200.0)
        state.audio.playPluck(frequencyHz: freq, velocity: 0.88)
        state.lastPlayedLabel = String(format: "%@ (%.0f¢)", entry.label, entry.cents)
        state.lastPlayedHz = freq
        return freq
    }

    func milestone32Label(for step: Int) -> String? {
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

    func milestone53Label(for step: Int) -> String? {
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
    func sculptural32TETKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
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
    func sculptural53TETKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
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
    func sculpturalDynamicEDOKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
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

    func polarDiagramView(size: CGFloat, palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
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
