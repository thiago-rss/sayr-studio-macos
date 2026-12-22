import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// ADR-003 Fase A (v45.0.0): Interface SwiftUI flagship do Sayr Body AUv3 (`aufx/sbdy/Sayr`).
/// 16 barras de energia modal em tempo real, Modal Pitch Lock (24-TET Maqam / Scala .scl),
/// Split Corpo (De-Piezo) vs. FDN 8ch, botão Excitar Impulso e Exportar IR `.wav` direto ao Shared Vault.
@objc(SayrBodyViewController)
public final class SayrBodyViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrBodyAudioUnit?
    private var hostingController: NSHostingController<SayrBodyAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 660, height: 540))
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
        let model = SayrBodyViewModel(audioUnit: unit)
        let hc = NSHostingController(rootView: SayrBodyAUv3Panel(model: model))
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

    init(audioUnit: SayrBodyAudioUnit) {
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
            self.modeEnergies = self.audioUnit.currentModeEnergies()
        }
    }

    deinit {
        meterTimer?.invalidate()
        if let tok = observerToken {
            audioUnit.parameterTree?.removeParameterObserver(tok)
        }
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
        audioUnit.parameterTree?.parameter(withAddress: addr.rawValue)?.value = val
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                SayrStudioHeaderBar(
                    title: "SAYR BODY · MODAL ACOUSTIC SCULPTOR",
                    subtitle: "16 Modos Acústicos · Pitch Lock 24-TET/Scala · FDN 8ch · Exportador IR SharedVault",
                    badgeText: "aufx / sbdy / Sayr",
                    ledColor: model.pitchLock ? SayrVisualPalette.cyan : SayrVisualPalette.emerald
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
                    title: "ANALISADOR MODAL DE 16 BANDAS & TRUE PEAK",
                    accent: model.pitchLock ? SayrVisualPalette.cyan : SayrVisualPalette.brass,
                    trailingText: model.pitchLock ? "PITCH LOCK ATIVO" : "LIVRE"
                ) {
                    HStack(spacing: 12) {
                        SayrModalSpectrumCanvas(
                            energies: model.modeEnergies,
                            highlightCyan: model.pitchLock,
                            freezeGlow: model.freeze
                        )
                        .frame(height: 60)

                        SayrSegmentedVUMeter(
                            level: Double(min(1.0, model.peakLevel / 0.891)),
                            segments: 16,
                            label: "PEAK"
                        )
                        .frame(width: 135)
                    }
                }

                HStack(spacing: 8) {
                    Picker("Geometria", selection: $model.geometry) {
                        ForEach(0..<SayrBodyAudioUnit.geometryLabels.count, id: \.self) { idx in
                            Text(SayrBodyAudioUnit.geometryLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 220)

                    Button("Excitar Impulso") { model.audioUnit.triggerImpulse(velocity: 0.95) }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.84, green: 0.65, blue: 0.30))
                        .controlSize(.small)

                    Button("Exportar IR ao Vault") { model.exportIR() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Spacer()
                    Toggle("Freeze", isOn: $model.freeze).toggleStyle(.switch)
                }

                if !model.exportStatus.isEmpty {
                    Text(model.exportStatus)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.46, green: 0.88, blue: 0.68))
                }

                HStack(spacing: 10) {
                    Toggle("Modal Pitch Lock", isOn: $model.pitchLock).toggleStyle(.switch)
                    Picker("Tônica", selection: $model.rootPitchClass) {
                        ForEach(0..<SayrBodyAudioUnit.rootLabels.count, id: \.self) { idx in
                            Text(SayrBodyAudioUnit.rootLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 110)

                    Picker("Maqam", selection: $model.maqamIndex) {
                        ForEach(0..<SayrBodyAudioUnit.maqamLabels.count, id: \.self) { idx in
                            Text(SayrBodyAudioUnit.maqamLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 145)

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
                                        model.pitchLock = true
                                    }
                                }
                            }
                        }
                        .controlSize(.small)
                    }
                }

                Divider().opacity(0.2)

                VStack(spacing: 6) {
                    sliderRow("Tamanho da Cavidade", value: $model.sizeScale, range: 0.4...2.5, format: "%.2fx")
                    sliderRow("Amortecimento Madeira/Ar", value: $model.damping, range: 0.05...0.95, format: "%.0f%%", scale: 100)
                    sliderRow("Ganho Corpo (De-Piezo)", value: $model.bodyGain, range: 0.0...1.8, format: "%.0f%%", scale: 100)
                    sliderRow("Ganho Cauda FDN 8ch", value: $model.fdnGain, range: 0.0...1.8, format: "%.0f%%", scale: 100)
                    sliderRow("Decaimento FDN 8 Canais", value: $model.fdnFeedback, range: 0.0...0.92, format: "%.0f%%", scale: 100)
                    sliderRow("Excitação Modal", value: $model.exciteGain, range: 0.1...2.0, format: "%.2fx")
                    sliderRow("Dry / Wet Mix", value: $model.wetMix, range: 0.0...1.0, format: "%.0f%%", scale: 100)
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.07, green: 0.08, blue: 0.10))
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
