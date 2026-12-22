import AppKit
import AudioToolbox
import Combine
import CoreAudioKit
import SwiftUI

/// ADR-003 Fase A (v45.0.0): Interface SwiftUI flagship do Sayr Optic AUv3 Instrument (`aumu/sopt/Sayr`).
/// 6 paletas espectrais, Per-Voice MPE completo, ADSR + filtro ZDF SVF, seletor de Scala do Shared Vault,
/// True-Peak meter + contador de vozes ativas e observação bidirecional de automação da DAW.
@objc(SayrOpticViewController)
public final class SayrOpticViewController: AUViewController, AUAudioUnitFactory {
    private var audioUnit: SayrOpticAudioUnit?
    private var hostingController: NSHostingController<SayrOpticAUv3Panel>?

    public override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 660, height: 540))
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAYR OPTIC · 32-PARTIAL MPE ADDITIVE SYNTH")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(red: 0.94, green: 0.80, blue: 0.48))
                        Text("AUv3 aumu/sopt · 6 Paletas · Per-Voice MPE · ADSR + ZDF SVF · Scala 128")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("Preset", selection: Binding(
                        get: { model.selectedPreset },
                        set: { model.applyPreset($0) }
                    )) {
                        ForEach(model.audioUnit.factoryPresets ?? [], id: \.number) { p in
                            Text(p.name).tag(p.number)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 210)
                }

                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(0..<16, id: \.self) { idx in
                        let hFactor = spectralPreviewHeight(partialIndex: idx)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(red: 0.94, green: 0.78, blue: 0.42).opacity(0.35 + 0.65 * Double(hFactor)))
                            .frame(maxWidth: .infinity, minHeight: 4, maxHeight: max(4, CGFloat(hFactor) * 34))
                    }
                    Spacer().frame(width: 10)
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("VOZES \(model.activeVoices)/8 · PEAK \(Int(min(100, model.peakLevel * 112)))%")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(model.peakLevel > 0.85 ? .orange : .secondary)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.1))
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(model.peakLevel > 0.85 ? Color.orange : Color(red: 0.42, green: 0.86, blue: 0.66))
                                    .frame(width: geo.size.width * CGFloat(min(1.0, model.peakLevel / 0.891)))
                            }
                        }
                        .frame(width: 130, height: 8)
                    }
                }
                .frame(height: 40)
                .padding(8)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8))

                HStack(spacing: 8) {
                    Picker("Paleta", selection: $model.palette) {
                        ForEach(0..<SayrOpticAudioUnit.paletteLabels.count, id: \.self) { idx in
                            Text(SayrOpticAudioUnit.paletteLabels[idx]).tag(idx)
                        }
                    }
                    .frame(width: 185)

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

                    Spacer()
                    Button("Audition") {
                        let note = UInt8(60 + model.rootPitchClass)
                        model.audioUnit.triggerPreviewNote(midiNote: note, velocity: 0.85)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                            model.audioUnit.releasePreviewNote(midiNote: note)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.84, green: 0.65, blue: 0.30))
                    .controlSize(.small)
                }

                Divider().opacity(0.2)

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
            }
            .padding(16)
        }
        .background(Color(red: 0.07, green: 0.08, blue: 0.10))
    }

    private func spectralPreviewHeight(partialIndex: Int) -> Float {
        let h = Float(partialIndex + 1)
        let cutoffFactor = min(1.0, model.filterCutoffHz / (h * 600.0 + 300.0))
        let base = pow(1.0 / h, 1.5 - model.brightness * 0.85)
        let shape: Float
        switch model.palette {
        case 1: shape = (partialIndex % 2 == 0) ? base : base * 0.15
        case 2:
            let center = 2.5 + model.brightness * 9.0
            shape = exp(-pow(h - center, 2) / 10.0)
        case 3:
            shape = (partialIndex == 2 || partialIndex == 6 || partialIndex == 11) ? 0.95 : base * 0.45
        case 4: shape = pow(0.82, Float(partialIndex))
        default: shape = base
        }
        return max(0.08, min(1.0, shape * cutoffFactor * (0.45 + 0.55 * max(0.2, model.peakLevel * 1.4))))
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
