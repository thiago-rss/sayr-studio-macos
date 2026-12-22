import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// Interface SwiftUI flagship do Sayr Kinetix AUv3 MIDI FX (`aumi/sknx/Sayr`) — Singularidade 4D 1:1 com a versão Web (`app-sayr-kinetix`).
@objc(SayrKinetixViewController)
public final class SayrKinetixViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrKinetixAudioUnit?
    private var hostingController: NSHostingController<SayrKinetixAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 740, height: 675))
        embedUI()
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let unit = try SayrKinetixAudioUnit(componentDescription: componentDescription)
        self.audioUnit = unit
        DispatchQueue.main.async { [weak self] in
            self?.embedUI()
        }
        return unit
    }

    private func embedUI() {
        guard isViewLoaded, let unit = audioUnit else { return }
        hostingController?.view.removeFromSuperview()
        hostingController?.removeFromParent()
        let model = SayrKinetixViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrKinetixAUv3Panel(model: model))
        addChild(hc)
        hc.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hc.view)
        NSLayoutConstraint.activate([
            hc.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hc.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hc.view.topAnchor.constraint(equalTo: view.topAnchor),
            hc.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hostingController = hc
    }
}

private final class SayrKinetixViewModel: ObservableObject {
    let audioUnit: SayrKinetixAudioUnit
    private var isSyncing = false
    private var observerToken: AUParameterObserverToken?
    private var uiTimer: Timer?

    @Published var scene: Int = 1 { didSet { push(.scene, Float(scene)) } }
    @Published var gravity: Float = 0.58 { didSet { push(.gravity, gravity) } }
    @Published var energy: Float = 0.78 { didSet { push(.energy, energy) } }
    @Published var rootPitchClass: Int = 0 { didSet { push(.rootPitchClass, Float(rootPitchClass)) } }
    @Published var maqamIndex: Int = 0 { didSet { push(.maqamIndex, Float(maqamIndex)) } }
    @Published var running: Bool = true { didSet { push(.running, running ? 1 : 0) } }
    @Published var particleCount: Int = 2 { didSet { push(.particleCount, Float(particleCount)) } }
    @Published var gateLengthSec: Float = 0.28 { didSet { push(.gateLengthSec, gateLengthSec) } }
    @Published var bendRangeSemitones: Float = 2.0 { didSet { push(.bendRangeSemitones, bendRangeSemitones) } }
    @Published var syncToHost: Bool = false { didSet { push(.syncToHost, syncToHost ? 1 : 0) } }
    @Published var quantizeDiv: Int = 0 { didSet { push(.quantizeDiv, Float(quantizeDiv)) } }
    @Published var emitContinuousCC: Bool = true { didSet { push(.emitContinuousCC, emitContinuousCC ? 1 : 0) } }
    @Published var audioTriggerSensitivity: Float = 0.0 { didSet { push(.audioTriggerSensitivity, audioTriggerSensitivity) } }
    @Published var audioTriggerThresholdDb: Float = -30.0 { didSet { push(.audioTriggerThresholdDb, audioTriggerThresholdDb) } }
    @Published var selectedPreset: Int = 0
    @Published var forceFieldMode: Int = 0 // 0=Atrator, 1=Repulsor, 2=Vórtice
    @Published var sharedScales: [SayrKinetixAudioUnit.SharedVaultScalaSummary] = []
    @Published var activeScalaName: String? = nil
    @Published var lastShockDate: Date = .distantPast
    @Published var modFrame = SayrDreamKinetixModFrame(
        cc74: 64, cc1: 64, cc11: 64,
        normX: 0.5, normY: 0.5, speed: 0.2,
        particleX: (0.45, -0.55, 0.25, -0.35),
        particleY: (-0.25, 0.42, 0.65, -0.60)
    )

    static let forceFieldLabels = ["Atrator", "Repulsor", "Vórtice"]

    init(audioUnit: SayrKinetixAudioUnit) {
        self.audioUnit = audioUnit
        sharedScales = audioUnit.loadSharedVaultScalaScales()
        activeScalaName = audioUnit.activeScalaName
        syncFromParameterTree()
        observerToken = audioUnit.parameterTree?.token(byAddingParameterObserver: { [weak self] _, _ in
            DispatchQueue.main.async { self?.syncFromParameterTree() }
        })
        uiTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let self else { return }
            let f = self.audioUnit.latestModFrame
            if f.cc74 != self.modFrame.cc74 || f.cc1 != self.modFrame.cc1 || f.cc11 != self.modFrame.cc11 {
                self.modFrame = f
            }
        }
    }

    deinit {
        uiTimer?.invalidate()
        if let tok = observerToken {
            audioUnit.parameterTree?.removeParameterObserver(tok)
        }
    }

    var sceneModeName: String {
        switch scene {
        case 0: return "Pêndulos"
        case 1: return "Órbitas"
        default: return "Colisões"
        }
    }

    func applyForceField(_ idx: Int) {
        forceFieldMode = idx
        switch idx {
        case 0: gravity = max(0.35, min(1.2, gravity + 0.12))
        case 1: energy = min(1.35, energy + 0.16)
        default: scene = 1; energy = min(1.3, energy + 0.08)
        }
        lastShockDate = Date()
    }

    func applyPreset(_ number: Int) {
        selectedPreset = number
        audioUnit.applyFactoryPreset(number: number)
        syncFromParameterTree()
    }

    func triggerShockwave() {
        lastShockDate = Date()
        audioUnit.resetSimulation()
    }

    private func push(_ addr: SayrKinetixAudioUnit.ParameterAddress, _ val: Float) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.setValue(val, originator: observerToken)
    }

    private func syncFromParameterTree() {
        isSyncing = true
        defer { isSyncing = false }
        func read(_ addr: SayrKinetixAudioUnit.ParameterAddress, fallback: Float) -> Float {
            audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        scene = Int(round(read(.scene, fallback: 1)))
        gravity = read(.gravity, fallback: 0.58)
        energy = read(.energy, fallback: 0.78)
        rootPitchClass = Int(round(read(.rootPitchClass, fallback: 0)))
        maqamIndex = Int(round(read(.maqamIndex, fallback: 0)))
        running = read(.running, fallback: 1) >= 0.5
        particleCount = Int(round(read(.particleCount, fallback: 2)))
        gateLengthSec = read(.gateLengthSec, fallback: 0.28)
        bendRangeSemitones = read(.bendRangeSemitones, fallback: 2.0)
        syncToHost = read(.syncToHost, fallback: 0) >= 0.5
        quantizeDiv = Int(round(read(.quantizeDiv, fallback: 0)))
        emitContinuousCC = read(.emitContinuousCC, fallback: 1) >= 0.5
        audioTriggerSensitivity = read(.audioTriggerSensitivity, fallback: 0.0)
        audioTriggerThresholdDb = read(.audioTriggerThresholdDb, fallback: -30.0)
    }
}

private struct SayrKinetixAUv3Panel: View {
    @ObservedObject var model: SayrKinetixViewModel
    private let theme = DreamObservatoryTheme.all[0]
    private let accent = DreamObservatoryTheme.instKinetix

    var body: some View {
        let presetNames = (model.audioUnit.factoryPresets ?? []).map { $0.name }
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    SayrBundleEmblemView(
                        resourceName: "kinetix-icon",
                        fallbackSymbol: "atom",
                        accent: accent,
                        size: 32
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 7) {
                            Text("Sayr Kinetix")
                                .font(SayrManuscriptType.display(16.0, italic: false))
                                .foregroundStyle(theme.text)
                            Text("SINGULARIDADE 4D · 24-TET MPE")
                                .font(SayrManuscriptType.numeral(8.2))
                                .foregroundStyle(accent)
                        }
                        Text("Camadas Físicas · Campos de Força · Gate & Modulação CC · aumi/sknx/Sayr")
                            .font(SayrManuscriptType.editorial(10.5, italic: true))
                            .foregroundStyle(theme.muted)
                    }
                    Spacer()
                    if !presetNames.isEmpty {
                        SayrGlassMenuPicker(
                            caption: "ARTEFATO",
                            options: presetNames,
                            selection: Binding(
                                get: { model.selectedPreset },
                                set: { model.applyPreset($0) }
                            ),
                            accent: accent,
                            maxWidth: 235
                        )
                    }
                }

                // 4D Non-Euclidean Singularity Planetarium
                DreamKinetixPlanetariumCanvas(
                    modeName: model.sceneModeName,
                    audioDriven: model.audioTriggerSensitivity > 0.05,
                    macroX: Double(min(1.0, max(0.0, model.gravity / 1.5))),
                    macroY: Double(min(1.0, max(0.0, model.energy / 1.4))),
                    bpm: Double(70.0 + model.energy * 65.0),
                    clockRunning: model.running,
                    lastShockDate: model.lastShockDate,
                    onShockwave: { model.triggerShockwave() },
                    theme: theme
                )
                .frame(height: 215)

                // Live Continuous CC Telemetry Bar
                HStack(spacing: 14) {
                    ccBar("CC74 SLIDE", value: model.modFrame.cc74)
                    ccBar("CC1 MOD", value: model.modFrame.cc1)
                    ccBar("CC11 EXPR", value: model.modFrame.cc11)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(theme.surface2.opacity(0.85), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(accent.opacity(0.24), lineWidth: 0.85))

                // Camadas Físicas & Campos de Força (1:1 app-sayr-kinetix)
                HStack(spacing: 8) {
                    SayrGlassSegmentedBar(
                        options: SayrKinetixAudioUnit.sceneLabels,
                        selection: $model.scene,
                        accent: accent
                    )
                    SayrGlassSegmentedBar(
                        options: SayrKinetixViewModel.forceFieldLabels,
                        selection: Binding(
                            get: { model.forceFieldMode },
                            set: { model.applyForceField($0) }
                        ),
                        accent: theme.violet
                    )
                    SayrGlassStepper(caption: "Corpos", value: $model.particleCount, range: 1...4, accent: accent)
                    SayrGlassActionButton(title: "Excitar Todos", icon: "sparkles", accent: DreamObservatoryTheme.sayrGold, prominent: true) {
                        model.triggerShockwave()
                    }
                }

                // Escala 24-TET, Fundamental & Pulso DAW
                HStack(spacing: 8) {
                    SayrGlassTogglePill(label: "Ativo", isOn: $model.running, accent: SayrVisualPalette.emerald)
                    SayrGlassTogglePill(label: "Sync DAW", isOn: $model.syncToHost, accent: accent)
                    SayrGlassTogglePill(label: "CC Contínuo", isOn: $model.emitContinuousCC, accent: DreamObservatoryTheme.sayrGold)
                    SayrGlassMenuPicker(caption: "GRADE", options: SayrKinetixAudioUnit.quantizeLabels, selection: $model.quantizeDiv, accent: accent, maxWidth: 108)
                    SayrGlassMenuPicker(caption: "FUND.", options: SayrKinetixAudioUnit.rootLabels, selection: $model.rootPitchClass, accent: DreamObservatoryTheme.sayrGold, maxWidth: 84)
                    SayrGlassMenuPicker(caption: "ESCALA", options: SayrKinetixAudioUnit.maqamLabels, selection: $model.maqamIndex, accent: theme.violet, maxWidth: 132)
                }

                // Física Orbital, Gate & Audio-Trigger
                SayrConsoleDeck(title: "Gravidade, Inércia Orbital & Audio-Trigger", accent: accent, trailingText: "ARRASTE VERTICAL · DUPLO CLIQUE RESET") {
                    HStack(spacing: 6) {
                        SayrSculpturalKnob(label: "Gravidade", floatValue: $model.gravity, range: 0.08...1.5, defaultValue: 0.58, accent: accent, format: "%.2fG", displayScale: 1.0, size: 48)
                        SayrSculpturalKnob(label: "Energia", floatValue: $model.energy, range: 0.1...1.4, defaultValue: 0.78, accent: DreamObservatoryTheme.sayrGold, size: 48)
                        SayrSculpturalKnob(label: "Gate", floatValue: $model.gateLengthSec, range: 0.05...2.0, defaultValue: 0.28, accent: DreamObservatoryTheme.sayrGold, format: "%.2fs", displayScale: 1.0, size: 48)
                        SayrSculpturalKnob(label: "MPE Bend", floatValue: $model.bendRangeSemitones, range: 2.0...48.0, defaultValue: 2.0, accent: theme.violet, format: "±%.0fst", displayScale: 1.0, size: 48)
                        SayrSculpturalKnob(label: "Audio Trig", floatValue: $model.audioTriggerSensitivity, range: 0.0...1.0, defaultValue: 0.0, accent: accent, size: 48)
                        SayrSculpturalKnob(label: "Limiar", floatValue: $model.audioTriggerThresholdDb, range: -60.0...0.0, defaultValue: -30.0, accent: theme.coral, format: "%.0fdB", displayScale: 1.0, size: 48)
                    }
                }
            }
            .padding(14)
        }
        .background(DreamObservatoryBackdrop(theme: theme, activeAccent: accent))
        .preferredColorScheme(.dark)
    }

    private func ccBar(_ label: String, value: UInt8) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(SayrManuscriptType.numeral(8.0))
                .foregroundStyle(theme.muted)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: [accent.opacity(0.55), DreamObservatoryTheme.sayrGold], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(4, geo.size.width * CGFloat(Float(value) / 127.0)))
                }
            }
            .frame(height: 5.5)
            Text("\(value)")
                .font(SayrManuscriptType.numeral(8.4))
                .frame(width: 24, alignment: .trailing)
                .foregroundStyle(DreamObservatoryTheme.sayrGold)
        }
    }
}
