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

    static let maqamIntervals24: [[Int]] = [
        [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24],
        [0, 4, 7, 10, 14, 18, 21, 24], // Rast
        [0, 3, 6, 10, 14, 16, 20, 24], // Bayati
        [0, 2, 8, 10, 14, 16, 20, 24], // Hijaz
        [0, 3, 6, 8, 14, 16, 20, 24],  // Saba
        [0, 4, 6, 10, 14, 16, 22, 24], // Nahawand
        [0, 2, 6, 10, 14, 16, 20, 24], // Kurd
        [0, 3, 7, 11, 14, 17, 21, 24], // Sikah
        [0, 4, 8, 10, 14, 18, 22, 24], // Ajam
        [0, 3, 7, 9, 14, 17, 21, 24],  // Huzam
        [0, 4, 6, 12, 14, 18, 20, 24]  // Nikriz
    ]

    var currentIntervals24: [Int] {
        let idx = max(0, min(Self.maqamIntervals24.count - 1, maqamIndex))
        return Self.maqamIntervals24[idx]
    }

    var currentMaqamLabel: String {
        let idx = max(0, min(SayrRetunerEngine.maqamLabels.count - 1, maqamIndex))
        return SayrRetunerEngine.maqamLabels[idx]
    }

    var currentRootLabel: String {
        let idx = max(0, min(SayrRetunerEngine.rootLabels.count - 1, rootIndex))
        return SayrRetunerEngine.rootLabels[idx]
    }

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
        VStack(alignment: .leading, spacing: 11) {
            SayrStudioHeaderBar(
                title: "SAYR MICROTONAL RETUNER",
                subtitle: "Converte MIDI 12-TET em MPE 14-bit afinado em 24-TET / 53-TET / SharedVault MTS-ESP",
                badgeText: "aumi / sret / Sayr",
                ledColor: vm.bypass ? SayrVisualPalette.amber : SayrVisualPalette.emerald,
                ledActive: !vm.bypass
            ) {
                HStack(spacing: 8) {
                    SayrCoreBundleEmblemView(
                        resourceName: "production-hub-emblem",
                        fallbackSymbol: "tuningfork",
                        accent: SayrVisualPalette.micro,
                        size: 26
                    )
                    SayrLiveStatusPill(
                        label: vm.bypass ? "BYPASS" : (vm.mpeEnabled ? "MPE 14-BIT" : "MONO BEND"),
                        color: vm.bypass ? SayrVisualPalette.amber : SayrVisualPalette.cyan,
                        active: !vm.bypass
                    )
                    Toggle("Bypass", isOn: Binding(
                        get: { vm.bypass },
                        set: { vm.bypass = $0; vm.setParam(.bypass, value: $0 ? 1 : 0) }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }
            }

            // Live 12-TET -> 24-TET / 53-TET Bezier Retuning Lattice
            SayrMicrotonalLatticeCanvas(
                intervals24: vm.currentIntervals24,
                rootLabel: vm.currentRootLabel,
                maqamLabel: vm.currentMaqamLabel,
                temperamentLabel: SayrRetunerEngine.temperamentLabels[max(0, min(SayrRetunerEngine.temperamentLabels.count - 1, vm.temperamentIndex))],
                mpeEnabled: vm.mpeEnabled,
                bendRangeSemitones: vm.bendRangeSemitones,
                bypass: vm.bypass
            )
            .frame(height: 158)

            HStack(alignment: .top, spacing: 12) {
                SayrStudioCard(title: "MANDALA 24-TET", accent: SayrVisualPalette.brass, trailingText: vm.currentRootLabel) {
                    SayrMicrotonalWheelCanvas(
                        intervals24: vm.currentIntervals24,
                        maqamLabel: vm.currentMaqamLabel,
                        rootLabel: "Tônica \(vm.currentRootLabel)",
                        energy: vm.bypass ? 0.08 : 0.48
                    )
                    .frame(width: 148, height: 138)
                }
                .frame(width: 174)

                VStack(spacing: 10) {
                    SayrStudioCard(title: "AFINAÇÃO & TEMPERAMENTO", accent: SayrVisualPalette.cyan) {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("MAQAM").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundStyle(SayrVisualPalette.muted)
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
                                Text("TÔNICA").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundStyle(SayrVisualPalette.muted)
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
                                Text("TEMPERAMENTO").font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundStyle(SayrVisualPalette.muted)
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
                    }

                    SayrStudioCard(title: "MOTOR MPE & PITCH BEND 14-BIT", accent: SayrVisualPalette.brass) {
                        HStack(spacing: 14) {
                            Toggle("MPE Polifônico (Ch 2–15)", isOn: Binding(
                                get: { vm.mpeEnabled },
                                set: { vm.mpeEnabled = $0; vm.setParam(.mpeEnabled, value: $0 ? 1 : 0) }
                            ))
                            .toggleStyle(.switch)
                            .tint(SayrVisualPalette.brass)
                            .controlSize(.small)

                            Spacer()

                            HStack(spacing: 6) {
                                Text("Range ±\(Int(vm.bendRangeSemitones)) st")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(SayrVisualPalette.cyan)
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
                                .frame(width: 112)
                            }
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(minWidth: 640, minHeight: 435)
        .background(SayrAmbientPortalBackdrop())
        .preferredColorScheme(.dark)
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
        self.preferredContentSize = NSSize(width: 660, height: 450)
    }
}
