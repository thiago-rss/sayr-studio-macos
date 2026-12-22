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
        hostingController?.removeFromParent()
        let model = SayrOpticViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrOpticAUv3Panel(model: model))
        addChild(hc)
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
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let self else { return }
            let p = self.audioUnit.currentPeakLevel()
            if abs(p - self.peakLevel) > 0.002 {
                self.peakLevel = p
            }
            let v = self.audioUnit.activeVoiceCount()
            if v != self.activeVoices {
                self.activeVoices = v
            }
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
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.setValue(val, originator: observerToken)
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
    private let accent = DreamObservatoryTheme.instOptic

    var body: some View {
        let presetNames = (model.audioUnit.factoryPresets ?? []).map { $0.name }
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    SayrBundleEmblemView(
                        resourceName: "optic-icon",
                        fallbackSymbol: "prism",
                        accent: accent,
                        size: 30
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("SAYR OPTIC")
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .tracking(0.8)
                                .foregroundStyle(accent)
                            Text("PRANCHETA PRISMÁTICA 32 PARCIAIS")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.muted)
                        }
                        Text("Síntese Espectral Mineral · Per-Voice MPE · ZDF SVF · aumu/sopt/Sayr")
                            .font(.system(size: 8.8, design: .monospaced))
                            .foregroundStyle(theme.muted.opacity(0.85))
                    }
                    Spacer()
                    SayrLiveStatusPill(label: "VOZES \(model.activeVoices)/8", color: DreamObservatoryTheme.sayrGold, active: model.activeVoices > 0)
                    if !presetNames.isEmpty {
                        SayrGlassMenuPicker(
                            caption: "PRESET",
                            options: presetNames,
                            selection: Binding(
                                get: { model.selectedPreset },
                                set: { model.applyPreset($0) }
                            ),
                            accent: accent,
                            maxWidth: 190
                        )
                    }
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
                .frame(height: 220)

                // Canvas & Palette Action Bar
                HStack(spacing: 8) {
                    SayrSegmentedVUMeter(
                        level: Double(min(1.0, model.peakLevel / 0.891)),
                        segments: 14,
                        label: "PEAK"
                    )
                    .frame(width: 130)

                    SayrGlassMenuPicker(caption: "PALETA", options: SayrOpticAudioUnit.paletteLabels, selection: $model.palette, accent: accent, maxWidth: 155)
                    SayrGlassMenuPicker(caption: "MODO", options: SayrOpticAudioUnit.maqamLabels, selection: $model.maqamIndex, accent: SayrVisualPalette.micro, maxWidth: 125)
                    SayrGlassMenuPicker(caption: "TÔN", options: SayrOpticAudioUnit.rootLabels, selection: $model.rootPitchClass, accent: DreamObservatoryTheme.sayrGold, maxWidth: 82)
                    Spacer()
                    SayrGlassActionButton(title: "Limpar", accent: accent) { model.clearStrokes() }
                    SayrGlassActionButton(title: "Audition", icon: "play.fill", accent: accent, prominent: true) {
                        let note = UInt8(60 + model.rootPitchClass)
                        model.audioUnit.triggerPreviewNote(midiNote: note, velocity: 0.85)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                            model.audioUnit.releasePreviewNote(midiNote: note)
                        }
                    }
                }

                // Rotary Console Deck: 2 Rows x 5 Sculptural Knobs
                SayrConsoleDeck(title: "ESPECTRO MINERAL, FILTRO SVF & ENVELOPE ADSR", accent: accent, trailingText: "ARRASTE VERTICAL · DUPLO CLIQUE RESET") {
                    VStack(spacing: 10) {
                        HStack(spacing: 6) {
                            SayrSculpturalKnob(label: "Brilho", floatValue: $model.brightness, range: 0.05...1.0, defaultValue: 0.58, accent: accent, size: 46)
                            SayrSculpturalKnob(label: "Deriva", floatValue: $model.organicDrift, range: 0.0...1.0, defaultValue: 0.24, accent: accent, size: 46)
                            SayrSculpturalKnob(label: "Cutoff SVF", floatValue: $model.filterCutoffHz, range: 140.0...16000.0, defaultValue: 7200.0, accent: theme.cyan, format: "%.0fHz", displayScale: 1.0, size: 46)
                            SayrSculpturalKnob(label: "Ressonância", floatValue: $model.filterResonance, range: 0.0...0.92, defaultValue: 0.25, accent: theme.cyan, size: 46)
                            SayrSculpturalKnob(label: "Sidechain", floatValue: $model.sidechainMix, range: 0.0...1.0, defaultValue: 0.0, accent: SayrVisualPalette.micro, size: 46)
                        }
                        HStack(spacing: 6) {
                            SayrSculpturalKnob(label: "Attack", floatValue: $model.attackMs, range: 1.0...1500.0, defaultValue: 25.0, accent: DreamObservatoryTheme.sayrGold, format: "%.0fms", displayScale: 1.0, size: 46)
                            SayrSculpturalKnob(label: "Decay", floatValue: $model.decayMs, range: 10.0...3000.0, defaultValue: 180.0, accent: DreamObservatoryTheme.sayrGold, format: "%.0fms", displayScale: 1.0, size: 46)
                            SayrSculpturalKnob(label: "Sustain", floatValue: $model.sustainLevel, range: 0.05...1.0, defaultValue: 0.78, accent: DreamObservatoryTheme.sayrGold, size: 46)
                            SayrSculpturalKnob(label: "Release", floatValue: $model.releaseMs, range: 15.0...4000.0, defaultValue: 420.0, accent: DreamObservatoryTheme.sayrGold, format: "%.0fms", displayScale: 1.0, size: 46)
                            SayrSculpturalKnob(label: "MPE Bend", floatValue: $model.mpeBendRange, range: 2.0...48.0, defaultValue: 48.0, accent: SayrVisualPalette.micro, format: "±%.0fst", displayScale: 1.0, size: 46)
                        }
                    }
                }
            }
            .padding(14)
        }
        .background(DreamObservatoryBackdrop(theme: theme, activeAccent: accent))
        .preferredColorScheme(.dark)
    }
}
