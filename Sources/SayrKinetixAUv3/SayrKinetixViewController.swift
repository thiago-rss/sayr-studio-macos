import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// ADR-003 Fase A (v45.0.0): Interface SwiftUI flagship do Sayr Kinetix AUv3 MIDI FX (`aumi/sknx/Sayr`).
/// Canvas 2D vivo das 1..4 partículas, leitura em tempo real de CC74/CC1/CC11, Sync DAW Transport,
/// quantização de grade, Gate Length, Bend Range MPE e seletor de escalas Scala do Shared Vault.
@objc(SayrKinetixViewController)
public final class SayrKinetixViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrKinetixAudioUnit?
    private var hostingController: NSHostingController<SayrKinetixAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 660, height: 530))
        embedUI()
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let unit = try SayrKinetixAudioUnit(componentDescription: componentDescription)
        self.audioUnit = unit
        DispatchQueue.main.async { [weak self] in
            self?.embedUI()
        }
        return unit
    }

    private func embedUI() {
        guard isViewLoaded, let unit = audioUnit else { return }
        hostingController?.view.removeFromSuperview()
        let model = SayrKinetixViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrKinetixAUv3Panel(model: model))
        hc.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hc.view)
        NSLayoutConstraint.activate([
            hc.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hc.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hc.view.topAnchor.constraint(equalTo: view.topAnchor),
            hc.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hostingController = hc
    }
}

private final class SayrKinetixViewModel: ObservableObject {
    let audioUnit: SayrKinetixAudioUnit
    private var isSyncing = false
    private var observerToken: AUParameterObserverToken?
    private var uiTimer: Timer?

    @Published var scene: Int = 1 { didSet { push(.scene, Float(scene)) } }
    @Published var gravity: Float = 0.58 { didSet { push(.gravity, gravity) } }
    @Published var energy: Float = 0.78 { didSet { push(.energy, energy) } }
    @Published var rootPitchClass: Int = 0 { didSet { push(.rootPitchClass, Float(rootPitchClass)) } }
    @Published var maqamIndex: Int = 0 { didSet { push(.maqamIndex, Float(maqamIndex)) } }
    @Published var running: Bool = true { didSet { push(.running, running ? 1 : 0) } }
    @Published var particleCount: Int = 2 { didSet { push(.particleCount, Float(particleCount)) } }
    @Published var gateLengthSec: Float = 0.28 { didSet { push(.gateLengthSec, gateLengthSec) } }
    @Published var bendRangeSemitones: Float = 2.0 { didSet { push(.bendRangeSemitones, bendRangeSemitones) } }
    @Published var syncToHost: Bool = false { didSet { push(.syncToHost, syncToHost ? 1 : 0) } }
    @Published var quantizeDiv: Int = 0 { didSet { push(.quantizeDiv, Float(quantizeDiv)) } }
    @Published var emitContinuousCC: Bool = true { didSet { push(.emitContinuousCC, emitContinuousCC ? 1 : 0) } }
    @Published var audioTriggerSensitivity: Float = 0.0 { didSet { push(.audioTriggerSensitivity, audioTriggerSensitivity) } }
    @Published var audioTriggerThresholdDb: Float = -30.0 { didSet { push(.audioTriggerThresholdDb, audioTriggerThresholdDb) } }
    @Published var selectedPreset: Int = 0
    @Published var sharedScales: [SayrKinetixAudioUnit.SharedVaultScalaSummary] = []
    @Published var activeScalaName: String? = nil
    @Published var modFrame = SayrDreamKinetixModFrame(
        cc74: 64, cc1: 64, cc11: 64,
        normX: 0.5, normY: 0.5, speed: 0.2,
        particleX: (0.45, -0.55, 0.25, -0.35),
        particleY: (-0.25, 0.42, 0.65, -0.60)
    )

    init(audioUnit: SayrKinetixAudioUnit) {
        self.audioUnit = audioUnit
        sharedScales = audioUnit.loadSharedVaultScalaScales()
        activeScalaName = audioUnit.activeScalaName
        syncFromParameterTree()
        observerToken = audioUnit.parameterTree?.token(byAddingParameterObserver: { [weak self] _, _ in
            DispatchQueue.main.async { self?.syncFromParameterTree() }
        })
        uiTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.modFrame = self.audioUnit.latestModFrame
        }
    }

    deinit {
        uiTimer?.invalidate()
        if let tok = observerToken {
            audioUnit.parameterTree?.removeParameterObserver(tok)
        }
    }

    func applyPreset(_ number: Int) {
        selectedPreset = number
        audioUnit.applyFactoryPreset(number: number)
        syncFromParameterTree()
    }

    private func push(_ addr: SayrKinetixAudioUnit.ParameterAddress, _ val: Float) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
    }

    private func syncFromParameterTree() {
        isSyncing = true
        defer { isSyncing = false }
        func read(_ addr: SayrKinetixAudioUnit.ParameterAddress, fallback: Float) -> Float {
            audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        scene = Int(round(read(.scene, fallback: 1)))
        gravity = read(.gravity, fallback: 0.58)
        energy = read(.energy, fallback: 0.78)
        rootPitchClass = Int(round(read(.rootPitchClass, fallback: 0)))
        maqamIndex = Int(round(read(.maqamIndex, fallback: 0)))
        running = read(.running, fallback: 1) >= 0.5
        particleCount = Int(round(read(.particleCount, fallback: 2)))
        gateLengthSec = read(.gateLengthSec, fallback: 0.28)
        bendRangeSemitones = read(.bendRangeSemitones, fallback: 2.0)
        syncToHost = read(.syncToHost, fallback: 0) >= 0.5
        quantizeDiv = Int(round(read(.quantizeDiv, fallback: 0)))
        emitContinuousCC = read(.emitContinuousCC, fallback: 1) >= 0.5
        audioTriggerSensitivity = read(.audioTriggerSensitivity, fallback: 0.0)
        audioTriggerThresholdDb = read(.audioTriggerThresholdDb, fallback: -30.0)
    }
}

private struct SayrKinetixAUv3Panel: View {
    @ObservedObject var model: SayrKinetixViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                SayrStudioHeaderBar(
                    title: "SAYR KINETIX · 24-TET MPE PHYSICS",
                    subtitle: "1..4 Corpos Físicos · Audio-Driven Trigger · Gate Note-Off · CC74/CC1/CC11",
                    badgeText: "aumi / sknx / Sayr",
                    ledColor: model.running ? SayrVisualPalette.emerald : SayrVisualPalette.amber,
                    ledActive: model.running
                ) {
                    Picker("Preset", selection: Binding(
                        get: { model.selectedPreset },
                        set: { model.applyPreset($0) }
                    )) {
                        ForEach(model.audioUnit.factoryPresets ?? [], id: \.number) { p in
                            Text(p.name).tag(p.number)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 205)
                }

                SayrStudioCard(
                    title: "CAMPO FÍSICO 2D & TELEMETRIA CC / MPE",
                    accent: SayrVisualPalette.cyan,
                    trailingText: model.running ? "SIMULAÇÃO ATIVA" : "PAUSADO"
                ) {
                    HStack(spacing: 12) {
                        Canvas { ctx, size in
                            let w = size.width
                            let h = size.height
                            let cx = w * 0.5
                            let cy = h * 0.5
                            for rf in [0.35, 0.72] {
                                let r = min(w, h) * 0.45 * rf
                                ctx.stroke(
                                    Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                                    with: .color(Color.white.opacity(0.08)),
                                    lineWidth: 0.8
                                )
                            }
                            var grid = Path()
                            grid.move(to: CGPoint(x: cx, y: 0))
                            grid.addLine(to: CGPoint(x: cx, y: h))
                            grid.move(to: CGPoint(x: 0, y: cy))
                            grid.addLine(to: CGPoint(x: w, y: cy))
                            ctx.stroke(grid, with: .color(.white.opacity(0.12)), lineWidth: 1)

                            let mf = model.modFrame
                            let xs = [mf.particleX.0, mf.particleX.1, mf.particleX.2, mf.particleX.3]
                            let ys = [mf.particleY.0, mf.particleY.1, mf.particleY.2, mf.particleY.3]
                            let colors: [Color] = [
                                SayrVisualPalette.brass,
                                SayrVisualPalette.cyan,
                                Color(red: 0.86, green: 0.54, blue: 0.92),
                                SayrVisualPalette.amber
                            ]
                            for idx in 0..<max(1, min(4, model.particleCount)) {
                                let px = CGFloat((xs[idx] + 1.0) * 0.5) * (w - 16) + 8
                                let py = CGFloat((1.0 - (ys[idx] + 1.0) * 0.5)) * (h - 16) + 8
                                var vec = Path()
                                vec.move(to: CGPoint(x: cx, y: cy))
                                vec.addLine(to: CGPoint(x: px, y: py))
                                ctx.stroke(vec, with: .color(colors[idx].opacity(0.28)), lineWidth: 1)
                                ctx.fill(Path(ellipseIn: CGRect(x: px - 10, y: py - 10, width: 20, height: 20)), with: .color(colors[idx].opacity(0.22)))
                                ctx.fill(Path(ellipseIn: CGRect(x: px - 5, y: py - 5, width: 10, height: 10)), with: .color(colors[idx]))
                            }
                        }
                        .frame(width: 230, height: 92)
                        .background(Color.black.opacity(0.42))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(SayrVisualPalette.line, lineWidth: 1))

                        VStack(alignment: .leading, spacing: 7) {
                            Text("MODULAÇÃO CONTÍNUA (CH 1)")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(SayrVisualPalette.brass)
                            ccBar("CC74 (X / Slide)", value: model.modFrame.cc74)
                            ccBar("CC1  (Y / Mod)", value: model.modFrame.cc1)
                            ccBar("CC11 (Vel / Expr)", value: model.modFrame.cc11)
                        }
                    }
                }

                HStack(spacing: 10) {
                    Picker("Cena", selection: $model.scene) {
                        ForEach(0..<SayrKinetixAudioUnit.sceneLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.sceneLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 150)

                    Stepper("Corpos: \(model.particleCount)", value: $model.particleCount, in: 1...4)
                        .font(.system(size: 11, weight: .medium))

                    Picker("Grade", selection: $model.quantizeDiv) {
                        ForEach(0..<SayrKinetixAudioUnit.quantizeLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.quantizeLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 115)

                    Spacer()
                    Button("Reset") { model.audioUnit.resetSimulation() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }

                HStack(spacing: 12) {
                    Toggle("Ativo", isOn: $model.running).toggleStyle(.switch)
                    Toggle("Sync Transporte DAW", isOn: $model.syncToHost).toggleStyle(.switch)
                    Toggle("CC Contínuo", isOn: $model.emitContinuousCC).toggleStyle(.switch)
                }

                HStack(spacing: 10) {
                    Picker("Tônica", selection: $model.rootPitchClass) {
                        ForEach(0..<SayrKinetixAudioUnit.rootLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.rootLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 115)

                    Picker("Maqam 24-TET", selection: $model.maqamIndex) {
                        ForEach(0..<SayrKinetixAudioUnit.maqamLabels.count, id: \.self) { idx in
                            Text(SayrKinetixAudioUnit.maqamLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 175)

                    if !model.sharedScales.isEmpty {
                        Menu(model.activeScalaName ?? "Scala Vault") {
                            Button("Usar Maqam 24-TET") {
                                model.audioUnit.clearScalaTuning()
                                model.activeScalaName = nil
                            }
                            Divider()
                            ForEach(model.sharedScales, id: \.name) { sc in
                                Button(sc.name) {
                                    if model.audioUnit.loadScalaScl(sc.sclText, name: sc.name) {
                                        model.activeScalaName = model.audioUnit.activeScalaName
                                    }
                                }
                            }
                        }
                        .controlSize(.small)
                    }
                }

                Divider().opacity(0.2)

                VStack(spacing: 6) {
                    sliderRow("Gravidade", value: $model.gravity, range: 0.08...1.5, format: "%.2fg")
                    sliderRow("Energia Cinética", value: $model.energy, range: 0.1...1.4, format: "%.0f%%", scale: 100)
                    sliderRow("Gate Length (Note-Off)", value: $model.gateLengthSec, range: 0.05...2.0, format: "%.2fs")
                    sliderRow("MPE Bend Range", value: $model.bendRangeSemitones, range: 2.0...48.0, format: "±%.0f st")
                    sliderRow("Audio-Trigger Sensibilidade", value: $model.audioTriggerSensitivity, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Audio-Trigger Limiar", value: $model.audioTriggerThresholdDb, range: -60.0...0.0, format: "%.0f dB")
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.07, green: 0.08, blue: 0.10))
    }

    private func ccBar(_ label: String, value: UInt8) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .frame(width: 105, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2).fill(Color.white.opacity(0.1))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(red: 0.44, green: 0.84, blue: 0.96))
                        .frame(width: geo.size.width * CGFloat(Float(value) / 127.0))
                }
            }
            .frame(height: 6)
            Text("\(value)")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .frame(width: 26, alignment: .trailing)
                .foregroundStyle(.secondary)
        }
    }

    private func sliderRow(
        _ title: String,
        value: Binding<Float>,
        range: ClosedRange<Float>,
        format: String,
        scale: Float = 1.0
    ) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .frame(width: 195, alignment: .leading)
            Slider(value: value, in: range)
            Text(String(format: format, value.wrappedValue * scale))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .frame(width: 62, alignment: .trailing)
                .foregroundStyle(.secondary)
        }
    }
}
