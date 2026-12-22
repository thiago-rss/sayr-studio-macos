import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

@objc(SayrResonatorViewController)
public final class SayrResonatorViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrResonatorAudioUnit?
    private var hostingController: NSHostingController<SayrResonatorView>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 660, height: 600))
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let au = try SayrResonatorAudioUnit(componentDescription: componentDescription, options: [])
        self.audioUnit = au
        DispatchQueue.main.async { [weak self] in
            self?.attachSwiftUIView(for: au)
        }
        return au
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        if let au = audioUnit {
            attachSwiftUIView(for: au)
        }
    }

    private func attachSwiftUIView(for au: SayrResonatorAudioUnit) {
        hostingController?.view.removeFromSuperview()
        let model = SayrResonatorViewModel(audioUnit: au)
        let host = NSHostingController(rootView: SayrResonatorView(model: model))
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hostingController = host
    }
}

private final class SayrResonatorViewModel: ObservableObject {
    let audioUnit: SayrResonatorAudioUnit
    static let preampLabels = ["Flat", "Condenser LDC", "Warm Ribbon", "Piezo", "Tube Preamp"]

    @Published var activeTab: Int = 0
    @Published var irPreset: Int = 1 { didSet { setParam(.irPresetId, Double(irPreset)) } }
    @Published var irMix: Double = 0.58 { didSet { setParam(.irMix, irMix) } }
    @Published var sympathetic: Double = 0.42 { didSet { setParam(.sympathetic, sympathetic) } }
    @Published var maqamIndex: Int = 1 { didSet { setParam(.maqamIndex, Double(maqamIndex)) } }
    @Published var rootIndex: Int = 0 { didSet { setParam(.rootPitchClass, Double(rootIndex)) } }
    @Published var freezeEnabled: Bool = false { didSet { setParam(.spectralFreezeEnabled, freezeEnabled ? 1.0 : 0.0) } }
    @Published var freezeMix: Double = 0.45 { didSet { setParam(.spectralFreezeMix, freezeMix) } }
    @Published var roomAmbience: Double = 0.28 { didSet { setParam(.roomAmbience, roomAmbience) } }
    @Published var dryWetMix: Double = 0.65 { didSet { setParam(.dryWetMix, dryWetMix) } }
    @Published var phaserMix: Double = 0.0 { didSet { setParam(.phaserMix, phaserMix) } }
    @Published var springMix: Double = 0.0 { didSet { setParam(.springMix, springMix) } }
    @Published var harmonizerMix: Double = 0.0 { didSet { setParam(.harmonizerMix, harmonizerMix) } }
    @Published var granularMix: Double = 0.0 { didSet { setParam(.granularMix, granularMix) } }
    @Published var tapeEchoMix: Double = 0.0 { didSet { setParam(.tapeEchoMix, tapeEchoMix) } }
    @Published var midSideWidth: Double = 1.0 { didSet { setParam(.midSideWidth, midSideWidth) } }
    @Published var micPreampProfile: Int = 0 { didSet { setParam(.micPreampProfile, Double(micPreampProfile)) } }
    @Published var micPreampDrive: Double = 0.12 { didSet { setParam(.micPreampDrive, micPreampDrive) } }

    @Published var selectedPreset: Int = 0
    private var isSyncingPreset = false

    init(audioUnit: SayrResonatorAudioUnit) {
        self.audioUnit = audioUnit
    }

    var simulatedModalEnergies: [Float] {
        (0..<16).map { idx in
            let f = Double(idx + 1)
            let bodyShape = exp(-pow(f - Double(2 + irPreset * 2), 2) / 18.0) * (0.35 + irMix * 0.65)
            let sympHarmonic = (idx % 2 == 0 ? sympathetic * 0.55 : sympathetic * 0.28)
            let freezeBoost = freezeEnabled ? (0.22 + freezeMix * 0.35) : 0.0
            return Float(max(0.08, min(1.0, (bodyShape + sympHarmonic + freezeBoost) * (0.35 + dryWetMix * 0.65))))
        }
    }

    func applyPreset(_ index: Int) {
        selectedPreset = index
        audioUnit.applyFactoryPreset(number: index)
        syncFromParameters()
    }

    private func syncFromParameters() {
        isSyncingPreset = true
        defer { isSyncingPreset = false }
        func val(_ addr: SayrResonatorAudioUnit.ParameterAddress, fallback: Double) -> Double {
            guard let p = audioUnit.parameterTree?.parameter(withAddress: addr.rawValue) else { return fallback }
            return Double(p.value)
        }
        irPreset = Int(round(val(.irPresetId, fallback: 1)))
        irMix = val(.irMix, fallback: 0.58)
        sympathetic = val(.sympathetic, fallback: 0.42)
        maqamIndex = Int(round(val(.maqamIndex, fallback: 1)))
        rootIndex = Int(round(val(.rootPitchClass, fallback: 0)))
        freezeEnabled = val(.spectralFreezeEnabled, fallback: 0) >= 0.5
        freezeMix = val(.spectralFreezeMix, fallback: 0.45)
        roomAmbience = val(.roomAmbience, fallback: 0.28)
        dryWetMix = val(.dryWetMix, fallback: 0.65)
        phaserMix = val(.phaserMix, fallback: 0)
        springMix = val(.springMix, fallback: 0)
        harmonizerMix = val(.harmonizerMix, fallback: 0)
        granularMix = val(.granularMix, fallback: 0)
        tapeEchoMix = val(.tapeEchoMix, fallback: 0)
        midSideWidth = val(.midSideWidth, fallback: 1.0)
        micPreampProfile = Int(round(val(.micPreampProfile, fallback: 0)))
        micPreampDrive = val(.micPreampDrive, fallback: 0.15)
    }

    private func setParam(_ addr: SayrResonatorAudioUnit.ParameterAddress, _ value: Double) {
        guard !isSyncingPreset else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = AUValue(value)
    }
}

private struct SayrResonatorView: View {
    @ObservedObject var model: SayrResonatorViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                SayrStudioHeaderBar(
                    title: "SAYR ACOUSTIC RESONATOR",
                    subtitle: "Corpos Acústicos IR · Ressonância Simpática 24-TET · Spectral Freeze · Pré-Amp",
                    badgeText: "aufx / sres / Sayr",
                    ledColor: model.freezeEnabled ? SayrVisualPalette.cyan : SayrVisualPalette.emerald
                ) {
                    HStack(spacing: 8) {
                        SayrCoreBundleEmblemView(
                            resourceName: "production-hub-emblem",
                            fallbackSymbol: "waveform.path.ecg",
                            accent: model.freezeEnabled ? SayrVisualPalette.cyan : SayrVisualPalette.brass,
                            size: 26
                        )
                        if model.freezeEnabled {
                            SayrLiveStatusPill(label: "FREEZE LOCK", color: SayrVisualPalette.cyan)
                        }
                        if let presets = model.audioUnit.factoryPresets, !presets.isEmpty {
                            Menu {
                                ForEach(presets, id: \.number) { preset in
                                    Button(preset.name) {
                                        model.applyPreset(preset.number)
                                    }
                                }
                            } label: {
                                Text(presets.first(where: { $0.number == model.selectedPreset })?.name ?? "Presets")
                                    .font(.system(size: 10.5, weight: .semibold))
                            }
                            .controlSize(.small)
                        }
                    }
                }

                // Sculptural Acoustic Chamber 3D Rosette + 12 Sympathetic Strings + Spectral Freeze
                SayrAcousticChamberCanvas(
                    irPreset: model.irPreset,
                    irMix: model.irMix,
                    sympathetic: model.sympathetic,
                    freezeEnabled: model.freezeEnabled,
                    freezeMix: model.freezeMix,
                    roomAmbience: model.roomAmbience,
                    dryWetMix: model.dryWetMix,
                    energies: model.simulatedModalEnergies,
                    presetLabel: SayrResonatorAudioUnit.irPresetLabels[max(0, min(SayrResonatorAudioUnit.irPresetLabels.count - 1, model.irPreset))],
                    maqamLabel: SayrResonatorAudioUnit.maqamLabels[max(0, min(SayrResonatorAudioUnit.maqamLabels.count - 1, model.maqamIndex))]
                )
                .frame(height: 164)

                // Live Spectral + Acoustic Envelope Display
            HStack(spacing: 10) {
                SayrModalSpectrumCanvas(
                    energies: model.simulatedModalEnergies,
                    highlightCyan: model.freezeEnabled,
                    freezeGlow: model.freezeEnabled
                )
                .frame(height: 62)

                SayrOscilloscopeCanvas(
                    level: max(0.14, (model.irMix * 0.45 + model.sympathetic * 0.35 + model.roomAmbience * 0.25) * model.dryWetMix),
                    accent: model.freezeEnabled ? SayrVisualPalette.cyan : SayrVisualPalette.brass,
                    secondaryAccent: SayrVisualPalette.emerald
                )
                .frame(width: 170, height: 62)
            }

            Picker("", selection: $model.activeTab) {
                Text("Ressonador & Freeze").tag(0)
                Text("FX v3 & Mic/Pré-Amp").tag(1)
            }
            .pickerStyle(.segmented)

            if model.activeTab == 0 {
                SayrStudioCard(title: "CORPO ACÚSTICO & CORDAS SIMPÁTICAS", accent: SayrVisualPalette.brass) {
                    HStack(spacing: 10) {
                        Picker("Body IR", selection: $model.irPreset) {
                            ForEach(0..<SayrResonatorAudioUnit.irPresetLabels.count, id: \.self) { idx in
                                Text(SayrResonatorAudioUnit.irPresetLabels[idx]).tag(idx)
                            }
                        }
                        Picker("Maqam", selection: $model.maqamIndex) {
                            ForEach(0..<SayrResonatorAudioUnit.maqamLabels.count, id: \.self) { idx in
                                Text(SayrResonatorAudioUnit.maqamLabels[idx]).tag(idx)
                            }
                        }
                        Picker("Tonic", selection: $model.rootIndex) {
                            ForEach(0..<SayrResonatorAudioUnit.rootLabels.count, id: \.self) { idx in
                                Text(SayrResonatorAudioUnit.rootLabels[idx]).tag(idx)
                            }
                        }
                        .frame(maxWidth: 96)
                    }

                    VStack(spacing: 7) {
                        sliderRow("Body IR Mix", value: $model.irMix, range: 0...1)
                        sliderRow("Sympathetic", value: $model.sympathetic, range: 0...1)
                        sliderRow("Room Ambience", value: $model.roomAmbience, range: 0...0.85)
                        HStack {
                            Toggle("Spectral Freeze", isOn: $model.freezeEnabled)
                                .toggleStyle(.switch)
                                .tint(SayrVisualPalette.cyan)
                            Slider(value: $model.freezeMix, in: 0...1)
                                .tint(SayrVisualPalette.cyan)
                                .disabled(!model.freezeEnabled)
                            Text(String(format: "%.0f%%", model.freezeMix * 100))
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(SayrVisualPalette.cyan)
                                .frame(width: 38, alignment: .trailing)
                        }
                        sliderRow("Dry / Wet", value: $model.dryWetMix, range: 0...1)
                    }
                }
            } else {
                SayrStudioCard(title: "RACK FX v3 & PRÉ-AMP DE MICROFONE", accent: SayrVisualPalette.cyan) {
                    VStack(spacing: 7) {
                        Picker("Mic / Pré-Amp", selection: $model.micPreampProfile) {
                            ForEach(0..<SayrResonatorViewModel.preampLabels.count, id: \.self) { idx in
                                Text(SayrResonatorViewModel.preampLabels[idx]).tag(idx)
                            }
                        }
                        sliderRow("Pré-Amp Drive", value: $model.micPreampDrive, range: 0...1)
                        sliderRow("Harmonizer", value: $model.harmonizerMix, range: 0...1)
                        sliderRow("Granular Cloud", value: $model.granularMix, range: 0...1)
                        sliderRow("Tape Echo", value: $model.tapeEchoMix, range: 0...1)
                        sliderRow("Phaser", value: $model.phaserMix, range: 0...1)
                        sliderRow("Spring Reverb", value: $model.springMix, range: 0...1)
                        sliderRow("Mid/Side Width", value: $model.midSideWidth, range: 0...2.0)
                    }
                }
            }
        }
        .padding(14)
        }
        .background(SayrAmbientPortalBackdrop())
        .preferredColorScheme(.dark)
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(SayrVisualPalette.ink)
                .frame(width: 118, alignment: .leading)
            Slider(value: value, in: range)
                .tint(SayrVisualPalette.brass)
            Text(String(format: "%.0f%%", value.wrappedValue * 100))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(SayrVisualPalette.muted)
                .frame(width: 40, alignment: .trailing)
        }
    }
}
