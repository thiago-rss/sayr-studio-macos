import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

@objc(SayrKinetixViewController)
public final class SayrKinetixViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrKinetixAudioUnit?
    private var hostingController: NSHostingController<SayrKinetixView>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 520, height: 320))
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let au = try SayrKinetixAudioUnit(componentDescription: componentDescription, options: [])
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

    private func attachSwiftUIView(for au: SayrKinetixAudioUnit) {
        hostingController?.view.removeFromSuperview()
        let model = SayrKinetixViewModel(audioUnit: au)
        let host = NSHostingController(rootView: SayrKinetixView(model: model))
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

private final class SayrKinetixViewModel: ObservableObject {
    let audioUnit: SayrKinetixAudioUnit
    @Published var selectedPreset: Int = 0
    @Published var scene: Int = 0 { didSet { setParam(.scene, Double(scene)) } }
    @Published var gravity: Double = 1.0 { didSet { setParam(.gravity, gravity) } }
    @Published var energy: Double = 0.78 { didSet { setParam(.energy, energy) } }
    @Published var rootPitchClass: Int = 0 { didSet { setParam(.rootPitchClass, Double(rootPitchClass)) } }
    @Published var maqamIndex: Int = 1 { didSet { setParam(.maqamIndex, Double(maqamIndex)) } }
    @Published var running: Bool = true { didSet { setParam(.running, running ? 1.0 : 0.0) } }

    private var isSyncing = false

    init(audioUnit: SayrKinetixAudioUnit) {
        self.audioUnit = audioUnit
    }

    func applyPreset(_ index: Int) {
        selectedPreset = index
        audioUnit.applyFactoryPreset(number: index)
        isSyncing = true
        defer { isSyncing = false }
        func val(_ addr: SayrKinetixAudioUnit.ParameterAddress, fallback: Double) -> Double {
            guard let p = audioUnit.parameterTree?.parameter(withAddress: addr.rawValue) else { return fallback }
            return Double(p.value)
        }
        scene = Int(round(val(.scene, fallback: 0)))
        gravity = val(.gravity, fallback: 1.0)
        energy = val(.energy, fallback: 0.78)
        rootPitchClass = Int(round(val(.rootPitchClass, fallback: 0)))
        maqamIndex = Int(round(val(.maqamIndex, fallback: 1)))
        running = val(.running, fallback: 1.0) >= 0.5
    }

    func resetPhysics() {
        audioUnit.resetSimulation()
    }

    private func setParam(_ addr: SayrKinetixAudioUnit.ParameterAddress, _ value: Double) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = AUValue(value)
    }
}

private struct SayrKinetixView: View {
    @ObservedObject var model: SayrKinetixViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("SAYR KINETIX AUv3")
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
                Text("aumi / sknx / Sayr")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 12) {
                Picker("Cena", selection: $model.scene) {
                    ForEach(0..<SayrKinetixAudioUnit.sceneLabels.count, id: \.self) { idx in
                        Text(SayrKinetixAudioUnit.sceneLabels[idx]).tag(idx)
                    }
                }
                Picker("Maqam", selection: $model.maqamIndex) {
                    ForEach(0..<SayrKinetixAudioUnit.maqamLabels.count, id: \.self) { idx in
                        Text(SayrKinetixAudioUnit.maqamLabels[idx]).tag(idx)
                    }
                }
                Picker("Tônica", selection: $model.rootPitchClass) {
                    ForEach(0..<SayrKinetixAudioUnit.rootLabels.count, id: \.self) { idx in
                        Text(SayrKinetixAudioUnit.rootLabels[idx]).tag(idx)
                    }
                }
                .frame(maxWidth: 96)
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Gravidade")
                        .font(.system(size: 12))
                        .frame(width: 116, alignment: .leading)
                    Slider(value: $model.gravity, in: 0.1...3.0)
                    Text(String(format: "%.2fg", model.gravity))
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: 46, alignment: .trailing)
                }
                HStack {
                    Text("Energia Cinética")
                        .font(.system(size: 12))
                        .frame(width: 116, alignment: .leading)
                    Slider(value: $model.energy, in: 0.1...1.0)
                    Text(String(format: "%.0f%%", model.energy * 100))
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: 46, alignment: .trailing)
                }
                HStack {
                    Toggle("Simulação Ativa (MPE 24-TET)", isOn: $model.running)
                        .toggleStyle(.switch)
                    Spacer()
                    Button("Reiniciar Física") { model.resetPhysics() }
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding(16)
        .background(Color(red: 0.08, green: 0.09, blue: 0.11))
        .foregroundColor(.white)
    }
}
