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
        let model = SayrTapeViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrTapeAUv3Panel(model: model))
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
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.peakLevel = self.audioUnit.currentPeakLevel()
            self.reelPhases = self.audioUnit.reelPhases()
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
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    SayrBundleEmblemView(
                        resourceName: "tape-icon",
                        fallbackSymbol: "recordingtape",
                        accent: DreamObservatoryTheme.instTape,
                        size: 28
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR TAPE · ÓRBITAS MAGNÉTICAS POLIMÉTRICAS")
                            .font(.system(size: 11.5, weight: .bold, design: .serif))
                            .foregroundStyle(theme.text)
                        Text("4 Órbitas Não-Euclidianas · Host/Iqa' Sync · Feedback HPF · aufx/stpe/Sayr")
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

                // 1:1 Web Fidelity Non-Euclidean Tape Orbits Canvas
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
                .frame(height: 230)

                HStack(spacing: 12) {
                    SayrSegmentedVUMeter(
                        level: Double(min(1.0, model.peakLevel / 0.891)),
                        segments: 20,
                        label: "TRUE PEAK"
                    )
                    Spacer()
                    Toggle("Sync BPM / Iqa'", isOn: $model.hostSync).toggleStyle(.switch).controlSize(.small)
                    Toggle("Loop Freeze", isOn: $model.freeze).toggleStyle(.switch).controlSize(.small).tint(theme.cyan)
                    Button("Limpar Rolos") { model.resetReels() }
                        .buttonStyle(.bordered).controlSize(.small)
                }

                HStack(spacing: 12) {
                    Picker("Iqa' Polimétrico", selection: $model.iqaPreset) {
                        ForEach(0..<SayrTapeAudioUnit.iqaPresetLabels.count, id: \.self) { idx in
                            Text(SayrTapeAudioUnit.iqaPresetLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 215)
                    if model.hostSync {
                        Stepper("Ciclo: \(Int(model.beatsPerCycle))t", value: $model.beatsPerCycle, in: 2...16, step: 1)
                            .font(.system(size: 10.5, design: .monospaced))
                    }
                    Spacer()
                    Toggle("Varispeed 24-TET", isOn: $model.quantizeVarispeed24TET).toggleStyle(.switch).controlSize(.small)
                }

                VStack(spacing: 6) {
                    sliderRow("Velocidade (Varispeed)", value: $model.speed, range: -2.0...2.0, format: "%.2fx")
                    sliderRow("Feedback dos Rolos", value: $model.feedback, range: 0.0...0.94, format: "%.0f%%", scale: 100)
                    sliderRow("HPF de Feedback", value: $model.hpfHz, range: 20.0...650.0, format: "%.0f Hz")
                    sliderRow("Wow & Flutter", value: $model.wowDepth, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Oxidação / Wear", value: $model.wear, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Hiss Analógico", value: $model.hissAmount, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Diafonia Estéreo (Crosstalk)", value: $model.crosstalk, range: 0.0...0.5, format: "%.0f%%", scale: 200)
                    sliderRow("Dry / Wet Mix", value: $model.mix, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                }
                .padding(10)
                .background(theme.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DreamObservatoryTheme.instTape.opacity(0.28), lineWidth: 1))
            }
            .padding(14)
        }
        .background(DreamObservatoryBackdrop(theme: theme, activeAccent: DreamObservatoryTheme.instTape))
        .preferredColorScheme(.dark)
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
            Slider(value: value, in: range).tint(DreamObservatoryTheme.instTape)
            Text(String(format: format, value.wrappedValue * scale))
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .frame(width: 60, alignment: .trailing)
                .foregroundStyle(DreamObservatoryTheme.sayrGold)
        }
    }
}
