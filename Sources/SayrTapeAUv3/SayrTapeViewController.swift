import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

@objc(SayrTapeViewController)
public final class SayrTapeViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrTapeAudioUnit?
    private var hostingController: NSHostingController<SayrTapeView>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 520, height: 340))
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let au = try SayrTapeAudioUnit(componentDescription: componentDescription, options: [])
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

    private func attachSwiftUIView(for au: SayrTapeAudioUnit) {
        hostingController?.view.removeFromSuperview()
        let model = SayrTapeViewModel(audioUnit: au)
        let host = NSHostingController(rootView: SayrTapeView(model: model))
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

private final class SayrTapeViewModel: ObservableObject {
    let audioUnit: SayrTapeAudioUnit
    @Published var selectedPreset: Int = 0
    @Published var speed: Double = 1.0 { didSet { setParam(.speed, speed) } }
    @Published var feedback: Double = 0.45 { didSet { setParam(.feedback, feedback) } }
    @Published var wowDepth: Double = 0.18 { didSet { setParam(.wowDepth, wowDepth) } }
    @Published var wear: Double = 0.24 { didSet { setParam(.wear, wear) } }
    @Published var crosstalk: Double = 0.15 { didSet { setParam(.crosstalk, crosstalk) } }
    @Published var mix: Double = 0.50 { didSet { setParam(.mix, mix) } }
    @Published var freeze: Bool = false { didSet { setParam(.freeze, freeze ? 1.0 : 0.0) } }

    private var isSyncing = false

    init(audioUnit: SayrTapeAudioUnit) {
        self.audioUnit = audioUnit
    }

    func applyPreset(_ index: Int) {
        selectedPreset = index
        audioUnit.applyFactoryPreset(number: index)
        isSyncing = true
        defer { isSyncing = false }
        func val(_ addr: SayrTapeAudioUnit.ParameterAddress, fallback: Double) -> Double {
            guard let p = audioUnit.parameterTree?.parameter(withAddress: addr.rawValue) else { return fallback }
            return Double(p.value)
        }
        speed = val(.speed, fallback: 1.0)
        feedback = val(.feedback, fallback: 0.45)
        wowDepth = val(.wowDepth, fallback: 0.18)
        wear = val(.wear, fallback: 0.24)
        crosstalk = val(.crosstalk, fallback: 0.15)
        mix = val(.mix, fallback: 0.50)
        freeze = val(.freeze, fallback: 0.0) >= 0.5
    }

    private func setParam(_ addr: SayrTapeAudioUnit.ParameterAddress, _ value: Double) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = AUValue(value)
    }
}

private struct SayrTapeView: View {
    @ObservedObject var model: SayrTapeViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("SAYR TAPE AUv3")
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
                Text("aufx / stpe / Sayr")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Varispeed")
                        .font(.system(size: 12))
                        .frame(width: 116, alignment: .leading)
                    Slider(value: $model.speed, in: -2.0...2.0)
                    Text(String(format: "%+.2fx", model.speed))
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: 48, alignment: .trailing)
                }
                sliderRow("Reel Feedback", value: $model.feedback, range: 0...0.94)
                sliderRow("Wow & Flutter", value: $model.wowDepth, range: 0...1)
                sliderRow("Magnetic Wear", value: $model.wear, range: 0...1)
                sliderRow("Crosstalk", value: $model.crosstalk, range: 0...0.5)
                sliderRow("Dry / Wet Mix", value: $model.mix, range: 0...1)
                Toggle("Congelar Rolo (Loop Freeze)", isOn: $model.freeze)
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
                .frame(width: 116, alignment: .leading)
            Slider(value: value, in: range)
            Text(String(format: "%.0f%%", value.wrappedValue * 100))
                .font(.system(size: 11, design: .monospaced))
                .frame(width: 48, alignment: .trailing)
        }
    }
}
