import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// ViewModel observable for SayrAUv3ViewController (avoids @State macro dependency in swiftc CLI builds).
final class SayrAUv3ViewModel: ObservableObject {
    @Published var activeTab: Int = 0 // 0 = Instrumento & FX, 1 = FX v3, Micro-Realismo & Pré-Amp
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
    // Phase 8B & 9C visual controls
    @Published var harmonizerMix: Double = 0.0
    @Published var harmonizerVoice1Cents: Double = 350.0
    @Published var granularMix: Double = 0.0
    @Published var tapeEchoMix: Double = 0.0
    @Published var tapeEchoFeedback: Double = 0.36
    @Published var midSideWidth: Double = 1.0
    @Published var stageAzimuth: Double = 0.0
    @Published var stageDistance: Double = 0.25
    @Published var microRealismAmount: Double = 0.25
    @Published var micPreampProfile: Int = 0
    @Published var micPreampDrive: Double = 0.15
    @Published var micPreampColor: Double = 0.50
    @Published var activeScalaLabel: String = "Padrão (Maqam / 24-TET)"
    @Published var lufsMomentary: Float = -60.0
    @Published var hostTempoBpm: Double = 120.0
    @Published var hostBeatPosition: Double = 0.0
    @Published var hostSynced: Bool = false

    weak var audioUnit: SayrAUv3AudioUnit?
    private var meterTimer: Timer?

    static let timbreNames: [String] = [
        "Oud (Cordas Duplas)", "Violão Aço (Folk)", "Qanun (Cítara)", "Ney Árabe / Turco",
        "Rabab / Arco", "Bağlama / Saz", "Santur (Percutido)", "Kamancheh (Persa)",
        "Tar Persa", "Setar Persa", "Sarod (Fretless)", "Tanbur Turco",
        "Duduk Armênio", "Ney Persa", "Piano de Concerto", "Cravo Barroco",
        "Órgão de Tubos", "Clavicórdio", "Celesta", "Harmônio",
        "Baixo Acústico (Pizz.)", "Voz Modal", "Baixo Elétrico (J/P)", "Baixo Fretless 24-TET",
        "Contrabaixo (Arco)", "Violão Nylon", "Guitarra Elétrica (Clean)", "Piano Elétrico (Rhodes)"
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
    static let micPreampNames: [String] = ["Flat (Transparente)", "Condenser LDC", "Warm Ribbon", "Piezo Acústico", "Tube Preamp"]

    static let factoryPresetNames: [String] = [
        "Oud Cairo Ribbon", "Qanun Câmara", "Ney Místico", "Saz Tape Dub", "Baixo Fretless Tube", "Santur Shimmer"
    ]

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
        harmonizerMix = Double(val(.harmonizerMix))
        harmonizerVoice1Cents = Double(val(.harmonizerVoice1Cents))
        granularMix = Double(val(.granularMix))
        tapeEchoMix = Double(val(.tapeEchoMix))
        tapeEchoFeedback = Double(val(.tapeEchoFeedback))
        midSideWidth = max(0.0, min(2.0, Double(val(.midSideWidth))))
        stageAzimuth = Double(val(.stageAzimuth))
        stageDistance = Double(val(.stageDistance))
        microRealismAmount = Double(val(.microRealismAmount))
        micPreampProfile = max(0, min(Self.micPreampNames.count - 1, Int(round(val(.micPreampProfile)))))
        micPreampDrive = Double(val(.micPreampDrive))
        micPreampColor = Double(val(.micPreampColor))
        if let scl = audioUnit?.activeScalaName {
            activeScalaLabel = scl
        }
    }

    func applyFactoryPreset(_ index: Int) {
        switch index {
        case 0: // Oud Cairo Ribbon
            timbreIndex = 0; setParam(.timbreId, 0)
            maqamIndex = 1; setParam(.maqamIndex, 1)
            irPresetIndex = 1; setParam(.irPresetId, 1)
            microRealismAmount = 0.36; setParam(.microRealismAmount, 0.36)
            micPreampProfile = 2; setParam(.micPreampProfile, 2)
            micPreampDrive = 0.18; setParam(.micPreampDrive, 0.18)
            tapeEchoMix = 0.12; setParam(.tapeEchoMix, 0.12)
            granularMix = 0.0; setParam(.granularMix, 0.0)
        case 1: // Qanun Câmara
            timbreIndex = 2; setParam(.timbreId, 2)
            maqamIndex = 2; setParam(.maqamIndex, 2)
            irPresetIndex = 3; setParam(.irPresetId, 3)
            microRealismAmount = 0.28; setParam(.microRealismAmount, 0.28)
            micPreampProfile = 1; setParam(.micPreampProfile, 1)
            micPreampDrive = 0.10; setParam(.micPreampDrive, 0.10)
            harmonizerMix = 0.18; setParam(.harmonizerMix, 0.18)
        case 2: // Ney Místico
            timbreIndex = 3; setParam(.timbreId, 3)
            maqamIndex = 4; setParam(.maqamIndex, 4)
            irPresetIndex = 4; setParam(.irPresetId, 4)
            microRealismAmount = 0.48; setParam(.microRealismAmount, 0.48)
            micPreampProfile = 2; setParam(.micPreampProfile, 2)
            granularMix = 0.32; setParam(.granularMix, 0.32)
            fxShimmerMix = 0.28; setParam(.fxShimmerMix, 0.28)
        case 3: // Saz Tape Dub
            timbreIndex = 5; setParam(.timbreId, 5)
            maqamIndex = 3; setParam(.maqamIndex, 3)
            micPreampProfile = 4; setParam(.micPreampProfile, 4)
            micPreampDrive = 0.42; setParam(.micPreampDrive, 0.42)
            tapeEchoMix = 0.38; setParam(.tapeEchoMix, 0.38)
            tapeEchoFeedback = 0.56; setParam(.tapeEchoFeedback, 0.56)
        case 4: // Baixo Fretless Tube
            timbreIndex = 23; setParam(.timbreId, 23)
            maqamIndex = 5; setParam(.maqamIndex, 5)
            microRealismAmount = 0.32; setParam(.microRealismAmount, 0.32)
            micPreampProfile = 4; setParam(.micPreampProfile, 4)
            micPreampDrive = 0.35; setParam(.micPreampDrive, 0.35)
            midSideWidth = 0.85; setParam(.midSideWidth, 0.85)
        default: // Santur Shimmer
            timbreIndex = 6; setParam(.timbreId, 6)
            maqamIndex = 1; setParam(.maqamIndex, 1)
            micPreampProfile = 1; setParam(.micPreampProfile, 1)
            harmonizerMix = 0.26; setParam(.harmonizerMix, 0.26)
            granularMix = 0.24; setParam(.granularMix, 0.24)
            fxShimmerMix = 0.34; setParam(.fxShimmerMix, 0.34)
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

    private static let maqamIntervals24: [[Int]] = [
        [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24],
        [0, 4, 7, 10, 14, 18, 21, 24],
        [0, 3, 6, 10, 14, 16, 20, 24],
        [0, 2, 8, 10, 14, 16, 20, 24],
        [0, 3, 6, 8, 14, 16, 20, 24],
        [0, 4, 6, 10, 14, 16, 22, 24],
        [0, 2, 6, 10, 14, 16, 20, 24],
        [0, 3, 7, 11, 14, 17, 21, 24],
        [0, 4, 8, 10, 14, 18, 22, 24],
        [0, 3, 7, 9, 14, 17, 21, 24],
        [0, 4, 6, 12, 14, 18, 20, 24]
    ]

    var body: some View {
        let lufsNorm = max(0.0, min(1.0, (Double(vm.lufsMomentary) + 60.0) / 56.0))
        let intervals = Self.maqamIntervals24[max(0, min(Self.maqamIntervals24.count - 1, vm.maqamIndex))]
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                SayrStudioHeaderBar(
                    title: "SAYR STUDIO AUv3 · 24-TET SYNTH",
                    subtitle: "28 Timbres Físicos Karplus-Strong · MPE · IR 4ch · FX v3 · Pré-Amp",
                    badgeText: "aumu / s24t / Sayr",
                    ledColor: vm.hostSynced ? syncGreen : gold
                ) {
                    HStack(spacing: 8) {
                        SayrCoreBundleEmblemView(
                            resourceName: "production-hub-emblem",
                            fallbackSymbol: "guitars",
                            accent: gold,
                            size: 26
                        )
                        SayrLiveStatusPill(
                            label: vm.hostSynced ? String(format: "SYNC %.0f BPM", vm.hostTempoBpm) : "STANDALONE",
                            color: vm.hostSynced ? syncGreen : micro,
                            active: true
                        )
                        Button("Ouvir Tônica") {
                            vm.audioUnit?.triggerPreviewNote(midiNote: UInt8(60 + vm.rootIndex))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(gold)
                        .controlSize(.small)
                    }
                }

                // Interactive Physical Karplus-Strong Oud Rosette & 6-String Stage
                SayrPhysicalStringStageCanvas(
                    intervals24: intervals,
                    energy: max(vm.droneOn ? 0.34 : 0.14, lufsNorm),
                    rishaPosition: vm.rishaPosition,
                    droneOn: vm.droneOn,
                    shimmerMix: vm.fxShimmerMix,
                    iqaSyncEnabled: vm.iqaSyncEnabled,
                    beatPos: vm.hostBeatPosition,
                    timbreName: SayrAUv3ViewModel.timbreNames[vm.timbreIndex],
                    maqamName: SayrAUv3ViewModel.maqamNames[vm.maqamIndex],
                    rootName: SayrAUv3ViewModel.rootNames[vm.rootIndex],
                    onPluck: { q in
                        vm.audioUnit?.triggerPreviewQuarterTone(quarterOffsetFromRoot: q, velocity: 0.88)
                    }
                )
                .frame(height: 158)

                // Live Visual Telemetry Strip: 24-TET Mandala + Harmonic Oscilloscope + LUFS-M Segmented VU
            HStack(spacing: 10) {
                SayrMicrotonalWheelCanvas(
                    intervals24: intervals,
                    maqamLabel: SayrAUv3ViewModel.maqamNames[vm.maqamIndex],
                    rootLabel: SayrAUv3ViewModel.rootNames[vm.rootIndex],
                    energy: max(0.22, lufsNorm)
                )
                .frame(width: 96, height: 64)
                .background(SayrVisualPalette.panel, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(SayrVisualPalette.line, lineWidth: 1))

                SayrOscilloscopeCanvas(
                    level: max(vm.droneOn ? 0.28 : 0.10, lufsNorm),
                    accent: micro,
                    secondaryAccent: gold
                )
                .frame(height: 64)

                VStack(alignment: .trailing, spacing: 6) {
                    SayrSegmentedVUMeter(
                        level: lufsNorm,
                        segments: 14,
                        label: "LUFS-M",
                        valueText: String(format: "%.1f dB", vm.lufsMomentary)
                    )
                    HStack(spacing: 6) {
                        SayrPulseLED(color: vm.droneOn ? gold : Color.white.opacity(0.25), active: vm.droneOn, size: 5)
                        Text(vm.droneOn ? "DRONE 3:2" : "DRONE OFF")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(vm.droneOn ? gold : SayrVisualPalette.muted)
                    }
                }
                .padding(8)
                .frame(width: 155, height: 64)
                .background(SayrVisualPalette.panel, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(SayrVisualPalette.line, lineWidth: 1))
            }

            // Tab Switcher + Factory Presets Bar (Phase 10B)
            HStack(spacing: 8) {
                Picker("", selection: $vm.activeTab) {
                    Text("Instrumento & FX").tag(0)
                    Text("FX v3 · Micro-Realismo · Pré-Amp").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 340)

                Spacer()

                Menu("Presets de Fábrica") {
                    ForEach(Array(SayrAUv3ViewModel.factoryPresetNames.enumerated()), id: \.offset) { idx, name in
                        Button(name) {
                            vm.applyFactoryPreset(idx)
                        }
                    }
                }
                .controlSize(.small)
            }

            if vm.activeTab == 0 {
                mainInstrumentAndFXGrid
            } else {
                phase8And9FXGrid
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
                            auditionStepButton(q: step.q, label: step.label)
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
        }
        .frame(minWidth: 660, minHeight: 600)
        .background(SayrAmbientPortalBackdrop())
        .preferredColorScheme(.dark)
    }

    private var mainInstrumentAndFXGrid: some View {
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
    }

    private var phase8And9FXGrid: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Text("FX v3 MICROTONAL (FASE 8B)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(micro)

                fxSlider("Harmonizer 24-TET", value: Binding(
                    get: { vm.harmonizerMix },
                    set: { vm.harmonizerMix = $0; vm.setParam(.harmonizerMix, Float($0)) }
                ))
                fxSlider("Granular Cloud", value: Binding(
                    get: { vm.granularMix },
                    set: { vm.granularMix = $0; vm.setParam(.granularMix, Float($0)) }
                ))
                fxSlider("Tape Echo Mix", value: Binding(
                    get: { vm.tapeEchoMix },
                    set: { vm.tapeEchoMix = $0; vm.setParam(.tapeEchoMix, Float($0)) }
                ))
                fxSlider("Tape Feedback", value: Binding(
                    get: { vm.tapeEchoFeedback },
                    set: { vm.tapeEchoFeedback = $0; vm.setParam(.tapeEchoFeedback, Float($0)) }
                ), range: 0...0.88)
                fxSlider("Mid/Side Width", value: Binding(
                    get: { vm.midSideWidth },
                    set: { vm.midSideWidth = $0; vm.setParam(.midSideWidth, Float($0)) }
                ), range: 0...2.0)
                fxSlider("Palco 2D Distância", value: Binding(
                    get: { vm.stageDistance },
                    set: { vm.stageDistance = $0; vm.setParam(.stageDistance, Float($0)) }
                ))
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(card))

            VStack(alignment: .leading, spacing: 6) {
                Text("MICRO-REALISMO & MIC/PRÉ-AMP (FASE 9C)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(gold)

                fxSlider("Micro-Realismo", value: Binding(
                    get: { vm.microRealismAmount },
                    set: { vm.microRealismAmount = $0; vm.setParam(.microRealismAmount, Float($0)) }
                ))

                Picker("Perfil Pré-Amp", selection: Binding(
                    get: { vm.micPreampProfile },
                    set: { vm.micPreampProfile = $0; vm.setParam(.micPreampProfile, Float($0)) }
                )) {
                    ForEach(Array(SayrAUv3ViewModel.micPreampNames.enumerated()), id: \.offset) { i, name in
                        Text(name).tag(i)
                    }
                }

                fxSlider("Pré-Amp Drive", value: Binding(
                    get: { vm.micPreampDrive },
                    set: { vm.micPreampDrive = $0; vm.setParam(.micPreampDrive, Float($0)) }
                ))
                fxSlider("Pré-Amp Color", value: Binding(
                    get: { vm.micPreampColor },
                    set: { vm.micPreampColor = $0; vm.setParam(.micPreampColor, Float($0)) }
                ))

                Divider().overlay(Color.white.opacity(0.12)).padding(.vertical, 2)

                Text("Todos os 59 parâmetros AUv3 estão expostos na árvore de automação da DAW (Logic Pro, Ableton, Reaper).")
                    .font(.system(size: 9.5))
                    .foregroundStyle(Color.white.opacity(0.62))
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(card))
        }
    }

    private func auditionStepButton(q: Int, label: String) -> some View {
        let isQuarter = (q % 2 != 0)
        let isAnchor = (q == 0 || q == 14 || q == 24)
        let fillColor: Color = isAnchor ? gold.opacity(0.24) : (isQuarter ? micro.opacity(0.24) : Color.white.opacity(0.08))
        let fgColor: Color = isAnchor ? gold : (isQuarter ? micro : Color.white.opacity(0.90))
        let strokeColor: Color = isAnchor ? gold.opacity(0.65) : (isQuarter ? micro.opacity(0.60) : Color.white.opacity(0.14))

        return Button {
            vm.audioUnit?.triggerPreviewQuarterTone(quarterOffsetFromRoot: q, velocity: 0.86)
        } label: {
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .frame(width: 31, height: 26)
                .background(RoundedRectangle(cornerRadius: 5).fill(fillColor))
                .foregroundStyle(fgColor)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(strokeColor, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func fxSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double> = 0...1) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.82))
                .frame(width: 108, alignment: .leading)
            Slider(value: value, in: range)
                .tint(gold)
            Text("\(Int(round(value.wrappedValue * 100)))%")
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.65))
                .frame(width: 36, alignment: .trailing)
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
        host.frame = NSRect(x: 0, y: 0, width: 660, height: 530)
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
