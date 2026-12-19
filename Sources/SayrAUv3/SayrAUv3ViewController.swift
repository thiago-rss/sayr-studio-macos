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
    @Published var droneTimbreIndex: Int = 0
    @Published var irPresetIndex: Int = 0
    @Published var stereoWidth: Double = 1.0
    @Published var iqaSyncEnabled: Bool = false
    @Published var iqaPatternIndex: Int = 0
    @Published var rishaPosition: Double = 0.42
    @Published var roomAmbience: Double = 0.24
    @Published var fxDelayMix: Double = 0.0
    @Published var fxChorusMix: Double = 0.0
    @Published var fxSaturationDrive: Double = 0.0
    @Published var fxShimmerMix: Double = 0.0
    @Published var activeScalaLabel: String = "Padrão (Maqam / 24-TET)"
    @Published var lufsMomentary: Float = -60.0
    @Published var hostTempoBpm: Double = 120.0
    @Published var hostBeatPosition: Double = 0.0
    @Published var hostSynced: Bool = false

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
    static let irPresetNames: [String] = ["Nativo", "Oud Sírio (Cedro)", "Oud Turco (Abeto)", "Sala de Câmara", "Pátio de Pedra"]
    static let droneTimbreNames: [String] = ["Bourdon", "Tanpura", "Pad Estéreo"]
    static let iqaPatternNames: [String] = ["Maqsum (4/4)", "Baladi (4/4)", "Saidi (4/4)", "Malfuf (2/4)", "Samai Thaqil (10/8)"]

    static let auditionSteps24: [(q: Int, label: String)] = [
        (0, "1"), (2, "2m"), (3, "2½"), (4, "2M"),
        (6, "3m"), (7, "3½"), (8, "3M"), (10, "4J"),
        (12, "4+"), (14, "5J"), (16, "6m"), (17, "6½"),
        (18, "6M"), (20, "7m"), (21, "7½"), (22, "7M"), (24, "8ª")
    ]

    func bind(to unit: SayrAUv3AudioUnit) {
        audioUnit = unit
        pullFromParameters()
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let self, let au = self.audioUnit else { return }
            self.lufsMomentary = au.currentMomentaryLufs()
            self.hostTempoBpm = au.hostTempoBpm
            self.hostBeatPosition = au.hostBeatPosition
            self.hostSynced = au.hostSynced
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
        droneTimbreIndex = max(0, min(Self.droneTimbreNames.count - 1, Int(round(val(.droneTimbre)))))
        irPresetIndex = max(0, min(Self.irPresetNames.count - 1, Int(round(val(.irPresetId)))))
        stereoWidth = Double(val(.stereoWidth))
        iqaSyncEnabled = val(.iqaSyncEnabled) >= 0.5
        iqaPatternIndex = max(0, min(Self.iqaPatternNames.count - 1, Int(round(val(.iqaPatternIndex)))))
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
    private let syncGreen = Color(red: 0.36, green: 0.82, blue: 0.56)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top Bar: Brand + DAW Host Sync HUD + Audition + LUFS-M
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SAYR STUDIO AUv3")
                        .font(.system(size: 13, weight: .bold, design: .serif))
                        .foregroundStyle(gold)
                    Text("Motor Microtonal C++20 · 22 Timbres · MPE · Iqa' Sync")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.65))
                }
                Spacer()
                HStack(spacing: 7) {
                    // Live DAW Host Sync HUD
                    HStack(spacing: 5) {
                        Circle()
                            .fill(vm.hostSynced ? syncGreen : Color.white.opacity(0.32))
                            .frame(width: 6, height: 6)
                        if vm.hostSynced {
                            Text(String(format: "SYNC · %.1f BPM · B%.1f", vm.hostTempoBpm, vm.hostBeatPosition + 1.0))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(syncGreen)
                        } else {
                            Text("STANDALONE")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.60))
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(card))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke((vm.hostSynced ? syncGreen : Color.white.opacity(0.18)).opacity(0.45), lineWidth: 1))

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
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(vm.lufsMomentary > -6 ? Color.red : micro)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 7).fill(card))
                }
            }

            // Main 2-Column Parameter Grid
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("INSTRUMENTO, CORPO IR & DRONE")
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

                        Picker("Sistema", selection: Binding(
                            get: { vm.temperamentIndex },
                            set: { vm.temperamentIndex = $0; vm.setParam(.temperamentId, Float($0)) }
                        )) {
                            ForEach(Array(SayrAUv3ViewModel.temperamentNames.enumerated()), id: \.offset) { i, name in
                                Text(name).tag(i)
                            }
                        }
                    }

                    Picker("Corpo IR", selection: Binding(
                        get: { vm.irPresetIndex },
                        set: { vm.irPresetIndex = $0; vm.setParam(.irPresetId, Float($0)) }
                    )) {
                        ForEach(Array(SayrAUv3ViewModel.irPresetNames.enumerated()), id: \.offset) { i, name in
                            Text(name).tag(i)
                        }
                    }

                    HStack(spacing: 10) {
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

                    Picker("Textura Drone", selection: Binding(
                        get: { vm.droneTimbreIndex },
                        set: { vm.droneTimbreIndex = $0; vm.setParam(.droneTimbre, Float($0)) }
                    )) {
                        ForEach(Array(SayrAUv3ViewModel.droneTimbreNames.enumerated()), id: \.offset) { i, name in
                            Text(name).tag(i)
                        }
                    }

                    fxSlider("Largura Estéreo", value: Binding(
                        get: { vm.stereoWidth },
                        set: { vm.stereoWidth = $0; vm.setParam(.stereoWidth, Float($0)) }
                    ), range: 0...1.5)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(card))

                VStack(alignment: .leading, spacing: 6) {
                    Text("EXPRESSÃO, RACK FX & IQA' HOST-SYNC")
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

                    Divider().overlay(Color.white.opacity(0.12)).padding(.vertical, 2)

                    HStack(spacing: 8) {
                        Toggle("Iqa' Sync DAW", isOn: Binding(
                            get: { vm.iqaSyncEnabled },
                            set: { vm.iqaSyncEnabled = $0; vm.setParam(.iqaSyncEnabled, $0 ? 1 : 0) }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)

                        Spacer()

                        Text(vm.iqaSyncEnabled ? "ATIVO NO BEAT" : "EM ESPERA")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(vm.iqaSyncEnabled ? syncGreen : Color.white.opacity(0.45))
                    }

                    Picker("Ciclo Iqa'", selection: Binding(
                        get: { vm.iqaPatternIndex },
                        set: { vm.iqaPatternIndex = $0; vm.setParam(.iqaPatternIndex, Float($0)) }
                    )) {
                        ForEach(Array(SayrAUv3ViewModel.iqaPatternNames.enumerated()), id: \.offset) { i, name in
                            Text(name).tag(i)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(card))
            }

            // Interactive 1-Octave 24-TET Audition Strip
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("AUDIÇÃO DIRETA 24-TET (TÔNICA \(SayrAUv3ViewModel.rootNames[vm.rootIndex]))")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(gold)
                    Spacer()
                    Text("Azul = 1/4 de tom neutro · Ouro = Tônica/Quinta")
                        .font(.system(size: 8.5, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.50))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(SayrAUv3ViewModel.auditionSteps24, id: \.q) { step in
                            let isQuarter = (step.q % 2 != 0)
                            let isAnchor = (step.q == 0 || step.q == 14 || step.q == 24)
                            Button {
                                vm.audioUnit?.triggerPreviewQuarterTone(quarterOffsetFromRoot: step.q, velocity: 0.86)
                            } label: {
                                Text(step.label)
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .frame(width: 31, height: 26)
                                    .background(
                                        RoundedRectangle(cornerRadius: 5).fill(
                                            isAnchor ? gold.opacity(0.24) :
                                                (isQuarter ? micro.opacity(0.24) : Color.white.opacity(0.08))
                                        )
                                    )
                                    .foregroundStyle(isAnchor ? gold : (isQuarter ? micro : Color.white.opacity(0.90)))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5).stroke(
                                            isAnchor ? gold.opacity(0.65) : (isQuarter ? micro.opacity(0.60) : Color.white.opacity(0.14)),
                                            lineWidth: 1
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 9).fill(card))

            // Scala .scl Import Bar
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
        .frame(minWidth: 620, minHeight: 480)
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
        host.frame = NSRect(x: 0, y: 0, width: 640, height: 500)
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
