import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// Interface SwiftUI flagship do Sayr Body AUv3 (`aufx/sbdy/Sayr`) com Relicário 3D 1:1 da versão Web (`body-canvas.js`).
@objc(SayrBodyViewController)
public final class SayrBodyViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrBodyAudioUnit?
    private var hostingController: NSHostingController<SayrBodyAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 640))
        embedUI()
    }

    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        let unit = try SayrBodyAudioUnit(componentDescription: componentDescription)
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
        let model = SayrBodyViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrBodyAUv3Panel(model: model))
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

private final class SayrBodyViewModel: ObservableObject {
    let audioUnit: SayrBodyAudioUnit
    private var isSyncing = false
    private var observerToken: AUParameterObserverToken?
    private var meterTimer: Timer?

    @Published var geometry: Int = 0 { didSet { push(.geometry, Float(geometry)) } }
    @Published var sizeScale: Float = 1.0 { didSet { push(.sizeScale, sizeScale) } }
    @Published var damping: Float = 0.40 { didSet { push(.damping, damping) } }
    @Published var fdnFeedback: Float = 0.50 { didSet { push(.fdnFeedback, fdnFeedback) } }
    @Published var wetMix: Float = 0.52 { didSet { push(.wetMix, wetMix) } }
    @Published var exciteGain: Float = 0.90 { didSet { push(.exciteGain, exciteGain) } }
    @Published var freeze: Bool = false { didSet { push(.freeze, freeze ? 1 : 0) } }
    @Published var pitchLock: Bool = false { didSet { push(.pitchLock, pitchLock ? 1 : 0) } }
    @Published var rootPitchClass: Int = 0 { didSet { push(.rootPitchClass, Float(rootPitchClass)) } }
    @Published var maqamIndex: Int = 0 { didSet { push(.maqamIndex, Float(maqamIndex)) } }
    @Published var bodyGain: Float = 0.65 { didSet { push(.bodyGain, bodyGain) } }
    @Published var fdnGain: Float = 0.30 { didSet { push(.fdnGain, fdnGain) } }
    @Published var selectedPreset: Int = 0
    @Published var peakLevel: Float = 0.0
    @Published var modeEnergies: [Float] = Array(repeating: 0, count: 16)
    @Published var sharedScales: [SayrBodyAudioUnit.SharedVaultScalaSummary] = []
    @Published var activeScalaName: String? = nil
    @Published var exportStatus: String = ""
    @Published var userRotY: Double = 0.0
    @Published var userRotX: Double = 0.0
    @Published var lastStrikeDate: Date = .distantPast

    init(audioUnit: SayrBodyAudioUnit) {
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
        }
    }

    deinit {
        meterTimer?.invalidate()
        if let tok = observerToken {
            audioUnit.parameterTree?.removeParameterObserver(tok)
        }
    }

    var geometryKind: DreamBodyGeometry {
        switch geometry {
        case 1: return .membrane
        case 2: return .plate
        case 3: return .tube
        default: return .monolith
        }
    }

    var materialLabel: String {
        let labels = SayrBodyAudioUnit.geometryLabels
        return labels[max(0, min(labels.count - 1, geometry))]
    }

    func strikeBody() {
        lastStrikeDate = Date()
        audioUnit.triggerImpulse(velocity: 0.95)
    }

    func applyPreset(_ number: Int) {
        selectedPreset = number
        audioUnit.applyFactoryPreset(number: number)
        syncFromParameterTree()
    }

    func exportIR() {
        let geomName = SayrBodyAudioUnit.geometryLabels[max(0, min(3, geometry))]
        let tag = pitchLock ? "\(geomName)_\(SayrBodyAudioUnit.maqamLabels[maqamIndex])" : geomName
        if let url = audioUnit.exportCurrentIRToSharedVault(name: "SayrBody \(tag)") {
            exportStatus = "IR salvo: \(url.lastPathComponent)"
        } else {
            exportStatus = "Falha ao exportar IR"
        }
    }

    private func push(_ addr: SayrBodyAudioUnit.ParameterAddress, _ val: Float) {
        guard !isSyncing else { return }
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.setValue(val, originator: observerToken)
    }

    private func syncFromParameterTree() {
        isSyncing = true
        defer { isSyncing = false }
        func read(_ addr: SayrBodyAudioUnit.ParameterAddress, fallback: Float) -> Float {
            audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value ?? fallback
        }
        geometry = Int(round(read(.geometry, fallback: 0)))
        sizeScale = read(.sizeScale, fallback: 1.0)
        damping = read(.damping, fallback: 0.40)
        fdnFeedback = read(.fdnFeedback, fallback: 0.50)
        wetMix = read(.wetMix, fallback: 0.52)
        exciteGain = read(.exciteGain, fallback: 0.90)
        freeze = read(.freeze, fallback: 0) >= 0.5
        pitchLock = read(.pitchLock, fallback: 0) >= 0.5
        rootPitchClass = Int(round(read(.rootPitchClass, fallback: 0)))
        maqamIndex = Int(round(read(.maqamIndex, fallback: 0)))
        bodyGain = read(.bodyGain, fallback: 0.65)
        fdnGain = read(.fdnGain, fallback: 0.30)
    }
}

private struct SayrBodyAUv3Panel: View {
    @ObservedObject var model: SayrBodyViewModel
    private let theme = DreamObservatoryTheme.all[0]
    private let accent = DreamObservatoryTheme.instBody

    var body: some View {
        let presetNames = (model.audioUnit.factoryPresets ?? []).map { $0.name }
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 10) {
                    SayrBundleEmblemView(
                        resourceName: "body-icon",
                        fallbackSymbol: "cube.transparent",
                        accent: accent,
                        size: 30
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("SAYR BODY")
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .tracking(0.8)
                                .foregroundStyle(accent)
                            Text("RELICÁRIO MODAL 3D")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.muted)
                        }
                        Text("16 Modos Acústicos · Pitch Lock 24-TET/Scala · FDN 8ch · aufx/sbdy/Sayr")
                            .font(.system(size: 8.8, design: .monospaced))
                            .foregroundStyle(theme.muted.opacity(0.85))
                    }
                    Spacer()
                    if !presetNames.isEmpty {
                        SayrGlassMenuPicker(
                            caption: "PRESET",
                            options: presetNames,
                            selection: Binding(
                                get: { model.selectedPreset },
                                set: { model.applyPreset($0) }
                            ),
                            accent: accent,
                            maxWidth: 205
                        )
                    }
                }

                DreamBodyReliquaryCanvas(
                    materialName: model.materialLabel,
                    geometryKind: model.geometryKind,
                    pitchLock: model.pitchLock,
                    decaySec: Double(0.8 + model.fdnFeedback * 4.8),
                    macroX: Double(min(1.0, max(0.0, (model.sizeScale - 0.4) / 2.1))),
                    macroY: Double(1.0 - model.damping),
                    userRotY: model.userRotY,
                    userRotX: model.userRotX,
                    lastStrikeDate: model.lastStrikeDate,
                    onStrike: { model.strikeBody() },
                    onSculpt: { dy, dx in
                        model.userRotY = dy
                        model.userRotX = max(-1.1, min(1.1, dx))
                    },
                    theme: theme
                )
                .frame(height: 225)

                HStack(spacing: 8) {
                    SayrGlassSegmentedBar(
                        options: SayrBodyAudioUnit.geometryLabels,
                        selection: $model.geometry,
                        accent: accent
                    )
                    SayrGlassActionButton(title: "Excitar", icon: "bolt.fill", accent: accent, prominent: true) {
                        model.strikeBody()
                    }
                    SayrGlassActionButton(title: "Exportar IR", icon: "square.and.arrow.down", accent: DreamObservatoryTheme.sayrGold) {
                        model.exportIR()
                    }
                }

                HStack(spacing: 8) {
                    SayrSegmentedVUMeter(
                        level: Double(min(1.0, model.peakLevel / 0.891)),
                        segments: 14,
                        label: "PEAK"
                    )
                    .frame(width: 132)

                    SayrGlassTogglePill(label: "Freeze", isOn: $model.freeze, accent: theme.cyan, icon: "snowflake")
                    SayrGlassTogglePill(label: "Pitch Lock", isOn: $model.pitchLock, accent: accent, icon: "tuningfork")

                    SayrGlassMenuPicker(caption: "TÔN", options: SayrBodyAudioUnit.rootLabels, selection: $model.rootPitchClass, accent: DreamObservatoryTheme.sayrGold, maxWidth: 88)
                    SayrGlassMenuPicker(caption: "MODO", options: SayrBodyAudioUnit.maqamLabels, selection: $model.maqamIndex, accent: accent, maxWidth: 138)

                    if !model.sharedScales.isEmpty {
                        Menu {
                            Button("Usar Maqam 24-TET") {
                                model.audioUnit.clearScalaTuning()
                                model.activeScalaName = nil
                            }
                            Divider()
                            ForEach(model.sharedScales, id: \.name) { sc in
                                Button(sc.name) {
                                    if model.audioUnit.loadScalaScl(sc.sclText, name: sc.name) {
                                        model.activeScalaName = model.audioUnit.activeScalaName
                                        model.pitchLock = true
                                    }
                                }
                            }
                        } label: {
                            Text((model.activeScalaName ?? "SCALA").uppercased())
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(DreamObservatoryTheme.sayrGold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5.5)
                                .background(Color.black.opacity(0.38), in: RoundedRectangle(cornerRadius: 8))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(DreamObservatoryTheme.sayrGold.opacity(0.4), lineWidth: 1))
                        }
                        .menuStyle(.borderlessButton)
                    }
                }

                if !model.exportStatus.isEmpty {
                    Text(model.exportStatus)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SayrVisualPalette.emerald)
                }

                SayrConsoleDeck(title: "ESCULTURA MODAL & CÂMARA FDN 8CH", accent: accent, trailingText: "ARRASTE VERTICAL · DUPLO CLIQUE RESET") {
                    VStack(spacing: 10) {
                        HStack(spacing: 8) {
                            SayrSculpturalKnob(label: "Cavidade", floatValue: $model.sizeScale, range: 0.4...2.5, defaultValue: 1.0, accent: accent, format: "%.2fx", displayScale: 1.0)
                            SayrSculpturalKnob(label: "Amortec.", floatValue: $model.damping, range: 0.05...0.95, defaultValue: 0.40, accent: accent)
                            SayrSculpturalKnob(label: "Corpo IR", floatValue: $model.bodyGain, range: 0.0...1.8, defaultValue: 0.65, accent: DreamObservatoryTheme.sayrGold)
                            SayrSculpturalKnob(label: "Cauda FDN", floatValue: $model.fdnGain, range: 0.0...1.8, defaultValue: 0.30, accent: theme.cyan)
                        }
                        HStack(spacing: 8) {
                            SayrSculpturalKnob(label: "Decay FDN", floatValue: $model.fdnFeedback, range: 0.0...0.92, defaultValue: 0.50, accent: theme.cyan)
                            SayrSculpturalKnob(label: "Excitação", floatValue: $model.exciteGain, range: 0.1...2.0, defaultValue: 0.90, accent: accent, format: "%.2fx", displayScale: 1.0)
                            SayrSculpturalKnob(label: "Dry / Wet", floatValue: $model.wetMix, range: 0.0...1.0, defaultValue: 0.52, accent: DreamObservatoryTheme.sayrGold)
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
