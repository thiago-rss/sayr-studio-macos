import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// Interface SwiftUI flagship do Sayr Optic AUv3 Instrument (`aumu/sopt/Sayr`) com Prancheta Prismática 1:1 da versão Web (`optic-canvas.js`).
@objc(SayrOpticViewController)
public final class SayrOpticViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrOpticAudioUnit?
    private var hostingController: NSHostingController<SayrOpticAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 650))
        embedUI()
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let unit = try SayrOpticAudioUnit(componentDescription: componentDescription)
        self.audioUnit = unit
        DispatchQueue.main.async { [weak self] in
            self?.embedUI()
        }
        return unit
    }

    private func embedUI() {
        guard isViewLoaded, let unit = audioUnit else { return }
        hostingController?.view.removeFromSuperview()
        let model = SayrOpticViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrOpticAUv3Panel(model: model))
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

private final class SayrOpticViewModel: ObservableObject {
    let audioUnit: SayrOpticAudioUnit
    private var isSyncing = false
    private var observerToken: AUParameterObserverToken?
    private var meterTimer: Timer?
    private var pigmentCounter = 3

    @Published var palette: Int = 0 { didSet { push(.palette, Float(palette)) } }
    @Published var brightness: Float = 0.58 { didSet { push(.brightness, brightness) } }
    @Published var organicDrift: Float = 0.24 { didSet { push(.organicDrift, organicDrift) } }
    @Published var attackMs: Float = 25.0 { didSet { push(.attackMs, attackMs) } }
    @Published var decayMs: Float = 180.0 { didSet { push(.decayMs, decayMs) } }
    @Published var sustainLevel: Float = 0.78 { didSet { push(.sustainLevel, sustainLevel) } }
    @Published var releaseMs: Float = 420.0 { didSet { push(.releaseMs, releaseMs) } }
    @Published var filterCutoffHz: Float = 7200.0 { didSet { push(.filterCutoffHz, filterCutoffHz) } }
    @Published var filterResonance: Float = 0.25 { didSet { push(.filterResonance, filterResonance) } }
    @Published var mpeBendRange: Float = 48.0 { didSet { push(.mpeBendRange, mpeBendRange) } }
    @Published var maqamIndex: Int = 1 { didSet { push(.maqamIndex, Float(maqamIndex)) } }
    @Published var rootPitchClass: Int = 0 { didSet { push(.rootPitchClass, Float(rootPitchClass)) } }
    @Published var sidechainMix: Float = 0.0 { didSet { push(.sidechainMix, sidechainMix) } }
    @Published var selectedPreset: Int = 0
    @Published var sharedScales: [SayrOpticAudioUnit.SharedVaultScalaSummary] = []
    @Published var activeScalaName: String? = nil
    @Published var peakLevel: Float = 0.0
    @Published var activeVoices: Int = 0
    @Published var strokes: [DreamOpticStroke] = SayrOpticViewModel.defaultStrokes()

    static func defaultStrokes() -> [DreamOpticStroke] {
        let s1: [CGPoint] = (0...20).map { i in
            let u = Double(i) / 20.0
            return CGPoint(x: 0.08 + u * 0.84, y: 0.56 - 0.20 * sin(u * Double.pi * 1.4))
        }
        let s2: [CGPoint] = (0...16).map { i in
            let u = Double(i) / 16.0
            return CGPoint(x: 0.14 + u * 0.72, y: 0.72 - 0.12 * sin(u * Double.pi * 2.0 + 0.5))
        }
        return [
            DreamOpticStroke(points: s1, pigmentIndex: 0),
            DreamOpticStroke(points: s2, pigmentIndex: 1)
        ]
    }

    init(audioUnit: SayrOpticAudioUnit) {
        self.audioUnit = audioUnit
        sharedScales = audioUnit.loadSharedVaultScalaScales()
        activeScalaName = audioUnit.activeScalaName
        syncFromParameterTree()
        observerToken = audioUnit.parameterTree?.token(byAddingParameterObserver: { [weak self] _, _ in
            DispatchQueue.main.async { self?.syncFromParameterTree() }
        })
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.peakLevel = self.audioUnit.currentPeakLevel()
            self.activeVoices = self.audioUnit.activeVoiceCount()
        }
    }

    deinit {
        meterTimer?.invalidate()
        if let tok = observerToken {
            audioUnit.parameterTree?.removeParameterObserver(tok)
        }
    }

    var paletteName: String {
        let labels = SayrOpticAudioUnit.paletteLabels
        return labels[max(0, min(labels.count - 1, palette))]
    }

    func beginStroke(at pt: CGPoint) {
        let stroke = DreamOpticStroke(points: [pt], pigmentIndex: pigmentCounter % 8)
        pigmentCounter += 1
        strokes.append(stroke)
        if strokes.count > 12 { strokes.removeFirst() }

        // Audition note mapped to vertical spectral position
        let semitoneOffset = Int(round((1.0 - Double(pt.y)) * 24.0))
        let midiNote = UInt8(max(36, min(96, 48 + rootPitchClass + semitoneOffset)))
        audioUnit.triggerPreviewNote(midiNote: midiNote, velocity: 0.78)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            self?.audioUnit.releasePreviewNote(midiNote: midiNote)
        }
    }

    func appendPoint(_ pt: CGPoint) {
        guard !strokes.isEmpty else {
            beginStroke(at: pt)
            return
        }
        let idx = strokes.count - 1
        if let prev = strokes[idx].points.last, hypot(pt.x - prev.x, pt.y - prev.y) < 0.012 {
            return
        }
        strokes[idx].points.append(pt)
    }

    func clearStrokes() {
        strokes.removeAll()
    }

    func restoreStrokes() {
        strokes = Self.defaultStrokes()
    }

    func applyPreset(_ number: Int) {
        selectedPreset = number
        audioUnit.applyFactoryPreset(number: number)
        syncFromParameterTree()
    }

    private func push(_ addr: SayrOpticAudioUnit.ParameterAddress, _ val: Float) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
    }

    private func syncFromParameterTree() {
        isSyncing = true
        defer { isSyncing = false }
        func read(_ addr: SayrOpticAudioUnit.ParameterAddress, fallback: Float) -> Float {
            audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        palette = Int(round(read(.palette, fallback: 0)))
        brightness = read(.brightness, fallback: 0.58)
        organicDrift = read(.organicDrift, fallback: 0.24)
        attackMs = read(.attackMs, fallback: 25.0)
        decayMs = read(.decayMs, fallback: 180.0)
        sustainLevel = read(.sustainLevel, fallback: 0.78)
        releaseMs = read(.releaseMs, fallback: 420.0)
        filterCutoffHz = read(.filterCutoffHz, fallback: 7200.0)
        filterResonance = read(.filterResonance, fallback: 0.25)
        mpeBendRange = read(.mpeBendRange, fallback: 48.0)
        maqamIndex = Int(round(read(.maqamIndex, fallback: 1)))
        rootPitchClass = Int(round(read(.rootPitchClass, fallback: 0)))
        sidechainMix = read(.sidechainMix, fallback: 0.0)
    }
}

private struct SayrOpticAUv3Panel: View {
    @ObservedObject var model: SayrOpticViewModel
    private let theme = DreamObservatoryTheme.all[0]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    SayrBundleEmblemView(
                        resourceName: "optic-icon",
                        fallbackSymbol: "prism",
                        accent: DreamObservatoryTheme.instOptic,
                        size: 28
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR OPTIC · PRANCHETA PRISMÁTICA 32 PARCIAIS")
                            .font(.system(size: 11.5, weight: .bold, design: .serif))
                            .foregroundStyle(theme.text)
                        Text("Síntese Espectral Mineral · Per-Voice MPE · ZDF SVF · aumu/sopt/Sayr")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(theme.muted)
                    }
                    Spacer()
                    Text("VOZES \(model.activeVoices)/8")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(DreamObservatoryTheme.sayrGold)
                    Picker("Preset", selection: Binding(
                        get: { model.selectedPreset },
                        set: { model.applyPreset($0) }
                    )) {
                        ForEach(model.audioUnit.factoryPresets ?? [], id: \.number) { p in
                            Text(p.name).tag(p.number)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 185)
                }

                // 1:1 Web Fidelity Calligraphic Prismatic Spectral Canvas
                DreamOpticPrismCanvas(
                    paletteName: model.paletteName,
                    sidechainFilterOn: model.sidechainMix > 0.05,
                    macroX: Double(model.organicDrift),
                    macroY: Double(model.brightness),
                    clockRunning: true,
                    bpm: Double(78.0 + model.organicDrift * 64.0),
                    strokes: model.strokes,
                    onBeginStroke: { pt in model.beginStroke(at: pt) },
                    onAppendPoint: { pt in model.appendPoint(pt) },
                    theme: theme
                )
                .frame(height: 235)

                HStack(spacing: 8) {
                    SayrSegmentedVUMeter(
                        level: Double(min(1.0, model.peakLevel / 0.891)),
                        segments: 16,
                        label: "PEAK"
                    )
                    .frame(width: 145)

                    Button("Limpar") { model.clearStrokes() }
                        .buttonStyle(.bordered).controlSize(.small)
                    Button("Restaurar") { model.restoreStrokes() }
                        .buttonStyle(.bordered).controlSize(.small)

                    Spacer()

                    Button("Audition") {
                        let note = UInt8(60 + model.rootPitchClass)
                        model.audioUnit.triggerPreviewNote(midiNote: note, velocity: 0.85)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                            model.audioUnit.releasePreviewNote(midiNote: note)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(DreamObservatoryTheme.instOptic)
                    .controlSize(.small)
                }

                HStack(spacing: 8) {
                    Picker("Paleta", selection: $model.palette) {
                        ForEach(0..<SayrOpticAudioUnit.paletteLabels.count, id: \.self) { idx in
                            Text(SayrOpticAudioUnit.paletteLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 180)

                    Picker("Maqam", selection: $model.maqamIndex) {
                        ForEach(0..<SayrOpticAudioUnit.maqamLabels.count, id: \.self) { idx in
                            Text(SayrOpticAudioUnit.maqamLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 140)

                    Picker("Tônica", selection: $model.rootPitchClass) {
                        ForEach(0..<SayrOpticAudioUnit.rootLabels.count, id: \.self) { idx in
                            Text(SayrOpticAudioUnit.rootLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 85)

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

                VStack(spacing: 6) {
                    sliderRow("Brilho Espectral", value: $model.brightness, range: 0.05...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Deriva Orgânica", value: $model.organicDrift, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Filtro ZDF SVF Cutoff", value: $model.filterCutoffHz, range: 140.0...16000.0, format: "%.0f Hz")
                    sliderRow("Filtro ZDF SVF Ressonância", value: $model.filterResonance, range: 0.0...0.92, format: "%.0f%%", scale: 100)
                    sliderRow("Attack", value: $model.attackMs, range: 1.0...1500.0, format: "%.0f ms")
                    sliderRow("Decay", value: $model.decayMs, range: 10.0...3000.0, format: "%.0f ms")
                    sliderRow("Sustain", value: $model.sustainLevel, range: 0.05...1.0, format: "%.0f%%", scale: 100)
                    sliderRow("Release", value: $model.releaseMs, range: 15.0...4000.0, format: "%.0f ms")
                    sliderRow("MPE Bend Range", value: $model.mpeBendRange, range: 2.0...48.0, format: "±%.0f st")
                    sliderRow("Sidechain Spectral (16-Band)", value: $model.sidechainMix, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                }
                .padding(10)
                .background(theme.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DreamObservatoryTheme.instOptic.opacity(0.28), lineWidth: 1))
            }
            .padding(14)
        }
        .background(DreamObservatoryBackdrop(theme: theme, activeAccent: DreamObservatoryTheme.instOptic))
        .preferredColorScheme(.dark)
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
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(theme.text)
                .frame(width: 185, alignment: .leading)
            Slider(value: value, in: range).tint(DreamObservatoryTheme.instOptic)
            Text(String(format: format, value.wrappedValue * scale))
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .frame(width: 60, alignment: .trailing)
                .foregroundStyle(DreamObservatoryTheme.sayrGold)
        }
    }
}
