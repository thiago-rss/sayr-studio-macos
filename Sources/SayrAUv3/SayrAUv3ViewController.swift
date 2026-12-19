import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// ViewModel observable for SayrAUv3ViewController (avoids @State macro dependency in swiftc CLI builds).
final class SayrAUv3ViewModel: ObservableObject {
    @Published var timbreIndex: Int = 0
    @Published var maqamIndex: Int = 0
    @Published var rootIndex: Int = 0
    @Published var temperamentIndex: Int = 0
    @Published var sustainOn: Bool = false
    @Published var droneOn: Bool = false
    @Published var rishaPosition: Double = 0.42
    @Published var roomAmbience: Double = 0.24
    @Published var fxDelayMix: Double = 0.0
    @Published var fxChorusMix: Double = 0.0
    @Published var fxSaturationDrive: Double = 0.0
    @Published var fxShimmerMix: Double = 0.0
    @Published var activeScalaLabel: String = "Padrão (Maqam / 24-TET)"
    @Published var lufsMomentary: Float = -60.0

    weak var audioUnit: SayrAUv3AudioUnit?
    private var meterTimer: Timer?

    static let timbreNames: [String] = [
        "Oud Damasco", "Oud Iraquiano", "Qanun Istambul", "Santur Persa",
        "Saz Bağlama", "Tanbur Otomano", "Buzuq Levantino", "Tar Persa",
        "Setar Persa", "Kamancheh", "Rabab", "Viola Caipira",
        "Violão Nylon", "Ney Persa", "Duduk Armênio", "Voz Modal",
        "Piano de Concerto", "Piano Elétrico", "Cravo Barroco", "Órgão de Tubos",
        "Celesta", "Contrabaixo Acústico"
    ]

    static let maqamNames: [String] = [
        "Livre (12-TET)", "Rast", "Bayati", "Hijaz", "Saba",
        "Nahawand", "Kurd", "Sikah", "Ajam", "Huzam", "Nikriz"
    ]

    static let rootNames: [String] = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    static let temperamentNames: [String] = ["24-TET Árabe", "53-TET Turco", "Justo 3/4", "12-TET"]

    func bind(to unit: SayrAUv3AudioUnit) {
        audioUnit = unit
        pullFromParameters()
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let self, let au = self.audioUnit else { return }
            self.lufsMomentary = au.currentMomentaryLufs()
        }
    }

    func pullFromParameters() {
        guard let tree = audioUnit?.parameterTree else { return }
        func val(_ addr: SayrAUv3AudioUnit.ParameterAddress) -> Float {
            tree.parameter(withAddress: addr.rawValue)?.value ?? 0
        }
        timbreIndex = max(0, min(Self.timbreNames.count - 1, Int(round(val(.timbreId)))))
        maqamIndex = max(0, min(Self.maqamNames.count - 1, Int(round(val(.maqamIndex)))))
        rootIndex = max(0, min(Self.rootNames.count - 1, Int(round(val(.rootPitchClass)))))
        temperamentIndex = max(0, min(Self.temperamentNames.count - 1, Int(round(val(.temperamentId)))))
        sustainOn = val(.sustainPedal) >= 0.5
        droneOn = val(.droneEnabled) >= 0.5
        rishaPosition = Double(val(.rishaPosition))
        roomAmbience = Double(val(.roomAmbience))
        fxDelayMix = Double(val(.fxDelayMix))
        fxChorusMix = Double(val(.fxChorusMix))
        fxSaturationDrive = Double(val(.fxSaturationDrive))
        fxShimmerMix = Double(val(.fxShimmerMix))
        if let scl = audioUnit?.activeScalaName {
            activeScalaLabel = scl
        }
    }

    func setParam(_ addr: SayrAUv3AudioUnit.ParameterAddress, _ value: Float) {
        audioUnit?.parameterTree?.parameter(withAddress: addr.rawValue)?.value = value
    }

    func loadScalaFromPanel() {
        let panel = NSOpenPanel()
        panel.title = "Importar Escala Scala (.scl) no Sayr AUv3"
        panel.allowedContentTypes = [.item]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url,
              let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? Int, size <= 524_288,
              let text = try? String(contentsOf: url, encoding: .utf8),
              let au = audioUnit else { return }
        if au.loadScalaScl(text, name: url.deletingPathExtension().lastPathComponent) {
            activeScalaLabel = au.activeScalaName ?? url.lastPathComponent
        }
    }

    func clearScala() {
        audioUnit?.clearScalaTuning()
        activeScalaLabel = "Padrão (Maqam / 24-TET)"
    }

    deinit {
        meterTimer?.invalidate()
    }
}

/// Native SwiftUI AUv3 Dashboard (Dark Obsidian & Gold Luthier palette)
private struct SayrAUv3DashboardView: View {
    @ObservedObject var vm: SayrAUv3ViewModel

    private let bg = Color(red: 0.08, green: 0.075, blue: 0.09)
    private let card = Color(red: 0.13, green: 0.12, blue: 0.15)
    private let gold = Color(red: 0.85, green: 0.69, blue: 0.38)
    private let micro = Color(red: 0.42, green: 0.72, blue: 0.88)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SAYR STUDIO AUv3")
                        .font(.system(size: 13, weight: .bold, design: .serif))
                        .foregroundStyle(gold)
                    Text("Motor Microtonal C++20 · 22 Timbres · MPE · Scala .scl")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.65))
                }
                Spacer()
                HStack(spacing: 8) {
                    Button("Ouvir Tônica") {
                        vm.audioUnit?.triggerPreviewNote(midiNote: UInt8(60 + vm.rootIndex))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(gold)
                    .controlSize(.small)

                    VStack(alignment: .trailing, spacing: 1) {
                        Text("LUFS-M")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.55))
                        Text(String(format: "%.1f dB", vm.lufsMomentary))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(vm.lufsMomentary > -6 ? Color.red : micro)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 7).fill(card))
                }
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("INSTRUMENTO & SISTEMA MICROTONAL")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(gold)

                    Picker("Timbre", selection: Binding(
                        get: { vm.timbreIndex },
                        set: { vm.timbreIndex = $0; vm.setParam(.timbreId, Float($0)) }
                    )) {
                        ForEach(Array(SayrAUv3ViewModel.timbreNames.enumerated()), id: \.offset) { i, name in
                            Text(name).tag(i)
                        }
                    }

                    Picker("Maqam", selection: Binding(
                        get: { vm.maqamIndex },
                        set: { vm.maqamIndex = $0; vm.setParam(.maqamIndex, Float($0)) }
                    )) {
                        ForEach(Array(SayrAUv3ViewModel.maqamNames.enumerated()), id: \.offset) { i, name in
                            Text(name).tag(i)
                        }
                    }

                    HStack(spacing: 8) {
                        Picker("Tônica", selection: Binding(
                            get: { vm.rootIndex },
                            set: { vm.rootIndex = $0; vm.setParam(.rootPitchClass, Float($0)) }
                        )) {
                            ForEach(Array(SayrAUv3ViewModel.rootNames.enumerated()), id: \.offset) { i, name in
                                Text(name).tag(i)
                            }
                        }

                        Picker("Temperamento", selection: Binding(
                            get: { vm.temperamentIndex },
                            set: { vm.temperamentIndex = $0; vm.setParam(.temperamentId, Float($0)) }
                        )) {
                            ForEach(Array(SayrAUv3ViewModel.temperamentNames.enumerated()), id: \.offset) { i, name in
                                Text(name).tag(i)
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        Toggle("Sustain", isOn: Binding(
                            get: { vm.sustainOn },
                            set: { vm.sustainOn = $0; vm.setParam(.sustainPedal, $0 ? 1 : 0) }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)

                        Toggle("Drone 3:2", isOn: Binding(
                            get: { vm.droneOn },
                            set: { vm.droneOn = $0; vm.setParam(.droneEnabled, $0 ? 1 : 0) }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(card))

                VStack(alignment: .leading, spacing: 6) {
                    Text("EXPRESSÃO & RACK FX PÓS-CORPO")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(micro)

                    fxSlider("Palheta / Brilho", value: Binding(
                        get: { vm.rishaPosition },
                        set: { vm.rishaPosition = $0; vm.setParam(.rishaPosition, Float($0)) }
                    ))
                    fxSlider("Sala / Reverb", value: Binding(
                        get: { vm.roomAmbience },
                        set: { vm.roomAmbience = $0; vm.setParam(.roomAmbience, Float($0)) }
                    ), range: 0...0.85)
                    fxSlider("Tape Delay", value: Binding(
                        get: { vm.fxDelayMix },
                        set: { vm.fxDelayMix = $0; vm.setParam(.fxDelayMix, Float($0)) }
                    ))
                    fxSlider("Chorus BBD", value: Binding(
                        get: { vm.fxChorusMix },
                        set: { vm.fxChorusMix = $0; vm.setParam(.fxChorusMix, Float($0)) }
                    ))
                    fxSlider("Saturação Valvular", value: Binding(
                        get: { vm.fxSaturationDrive },
                        set: { vm.fxSaturationDrive = $0; vm.setParam(.fxSaturationDrive, Float($0)) }
                    ))
                    fxSlider("Shimmer Modal", value: Binding(
                        get: { vm.fxShimmerMix },
                        set: { vm.fxShimmerMix = $0; vm.setParam(.fxShimmerMix, Float($0)) }
                    ))
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(card))
            }

            HStack(spacing: 8) {
                Text("AFINAÇÃO SCALA (.SCL):")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(gold)
                Text(vm.activeScalaLabel)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineLimit(1)
                Spacer()
                Button("Carregar .scl...") {
                    vm.loadScalaFromPanel()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                Button("Limpar") {
                    vm.clearScala()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 9).fill(card))
        }
        .padding(14)
        .frame(minWidth: 560, minHeight: 330)
        .background(bg)
        .preferredColorScheme(.dark)
    }

    private func fxSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double> = 0...1) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.82))
                .frame(width: 104, alignment: .leading)
            Slider(value: value, in: range)
                .tint(gold)
            Text("\(Int(round(value.wrappedValue * 100)))%")
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.65))
                .frame(width: 34, alignment: .trailing)
        }
    }
}

/// Principal class for the SayrAUv3 macOS Audio Unit v3 extension (UI + AUAudioUnitFactory).
@objc(SayrAUv3ViewController)
public final class SayrAUv3ViewController: AUViewController, AUAudioUnitFactory {
    private let viewModel = SayrAUv3ViewModel()
    private var audioUnit: SayrAUv3AudioUnit?
    private var hostingView: NSHostingView<SayrAUv3DashboardView>?

    public override func loadView() {
        let host = NSHostingView(rootView: SayrAUv3DashboardView(vm: viewModel))
        host.frame = NSRect(x: 0, y: 0, width: 580, height: 350)
        self.hostingView = host
        self.view = host
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let au = try SayrAUv3AudioUnit(componentDescription: componentDescription)
        self.audioUnit = au
        DispatchQueue.main.async { [weak self] in
            self?.viewModel.bind(to: au)
        }
        return au
    }
}
