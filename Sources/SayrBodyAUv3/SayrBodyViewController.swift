import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

@objc(SayrBodyViewController)
public final class SayrBodyViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrBodyAudioUnit?
    private var hostingController: NSHostingController<SayrBodyView>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 520, height: 350))
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let au = try SayrBodyAudioUnit(componentDescription: componentDescription, options: [])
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

    private func attachSwiftUIView(for au: SayrBodyAudioUnit) {
        hostingController?.view.removeFromSuperview()
        let model = SayrBodyViewModel(audioUnit: au)
        let host = NSHostingController(rootView: SayrBodyView(model: model))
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

private final class SayrBodyViewModel: ObservableObject {
    let audioUnit: SayrBodyAudioUnit
    @Published var selectedPreset: Int = 0
    @Published var geometry: Int = 0 { didSet { setParam(.geometry, Double(geometry)) } }
    @Published var sizeScale: Double = 1.0 { didSet { setParam(.sizeScale, sizeScale) } }
    @Published var damping: Double = 0.40 { didSet { setParam(.damping, damping) } }
    @Published var fdnFeedback: Double = 0.50 { didSet { setParam(.fdnFeedback, fdnFeedback) } }
    @Published var wetMix: Double = 0.52 { didSet { setParam(.wetMix, wetMix) } }
    @Published var exciteGain: Double = 0.90 { didSet { setParam(.exciteGain, exciteGain) } }
    @Published var freeze: Bool = false { didSet { setParam(.freeze, freeze ? 1.0 : 0.0) } }

    private var isSyncing = false

    init(audioUnit: SayrBodyAudioUnit) {
        self.audioUnit = audioUnit
    }

    func applyPreset(_ index: Int) {
        selectedPreset = index
        audioUnit.applyFactoryPreset(number: index)
        isSyncing = true
        defer { isSyncing = false }
        func val(_ addr: SayrBodyAudioUnit.ParameterAddress, fallback: Double) -> Double {
            guard let p = audioUnit.parameterTree?.parameter(withAddress: addr.rawValue) else { return fallback }
            return Double(p.value)
        }
        geometry = Int(round(val(.geometry, fallback: 0)))
        sizeScale = val(.sizeScale, fallback: 1.0)
        damping = val(.damping, fallback: 0.40)
        fdnFeedback = val(.fdnFeedback, fallback: 0.50)
        wetMix = val(.wetMix, fallback: 0.52)
        exciteGain = val(.exciteGain, fallback: 0.90)
        freeze = val(.freeze, fallback: 0.0) >= 0.5
    }

    private func setParam(_ addr: SayrBodyAudioUnit.ParameterAddress, _ value: Double) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = AUValue(value)
    }
}

private struct SayrBodyView: View {
    @ObservedObject var model: SayrBodyViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("SAYR BODY AUv3")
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
                Text("aufx / sbdy / Sayr")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Picker("Geometria Acústica", selection: $model.geometry) {
                ForEach(0..<SayrBodyAudioUnit.geometryLabels.count, id: \.self) { idx in
                    Text(SayrBodyAudioUnit.geometryLabels[idx]).tag(idx)
                }
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Escala da Cavidade")
                        .font(.system(size: 12))
                        .frame(width: 126, alignment: .leading)
                    Slider(value: $model.sizeScale, in: 0.4...2.5)
                    Text(String(format: "%.2fx", model.sizeScale))
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: 46, alignment: .trailing)
                }
                sliderRow("Amortecimento", value: $model.damping, range: 0.05...0.95)
                sliderRow("FDN 8ch Decay", value: $model.fdnFeedback, range: 0...0.92)
                sliderRow("Excitação Modal", value: $model.exciteGain, range: 0.1...2.0)
                sliderRow("Dry / Wet Mix", value: $model.wetMix, range: 0...1)
                Toggle("Spectral Freeze", isOn: $model.freeze)
                    .toggleStyle(.switch)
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
                .frame(width: 126, alignment: .leading)
            Slider(value: value, in: range)
            Text(String(format: "%.0f%%", value.wrappedValue * 100))
                .font(.system(size: 11, design: .monospaced))
                .frame(width: 46, alignment: .trailing)
        }
    }
}
