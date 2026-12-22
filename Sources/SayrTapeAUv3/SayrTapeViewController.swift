import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// Interface SwiftUI flagship do Sayr Tape AUv3 (`aufx/stpe/Sayr`) com gráficos 1:1 da versão Web (`tape-canvas.js`).
@objc(SayrTapeViewController)
public final class SayrTapeViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrTapeAudioUnit?
    private var hostingController: NSHostingController<SayrTapeAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 610))
        embedUI()
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let unit = try SayrTapeAudioUnit(componentDescription: componentDescription)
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
        let model = SayrTapeViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrTapeAUv3Panel(model: model))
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

private final class SayrTapeViewModel: ObservableObject {
    let audioUnit: SayrTapeAudioUnit
    private var isSyncing = false
    private var observerToken: AUParameterObserverToken?
    private var meterTimer: Timer?

    @Published var speed: Float = 1.0 { didSet { push(.speed, speed) } }
    @Published var feedback: Float = 0.45 { didSet { push(.feedback, feedback) } }
    @Published var wowDepth: Float = 0.18 { didSet { push(.wowDepth, wowDepth) } }
    @Published var wear: Float = 0.24 { didSet { push(.wear, wear) } }
    @Published var crosstalk: Float = 0.15 { didSet { push(.crosstalk, crosstalk) } }
    @Published var mix: Float = 0.50 { didSet { push(.mix, mix) } }
    @Published var freeze: Bool = false { didSet { push(.freeze, freeze ? 1 : 0) } }
    @Published var hpfHz: Float = 65.0 { didSet { push(.hpfHz, hpfHz) } }
    @Published var hissAmount: Float = 0.08 { didSet { push(.hissAmount, hissAmount) } }
    @Published var hostSync: Bool = false { didSet { push(.hostSync, hostSync ? 1 : 0) } }
    @Published var beatsPerCycle: Float = 8.0 { didSet { push(.beatsPerCycle, beatsPerCycle) } }
    @Published var iqaPreset: Int = 0 { didSet { push(.iqaPreset, Float(iqaPreset)) } }
    @Published var quantizeVarispeed24TET: Bool = false { didSet { push(.quantizeVarispeed24TET, quantizeVarispeed24TET ? 1 : 0) } }
    @Published var selectedPreset: Int = 0
    @Published var peakLevel: Float = 0.0
    @Published var reelPhases: [Float] = [0, 0.25, 0.5, 0.75]
    @Published var activeOrbitIndex: Int = 0
    @Published var scrubOffset: Double = 0.0

    init(audioUnit: SayrTapeAudioUnit) {
        self.audioUnit = audioUnit
        syncFromParameterTree()
        observerToken = audioUnit.parameterTree?.token(byAddingParameterObserver: { [weak self] _, _ in
            DispatchQueue.main.async { self?.syncFromParameterTree() }
        })
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let self else { return }
            let p = self.audioUnit.currentPeakLevel()
            if abs(p - self.peakLevel) > 0.002 {
                self.peakLevel = p
            }
        }
    }

    deinit {
        meterTimer?.invalidate()
        if let tok = observerToken {
            audioUnit.parameterTree?.removeParameterObserver(tok)
        }
    }

    var currentIqaLabel: String {
        let labels = SayrTapeAudioUnit.iqaPresetLabels
        return labels[max(0, min(labels.count - 1, iqaPreset))]
    }

    var currentRatios: [Double] {
        switch iqaPreset {
        case 1: return [1.0, 1.25, 1.5, 2.0]
        case 2: return [1.0, 1.125, 1.5, 2.25]
        case 3: return [1.0, 1.167, 1.75, 2.0]
        default: return [1.0, 1.5, 2.0, 3.0]
        }
    }

    var varispeed24Steps: Int {
        let s = max(0.125, Double(abs(speed)))
        return Int(round(24.0 * log2(s))) * (speed < 0 ? -1 : 1)
    }

    func applyPreset(_ number: Int) {
        selectedPreset = number
        audioUnit.applyFactoryPreset(number: number)
        syncFromParameterTree()
    }

    func resetReels() {
        audioUnit.resetReels()
    }

    private func push(_ addr: SayrTapeAudioUnit.ParameterAddress, _ val: Float) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.setValue(val, originator: observerToken)
    }

    private func syncFromParameterTree() {
        isSyncing = true
        defer { isSyncing = false }
        func read(_ addr: SayrTapeAudioUnit.ParameterAddress, fallback: Float) -> Float {
            audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        speed = read(.speed, fallback: 1.0)
        feedback = read(.feedback, fallback: 0.45)
        wowDepth = read(.wowDepth, fallback: 0.18)
        wear = read(.wear, fallback: 0.24)
        crosstalk = read(.crosstalk, fallback: 0.15)
        mix = read(.mix, fallback: 0.50)
        freeze = read(.freeze, fallback: 0) >= 0.5
        hpfHz = read(.hpfHz, fallback: 65.0)
        hissAmount = read(.hissAmount, fallback: 0.08)
        hostSync = read(.hostSync, fallback: 0) >= 0.5
        beatsPerCycle = read(.beatsPerCycle, fallback: 8.0)
        iqaPreset = Int(round(read(.iqaPreset, fallback: 0.0)))
        quantizeVarispeed24TET = read(.quantizeVarispeed24TET, fallback: 0.0) >= 0.5
    }
}

private struct SayrTapeAUv3Panel: View {
    @ObservedObject var model: SayrTapeViewModel
    private let theme = DreamObservatoryTheme.all[0]
    private let accent = DreamObservatoryTheme.instTape

    var body: some View {
        let presetNames = (model.audioUnit.factoryPresets ?? []).map { $0.name }
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    SayrBundleEmblemView(
                        resourceName: "tape-icon",
                        fallbackSymbol: "recordingtape",
                        accent: accent,
                        size: 30
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("SAYR TAPE")
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .tracking(0.8)
                                .foregroundStyle(accent)
                            Text("ÓRBITAS POLIMÉTRICAS")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.muted)
                        }
                        Text("4 Órbitas Não-Euclidianas · Host/Iqa' Sync · Feedback HPF · aufx/stpe/Sayr")
                            .font(.system(size: 8.8, design: .monospaced))
                            .foregroundStyle(theme.muted.opacity(0.85))
                    }
                    Spacer()
                    if !presetNames.isEmpty {
                        SayrGlassMenuPicker(
                            caption: "PRESET",
                            options: presetNames,
                            selection: Binding(
                                get: { model.selectedPreset },
                                set: { model.applyPreset($0) }
                            ),
                            accent: accent,
                            maxWidth: 205
                        )
                    }
                }

                DreamTapeOrbitsCanvas(
                    iqaName: model.currentIqaLabel,
                    ratios: model.currentRatios,
                    varispeed24: model.varispeed24Steps,
                    oxidation: Double(model.wear),
                    freeze: model.freeze,
                    clockRunning: abs(model.speed) > 0.02,
                    bpm: Double(max(45.0, min(200.0, abs(model.speed) * 100.0))),
                    macroX: Double(model.crosstalk * 2.0),
                    macroY: Double(model.feedback),
                    activeOrbitIndex: model.activeOrbitIndex,
                    scrubPhaseOffset: model.scrubOffset,
                    onScrub: { idx, angle in
                        model.activeOrbitIndex = idx
                        model.scrubOffset = angle
                    },
                    theme: theme
                )
                .frame(height: 220)

                HStack(spacing: 8) {
                    SayrSegmentedVUMeter(
                        level: Double(min(1.0, model.peakLevel / 0.891)),
                        segments: 16,
                        label: "PEAK"
                    )
                    .frame(width: 145)

                    SayrGlassTogglePill(label: "Sync BPM", isOn: $model.hostSync, accent: accent, icon: "metronome")
                    SayrGlassTogglePill(label: "Freeze", isOn: $model.freeze, accent: theme.cyan, icon: "snowflake")
                    SayrGlassTogglePill(label: "24-TET", isOn: $model.quantizeVarispeed24TET, accent: SayrVisualPalette.micro)
                    Spacer()
                    SayrGlassActionButton(title: "Limpar", icon: "arrow.counterclockwise", accent: accent) {
                        model.resetReels()
                    }
                }

                HStack(spacing: 10) {
                    SayrGlassSegmentedBar(
                        options: SayrTapeAudioUnit.iqaPresetLabels,
                        selection: $model.iqaPreset,
                        accent: accent
                    )
                    if model.hostSync {
                        SayrGlassStepper(
                            caption: "Ciclo",
                            value: Binding(
                                get: { Int(round(model.beatsPerCycle)) },
                                set: { model.beatsPerCycle = Float($0) }
                            ),
                            range: 2...16,
                            suffix: "t",
                            accent: accent
                        )
                    }
                }

                SayrConsoleDeck(title: "FITA, VELOCIDADE & OXIDAÇÃO", accent: accent, trailingText: "ARRASTE VERTICAL · DUPLO CLIQUE RESET") {
                    VStack(spacing: 10) {
                        HStack(spacing: 8) {
                            SayrSculpturalKnob(label: "Varispeed", floatValue: $model.speed, range: -2.0...2.0, defaultValue: 1.0, accent: accent, bipolar: true, format: "%.2fx", displayScale: 1.0)
                            SayrSculpturalKnob(label: "Feedback", floatValue: $model.feedback, range: 0.0...0.94, defaultValue: 0.45, accent: accent)
                            SayrSculpturalKnob(label: "Wow & Flutter", floatValue: $model.wowDepth, range: 0.0...1.0, defaultValue: 0.18, accent: accent)
                            SayrSculpturalKnob(label: "Dry / Wet", floatValue: $model.mix, range: 0.0...1.0, defaultValue: 0.50, accent: DreamObservatoryTheme.sayrGold)
                        }
                        HStack(spacing: 8) {
                            SayrSculpturalKnob(label: "Oxidação", floatValue: $model.wear, range: 0.0...1.0, defaultValue: 0.24, accent: accent)
                            SayrSculpturalKnob(label: "HPF Feedback", floatValue: $model.hpfHz, range: 20.0...650.0, defaultValue: 65.0, accent: theme.cyan, format: "%.0f Hz", displayScale: 1.0)
                            SayrSculpturalKnob(label: "Hiss Fita", floatValue: $model.hissAmount, range: 0.0...1.0, defaultValue: 0.08, accent: accent)
                            SayrSculpturalKnob(label: "Crosstalk", floatValue: $model.crosstalk, range: 0.0...0.5, defaultValue: 0.15, accent: SayrVisualPalette.micro, displayScale: 200.0)
                        }
                    }
                }
            }
            .padding(14)
        }
        .background(DreamObservatoryBackdrop(theme: theme, activeAccent: accent))
        .preferredColorScheme(.dark)
    }
}
