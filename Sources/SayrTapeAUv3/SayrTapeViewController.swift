import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// ADR-003 Fase A (v45.0.0): Interface SwiftUI flagship do Sayr Tape AUv3 (`aufx/stpe/Sayr`).
/// Observação bidirecional de automação da DAW (`token(byAddingParameterObserver:)`),
/// visualizador vivo dos 4 rolos magnéticos + True-Peak meter e controles Host/Iqa' Sync + HPF + Hiss.
@objc(SayrTapeViewController)
public final class SayrTapeViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrTapeAudioUnit?
    private var hostingController: NSHostingController<SayrTapeAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 470))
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR TAPE · 4-REEL MAGNETIC FX")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(red: 0.94, green: 0.80, blue: 0.48))
                        Text("AUv3 aufx/stpe · Host/Iqa' Sync · Feedback HPF · -1.0 dBTP")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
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
                    .frame(width: 215)
                }

                // Live 4-Reel Visualizer + True-Peak Meter
                HStack(spacing: 12) {
                    ForEach(0..<4, id: \.self) { idx in
                        ZStack {
                            Circle()
                                .stroke(Color.white.opacity(0.14), lineWidth: 2)
                                .frame(width: 34, height: 34)
                            Circle()
                                .trim(from: 0, to: CGFloat(max(0.05, model.reelPhases[idx])))
                                .stroke(model.freeze ? Color.cyan : Color(red: 0.94, green: 0.78, blue: 0.42), lineWidth: 2.5)
                                .frame(width: 34, height: 34)
                                .rotationEffect(.degrees(-90))
                            Text("R\(idx + 1)")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(String(format: "PEAK %.0f%%", min(100, model.peakLevel * 112)))
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(model.peakLevel > 0.85 ? .orange : .secondary)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.1))
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(model.peakLevel > 0.85 ? Color.orange : Color(red: 0.42, green: 0.86, blue: 0.66))
                                    .frame(width: geo.size.width * CGFloat(min(1.0, model.peakLevel / 0.891)))
                            }
                        }
                        .frame(width: 140, height: 8)
                    }
                }
                .padding(8)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8))

                HStack(spacing: 10) {
                    Toggle("Sync BPM / Iqa'", isOn: $model.hostSync)
                        .toggleStyle(.switch)
                    if model.hostSync {
                        Stepper("Ciclo: \(Int(model.beatsPerCycle)) tempos", value: $model.beatsPerCycle, in: 2...16, step: 1)
                            .font(.system(size: 11, weight: .medium))
                    }
                    Spacer()
                    Toggle("Loop Freeze", isOn: $model.freeze)
                        .toggleStyle(.switch)
                    Button("Limpar Rolos") { model.resetReels() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }

                HStack(spacing: 12) {
                    Picker("Iqa' Polimétrico", selection: $model.iqaPreset) {
                        ForEach(0..<SayrTapeAudioUnit.iqaPresetLabels.count, id: \.self) { idx in
                            Text(SayrTapeAudioUnit.iqaPresetLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 215)
                    Spacer()
                    Toggle("Varispeed 24-TET", isOn: $model.quantizeVarispeed24TET)
                        .toggleStyle(.switch)
                }

                Divider().opacity(0.2)

                VStack(spacing: 7) {
                    sliderRow("Velocidade (Varispeed)", value: $model.speed, range: -2.0...2.0, format: "%.2fx")
                    sliderRow("Feedback dos Rolos", value: $model.feedback, range: 0.0...0.94, format: "%.0f%%", scale: 100)
                    sliderRow("HPF de Feedback (Limpa Graves)", value: $model.hpfHz, range: 20.0...650.0, format: "%.0f Hz")
                    sliderRow("Wow & Flutter", value: $model.wowDepth, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Desgaste Magnético (Wear)", value: $model.wear, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Hiss Analógico", value: $model.hissAmount, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Diafonia Estéreo (Crosstalk)", value: $model.crosstalk, range: 0.0...0.5, format: "%.0f%%", scale: 200)
                    sliderRow("Dry / Wet Mix", value: $model.mix, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.07, green: 0.08, blue: 0.10))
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
                .font(.system(size: 11, weight: .medium))
                .frame(width: 195, alignment: .leading)
            Slider(value: value, in: range)
            Text(String(format: format, value.wrappedValue * scale))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .frame(width: 62, alignment: .trailing)
                .foregroundStyle(.secondary)
        }
    }
}
