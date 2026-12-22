import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// Interface SwiftUI flagship do Sayr Kinetix AUv3 MIDI FX (`aumi/sknx/Sayr`) com gráficos 1:1 da versão Web (`kinetix-canvas.js`).
@objc(SayrKinetixViewController)
public final class SayrKinetixViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrKinetixAudioUnit?
    private var hostingController: NSHostingController<SayrKinetixAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 640))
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
        let model = SayrKinetixViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrKinetixAUv3Panel(model: model))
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
    @Published var sharedScales: [SayrKinetixAudioUnit.SharedVaultScalaSummary] = []
    @Published var activeScalaName: String? = nil
    @Published var lastShockDate: Date = .distantPast
    @Published var modFrame = SayrDreamKinetixModFrame(
        cc74: 64, cc1: 64, cc11: 64,
        normX: 0.5, normY: 0.5, speed: 0.2,
        particleX: (0.45, -0.55, 0.25, -0.35),
        particleY: (-0.25, 0.42, 0.65, -0.60)
    )

    init(audioUnit: SayrKinetixAudioUnit) {
        self.audioUnit = audioUnit
        sharedScales = audioUnit.loadSharedVaultScalaScales()
        activeScalaName = audioUnit.activeScalaName
        syncFromParameterTree()
        observerToken = audioUnit.parameterTree?.token(byAddingParameterObserver: { [weak self] _, _ in
            DispatchQueue.main.async { self?.syncFromParameterTree() }
        })
        uiTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.modFrame = self.audioUnit.latestModFrame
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
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    SayrBundleEmblemView(
                        resourceName: "kinetix-icon",
                        fallbackSymbol: "atom",
                        accent: DreamObservatoryTheme.instKinetix,
                        size: 28
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR KINETIX · SINGULARIDADE 24-TET MPE")
                            .font(.system(size: 11.5, weight: .bold, design: .serif))
                            .foregroundStyle(theme.text)
                        Text("Hiper-Toro 4D · Audio-Driven Trigger · Gate Note-Off · aumi/sknx/Sayr")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(theme.muted)
                    }
                    Spacer()
                    Picker("Preset", selection: Binding(
                        get: { model.selectedPreset },
                        set: { model.applyPreset($0) }
                    )) {
                        ForEach(model.audioUnit.factoryPresets ?? [], id: \.number) { p in
                            Text(p.name).tag(p.number)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 190)
                }

                // 1:1 Web Fidelity Non-Euclidean Singularity & Hyper-Torus Canvas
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
                .frame(height: 230)

                // Live MPE / Continuous CC Telemetry Strip
                HStack(spacing: 14) {
                    ccBar("CC74 Slide", value: model.modFrame.cc74)
                    ccBar("CC1 Mod", value: model.modFrame.cc1)
                    ccBar("CC11 Expr", value: model.modFrame.cc11)
                }
                .padding(8)
                .background(theme.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(DreamObservatoryTheme.instKinetix.opacity(0.28), lineWidth: 1))

                HStack(spacing: 10) {
                    Picker("Cena", selection: $model.scene) {
                        ForEach(0..<SayrKinetixAudioUnit.sceneLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.sceneLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 145)

                    Stepper("Corpos: \(model.particleCount)", value: $model.particleCount, in: 1...4)
                        .font(.system(size: 10.5, weight: .medium))

                    Picker("Grade", selection: $model.quantizeDiv) {
                        ForEach(0..<SayrKinetixAudioUnit.quantizeLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.quantizeLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 110)

                    Spacer()
                    Button("Excitar / Reset") { model.triggerShockwave() }
                        .buttonStyle(.borderedProminent)
                        .tint(DreamObservatoryTheme.instKinetix)
                        .controlSize(.small)
                }

                HStack(spacing: 12) {
                    Toggle("Ativo", isOn: $model.running).toggleStyle(.switch).controlSize(.small)
                    Toggle("Sync Transporte DAW", isOn: $model.syncToHost).toggleStyle(.switch).controlSize(.small)
                    Toggle("CC Contínuo", isOn: $model.emitContinuousCC).toggleStyle(.switch).controlSize(.small)
                }

                HStack(spacing: 10) {
                    Picker("Tônica", selection: $model.rootPitchClass) {
                        ForEach(0..<SayrKinetixAudioUnit.rootLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.rootLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 115)

                    Picker("Maqam 24-TET", selection: $model.maqamIndex) {
                        ForEach(0..<SayrKinetixAudioUnit.maqamLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.maqamLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 175)

                    if !model.sharedScales.isEmpty {
                        Menu(model.activeScalaName ?? "Scala Vault") {
                            Button("Usar Maqam 24-TET") {
                                model.audioUnit.clearScalaTuning()
                                model.activeScalaName = nil
                            }
                            Divider()
                            ForEach(model.sharedScales, id: \.name) { sc in
                                Button(sc.name) {
                                    if model.audioUnit.loadScalaScl(sc.sclText, name: sc.name) {
                                        model.activeScalaName = model.audioUnit.activeScalaName
                                    }
                                }
                            }
                        }
                        .controlSize(.small)
                    }
                }

                VStack(spacing: 6) {
                    sliderRow("Gravidade", value: $model.gravity, range: 0.08...1.5, format: "%.2fg")
                    sliderRow("Energia Cinética", value: $model.energy, range: 0.1...1.4, format: "%.0f%%", scale: 100)
                    sliderRow("Gate Length (Note-Off)", value: $model.gateLengthSec, range: 0.05...2.0, format: "%.2fs")
                    sliderRow("MPE Bend Range", value: $model.bendRangeSemitones, range: 2.0...48.0, format: "±%.0f st")
                    sliderRow("Audio-Trigger Sensibilidade", value: $model.audioTriggerSensitivity, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Audio-Trigger Limiar", value: $model.audioTriggerThresholdDb, range: -60.0...0.0, format: "%.0f dB")
                }
                .padding(10)
                .background(theme.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DreamObservatoryTheme.instKinetix.opacity(0.28), lineWidth: 1))
            }
            .padding(14)
        }
        .background(DreamObservatoryBackdrop(theme: theme, activeAccent: DreamObservatoryTheme.instKinetix))
        .preferredColorScheme(.dark)
    }

    private func ccBar(_ label: String, value: UInt8) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(theme.muted)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2).fill(Color.white.opacity(0.1))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(DreamObservatoryTheme.instKinetix)
                        .frame(width: geo.size.width * CGFloat(Float(value) / 127.0))
                }
            }
            .frame(height: 6)
            Text("\(value)")
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .frame(width: 24, alignment: .trailing)
                .foregroundStyle(DreamObservatoryTheme.sayrGold)
        }
    }

    private func sliderRow(
        _ title: String,
        value: Binding<Float>,
        range: ClosedRange<Float>,
        format: String,
        scale: Float = 1.0
    ) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(theme.text)
                .frame(width: 185, alignment: .leading)
            Slider(value: value, in: range).tint(DreamObservatoryTheme.instKinetix)
            Text(String(format: format, value.wrappedValue * scale))
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .frame(width: 60, alignment: .trailing)
                .foregroundStyle(DreamObservatoryTheme.sayrGold)
        }
    }
}
