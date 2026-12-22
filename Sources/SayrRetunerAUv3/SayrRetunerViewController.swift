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
    private let bendChoices = [2, 12, 24, 48]
    private let bendLabels = ["±2 st", "±12 st", "±24 st", "±48 st (MPE)"]

    var body: some View {
        let bendIdx = bendChoices.firstIndex(of: Int(round(vm.bendRangeSemitones))) ?? 3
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
                    SayrGlassTogglePill(
                        label: vm.bypass ? "Bypass" : "Ativo",
                        isOn: Binding(
                            get: { !vm.bypass },
                            set: { vm.bypass = !$0; vm.setParam(.bypass, value: $0 ? 0 : 1) }
                        ),
                        accent: vm.bypass ? SayrVisualPalette.amber : SayrVisualPalette.emerald
                    )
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
            .frame(height: 162)

            HStack(alignment: .top, spacing: 12) {
                SayrConsoleDeck(title: "MANDALA 24-TET", accent: SayrVisualPalette.brass, trailingText: vm.currentRootLabel) {
                    SayrMicrotonalWheelCanvas(
                        intervals24: vm.currentIntervals24,
                        maqamLabel: vm.currentMaqamLabel,
                        rootLabel: "Tônica \(vm.currentRootLabel)",
                        energy: vm.bypass ? 0.08 : 0.48
                    )
                    .frame(width: 146, height: 132)
                }
                .frame(width: 172)

                VStack(spacing: 10) {
                    SayrConsoleDeck(title: "AFINAÇÃO & TEMPERAMENTO", accent: SayrVisualPalette.micro) {
                        HStack(spacing: 8) {
                            SayrGlassMenuPicker(
                                caption: "MAQAM",
                                options: SayrRetunerEngine.maqamLabels,
                                selection: Binding(
                                    get: { vm.maqamIndex },
                                    set: { vm.maqamIndex = $0; vm.setParam(.maqamIndex, value: Double($0)) }
                                ),
                                accent: SayrVisualPalette.brass
                            )
                            SayrGlassMenuPicker(
                                caption: "TÔN",
                                options: SayrRetunerEngine.rootLabels,
                                selection: Binding(
                                    get: { vm.rootIndex },
                                    set: { vm.rootIndex = $0; vm.setParam(.rootPitchClass, value: Double($0)) }
                                ),
                                accent: SayrVisualPalette.micro,
                                maxWidth: 88
                            )
                        }
                        SayrGlassSegmentedBar(
                            options: SayrRetunerEngine.temperamentLabels,
                            selection: Binding(
                                get: { vm.temperamentIndex },
                                set: { vm.temperamentIndex = $0; vm.setParam(.temperamentId, value: Double($0)) }
                            ),
                            accent: SayrVisualPalette.cyan
                        )
                    }

                    SayrConsoleDeck(title: "MOTOR MPE & PITCH BEND 14-BIT", accent: SayrVisualPalette.brass) {
                        HStack(spacing: 10) {
                            SayrGlassTogglePill(
                                label: "MPE Polifônico (Ch 2–15)",
                                isOn: Binding(
                                    get: { vm.mpeEnabled },
                                    set: { vm.mpeEnabled = $0; vm.setParam(.mpeEnabled, value: $0 ? 1 : 0) }
                                ),
                                accent: SayrVisualPalette.brass,
                                icon: "waveform.path"
                            )
                            Spacer()
                            SayrGlassSegmentedBar(
                                options: bendLabels,
                                selection: Binding(
                                    get: { bendIdx },
                                    set: {
                                        let v = Double(bendChoices[max(0, min(bendChoices.count - 1, $0))])
                                        vm.bendRangeSemitones = v
                                        vm.setParam(.bendRangeSemitones, value: v)
                                    }
                                ),
                                accent: SayrVisualPalette.cyan
                            )
                            .frame(width: 240)
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(minWidth: 650, minHeight: 455)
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
