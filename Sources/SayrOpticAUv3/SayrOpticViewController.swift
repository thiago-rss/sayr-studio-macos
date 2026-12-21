import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

@objc(SayrOpticViewController)
public final class SayrOpticViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrOpticAudioUnit?
    private var hostingController: NSHostingController<SayrOpticView>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 540, height: 370))
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let au = try SayrOpticAudioUnit(componentDescription: componentDescription, options: [])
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

    private func attachSwiftUIView(for au: SayrOpticAudioUnit) {
        hostingController?.view.removeFromSuperview()
        let model = SayrOpticViewModel(audioUnit: au)
        let host = NSHostingController(rootView: SayrOpticView(model: model))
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

private final class SayrOpticViewModel: ObservableObject {
    let audioUnit: SayrOpticAudioUnit
    @Published var selectedPreset: Int = 0
    @Published var palette: Int = 0 { didSet { setParam(.palette, Double(palette)) } }
    @Published var brightness: Double = 0.58 { didSet { setParam(.brightness, brightness) } }
    @Published var organicDrift: Double = 0.24 { didSet { setParam(.organicDrift, organicDrift) } }
    @Published var attackMs: Double = 25.0 { didSet { setParam(.attackMs, attackMs) } }
    @Published var releaseMs: Double = 420.0 { didSet { setParam(.releaseMs, releaseMs) } }
    @Published var maqamIndex: Int = 1 { didSet { setParam(.maqamIndex, Double(maqamIndex)) } }
    @Published var rootPitchClass: Int = 0 { didSet { setParam(.rootPitchClass, Double(rootPitchClass)) } }
    @Published var vaultScales: [SayrOpticAudioUnit.SharedVaultScalaSummary] = []
    @Published var activeScalaLabel: String = "24-TET Maqam"

    private var isSyncing = false

    init(audioUnit: SayrOpticAudioUnit) {
        self.audioUnit = audioUnit
        self.vaultScales = audioUnit.loadSharedVaultScalaScales()
    }

    func applyPreset(_ index: Int) {
        selectedPreset = index
        audioUnit.applyFactoryPreset(number: index)
        isSyncing = true
        defer { isSyncing = false }
        func val(_ addr: SayrOpticAudioUnit.ParameterAddress, fallback: Double) -> Double {
            guard let p = audioUnit.parameterTree?.parameter(withAddress: addr.rawValue) else { return fallback }
            return Double(p.value)
        }
        palette = Int(round(val(.palette, fallback: 0)))
        brightness = val(.brightness, fallback: 0.58)
        organicDrift = val(.organicDrift, fallback: 0.24)
        attackMs = val(.attackMs, fallback: 25.0)
        releaseMs = val(.releaseMs, fallback: 420.0)
        maqamIndex = Int(round(val(.maqamIndex, fallback: 1)))
        rootPitchClass = Int(round(val(.rootPitchClass, fallback: 0)))
    }

    func selectVaultScala(_ item: SayrOpticAudioUnit.SharedVaultScalaSummary) {
        if audioUnit.loadScalaScl(item.sclText, name: item.name) {
            activeScalaLabel = "Scala: \(item.name)"
        }
    }

    func clearScala() {
        audioUnit.clearScalaTuning()
        activeScalaLabel = "24-TET Maqam"
    }

    func auditionC4() {
        audioUnit.triggerPreviewNote(midiNote: 60, velocity: 0.85)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in
            self?.audioUnit.releasePreviewNote(midiNote: 60)
        }
    }

    private func setParam(_ addr: SayrOpticAudioUnit.ParameterAddress, _ value: Double) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = AUValue(value)
    }
}

private struct SayrOpticView: View {
    @ObservedObject var model: SayrOpticViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("SAYR OPTIC AUv3")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(Color(red: 0.90, green: 0.72, blue: 0.36))
                Spacer()
                if let presets = model.audioUnit.factoryPresets, !presets.isEmpty {
                    Menu {
                        ForEach(presets, id: \.number) { preset in
                            Button(preset.name) { model.applyPreset(preset.number) }
                        }
                    } label: {
                        Text(presets.first(where: { $0.number == model.selectedPreset })?.name ?? "Presets")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
                Text("aumu / sopt / Sayr")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 12) {
                Picker("Paleta", selection: $model.palette) {
                    ForEach(0..<SayrOpticAudioUnit.paletteLabels.count, id: \.self) { idx in
                        Text(SayrOpticAudioUnit.paletteLabels[idx]).tag(idx)
                    }
                }
                Picker("Maqam", selection: $model.maqamIndex) {
                    ForEach(0..<SayrOpticAudioUnit.maqamLabels.count, id: \.self) { idx in
                        Text(SayrOpticAudioUnit.maqamLabels[idx]).tag(idx)
                    }
                }
                Picker("Tônica", selection: $model.rootPitchClass) {
                    ForEach(0..<SayrOpticAudioUnit.rootLabels.count, id: \.self) { idx in
                        Text(SayrOpticAudioUnit.rootLabels[idx]).tag(idx)
                    }
                }
                .frame(maxWidth: 96)
            }

            VStack(spacing: 8) {
                sliderRow("Brilho Espectral", value: $model.brightness, range: 0...1)
                sliderRow("Deriva Orgânica", value: $model.organicDrift, range: 0...1)
                HStack {
                    Text("Ataque")
                        .font(.system(size: 12))
                        .frame(width: 116, alignment: .leading)
                    Slider(value: $model.attackMs, in: 1...1500)
                    Text(String(format: "%.0f ms", model.attackMs))
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: 56, alignment: .trailing)
                }
                HStack {
                    Text("Release")
                        .font(.system(size: 12))
                        .frame(width: 116, alignment: .leading)
                    Slider(value: $model.releaseMs, in: 15...4000)
                    Text(String(format: "%.0f ms", model.releaseMs))
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: 56, alignment: .trailing)
                }
            }

            HStack {
                Text("Afinação: \(model.activeScalaLabel)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
                if !model.vaultScales.isEmpty {
                    Menu("Vault Scala") {
                        Button("Usar 24-TET Maqam") { model.clearScala() }
                        Divider()
                        ForEach(model.vaultScales, id: \.name) { item in
                            Button(item.name) { model.selectVaultScala(item) }
                        }
                    }
                    .menuStyle(.borderlessButton)
                }
                Button("Testar C4") { model.auditionC4() }
                    .buttonStyle(.bordered)
            }
        }
        .padding(16)
        .background(Color(red: 0.08, green: 0.09, blue: 0.11))
        .foregroundColor(.white)
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .frame(width: 116, alignment: .leading)
            Slider(value: value, in: range)
            Text(String(format: "%.0f%%", value.wrappedValue * 100))
                .font(.system(size: 11, design: .monospaced))
                .frame(width: 56, alignment: .trailing)
        }
    }
}
