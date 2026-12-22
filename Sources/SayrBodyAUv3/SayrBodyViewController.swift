import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// Interface SwiftUI flagship do Sayr Body AUv3 (`aufx/sbdy/Sayr`) — Relicário Cósmico 3D 1:1 com a versão Web (`app-sayr-body`).
@objc(SayrBodyViewController)
public final class SayrBodyViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrBodyAudioUnit?
    private var hostingController: NSHostingController<SayrBodyAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 740, height: 685))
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
    @Published var cosmicMaterialIndex: Int = 0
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
        case 1: return .plate
        case 2: return .membrane
        case 3: return .tube
        default: return .monolith
        }
    }

    var cosmicMaterialLabel: String {
        let labels = SayrBodyAudioUnit.cosmicMaterialLabels
        return labels[max(0, min(labels.count - 1, cosmicMaterialIndex))]
    }

    /// Aplica o timbre físico correspondente às 5 Matérias Cósmicas oficiais do Sayr Body Web
    func selectCosmicMaterial(_ idx: Int) {
        cosmicMaterialIndex = idx
        switch idx {
        case 0: // Cedro Astral
            damping = 0.42; sizeScale = 1.02; fdnFeedback = 0.46; bodyGain = 0.96; fdnGain = 0.32
        case 1: // Cristal Vazio
            damping = 0.16; sizeScale = 1.38; fdnFeedback = 0.80; bodyGain = 0.80; fdnGain = 0.72
        case 2: // Oricalco
            damping = 0.24; sizeScale = 1.54; fdnFeedback = 0.74; bodyGain = 0.86; fdnGain = 0.62
        case 3: // Obsidiana
            damping = 0.20; sizeScale = 1.66; fdnFeedback = 0.84; bodyGain = 0.90; fdnGain = 0.66
        default: // Âmbar Fóssil
            damping = 0.36; sizeScale = 0.92; fdnFeedback = 0.56; bodyGain = 1.04; fdnGain = 0.38
        }
        strikeBody(velocity: 0.85)
    }

    func strikeBody(velocity: Float = 0.95) {
        lastStrikeDate = Date()
        audioUnit.triggerImpulse(velocity: velocity)
    }

    func applyPreset(_ number: Int) {
        selectedPreset = number
        audioUnit.applyFactoryPreset(number: number)
        syncFromParameterTree()
    }

    func exportIR() {
        let geomName = SayrBodyAudioUnit.geometryLabels[max(0, min(3, geometry))]
        let tag = pitchLock ? "\(geomName)_\(cosmicMaterialLabel)_\(SayrBodyAudioUnit.maqamLabels[maqamIndex])" : "\(geomName)_\(cosmicMaterialLabel)"
        if let url = audioUnit.exportCurrentIRToSharedVault(name: "SayrBody \(tag)") {
            exportStatus = "IR salvo no SharedVault: \(url.lastPathComponent)"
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
                        size: 32
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 7) {
                            Text("Sayr Body")
                                .font(SayrManuscriptType.display(16.0, italic: false))
                                .foregroundStyle(theme.text)
                            Text("RELICÁRIO CÓSMICO · 16 MODOS")
                                .font(SayrManuscriptType.numeral(8.2))
                                .foregroundStyle(accent)
                        }
                        Text("Topologias Não-Euclidianas · Pitch Lock 24-TET/Scala · FDN 8ch · aufx/sbdy/Sayr")
                            .font(SayrManuscriptType.editorial(10.5, italic: true))
                            .foregroundStyle(theme.muted)
                    }
                    Spacer()
                    if !presetNames.isEmpty {
                        SayrGlassMenuPicker(
                            caption: "ARTEFATO",
                            options: presetNames,
                            selection: Binding(
                                get: { model.selectedPreset },
                                set: { model.applyPreset($0) }
                            ),
                            accent: accent,
                            maxWidth: 235
                        )
                    }
                }

                // 3D Exo/Endo Reliquary + Spectral Aurora
                DreamBodyReliquaryCanvas(
                    materialName: model.cosmicMaterialLabel,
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
                .frame(height: 220)

                // Topologias (Monólito / Möbius / Medusa / Vórtice) + Invocação (Pulso / Singul. / Éter)
                HStack(spacing: 8) {
                    SayrGlassSegmentedBar(
                        options: SayrBodyAudioUnit.geometryLabels,
                        selection: $model.geometry,
                        accent: accent
                    )
                    SayrGlassActionButton(title: "Pulso", icon: "bolt.fill", accent: accent, prominent: true) {
                        model.strikeBody(velocity: 0.95)
                    }
                    SayrGlassActionButton(title: "Singul.", icon: "sparkles", accent: DreamObservatoryTheme.sayrGold) {
                        model.strikeBody(velocity: 1.2)
                    }
                    SayrGlassActionButton(title: "Éter", icon: "wind", accent: theme.cyan) {
                        model.strikeBody(velocity: 0.55)
                    }
                    SayrGlassActionButton(title: "Exportar IR", icon: "square.and.arrow.down", accent: DreamObservatoryTheme.sayrGold) {
                        model.exportIR()
                    }
                }

                // 5 Matérias Cósmicas (1:1 app-sayr-body)
                SayrGlassSegmentedBar(
                    options: SayrBodyAudioUnit.cosmicMaterialLabels,
                    selection: Binding(
                        get: { model.cosmicMaterialIndex },
                        set: { model.selectCosmicMaterial($0) }
                    ),
                    accent: DreamObservatoryTheme.sayrGold
                )

                // Núcleo, Freeze, Pitch Lock & Maqam
                HStack(spacing: 8) {
                    SayrSegmentedVUMeter(
                        level: Double(min(1.0, model.peakLevel / 0.891)),
                        segments: 14,
                        label: "PEAK"
                    )
                    .frame(width: 130)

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
                                .font(SayrManuscriptType.numeral(8.2))
                                .foregroundStyle(DreamObservatoryTheme.sayrGold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5.5)
                                .background(theme.surface2, in: RoundedRectangle(cornerRadius: 8))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(DreamObservatoryTheme.sayrGold.opacity(0.4), lineWidth: 0.9))
                        }
                        .menuStyle(.borderlessButton)
                    }
                }

                if !model.exportStatus.isEmpty {
                    Text(model.exportStatus)
                        .font(SayrManuscriptType.numeral(9.0))
                        .foregroundStyle(SayrVisualPalette.emerald)
                }

                // Campo Dimensional & Alquimia Espectral
                SayrConsoleDeck(title: "Campo Dimensional, Núcleo Modal & Horizonte FDN", accent: accent, trailingText: "ARRASTE VERTICAL · DUPLO CLIQUE RESET") {
                    VStack(spacing: 10) {
                        HStack(spacing: 8) {
                            SayrSculpturalKnob(label: "Dimensão", floatValue: $model.sizeScale, range: 0.4...2.5, defaultValue: 1.0, accent: accent, format: "%.2fx", displayScale: 1.0)
                            SayrSculpturalKnob(label: "Entropia", floatValue: $model.damping, range: 0.05...0.95, defaultValue: 0.40, accent: accent)
                            SayrSculpturalKnob(label: "Corpo IR", floatValue: $model.bodyGain, range: 0.0...1.8, defaultValue: 0.65, accent: DreamObservatoryTheme.sayrGold)
                            SayrSculpturalKnob(label: "Nebulosa FDN", floatValue: $model.fdnGain, range: 0.0...1.8, defaultValue: 0.30, accent: theme.cyan)
                        }
                        HStack(spacing: 8) {
                            SayrSculpturalKnob(label: "Horizonte RT60", floatValue: $model.fdnFeedback, range: 0.0...0.92, defaultValue: 0.50, accent: theme.cyan)
                            SayrSculpturalKnob(label: "Ressonância", floatValue: $model.exciteGain, range: 0.1...2.0, defaultValue: 0.90, accent: accent, format: "%.2fx", displayScale: 1.0)
                            SayrSculpturalKnob(label: "Imersão Wet", floatValue: $model.wetMix, range: 0.0...1.0, defaultValue: 0.52, accent: DreamObservatoryTheme.sayrGold)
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
