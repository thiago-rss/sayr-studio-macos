import AppKit
import AudioToolbox
import CoreAudioKit
import SwiftUI

final class SayrRetunerViewModel: ObservableObject {
    @Published var maqamIndex: Int = 1
    @Published var rootIndex: Int = 0
    @Published var temperamentIndex: Int = 0
    @Published var mpeEnabled: Bool = true
    @Published var bendRangeSemitones: Double = 48.0
    @Published var bypass: Bool = false

    weak var audioUnit: SayrRetunerAudioUnit?

    func bind(to au: SayrRetunerAudioUnit) {
        audioUnit = au
        guard let tree = au.parameterTree else { return }
        maqamIndex = Int(round(tree.parameter(withAddress: 0)?.value ?? 1))
        rootIndex = Int(round(tree.parameter(withAddress: 1)?.value ?? 0))
        temperamentIndex = Int(round(tree.parameter(withAddress: 2)?.value ?? 0))
        mpeEnabled = (tree.parameter(withAddress: 3)?.value ?? 1) >= 0.5
        bendRangeSemitones = Double(tree.parameter(withAddress: 4)?.value ?? 48)
        bypass = (tree.parameter(withAddress: 5)?.value ?? 0) >= 0.5
    }

    func setParam(_ addr: SayrRetunerAudioUnit.ParameterAddress, value: Double) {
        audioUnit?.parameterTree?.parameter(withAddress: addr.rawValue)?.value = AUValue(value)
    }
}

struct SayrRetunerControlView: View {
    @ObservedObject var vm: SayrRetunerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SAYR MICROTONAL RETUNER")
                        .font(.system(size: 12, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Color(red: 0.86, green: 0.72, blue: 0.44))
                    Text("AUv3 MIDI FX (aumi) · MPE 14-bit Pitch Bend para qualquer Synth")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Bypass", isOn: Binding(
                    get: { vm.bypass },
                    set: { vm.bypass = $0; vm.setParam(.bypass, value: $0 ? 1 : 0) }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Maqam").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                    Picker("Maqam", selection: Binding(
                        get: { vm.maqamIndex },
                        set: { vm.maqamIndex = $0; vm.setParam(.maqamIndex, value: Double($0)) }
                    )) {
                        ForEach(Array(SayrRetunerEngine.maqamLabels.enumerated()), id: \.offset) { idx, name in
                            Text(name).tag(idx)
                        }
                    }
                    .labelsHidden()
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Tônica").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                    Picker("Tônica", selection: Binding(
                        get: { vm.rootIndex },
                        set: { vm.rootIndex = $0; vm.setParam(.rootPitchClass, value: Double($0)) }
                    )) {
                        ForEach(Array(SayrRetunerEngine.rootLabels.enumerated()), id: \.offset) { idx, name in
                            Text(name).tag(idx)
                        }
                    }
                    .labelsHidden()
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Temperamento").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                    Picker("Temperamento", selection: Binding(
                        get: { vm.temperamentIndex },
                        set: { vm.temperamentIndex = $0; vm.setParam(.temperamentId, value: Double($0)) }
                    )) {
                        ForEach(Array(SayrRetunerEngine.temperamentLabels.enumerated()), id: \.offset) { idx, name in
                            Text(name).tag(idx)
                        }
                    }
                    .labelsHidden()
                }
            }

            HStack(spacing: 16) {
                Toggle("MPE Polifônico (Ch 2–15)", isOn: Binding(
                    get: { vm.mpeEnabled },
                    set: { vm.mpeEnabled = $0; vm.setParam(.mpeEnabled, value: $0 ? 1 : 0) }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                HStack(spacing: 6) {
                    Text("Bend Range: ±\(Int(vm.bendRangeSemitones)) st")
                        .font(.system(size: 10.5, design: .monospaced))
                    Picker("Bend", selection: Binding(
                        get: { Int(vm.bendRangeSemitones) },
                        set: { vm.bendRangeSemitones = Double($0); vm.setParam(.bendRangeSemitones, value: Double($0)) }
                    )) {
                        Text("±2 st").tag(2)
                        Text("±12 st").tag(12)
                        Text("±24 st").tag(24)
                        Text("±48 st (MPE)").tag(48)
                    }
                    .labelsHidden()
                    .frame(width: 110)
                }
            }
        }
        .padding(16)
        .frame(minWidth: 460, minHeight: 170)
        .background(Color(red: 0.09, green: 0.09, blue: 0.11))
    }
}

@objc(SayrRetunerViewController)
public final class SayrRetunerViewController: AUViewController, AUAudioUnitFactory {
    private let vm = SayrRetunerViewModel()

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let au = try SayrRetunerAudioUnit(componentDescription: componentDescription)
        DispatchQueue.main.async { [weak self] in
            self?.vm.bind(to: au)
        }
        return au
    }

    public override func loadView() {
        let hosting = NSHostingView(rootView: SayrRetunerControlView(vm: vm))
        self.view = hosting
        self.preferredContentSize = NSSize(width: 480, height: 185)
    }
}
