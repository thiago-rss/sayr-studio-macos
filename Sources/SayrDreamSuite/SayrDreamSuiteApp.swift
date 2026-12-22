import SwiftUI
import AppKit
import Foundation

// MARK: - Sayr Dream Suite · Observatório Óptico-Cinético (Standalone macOS + 4 Dream AUv3s)

enum DreamLayoutMode: String, CaseIterable, Identifiable {
    case single = "1×1"
    case split = "2×1"
    case quad = "2×2"
    var id: String { rawValue }
}

enum DreamRackTab: String, CaseIterable, Identifiable {
    case xy = "XY Macro"
    case spatial3d = "3D HRTF"
    case patchbay = "Patchbay"
    case stage = "Perfis & Palco"
    case auv3 = "4 AUv3s Dream"
    var id: String { rawValue }
}

struct DreamIqaPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let ratios: [Double]
}

struct DreamSessionProfile: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let layout: DreamLayoutMode
    let activeEngine: DreamEngineId
    let iqaId: String
    let bpm: Double
    let macroX: Double
    let macroY: Double
    let bodyMaterial: String
    let bodyGeometry: DreamBodyGeometry
    let opticPalette: String
    let kinetixMode: String
}

extension DreamEngineId {
    var iconResourceName: String {
        switch self {
        case .tape: return "tape-icon"
        case .kinetix: return "kinetix-icon"
        case .body: return "body-icon"
        case .optic: return "optic-icon"
        }
    }
}

@MainActor
final class DreamSuiteObservatoryState: ObservableObject {
    static let iqas: [DreamIqaPreset] = [
        DreamIqaPreset(id: "samai", name: "Sama'i 10/8", ratios: [1.0, 1.25, 1.5, 2.0]),
        DreamIqaPreset(id: "aksak", name: "Aksak 9/8", ratios: [1.0, 1.125, 1.5, 2.25]),
        DreamIqaPreset(id: "dawr", name: "Dawr Hindi 7/8", ratios: [1.0, 1.167, 1.75, 2.0]),
        DreamIqaPreset(id: "jurjina", name: "Jurjina 10/16", ratios: [1.0, 1.25, 1.6, 2.5]),
        DreamIqaPreset(id: "maqsum", name: "Maqsum 4/4", ratios: [1.0, 1.5, 2.0, 4.0])
    ]

    static let profiles: [DreamSessionProfile] = [
        DreamSessionProfile(
            id: "oudista", title: "Oudista & Maqam",
            subtitle: "Sama'i 10/8 · Monólito Cedro Astral · Pitch Lock ativo",
            layout: .split, activeEngine: .tape, iqaId: "samai", bpm: 92,
            macroX: 0.38, macroY: 0.56, bodyMaterial: "Cedro Astral", bodyGeometry: .monolith,
            opticPalette: "Âmbar · Senoide", kinetixMode: "Órbita"
        ),
        DreamSessionProfile(
            id: "spectral", title: "Escultor Espectral",
            subtitle: "Matriz 2×2 · Prancheta Prismática + Cristal Vazio · Möbius",
            layout: .quad, activeEngine: .optic, iqaId: "aksak", bpm: 108,
            macroX: 0.68, macroY: 0.72, bodyMaterial: "Cristal Vazio", bodyGeometry: .plate,
            opticPalette: "Violeta · Banda", kinetixMode: "Colisor"
        ),
        DreamSessionProfile(
            id: "live", title: "Performance ao Vivo",
            subtitle: "Clock 118 BPM · Kinetix Audio-Trigger + Vórtice de Oricalco",
            layout: .quad, activeEngine: .kinetix, iqaId: "maqsum", bpm: 118,
            macroX: 0.55, macroY: 0.80, bodyMaterial: "Oricalco", bodyGeometry: .tube,
            opticPalette: "Ciano · Ímpares", kinetixMode: "Pêndulo"
        )
    ]

    static func defaultOpticStrokes() -> [DreamOpticStroke] {
        // 3 calligraphic harmonic ribbons inspired by optic-canvas.js presets
        let s1: [CGPoint] = (0...20).map { i in
            let u = Double(i) / 20.0
            let x = 0.08 + u * 0.84
            let y = 0.56 - 0.22 * sin(u * Double.pi * 1.4) + 0.05 * cos(u * Double.pi * 4.0)
            return CGPoint(x: x, y: y)
        }
        let s2: [CGPoint] = (0...18).map { i in
            let u = Double(i) / 18.0
            let x = 0.14 + u * 0.72
            let y = 0.72 - 0.14 * sin(u * Double.pi * 2.1 + 0.6)
            return CGPoint(x: x, y: y)
        }
        let s3: [CGPoint] = (0...16).map { i in
            let u = Double(i) / 16.0
            let x = 0.22 + u * 0.62
            let y = 0.30 + 0.12 * sin(u * Double.pi * 1.8)
            return CGPoint(x: x, y: y)
        }
        return [
            DreamOpticStroke(points: s1, pigmentIndex: 0),
            DreamOpticStroke(points: s2, pigmentIndex: 1),
            DreamOpticStroke(points: s3, pigmentIndex: 2)
        ]
    }

    @Published var themeId: String = "santuario_sonhos"
    @Published var railExpanded: Bool = true
    @Published var activeEngine: DreamEngineId = .tape
    @Published var secondaryEngine: DreamEngineId = .kinetix
    @Published var layoutMode: DreamLayoutMode = .quad
    @Published var rackExpanded: Bool = true
    @Published var activeRackTab: DreamRackTab = .xy

    // Master Clock & Limiter
    @Published var clockRunning: Bool = true
    @Published var bpm: Double = 100.0
    @Published var limiterEnabled: Bool = true
    private var lastTapDate: Date? = nil

    // Engine Parameters (1:1 with Web Dream Suite v4.1)
    @Published var tapeIqaId: String = "samai"
    @Published var tapeVarispeed24: Int = 0
    @Published var tapeOxidation: Double = 0.28
    @Published var tapeFreeze: Bool = false
    @Published var tapeReverse: Bool = false
    @Published var tapeActiveOrbit: Int = 0
    @Published var tapeScrubOffset: Double = 0.0

    @Published var kinetixMode: String = "Órbita"
    @Published var kinetixAudioDriven: Bool = true
    @Published var kinetixShockDate: Date = .distantPast

    @Published var bodyMaterial: String = "Cedro Astral"
    @Published var bodyGeometry: DreamBodyGeometry = .monolith
    @Published var bodyPitchLock: Bool = true
    @Published var bodyDecaySec: Double = 2.6
    @Published var bodyUserRotY: Double = 0.0
    @Published var bodyUserRotX: Double = 0.0
    @Published var bodyStrikeDate: Date = .distantPast

    @Published var opticPalette: String = "Âmbar · Senoide"
    @Published var opticSidechainOn: Bool = true
    @Published var opticStrokes: [DreamOpticStroke] = DreamSuiteObservatoryState.defaultOpticStrokes()
    private var opticPigmentCounter: Int = 3

    // Cockpit Rack Controls
    @Published var macroX: Double = 0.50
    @Published var macroY: Double = 0.50
    @Published var macroCurve: String = "S-Curve"
    @Published var spatial3DEnabled: Bool = true
    @Published var spatialAzimuthDeg: Double = 32.0
    @Published var spatialElevationDeg: Double = 12.0
    @Published var spatialAutoOrbitHz: Double = 0.14

    // Live Production Hub MTS-ESP SharedVault Sync
    @Published var hubTuningLabel: String = "Modo Autônomo · 24-TET (A4 440 Hz)"
    @Published var hubSynced: Bool = false
    private var vaultTimer: Timer?

    var theme: DreamObservatoryTheme {
        DreamObservatoryTheme.all.first(where: { $0.id == themeId }) ?? DreamObservatoryTheme.all[0]
    }

    var currentIqa: DreamIqaPreset {
        Self.iqas.first(where: { $0.id == tapeIqaId }) ?? Self.iqas[0]
    }

    init() {
        pollSharedVaultTuning()
        vaultTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pollSharedVaultTuning()
            }
        }
    }

    deinit {
        vaultTimer?.invalidate()
    }

    func pollSharedVaultTuning() {
        let fm = FileManager.default
        let candidateURLs: [URL] = {
            var list: [URL] = []
            if let grp = fm.containerURL(forSecurityApplicationGroupIdentifier: SayrSharedVaultTuningWatcher.appGroupID) {
                list.append(grp.appendingPathComponent("SayrSharedVault/\(SayrSharedVaultTuningWatcher.fileName)"))
            }
            if let appSup = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
                list.append(appSup.appendingPathComponent("SayrAudioLabs/SharedVault/\(SayrSharedVaultTuningWatcher.fileName)"))
            }
            return list
        }()

        for url in candidateURLs {
            if let snap = SayrSharedVaultTuningWatcher.loadSnapshot(from: url) {
                hubSynced = true
                hubTuningLabel = "Hub MTS-ESP: \(snap.name) · A4 \(Int(snap.a4Hz)) Hz"
                return
            }
        }
        hubSynced = false
        hubTuningLabel = "Modo Autônomo · 24-TET (A4 440 Hz)"
    }

    func tapTempo() {
        let now = Date()
        if let prev = lastTapDate {
            let dt = now.timeIntervalSince(prev)
            if dt > 0.25 && dt < 1.8 {
                bpm = max(40, min(220, round(60.0 / dt)))
            }
        }
        lastTapDate = now
    }

    func applyProfile(_ p: DreamSessionProfile) {
        layoutMode = p.layout
        activeEngine = p.activeEngine
        tapeIqaId = p.iqaId
        bpm = p.bpm
        macroX = p.macroX
        macroY = p.macroY
        bodyMaterial = p.bodyMaterial
        bodyGeometry = p.bodyGeometry
        opticPalette = p.opticPalette
        kinetixMode = p.kinetixMode
    }

    func selectEngine(_ id: DreamEngineId) {
        if id != activeEngine {
            secondaryEngine = activeEngine
            activeEngine = id
        }
    }

    func beginOpticStroke(at pt: CGPoint) {
        let stroke = DreamOpticStroke(points: [pt], pigmentIndex: opticPigmentCounter % 8)
        opticPigmentCounter += 1
        opticStrokes.append(stroke)
        if opticStrokes.count > 12 {
            opticStrokes.removeFirst()
        }
    }

    func appendOpticPoint(_ pt: CGPoint) {
        guard !opticStrokes.isEmpty else {
            beginOpticStroke(at: pt)
            return
        }
        let lastIdx = opticStrokes.count - 1
        if let prev = opticStrokes[lastIdx].points.last {
            let dist = hypot(pt.x - prev.x, pt.y - prev.y)
            if dist < 0.012 { return }
        }
        opticStrokes[lastIdx].points.append(pt)
    }

    func clearOpticStrokes() {
        opticStrokes.removeAll()
    }

    func restoreOpticStrokes() {
        opticStrokes = Self.defaultOpticStrokes()
    }

    func mirrorOpticStrokes() {
        let mirrored = opticStrokes.map { st in
            DreamOpticStroke(points: st.points.map { CGPoint(x: $0.x, y: max(0.05, min(0.95, 1.0 - $0.y))) }, pigmentIndex: (st.pigmentIndex + 3) % 8)
        }
        opticStrokes = Array((opticStrokes + mirrored).suffix(12))
    }

    func canonOpticStrokes() {
        let canon = opticStrokes.map { st in
            DreamOpticStroke(points: st.points.map { CGPoint(x: ($0.x + 0.22).truncatingRemainder(dividingBy: 1.0), y: max(0.05, min(0.95, $0.y - 0.08))) }, pigmentIndex: (st.pigmentIndex + 2) % 8)
        }
        opticStrokes = Array((opticStrokes + canon).suffix(12))
    }

    func openProductionHubIfInstalled() {
        let candidates = [
            "/Applications/Sayr Production Hub.app",
            Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Sayr Production Hub.app").path
        ]
        for path in candidates where FileManager.default.fileExists(atPath: path) {
            NSWorkspace.shared.open(URL(fileURLWithPath: path))
            return
        }
    }
}

struct DreamSuiteContentView: View {
    @StateObject private var state = DreamSuiteObservatoryState()
    @StateObject private var auHost = DreamSuiteAUv3Host()

    var body: some View {
        let th = state.theme
        HStack(spacing: 0) {
            observatoryRail(th: th)

            Divider().overlay(th.border.opacity(0.6))

            VStack(spacing: 0) {
                pulseTopBar(th: th)

                Divider().overlay(th.border.opacity(0.6))

                // Main Observatory Stage (Always Unobstructed — AUv3s open in Dedicated Native Windows)
                ZStack {
                    DreamObservatoryBackdrop(theme: th, activeAccent: state.activeEngine.signatureColor)
                    stageGrid(th: th)
                        .padding(16)
                }

                if state.rackExpanded {
                    Divider().overlay(th.border.opacity(0.65))
                    cockpitRack(th: th)
                }
            }
        }
        .preferredColorScheme(th.isLight ? .light : .dark)
        .frame(minWidth: 1120, minHeight: 740)
    }

    // MARK: - [L] Observatory Lateral Rail (Illuminated Manuscript Craft)

    private func observatoryRail(th: DreamObservatoryTheme) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                SayrBundleEmblemView(
                    resourceName: "dream-suite-emblem",
                    fallbackSymbol: "sparkles",
                    accent: DreamObservatoryTheme.sayrGold,
                    size: 32
                )
                if state.railExpanded {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("OBSERVATORY · v4.1")
                            .font(SayrManuscriptType.numeral(7.8))
                            .tracking(1.4)
                            .foregroundStyle(DreamObservatoryTheme.sayrGold.opacity(0.85))
                        Text("Dream Suite")
                            .font(SayrManuscriptType.display(17.5, italic: false))
                            .foregroundStyle(th.text)
                    }
                }
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { state.railExpanded.toggle() }
                } label: {
                    Image(systemName: state.railExpanded ? "sidebar.left" : "sidebar.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(th.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.top, 16)

            SayrCrownPurflingBar(accent: DreamObservatoryTheme.sayrGold, secondary: th.violet)

            if state.railExpanded {
                Text("Instrumentos do Observatório")
                    .font(SayrManuscriptType.editorial(10.5, italic: true))
                    .foregroundStyle(th.muted)
                    .padding(.horizontal, 14)
            }

            VStack(spacing: 7) {
                ForEach(DreamEngineId.allCases) { eng in
                    let isSelected = state.activeEngine == eng
                    let isOpen = auHost.isOpen(eng)
                    let rowShape = SayrChamferedShape(chamfer: 5.5)
                    Button {
                        state.selectEngine(eng)
                    } label: {
                        HStack(spacing: 10) {
                            SayrBundleEmblemView(
                                resourceName: eng.iconResourceName,
                                fallbackSymbol: eng.symbol,
                                accent: eng.signatureColor,
                                size: 22
                            )
                            if state.railExpanded {
                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(eng.title)
                                        .font(SayrManuscriptType.display(12.5, italic: false))
                                        .foregroundStyle(isSelected ? th.text : th.text.opacity(0.84))
                                    Text(eng.subtitle)
                                        .font(SayrManuscriptType.editorial(10.0, italic: true))
                                        .foregroundStyle(isSelected ? eng.signatureColor.opacity(0.95) : th.muted)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Circle()
                                    .fill(isOpen ? DreamObservatoryTheme.sayrGold : eng.signatureColor.opacity(isSelected ? 0.95 : 0.45))
                                    .frame(width: 5.5, height: 5.5)
                                    .shadow(color: isOpen ? DreamObservatoryTheme.sayrGold.opacity(0.8) : .clear, radius: 4)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8.5)
                        .background(
                            rowShape.fill(
                                isSelected
                                    ? LinearGradient(colors: [eng.signatureColor.opacity(0.16), th.surface2.opacity(0.65)], startPoint: .leading, endPoint: .trailing)
                                    : LinearGradient(colors: [th.surface2.opacity(0.32), .clear], startPoint: .leading, endPoint: .trailing)
                            )
                        )
                        .overlay(
                            rowShape.stroke(isSelected ? DreamObservatoryTheme.sayrGold.opacity(0.68) : th.border.opacity(0.35), lineWidth: isSelected ? 0.95 : 0.7)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)

            Divider().overlay(th.border.opacity(0.38))

            if state.railExpanded {
                Text("Disposição do Palco")
                    .font(SayrManuscriptType.editorial(10.5, italic: true))
                    .foregroundStyle(th.muted)
                    .padding(.horizontal, 14)
            }

            HStack(spacing: 5) {
                ForEach(DreamLayoutMode.allCases) { mode in
                    let active = state.layoutMode == mode
                    let cell = SayrChamferedShape(chamfer: 4.0)
                    Button(mode.rawValue) {
                        withAnimation(.easeInOut(duration: 0.2)) { state.layoutMode = mode }
                    }
                    .font(SayrManuscriptType.numeral(10.0))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(cell.fill(active ? th.accent.opacity(0.20) : th.surface2.opacity(0.45)))
                    .foregroundStyle(active ? th.text : th.muted)
                    .overlay(cell.stroke(active ? DreamObservatoryTheme.sayrGold.opacity(0.75) : th.border.opacity(0.4), lineWidth: 0.85))
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // 6 Exclusive Observatory Themes Picker
            if state.railExpanded {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Câmara Óptica · 6 Temas")
                        .font(SayrManuscriptType.editorial(10.2, italic: true))
                        .foregroundStyle(th.muted)
                    HStack(spacing: 7) {
                        ForEach(DreamObservatoryTheme.all) { preset in
                            let active = preset.id == state.themeId
                            Button {
                                withAnimation(.easeInOut(duration: 0.25)) { state.themeId = preset.id }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(LinearGradient(colors: [preset.accent, preset.bg], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 20, height: 20)
                                    Circle()
                                        .stroke(active ? DreamObservatoryTheme.sayrGold : th.border.opacity(0.7), lineWidth: active ? 1.8 : 0.8)
                                        .frame(width: 20, height: 20)
                                }
                            }
                            .buttonStyle(.plain)
                            .help(preset.name)
                        }
                    }
                    Text(th.name)
                        .font(SayrManuscriptType.editorial(11.0, italic: true))
                        .foregroundStyle(DreamObservatoryTheme.sayrGold)
                }
                .padding(11)
                .background(th.surface2.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(DreamObservatoryTheme.sayrGold.opacity(0.24), lineWidth: 0.8))
                .padding(.horizontal, 10)
            }

            SayrGlassActionButton(
                title: state.railExpanded ? (state.rackExpanded ? "Recolher Cockpit" : "Abrir Cockpit") : "",
                icon: state.rackExpanded ? "chevron.down" : "chevron.up",
                accent: DreamObservatoryTheme.sayrGold
            ) {
                withAnimation(.easeInOut(duration: 0.2)) { state.rackExpanded.toggle() }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 12)
        }
        .frame(width: state.railExpanded ? 222 : 66)
        .background(th.surface)
    }

    // MARK: - [A] Pulse Top Bar (Master Clock + Hub MTS-ESP Sync + Limiter)

    private func pulseTopBar(th: DreamObservatoryTheme) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 9) {
                SayrBundleEmblemView(
                    resourceName: state.activeEngine.iconResourceName,
                    fallbackSymbol: state.activeEngine.symbol,
                    accent: state.activeEngine.signatureColor,
                    size: 22
                )
                Text(state.activeEngine.title)
                    .font(SayrManuscriptType.display(15.5, italic: false))
                    .foregroundStyle(th.text)
                Text("— \(state.activeEngine.subtitle)")
                    .font(SayrManuscriptType.editorial(12.0, italic: true))
                    .foregroundStyle(th.muted)
            }

            Spacer()

            // Master Clock Strip
            HStack(spacing: 8) {
                SayrGlassActionButton(
                    title: state.clockRunning ? "Pausar" : "Clock",
                    icon: state.clockRunning ? "pause.fill" : "play.fill",
                    accent: th.accent,
                    prominent: state.clockRunning
                ) {
                    state.clockRunning.toggle()
                }

                SayrPulseLED(color: state.clockRunning ? th.cyan : th.muted, active: state.clockRunning, size: 5.5)

                SayrLuminousFader(
                    label: "",
                    value: $state.bpm,
                    range: 40...220,
                    accent: th.accent,
                    format: "%.0f BPM",
                    displayScale: 1,
                    labelWidth: 0
                )
                .frame(width: 170)

                SayrGlassActionButton(title: "Tap", icon: "hand.tap", accent: th.cyan) {
                    state.tapTempo()
                }
            }

            Spacer()

            if !auHost.openEngines.isEmpty {
                SayrGlassActionButton(
                    title: "\(auHost.openEngines.count) AUv3\(auHost.openEngines.count > 1 ? "s" : "")",
                    icon: "macwindow.on.rectangle",
                    accent: DreamObservatoryTheme.sayrGold
                ) {
                    auHost.closeAllWindows()
                }
                .help("Clique para fechar todas as janelas AUv3 abertas")
            }

            // Hub MTS-ESP Integration Badge & Limiter
            Button {
                state.openProductionHubIfInstalled()
            } label: {
                let badgeShape = SayrChamferedShape(chamfer: 4.5)
                HStack(spacing: 6) {
                    SayrPulseLED(color: state.hubSynced ? SayrVisualPalette.emerald : DreamObservatoryTheme.sayrGold, active: true, size: 5)
                    Text(state.hubTuningLabel)
                        .font(SayrManuscriptType.numeral(8.8))
                        .foregroundStyle(state.hubSynced ? SayrVisualPalette.emerald : DreamObservatoryTheme.sayrGold)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(badgeShape.fill(th.surface2.opacity(0.8)))
                .overlay(badgeShape.stroke((state.hubSynced ? SayrVisualPalette.emerald : DreamObservatoryTheme.sayrGold).opacity(0.42), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .help("Clique para abrir o Sayr Production Hub (se instalado)")

            SayrGlassTogglePill(
                label: state.limiterEnabled ? "Limiter" : "Limiter Off",
                isOn: $state.limiterEnabled,
                accent: th.accent
            )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(th.surface)
    }

    // MARK: - [M] Adaptive Central Stage (1x1 / 2x1 / 2x2)

    @ViewBuilder
    private func stageGrid(th: DreamObservatoryTheme) -> some View {
        switch state.layoutMode {
        case .single:
            enginePane(state.activeEngine, th: th)
        case .split:
            HStack(spacing: 14) {
                enginePane(state.activeEngine, th: th)
                enginePane(state.secondaryEngine == state.activeEngine ? .kinetix : state.secondaryEngine, th: th)
            }
        case .quad:
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    enginePane(.tape, th: th)
                    enginePane(.kinetix, th: th)
                }
                HStack(spacing: 14) {
                    enginePane(.body, th: th)
                    enginePane(.optic, th: th)
                }
            }
        }
    }

    private func enginePane(_ id: DreamEngineId, th: DreamObservatoryTheme) -> some View {
        let isFocused = state.activeEngine == id
        let isOpen = auHost.isOpen(id)
        let isLoading = auHost.loadingEngine == id
        let cardShape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let roleShape = SayrChamferedShape(chamfer: 3.5)

        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                SayrBundleEmblemView(
                    resourceName: id.iconResourceName,
                    fallbackSymbol: id.symbol,
                    accent: id.signatureColor,
                    size: 19
                )
                Text(id.title)
                    .font(SayrManuscriptType.display(13.0, italic: false))
                    .foregroundStyle(th.text)
                Text(id.subtitle)
                    .font(SayrManuscriptType.editorial(10.8, italic: true))
                    .foregroundStyle(th.muted)
                    .lineLimit(1)
                Text(id.role)
                    .font(SayrManuscriptType.numeral(8.0))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(roleShape.fill(id.signatureColor.opacity(0.14)))
                    .foregroundStyle(id.signatureColor)
                    .overlay(roleShape.stroke(id.signatureColor.opacity(0.32), lineWidth: 0.7))
                Spacer()

                SayrGlassActionButton(
                    title: isLoading ? "Abrindo..." : (isOpen ? "Janela AUv3" : "Abrir AUv3"),
                    icon: isOpen ? "macwindow.on.rectangle" : "arrow.up.right.square",
                    accent: id.signatureColor,
                    prominent: true
                ) {
                    auHost.openWindow(for: id)
                }

                if isOpen {
                    SayrGlassActionButton(title: "Fechar", icon: "xmark", accent: th.muted) {
                        auHost.closeWindow(for: id)
                    }
                }

                if state.layoutMode != .single {
                    SayrGlassActionButton(title: "Focar", icon: "arrow.up.left.and.arrow.down.right", accent: th.muted) {
                        state.activeEngine = id
                        state.layoutMode = .single
                    }
                }
            }

            // Live 30fps Graphical Canvas per Engine (1:1 Web Fidelity)
            Group {
                switch id {
                case .tape:
                    DreamTapeOrbitsCanvas(
                        iqaName: state.currentIqa.name,
                        ratios: state.currentIqa.ratios,
                        varispeed24: state.tapeVarispeed24,
                        oxidation: state.tapeOxidation,
                        freeze: state.tapeFreeze,
                        clockRunning: state.clockRunning,
                        bpm: state.bpm,
                        macroX: state.macroX,
                        macroY: state.macroY,
                        activeOrbitIndex: state.tapeActiveOrbit,
                        scrubPhaseOffset: state.tapeScrubOffset,
                        onScrub: { idx, angle in
                            state.tapeActiveOrbit = idx
                            state.tapeScrubOffset = angle
                        },
                        theme: th
                    )
                case .kinetix:
                    DreamKinetixPlanetariumCanvas(
                        modeName: state.kinetixMode,
                        audioDriven: state.kinetixAudioDriven,
                        macroX: state.macroX,
                        macroY: state.macroY,
                        bpm: state.bpm,
                        clockRunning: state.clockRunning,
                        lastShockDate: state.kinetixShockDate,
                        onShockwave: { state.kinetixShockDate = Date() },
                        theme: th
                    )
                case .body:
                    DreamBodyReliquaryCanvas(
                        materialName: state.bodyMaterial,
                        geometryKind: state.bodyGeometry,
                        pitchLock: state.bodyPitchLock,
                        decaySec: state.bodyDecaySec,
                        macroX: state.macroX,
                        macroY: state.macroY,
                        userRotY: state.bodyUserRotY,
                        userRotX: state.bodyUserRotX,
                        lastStrikeDate: state.bodyStrikeDate,
                        onStrike: { state.bodyStrikeDate = Date() },
                        onSculpt: { dy, dx in
                            state.bodyUserRotY = dy
                            state.bodyUserRotX = max(-1.1, min(1.1, dx))
                        },
                        theme: th
                    )
                case .optic:
                    DreamOpticPrismCanvas(
                        paletteName: state.opticPalette,
                        sidechainFilterOn: state.opticSidechainOn,
                        macroX: state.macroX,
                        macroY: state.macroY,
                        clockRunning: state.clockRunning,
                        bpm: state.bpm,
                        strokes: state.opticStrokes,
                        onBeginStroke: { pt in state.beginOpticStroke(at: pt) },
                        onAppendPoint: { pt in state.appendOpticPoint(pt) },
                        theme: th
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .frame(minHeight: state.layoutMode == .quad ? 165 : 290)

            // Quick Instrument Controls Row
            engineQuickControls(id, th: th)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(th.surface.opacity(0.84), in: cardShape)
        .overlay(alignment: .top) {
            SayrCrownPurflingBar(accent: DreamObservatoryTheme.sayrGold, secondary: id.signatureColor)
        }
        .overlay(
            cardShape.strokeBorder(
                isFocused ? DreamObservatoryTheme.sayrGold.opacity(0.62) : th.border.opacity(0.45),
                lineWidth: isFocused ? 1.0 : 0.8
            )
        )
        .overlay(
            cardShape.inset(by: 3.0).strokeBorder(Color.white.opacity(0.05), lineWidth: 0.6)
        )
        .onTapGesture {
            state.activeEngine = id
        }
    }

    @ViewBuilder
    private func engineQuickControls(_ id: DreamEngineId, th: DreamObservatoryTheme) -> some View {
        switch id {
        case .tape:
            let iqaNames = DreamSuiteObservatoryState.iqas.map { $0.name }
            HStack(spacing: 7) {
                SayrGlassMenuPicker(
                    caption: "IQA'",
                    options: iqaNames,
                    selection: Binding(
                        get: { DreamSuiteObservatoryState.iqas.firstIndex(where: { $0.id == state.tapeIqaId }) ?? 0 },
                        set: { state.tapeIqaId = DreamSuiteObservatoryState.iqas[$0].id }
                    ),
                    accent: DreamObservatoryTheme.instTape,
                    maxWidth: 140
                )
                SayrGlassStepper(caption: "24-TET", value: $state.tapeVarispeed24, range: -24...24, accent: DreamObservatoryTheme.instTape)
                Spacer()
                SayrGlassTogglePill(label: "Reverso", isOn: $state.tapeReverse, accent: DreamObservatoryTheme.instTape, icon: "arrow.uturn.backward")
                SayrGlassTogglePill(label: "Freeze", isOn: $state.tapeFreeze, accent: th.cyan, icon: "snowflake")
            }
        case .kinetix:
            let modes = ["Pêndulo", "Órbita", "Colisor"]
            HStack(spacing: 7) {
                SayrGlassSegmentedBar(
                    options: modes,
                    selection: Binding(
                        get: { modes.firstIndex(of: state.kinetixMode) ?? 1 },
                        set: { state.kinetixMode = modes[$0] }
                    ),
                    accent: DreamObservatoryTheme.instKinetix
                )
                .frame(maxWidth: 230)
                SayrGlassActionButton(title: "Excitar", icon: "bolt.fill", accent: DreamObservatoryTheme.instKinetix) {
                    state.kinetixShockDate = Date()
                }
                Spacer()
                SayrGlassTogglePill(label: "Audio-Trigger", isOn: $state.kinetixAudioDriven, accent: DreamObservatoryTheme.instKinetix)
            }
        case .body:
            let geoms = DreamBodyGeometry.allCases
            let mats = ["Cedro Astral", "Cristal Vazio", "Oricalco", "Obsidiana", "Âmbar Fóssil"]
            HStack(spacing: 7) {
                SayrGlassSegmentedBar(
                    options: geoms.map { $0.rawValue },
                    selection: Binding(
                        get: { geoms.firstIndex(of: state.bodyGeometry) ?? 0 },
                        set: { state.bodyGeometry = geoms[$0] }
                    ),
                    accent: DreamObservatoryTheme.instBody
                )
                .frame(maxWidth: 245)
                SayrGlassMenuPicker(
                    caption: "MATÉRIA",
                    options: mats,
                    selection: Binding(
                        get: { mats.firstIndex(of: state.bodyMaterial) ?? 0 },
                        set: { state.bodyMaterial = mats[$0] }
                    ),
                    accent: DreamObservatoryTheme.instBody,
                    maxWidth: 155
                )
                Spacer()
                SayrGlassTogglePill(label: "Pitch Lock", isOn: $state.bodyPitchLock, accent: DreamObservatoryTheme.instBody)
            }
        case .optic:
            let palettes = ["Âmbar · Senoide", "Ciano · Ímpares", "Violeta · Banda", "Formante Vocal", "Sinos Inarmônicos", "Corda 24-TET"]
            HStack(spacing: 6) {
                SayrGlassMenuPicker(
                    caption: "PALETA",
                    options: palettes,
                    selection: Binding(
                        get: { palettes.firstIndex(of: state.opticPalette) ?? 0 },
                        set: { state.opticPalette = palettes[$0] }
                    ),
                    accent: DreamObservatoryTheme.instOptic,
                    maxWidth: 162
                )
                SayrGlassActionButton(title: "Espelho", accent: DreamObservatoryTheme.instOptic) { state.mirrorOpticStrokes() }
                SayrGlassActionButton(title: "Cânone", accent: DreamObservatoryTheme.instOptic) { state.canonOpticStrokes() }
                SayrGlassActionButton(title: "Limpar", icon: "trash", accent: th.muted) { state.clearOpticStrokes() }
                SayrGlassActionButton(title: "Restaurar", icon: "arrow.counterclockwise", accent: DreamObservatoryTheme.instOptic) { state.restoreOpticStrokes() }
                Spacer()
                SayrGlassTogglePill(label: "Sidechain", isOn: $state.opticSidechainOn, accent: DreamObservatoryTheme.instOptic)
            }
        }
    }

    // MARK: - [B] Retractable Cockpit Rack (XY Macro · 3D HRTF · Patchbay · Perfis · 4 AUv3s)

    private func cockpitRack(th: DreamObservatoryTheme) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(DreamRackTab.allCases) { tab in
                    let active = state.activeRackTab == tab
                    Button(tab.rawValue) {
                        state.activeRackTab = tab
                    }
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(active ? th.accent : th.surface2, in: Capsule())
                    .foregroundStyle(active ? th.bg : th.text)
                    .overlay(Capsule().stroke(th.border.opacity(0.6), lineWidth: 1))
                    .buttonStyle(.plain)
                }
                Spacer()
                DreamMasterSpectrumStrip(energy: state.clockRunning ? (0.35 + state.macroY * 0.55) : 0.12, theme: th)
                    .frame(width: 200, height: 24)
            }

            Group {
                switch state.activeRackTab {
                case .xy:
                    let curves = ["Linear", "Exponencial", "Logarítmica", "S-Curve"]
                    HStack(spacing: 16) {
                        DreamXYMacroPadView(x: $state.macroX, y: $state.macroY, theme: th)
                            .frame(width: 210, height: 112)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Arraste no pad para modular os 4 motores simultaneamente (X: Deformação / Gravidade / Abstração 3D / Filtro · Y: Cometa / Velocidade / Harmônicos).")
                                .font(.system(size: 10.5))
                                .foregroundStyle(th.muted)
                            HStack(spacing: 12) {
                                Text(String(format: "X: %.0f%%", state.macroX * 100))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(th.cyan)
                                Text(String(format: "Y: %.0f%%", state.macroY * 100))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(th.violet)
                                SayrGlassMenuPicker(
                                    caption: "CURVA",
                                    options: curves,
                                    selection: Binding(
                                        get: { curves.firstIndex(of: state.macroCurve) ?? 3 },
                                        set: { state.macroCurve = curves[$0] }
                                    ),
                                    accent: th.cyan,
                                    maxWidth: 165
                                )
                                SayrGlassActionButton(title: "Centralizar", icon: "scope", accent: th.accent) {
                                    state.macroX = 0.5; state.macroY = 0.5
                                }
                            }
                        }
                        Spacer()
                    }
                case .spatial3d:
                    HStack(spacing: 18) {
                        DreamRadar3DView(
                            azimuthDeg: $state.spatialAzimuthDeg,
                            elevationDeg: state.spatialElevationDeg,
                            autoOrbitHz: state.spatialAutoOrbitHz,
                            enabled: state.spatial3DEnabled,
                            theme: th
                        )
                        .frame(width: 112, height: 112)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 12) {
                                SayrGlassTogglePill(label: "3D HRTF Global", isOn: $state.spatial3DEnabled, accent: th.cyan, icon: "globe")
                                Text(String(format: "Azimute %.0f° · Elevação %.0f°", state.spatialAzimuthDeg, state.spatialElevationDeg))
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(th.text)
                            }
                            HStack(spacing: 14) {
                                SayrSculpturalKnob(
                                    label: "Elevação",
                                    value: $state.spatialElevationDeg,
                                    range: -60...60,
                                    defaultValue: 12,
                                    accent: th.violet,
                                    bipolar: true,
                                    format: "%+.0f°",
                                    displayScale: 1,
                                    size: 46
                                )
                                .frame(width: 105)
                                SayrSculpturalKnob(
                                    label: "Auto-Órbita",
                                    value: $state.spatialAutoOrbitHz,
                                    range: 0...0.8,
                                    defaultValue: 0.14,
                                    accent: th.cyan,
                                    format: "%.2f Hz",
                                    displayScale: 1,
                                    size: 46
                                )
                                .frame(width: 105)
                            }
                        }
                        Spacer()
                    }
                case .patchbay:
                    HStack(spacing: 10) {
                        patchNode(title: "Production Hub", sub: state.hubSynced ? "MTS-ESP Ativo" : "Autônomo 24-TET", color: DreamObservatoryTheme.sayrGold, th: th)
                        Image(systemName: "arrow.right").foregroundStyle(DreamObservatoryTheme.sayrGold)
                        patchNode(title: "Sayr Kinetix", sub: "MPE / CC74 -> Optic", color: DreamObservatoryTheme.instKinetix, th: th)
                        Image(systemName: "arrow.right").foregroundStyle(th.cyan)
                        patchNode(title: "Sayr Optic", sub: "32 Parciais -> Body", color: DreamObservatoryTheme.instOptic, th: th)
                        Image(systemName: "arrow.right").foregroundStyle(th.coral)
                        patchNode(title: "Sayr Body", sub: "16 Modos FDN -> Tape", color: DreamObservatoryTheme.instBody, th: th)
                        Image(systemName: "arrow.right").foregroundStyle(th.violet)
                        patchNode(title: "Sayr Tape", sub: "4 Órbitas Iqa' -> 3D Out", color: DreamObservatoryTheme.instTape, th: th)
                    }
                    .frame(height: 112)
                case .stage:
                    HStack(spacing: 10) {
                        ForEach(DreamSuiteObservatoryState.profiles) { prof in
                            Button {
                                state.applyProfile(prof)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(prof.title)
                                        .font(.system(size: 11.5, weight: .bold, design: .serif))
                                        .foregroundStyle(th.accent)
                                    Text(prof.subtitle)
                                        .font(.system(size: 9.5, design: .monospaced))
                                        .foregroundStyle(th.muted)
                                        .lineLimit(2)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                                .background(th.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(th.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(height: 112)
                case .auv3:
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("4 EXTENSÕES AUV3 EMBUTIDAS NA DREAM SUITE")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(th.muted)
                            Spacer()
                            SayrGlassActionButton(title: "Registrar 4 AUv3s", icon: "checkmark.seal", accent: DreamObservatoryTheme.sayrGold, prominent: true) {
                                auHost.registerDreamAUv3s()
                            }
                        }
                        HStack(spacing: 8) {
                            ForEach(DreamEngineId.allCases) { eng in
                                let res = auHost.auvalResults[eng]
                                let isOpen = auHost.isOpen(eng)
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        SayrBundleEmblemView(resourceName: eng.iconResourceName, fallbackSymbol: eng.symbol, accent: eng.signatureColor, size: 15)
                                        Text(eng.title)
                                            .font(SayrManuscriptType.display(11.5, italic: false))
                                            .foregroundStyle(th.text)
                                        Spacer()
                                        if let res {
                                            Text(res.summary)
                                                .font(SayrManuscriptType.numeral(7.8))
                                                .foregroundStyle(res.passed ? SayrVisualPalette.emerald : SayrVisualPalette.ruby)
                                        }
                                    }
                                    Text(eng.fourCC)
                                        .font(SayrManuscriptType.numeral(8.2))
                                        .foregroundStyle(th.muted)
                                    HStack(spacing: 6) {
                                        SayrGlassActionButton(
                                            title: isOpen ? "Focar" : "Abrir Janela",
                                            accent: eng.signatureColor,
                                            prominent: true
                                        ) {
                                            auHost.openWindow(for: eng)
                                        }
                                        if isOpen {
                                            SayrGlassActionButton(title: "Fechar", accent: th.muted) {
                                                auHost.closeWindow(for: eng)
                                            }
                                        } else {
                                            SayrGlassActionButton(
                                                title: auHost.runningAuval == eng ? "..." : "auval",
                                                accent: th.muted
                                            ) {
                                                if auHost.runningAuval == nil { auHost.runAuval(for: eng) }
                                            }
                                        }
                                    }
                                }
                                .padding(9)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(th.surface2.opacity(0.75), in: RoundedRectangle(cornerRadius: 9))
                                .overlay(RoundedRectangle(cornerRadius: 9).stroke(DreamObservatoryTheme.sayrGold.opacity(0.28), lineWidth: 0.8))
                            }
                        }
                    }
                    .frame(height: 112)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(th.surface)
    }

    private func patchNode(title: String, sub: String, color: Color, th: DreamObservatoryTheme) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(title).font(.system(size: 10.5, weight: .bold)).foregroundStyle(th.text).lineLimit(1)
            }
            Text(sub).font(.system(size: 8.5, design: .monospaced)).foregroundStyle(th.muted).lineLimit(1)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(th.surface2, in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(color.opacity(0.45), lineWidth: 1))
    }
}

@main
struct SayrDreamSuiteApp: App {
    var body: some Scene {
        WindowGroup("Sayr Dream Suite") {
            DreamSuiteContentView()
        }
        .defaultSize(width: 1200, height: 800)
    }
}
