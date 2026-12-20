import Combine
import CoreAudio
import SwiftUI

final class MelographPortalUI: ObservableObject {
    @Published var lens: Int = 0 // 0 = Linear, 1 = Polar 360°, 2 = Microscópio ±105¢
    @Published var dockMode: Int = 0 // 0 = Espelho de Frase, 1 = Companion Vocal, 2 = Estudo de Gravação
    @Published var drawerOpen: Bool = false
    @Published var showLoupe: Bool = true
    @Published var showGhostSayr: Bool = false
    @Published var showHistogram: Bool = true
    @Published var targetStepQ: Int = 0
    @Published var targetHits: Int = 0
    @Published var lastCountedTargetQ: Int? = nil
    @Published var lastLockBurstAt: TimeInterval = 0
    @Published var refDeckOpen: Bool = false
}

struct MelographPortalView: View {
    @ObservedObject var state: StudioState
    @StateObject private var capsule = SayrCapsuleController()
    @StateObject var ui = MelographPortalUI()

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let entity = state.activeEntity

        let isOffline = (state.offlineAnalysis != nil)
        let activeSamples: [PitchSample] = state.offlineAnalysis?.samples ?? state.pitchHistory
        let cursorSample: PitchSample? = {
            if let off = state.offlineAnalysis, !off.samples.isEmpty {
                return off.samples.min(by: { abs($0.timestamp - state.melographCursorSec) < abs($1.timestamp - state.melographCursorSec) })
            }
            return state.pitchHistory.last
        }()

        let cents = cursorSample?.centsDeviation ?? 0.0
        let komas = cents / 22.6415 // 53-TET Holdrian comma
        let samplesCount = activeSamples.count
        let inTuneCount = activeSamples.filter { abs($0.centsDeviation) <= 15.0 }.count
        let accuracyPct = samplesCount > 0 ? Int(round(Double(inTuneCount) / Double(samplesCount) * 100.0)) : 0
        let avgAbsCents = samplesCount > 0
            ? activeSamples.reduce(0.0) { $0 + abs($1.centsDeviation) } / Double(samplesCount)
            : 0.0
        let vibratoSigmaCents: Double? = {
            let recent = activeSamples.suffix(18)
            guard recent.count >= 4 else { return nil }
            let mean = recent.reduce(0.0) { $0 + $1.centsDeviation } / Double(recent.count)
            let variance = recent.reduce(0.0) { $0 + pow($1.centsDeviation - mean, 2.0) } / Double(recent.count)
            return sqrt(variance)
        }()
        let vibratoRateHz: Double? = {
            let recent = Array(activeSamples.suffix(24))
            guard recent.count >= 8 else { return nil }
            let dt = (recent.last?.timestamp ?? 0) - (recent.first?.timestamp ?? 0)
            guard dt >= 0.25 && dt <= 4.5 else { return nil }
            let mean = recent.reduce(0.0) { $0 + $1.centsDeviation } / Double(recent.count)
            var crossings = 0
            for i in 1..<recent.count {
                let a = recent[i - 1].centsDeviation - mean
                let b = recent[i].centsDeviation - mean
                if (a < 0 && b >= 0) || (a > 0 && b <= 0) { crossings += 1 }
            }
            let hz = Double(crossings) / (2.0 * dt)
            return hz >= 1.5 && hz <= 12.0 ? hz : nil
        }()
        let ornamentLabel: String? = {
            guard let sigma = vibratoSigmaCents else { return nil }
            if let hz = vibratoRateHz {
                if sigma >= 32.0 && hz >= 3.5 { return String(format: "Trinado %.1fHz", hz) }
                if sigma >= 6.0 && hz >= 2.5 && hz <= 9.5 { return String(format: "Vibrato %.1fHz", hz) }
            }
            if sigma >= 28.0 { return "Glissando" }
            return nil
        }()
        let showIdleOverlay = activeSamples.isEmpty && !state.micListening && !isOffline && ui.dockMode == 0

        let targetAbsQ = 96 + state.rootQ + ui.targetStepQ

        // CELESTIAL V7: Full-Bleed Edge-to-Edge Optical Sanctuary (Strictly Viewport-Bounded)
        GeometryReader { stageGeo in
        let stageW = max(320, stageGeo.size.width)
        let stageH = max(300, stageGeo.size.height)
        ZStack {
            // Subtle ambient radial sanctuary glow
            RadialGradient(
                colors: [p.stageSpot.opacity(0.65), p.stageSpot.opacity(0.14), Color.clear],
                center: .center,
                startRadius: 30,
                endRadius: min(540, max(stageW, stageH) * 0.65)
            )
            .allowsHitTesting(false)

            // LAYER 0: Full-Bleed Edge-to-Edge Optical Lens Canvas (Metal GPU + Smooth Lens Transition)
            ZStack {
                switch ui.lens {
                case 1:
                    polarLensView(entity: entity, activeSamples: activeSamples, cursorSample: cursorSample, palette: p)
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                case 2:
                    microscopeLensView(activeSamples: activeSamples, cursorSample: cursorSample, palette: p)
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                default:
                    linearLensView(
                        entity: entity,
                        activeSamples: activeSamples,
                        isOffline: isOffline,
                        highlightedTargetQ: ui.dockMode == 1 ? targetAbsQ : nil,
                        palette: p
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
                }
            }
            .animation(.spring(response: 0.34, dampingFraction: 0.86), value: ui.lens)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // LAYER 1: Open-Air Sacred Astrolabe Idle Sanctuary (Zero Card Box)
            if showIdleOverlay && !ui.refDeckOpen && stageH >= 460 {
                idleAstrolabeSanctuary(entity: entity, palette: p, arch: arch)
                    .transition(.opacity)
                    .zIndex(15)
            }

            // LAYER 2: Top Floating Chrome (Command Capsule + Contextual Strobe HUD + Call & Lock)
            VStack(spacing: 8) {
                SayrCommandCapsuleBar(
                    palette: p,
                    architecture: arch,
                    segments: [
                        SayrCommandSegment(id: 0, icon: "music.note.list", kicker: entity.mode.label, value: "\(entity.shortName) · \(state.currentRoot.label)", popoverWidth: 720, popoverMaxHeight: 620),
                        SayrCommandSegment(id: 1, icon: "tuningfork", kicker: SayrStrings.t("capsule.melo.system", lang: state.appLanguage), value: "\(state.temperament.name) · \(Int(state.a4Hz))Hz", popoverWidth: 500, popoverMaxHeight: 300),
                        SayrCommandSegment(id: 2, icon: "mic", kicker: SayrStrings.t("capsule.melo.capture", lang: state.appLanguage), value: isOffline ? SayrStrings.t("melo.status.offline", lang: state.appLanguage) : (state.micListening ? SayrStrings.t("melo.status.mic_on", lang: state.appLanguage) : SayrStrings.t("melo.status.standby", lang: state.appLanguage)), popoverWidth: 600, popoverMaxHeight: 480),
                        SayrCommandSegment(id: 3, icon: "square.and.arrow.up", kicker: SayrStrings.t("capsule.melo.export", lang: state.appLanguage), value: state.droneEnabled ? SayrStrings.t("melo.status.drone_on", lang: state.appLanguage) : "PDF / PNG / WAV", popoverWidth: 440, popoverMaxHeight: 280)
                    ],
                    controller: capsule
                ) { idx in
                    melographPopoverContent(index: idx, isOffline: isOffline, palette: p)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .zIndex(60)

                // Contextual Floating Smoked-Mirror Strobe HUD + Compact Secondary Actions
                if showIdleOverlay {
                    HStack(spacing: 8) {
                        melographStatusPod(isOffline: isOffline, palette: p)
                        HStack(spacing: 7) {
                            Circle().fill(p.brass.opacity(0.82)).frame(width: 6, height: 6)
                            Text(entity.title)
                                .font(.system(size: 11.5, weight: .semibold, design: arch.headingDesign))
                                .foregroundStyle(p.ink)
                                .lineLimit(1)
                            Text("· \(state.currentRoot.label) · \(state.temperament.name) · A4 \(Int(state.a4Hz)) Hz")
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(p.muted)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.56 : 0.44, shadowRadius: 12)

                        Button {
                            ui.dockMode = (ui.dockMode == 1) ? 0 : 1
                            if ui.dockMode == 1 {
                                let steps = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10] : Array(entity.orderedIntervalsQ.prefix(4))
                                for (i, q) in steps.enumerated() {
                                    DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.28) {
                                        state.playNote(quarterTone: 96 + state.rootQ + q, velocity: 0.78, recordToMotif: false)
                                    }
                                }
                                state.whisper("Listen & See ativo · repita a frase de \(entity.shortName) (precisão: \(accuracyPct)%)")
                            }
                        } label: {
                            HStack(spacing: 5) {
                                SayrIcon(.earTrainer, size: 12, palette: p, active: ui.dockMode == 1)
                                Text("Listen & See")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.58 : 0.46, borderAccent: p.brass.opacity(0.38), shadowRadius: 10)
                            .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)
                        .fixedSize()

                        Button {
                            state.exportMelographSVGPanel()
                        } label: {
                            HStack(spacing: 4) {
                                SayrIcon(.melograph, size: 12, palette: p, active: false)
                                Text("SVG")
                                    .font(.system(size: 10, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.58 : 0.46, borderAccent: p.line, shadowRadius: 10)
                            .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)
                        .fixedSize()
                    }
                    .frame(maxWidth: max(280, stageW - 24))
                    .zIndex(20)
                } else {
                    HStack(spacing: 8) {
                        if isOffline {
                            melographStatusPod(isOffline: true, palette: p)
                        }
                        celestialStrobeHud(
                            cursorSample: cursorSample,
                            cents: cents,
                            komas: komas,
                            accuracyPct: accuracyPct,
                            samplesCount: samplesCount,
                            vibratoSigmaCents: vibratoSigmaCents,
                            ornamentLabel: ornamentLabel,
                            palette: p,
                            arch: arch
                        )
                    }
                    .padding(.horizontal, 24)
                    .zIndex(20)
                }

                // Melograph 2.0: Actionable Per-Degree Verdict Pill (Espelho de Frase & Estudo)
                if !activeSamples.isEmpty && ui.dockMode != 1 {
                    let verdict = SayrVocalCompanionEngine.analyzePhrase(samples: activeSamples, entity: entity, rootQ: state.rootQ)
                    HStack(spacing: 10) {
                        Circle()
                            .fill(verdict.accuracyPct >= 75 ? p.statusOk : p.brass)
                            .frame(width: 7, height: 7)
                        Text(verdict.headline)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .lineLimit(1)
                        Text("· \(verdict.actionableTip)")
                            .font(.system(size: 10))
                            .foregroundStyle(p.muted)
                            .lineLimit(1)
                        Button {
                            state.playSayrPreview()
                        } label: {
                            Label("Ouvir", systemImage: "play.fill")
                                .font(.system(size: 9.5, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(p.brass.opacity(0.18)))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)
                        Button {
                            state.sendMelographTranscriptionToMotifAndLooper()
                        } label: {
                            Text("→ Motif")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(p.statusOk.opacity(0.18)))
                                .foregroundStyle(p.statusOk)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .frame(maxWidth: max(300, stageW - 44))
                    .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.66 : 0.56, borderAccent: p.brass.opacity(0.40), shadowRadius: 12)
                    .zIndex(20)
                }

                // Fase 2 & 3: Companion Vocal 24-TET + Base Teórica de Canto Microtonal (embutido no palco quando dockMode == 1)
                if ui.dockMode == 1 {
                    HStack {
                        Spacer()
                        SayrVocalCompanionView(state: state, compact: true)
                            .padding(12)
                            .frame(width: min(350, max(280, stageW * 0.36)))
                            .frame(maxHeight: max(260, stageH - 210))
                            .sayrSmokeGlass(
                                palette: p,
                                cornerRadius: 18,
                                material: .popover,
                                tintOpacity: p.isLight ? 0.72 : 0.64,
                                borderAccent: p.brass.opacity(0.45),
                                shadowRadius: 20
                            )
                            .padding(.trailing, 16)
                    }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                    .zIndex(24)
                }

                Spacer()
            }
            .zIndex(30)

            // LAYER 2.5: Floating Smoked-Mirror Optical Loupe (±55¢ Zoom Inset · 1:1 Web App-Sayr-Melograph)
            if ui.showLoupe && ui.lens == 0 && !showIdleOverlay && !ui.drawerOpen, let cur = cursorSample {
                VStack {
                    HStack {
                        Spacer()
                        opticalLoupeBadge(sample: cur, palette: p, arch: arch)
                            .padding(.top, 128)
                            .padding(.trailing, 20)
                    }
                    Spacer()
                }
                .allowsHitTesting(false)
                .zIndex(28)
            }

            // LAYER 3: Floating Right-Side Diagnostics & Intonation Drawer (.sayr-drawer)
            if ui.drawerOpen {
                HStack {
                    Spacer()
                    diagnosticsDrawer(
                        entity: entity,
                        activeSamples: activeSamples,
                        accuracyPct: accuracyPct,
                        avgAbsCents: avgAbsCents,
                        vibratoRateHz: vibratoRateHz,
                        palette: p,
                        arch: arch
                    )
                    .padding(.top, 118)
                    .padding(.bottom, 74)
                    .padding(.trailing, 16)
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
                .zIndex(40)
            }

            // LAYER 4: Bottom Floating Liquid-Glass Dock (sayr-dock) + Reference Audio Bar
            VStack(spacing: 8) {
                Spacer()
                if ui.refDeckOpen {
                    SayrReferenceAudioDeckView(
                        state: state,
                        ref: state.referenceAudio,
                        palette: p,
                        maxWidth: min(max(300, stageW - 32), 820)
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                floatingGlassDock(isOffline: isOffline, entity: entity, maxWidth: max(280, stageW - 28), palette: p, arch: arch)
                    .padding(.bottom, 14)
            }
            .frame(width: stageW, height: stageH)
            .zIndex(45)
        }
        .frame(width: stageW, height: stageH)
        .clipped()
        }
    }

    @ViewBuilder
    private func melographStatusPod(isOffline: Bool, palette p: SayrPalette) -> some View {
        if isOffline {
            Button {
                state.clearOfflineMelograph()
            } label: {
                Label("Voltar ao Vivo", systemImage: "arrow.uturn.backward")
                    .font(.system(size: 11.5, weight: .semibold))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 9)
                    .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.60 : 0.48, borderAccent: p.brass.opacity(0.55), shadowRadius: 12)
                    .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)
            .fixedSize()
        } else {
            Button {
                state.toggleMic()
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(state.micListening ? p.statusDanger : p.muted.opacity(0.55))
                        .frame(width: 7, height: 7)
                        .shadow(color: state.micListening ? p.statusDanger.opacity(0.75) : .clear, radius: 4)
                    Text(state.micListening ? (state.micCaptureLatencyMs > 0.5 ? "Mic Ativo · \(Int(round(state.micCaptureLatencyMs))) ms" : "Mic Ativo") : "Ativar Mic")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .sayrSmokeGlass(
                    palette: p,
                    cornerRadius: 999,
                    material: .hudWindow,
                    tintOpacity: state.micListening ? 0.36 : (p.isLight ? 0.60 : 0.48),
                    borderAccent: state.micListening ? p.statusDanger.opacity(0.85) : p.brass.opacity(0.45),
                    shadowRadius: 12
                )
                .foregroundStyle(p.ink)
            }
            .buttonStyle(.plain)
            .fixedSize()
        }
    }

    // MARK: - Melograph 2.0 Calm Atelier Empty State (Zero Astrolabe Clutter)

    private func idleAstrolabeSanctuary(entity: ActiveEntitySnapshot, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        VStack(spacing: 12) {
            Text("ESPELHO DE FRASE & COMPANION VOCAL 24-TET")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .tracking(1.6)
                .foregroundStyle(p.brass)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Capsule().fill(p.brass.opacity(0.12)))
                .overlay(Capsule().stroke(p.brass.opacity(0.35), lineWidth: 0.8))

            Text("\(entity.title) em \(state.currentRoot.label)")
                .font(.system(size: 23, weight: .semibold, design: arch.headingDesign))
                .foregroundStyle(p.ink)

            Text("Toque ou cante uma frase para receber o veredito por grau em cents, ou abra o Companion Vocal para vocalizes 24-TET sem piano.")
                .font(.system(size: 12))
                .foregroundStyle(p.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(2.5)
                .frame(maxWidth: 420)

            HStack(spacing: 10) {
                Button {
                    state.toggleMic()
                } label: {
                    Label("Ativar Microfone", systemImage: "mic.fill")
                        .font(.system(size: 11.5, weight: .bold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8.5)
                        .background(Capsule().fill(p.brass))
                        .foregroundStyle(p.ground)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        ui.dockMode = 1
                    }
                } label: {
                    Label(SayrStrings.t("melo.flow.vocal", lang: state.appLanguage), systemImage: "waveform.and.mic")
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8.5)
                        .background(Capsule().fill(p.micro.opacity(0.18)))
                        .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.9))
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                Button {
                    state.importAudioForMelographPanel()
                } label: {
                    Label("Importar Áudio", systemImage: "waveform.badge.plus")
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8.5)
                        .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.56 : 0.44, shadowRadius: 8)
                        .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(22)
        .sayrSmokeGlass(palette: p, cornerRadius: 20, material: .hudWindow, tintOpacity: p.isLight ? 0.70 : 0.60, borderAccent: p.brass.opacity(0.28), shadowRadius: 20)
    }

    // MARK: - Celestial V7 Smoked-Mirror Strobe Deviation HUD (Native Vibrancy + Metal)

    private func opticalLoupeBadge(sample: PitchSample, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let c = sample.centsDeviation
        let emeraldLock = abs(c) <= 4.0
        let inCorridor = abs(c) <= 15.0
        let accent = emeraldLock ? p.statusOk : (inCorridor ? p.brass : p.micro)

        return VStack(spacing: 4) {
            ZStack {
                Canvas { ctx, sz in
                    let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                    let r = min(sz.width, sz.height) * 0.45
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)), with: .color(p.line.opacity(0.45)), lineWidth: 1.0)
                    let r15 = r * (15.0 / 55.0)
                    ctx.fill(Path(ellipseIn: CGRect(x: center.x - r15, y: center.y - r15, width: r15 * 2, height: r15 * 2)), with: .color(p.statusOk.opacity(0.14)))
                    ctx.stroke(Path(ellipseIn: CGRect(x: center.x - r15, y: center.y - r15, width: r15 * 2, height: r15 * 2)), with: .color(p.statusOk.opacity(0.45)), style: StrokeStyle(lineWidth: 0.8, dash: [2, 2]))
                    let r4 = max(4.0, r * (4.0 / 55.0))
                    ctx.fill(Path(ellipseIn: CGRect(x: center.x - r4, y: center.y - r4, width: r4 * 2, height: r4 * 2)), with: .color(p.statusOk.opacity(emeraldLock ? 0.48 : 0.22)))

                    var cross = Path()
                    cross.move(to: CGPoint(x: center.x - r, y: center.y))
                    cross.addLine(to: CGPoint(x: center.x + r, y: center.y))
                    ctx.stroke(cross, with: .color(p.statusOk.opacity(0.65)), lineWidth: 1.0)

                    let clamped = max(-55.0, min(55.0, c))
                    let dy = -CGFloat(clamped / 55.0) * (r * 0.90)
                    let beadPt = CGPoint(x: center.x, y: center.y + dy)
                    ctx.fill(Path(ellipseIn: CGRect(x: beadPt.x - 10, y: beadPt.y - 10, width: 20, height: 20)), with: .radialGradient(Gradient(colors: [accent.opacity(0.45), Color.clear]), center: beadPt, startRadius: 1, endRadius: 10))
                    ctx.fill(Path(ellipseIn: CGRect(x: beadPt.x - 4.5, y: beadPt.y - 4.5, width: 9, height: 9)), with: .color(accent))
                    ctx.stroke(Path(ellipseIn: CGRect(x: beadPt.x - 4.5, y: beadPt.y - 4.5, width: 9, height: 9)), with: .color(Color(hex: 0xFFFDF8)), lineWidth: 1.2)
                }
                .drawingGroup()
                .frame(width: 96, height: 96)
            }

            Text(String(format: "LUPA ±55¢ · %+.1f¢", c))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(accent)
        }
        .padding(10)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 18,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.68 : 0.56,
            borderAccent: emeraldLock ? p.statusOk.opacity(0.85) : accent.opacity(0.42),
            shadowRadius: 14
        )
    }

    private func celestialStrobeHud(
        cursorSample: PitchSample?,
        cents: Double,
        komas: Double,
        accuracyPct: Int,
        samplesCount: Int,
        vibratoSigmaCents: Double?,
        ornamentLabel: String?,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let active = cursorSample != nil
        let emeraldLock = active && abs(cents) <= 4.0
        let inTune = active && abs(cents) <= 15.0
        let lockBadge: String = {
            guard active else { return "AGUARDANDO" }
            if emeraldLock { return "◆ CRAVADO ±4¢" }
            if inTune { return "NO CORREDOR ±15¢" }
            return cents < 0 ? "▲ SUBIR AFINAÇÃO" : "▼ DESCER AFINAÇÃO"
        }()
        let badgeColor: Color = emeraldLock ? p.statusOk : (inTune ? p.brass : p.micro)

        return HStack(spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(cursorSample?.noteLabel ?? state.lastPlayedLabel)
                    .font(.system(size: 23, weight: .bold, design: arch.headingDesign))
                    .foregroundStyle(emeraldLock ? p.statusOk : (inTune ? p.brass : p.ink))
                    .shadow(color: emeraldLock ? p.statusOk.opacity(0.45) : .clear, radius: 6)
                    .frame(minWidth: 52, alignment: .leading)

                VStack(alignment: .leading, spacing: 1) {
                    Text(cursorSample.map { String(format: "%.2f Hz", $0.frequencyHz) } ?? (state.lastPlayedHz > 0 ? String(format: "%.2f Hz", state.lastPlayedHz) : "— Hz"))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.ink)
                    Text(lockBadge)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(active ? badgeColor : p.muted)
                }
            }

            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, sz in
                    let w = sz.width
                    let h = sz.height
                    let midX = w / 2
                    let trackRect = CGRect(x: 6, y: 6, width: max(20, w - 12), height: h - 12)
                    let clipPath = Path(roundedRect: trackRect, cornerRadius: 8)
                    ctx.fill(clipPath, with: .color(p.control.opacity(p.isLight ? 0.55 : 0.72)))

                    ctx.drawLayer { layer in
                        layer.clip(to: clipPath)
                        let speed = active ? (emeraldLock ? 0.0 : cents * 1.45) : 0.0
                        let spacing: CGFloat = 18.0
                        let phase = CGFloat((t * speed).truncatingRemainder(dividingBy: Double(spacing)))
                        let bandColor = emeraldLock ? p.statusOk.opacity(0.24) : (inTune ? p.brass.opacity(0.18) : (active ? p.micro.opacity(0.16) : p.muted.opacity(0.06)))
                        var x = -spacing * 2 + phase
                        while x < w + spacing * 2 {
                            var stripe = Path()
                            stripe.move(to: CGPoint(x: x, y: h))
                            stripe.addLine(to: CGPoint(x: x + 8, y: h))
                            stripe.addLine(to: CGPoint(x: x + 16, y: 0))
                            stripe.addLine(to: CGPoint(x: x + 8, y: 0))
                            stripe.closeSubpath()
                            layer.fill(stripe, with: .color(bandColor))
                            x += spacing
                        }
                    }

                    let tolW = trackRect.width * (30.0 / 100.0)
                    let tolRect = CGRect(x: midX - tolW / 2, y: trackRect.minY, width: tolW, height: trackRect.height)
                    ctx.fill(Path(roundedRect: tolRect, cornerRadius: 4), with: .color(p.statusOk.opacity(inTune ? 0.20 : 0.10)))
                    let lockW = trackRect.width * (8.0 / 100.0)
                    let lockRect = CGRect(x: midX - lockW / 2, y: trackRect.minY, width: lockW, height: trackRect.height)
                    ctx.fill(Path(roundedRect: lockRect, cornerRadius: 3), with: .color(p.statusOk.opacity(emeraldLock ? 0.42 : 0.16)))

                    for tickC in [-25.0, -15.0, 15.0, 25.0] {
                        let tx = midX + CGFloat(tickC / 50.0) * (trackRect.width / 2)
                        var tk = Path()
                        tk.move(to: CGPoint(x: tx, y: trackRect.maxY - 5))
                        tk.addLine(to: CGPoint(x: tx, y: trackRect.maxY))
                        ctx.stroke(tk, with: .color(p.muted.opacity(0.55)), lineWidth: 0.9)
                    }

                    var midLine = Path()
                    midLine.move(to: CGPoint(x: midX, y: trackRect.minY))
                    midLine.addLine(to: CGPoint(x: midX, y: trackRect.maxY))
                    ctx.stroke(midLine, with: .color(p.statusOk.opacity(0.92)), lineWidth: 1.5)

                    if active {
                        let clamped = max(-50.0, min(50.0, cents))
                        let nx = midX + CGFloat(clamped / 50.0) * (trackRect.width / 2)
                        let needleColor = emeraldLock ? p.statusOk : (inTune ? p.brass : p.micro)
                        let glowRect = CGRect(x: nx - 5.5, y: 2.5, width: 11, height: h - 5)
                        ctx.fill(Path(roundedRect: glowRect, cornerRadius: 5.5), with: .color(needleColor.opacity(0.38)))
                        let needleRect = CGRect(x: nx - 1.5, y: 2.5, width: 3, height: h - 5)
                        ctx.fill(Path(roundedRect: needleRect, cornerRadius: 1.5), with: .color(needleColor))
                    }

                    ctx.stroke(clipPath, with: .color(p.line.opacity(0.45)), lineWidth: 0.8)
                }
            }
            .drawingGroup()
            .frame(maxWidth: 320)
            .frame(height: 36)

            HStack(spacing: 8) {
                hudMetricPill(kicker: "CENTS", value: active ? String(format: "%+.1f¢", cents) : "—", color: badgeColor, palette: p)
                hudMetricPill(kicker: "KOMAS (H)", value: active ? String(format: "%+.2fk", komas) : "—", color: p.accentBlue, palette: p)
                hudMetricPill(kicker: "PRECISÃO", value: samplesCount > 0 ? "\(accuracyPct)%" : "—", color: accuracyPct >= 75 ? p.statusOk : p.brass, palette: p)
                let sigmaColor: Color = { guard let s = vibratoSigmaCents else { return p.muted }; return s <= 8.0 ? p.statusOk : (s <= 16.0 ? p.brass : p.micro) }()
                hudMetricPill(kicker: "VIBRATO σ", value: vibratoSigmaCents != nil ? String(format: "±%.1f¢", vibratoSigmaCents!) : "—", color: sigmaColor, palette: p)
                if let orn = ornamentLabel {
                    hudMetricPill(kicker: "ORNAMENTO", value: orn, color: p.brass, palette: p)
                }
                if !state.activeLiveJinsLabel.isEmpty {
                    hudMetricPill(kicker: "JINS ATIVO", value: state.activeLiveJinsLabel, color: p.micro, palette: p)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.64 : 0.52,
            borderAccent: emeraldLock ? p.statusOk.opacity(0.88) : (inTune ? p.brass.opacity(0.60) : nil),
            shadowRadius: emeraldLock ? 22 : 18
        )
    }

    private func hudMetricPill(kicker: String, value: String, color: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(kicker)
                .font(.system(size: 8, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(p.muted)
            Text(value)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(p.ink.opacity(0.10), lineWidth: 0.75))
    }

    // MARK: - Floating Right-Side Diagnostics Drawer (.sayr-drawer)

    private func diagnosticsDrawer(
        entity: ActiveEntitySnapshot,
        activeSamples: [PitchSample],
        accuracyPct: Int,
        avgAbsCents: Double,
        vibratoRateHz: Double?,
        palette p: SayrPalette,
        arch: SayrArchitecture
    ) -> some View {
        let sheetRadius: CGFloat = arch.cardRadius == 0 ? 0 : max(18, min(24, arch.cardRadius + 8))
        let hist = state.analytics.intonationSummary(for: state.maqamId)

        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DIAGNÓSTICO DE ENTONAÇÃO")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                    Text("\(entity.title) · \(state.currentRoot.label)")
                        .font(.system(size: 13.5, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.drawerOpen = false }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.muted)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(p.ink.opacity(0.08)))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                drawerKpi(label: "±15¢", value: activeSamples.isEmpty ? "—" : "\(accuracyPct)%", color: accuracyPct >= 75 ? p.statusOk : p.brass, palette: p)
                drawerKpi(label: "ESTAB. JINS", value: state.melographOverallStability > 0 ? "\(state.melographOverallStability)%" : "—", color: state.melographOverallStability >= 75 ? p.statusOk : p.brass, palette: p)
                drawerKpi(label: "ERRO MÉDIO", value: activeSamples.isEmpty ? "—" : String(format: "±%.1f¢", avgAbsCents), color: p.ink, palette: p)
            }

            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("HISTÓRICO LOCAL")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(p.muted)
                    Text(hist.sessions > 0 ? "\(hist.sessions)x · Média \(hist.avgAccuracy)% · Recorde \(hist.bestAccuracy)%" : "Sem sessões salvas ainda")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(hist.sessions > 0 ? p.ink : p.muted)
                }
                Spacer()
                if activeSamples.count >= 4 {
                    Button("Salvar") {
                        state.analytics.recordIntonation(
                            maqamId: state.maqamId,
                            maqamName: entity.title,
                            rootLabel: state.currentRoot.label,
                            accuracyPct: accuracyPct,
                            avgAbsCents: avgAbsCents,
                            sampleCount: activeSamples.count,
                            vibratoHz: vibratoRateHz
                        )
                        state.whisper("Sessão salva no histórico (\(accuracyPct)% em \(entity.title))")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(p.brass)
                    .controlSize(.mini)
                }
            }

            Rectangle().fill(p.line.opacity(0.34)).frame(height: 0.8)

            // v31.0 Analisador de Maqam & Intiqal v2 Offline + Exportação CSV/JSON/MusicXML
            let detected = state.detectMaqamFromSamples(activeSamples)
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("ANALISADOR MAQAM & INTIQAL v2")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(p.micro)
                    Spacer()
                    Button("Analisar Sayr") {
                        state.runIntiqalTimelineAnalysis()
                    }
                    .font(.system(size: 8.5, weight: .bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(p.micro.opacity(0.22)))
                    .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.7))
                    .foregroundStyle(p.micro)
                    .buttonStyle(.plain)
                }
                if activeSamples.count >= 4 {
                    HStack(spacing: 4) {
                        Button("CSV") { state.exportMelographCSVPanel() }
                            .font(.system(size: 8.5, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(p.brass.opacity(0.18)))
                            .foregroundStyle(p.brass)
                            .buttonStyle(.plain)
                        Button("JSON") { state.exportMelographJSONPanel() }
                            .font(.system(size: 8.5, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(p.micro.opacity(0.18)))
                            .foregroundStyle(p.micro)
                            .buttonStyle(.plain)
                        Button("MusicXML") { state.transcribeMelographToMusicXmlPanel() }
                            .font(.system(size: 8.5, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(p.accentBlue.opacity(0.18)))
                            .foregroundStyle(p.accentBlue)
                            .buttonStyle(.plain)
                        Button("→ Motif") { state.sendMelographTranscriptionToMotifAndLooper() }
                            .font(.system(size: 8.5, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(p.statusOk.opacity(0.18)))
                            .foregroundStyle(p.statusOk)
                            .buttonStyle(.plain)
                        Spacer()
                    }
                }
                if let rep = state.intiqalReport, !rep.segments.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(String(format: "Segmentos: %d · Modulações: %d · %.1fs", rep.segments.count, rep.modulationCount, rep.totalDurationSec))
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        ForEach(rep.segments.prefix(4)) { seg in
                            Button {
                                state.melographCursorSec = seg.startSec
                                state.modulateTo(seg.maqamId)
                            } label: {
                                HStack(spacing: 5) {
                                    Text(seg.isModulation ? "INTIQAL" : "SAYR")
                                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1.5)
                                        .background(Capsule().fill((seg.isModulation ? p.micro : p.brass).opacity(0.20)))
                                        .foregroundStyle(seg.isModulation ? p.micro : p.brass)
                                    Text(seg.maqamName)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(String(format: "%.1f–%.1fs · %d%%", seg.startSec, seg.endSec, seg.confidencePct))
                                        .font(.system(size: 8.5, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(RoundedRectangle(cornerRadius: 7).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                            }
                            .buttonStyle(.plain)
                        }
                        if !rep.jinsDwell.isEmpty {
                            HStack(spacing: 4) {
                                ForEach(rep.jinsDwell.prefix(3)) { d in
                                    Text("\(d.jinsName) \(d.sharePct)%")
                                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(p.accentBlue.opacity(0.14)))
                                        .foregroundStyle(p.accentBlue)
                                }
                            }
                        }
                    }
                } else if detected.isEmpty {
                    Text("Toque ou importe ao menos 5 amostras para identificar o Maqam e traçar modulações (Intiqal).")
                        .font(.system(size: 9.5))
                        .foregroundStyle(p.muted)
                } else {
                    HStack(spacing: 5) {
                        ForEach(detected) { match in
                            Button {
                                state.modulateTo(match.maqam.id)
                            } label: {
                                VStack(spacing: 1) {
                                    Text(match.maqam.name)
                                        .font(.system(size: 10, weight: .semibold, design: arch.headingDesign))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Text("\(match.scorePct)%")
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(match.scorePct >= 80 ? p.statusOk : p.brass)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .padding(.horizontal, 4)
                                .background(RoundedRectangle(cornerRadius: 8).fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(match.maqam.id == state.maqamId ? p.brass.opacity(0.65) : p.ink.opacity(0.10), lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Rectangle().fill(p.line.opacity(0.34)).frame(height: 0.8)

            SayrMelographIntiqalProPanel(state: state)

            Rectangle().fill(p.line.opacity(0.34)).frame(height: 0.8)

            MelographTakeLabAndPolyCQTView(state: state)

            Rectangle().fill(p.line.opacity(0.34)).frame(height: 0.8)

            Text("DESEMPENHO POR GRAU (CLIQUE PARA OUVIR)")
                .font(.system(size: 9, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(p.muted)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 6) {
                    ForEach(Array(entity.steps24.enumerated()), id: \.offset) { idx, step in
                        let note = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                        let deg = idx < entity.degrees.count ? entity.degrees[idx] : "\(idx + 1)"
                        let isMicro = step % 2 != 0

                        let matching = activeSamples.filter { s in
                            let nearestQ = Int(round(s.quarterTone))
                            let rel = ((nearestQ - state.rootQ) % 24 + 24) % 24
                            return rel == step
                        }
                        let degAvg = matching.isEmpty ? 0.0 : (matching.reduce(0.0) { $0 + $1.centsDeviation } / Double(matching.count))
                        let degOkPct = matching.isEmpty ? 0 : Int(round(Double(matching.filter { abs($0.centsDeviation) <= 15.0 }.count) / Double(matching.count) * 100.0))

                        Button {
                            state.playNote(quarterTone: state.playbackBaseOctaveQ() + state.rootQ + step, velocity: 0.85, recordToMotif: false)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(deg)
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                        .frame(width: 24, alignment: .leading)
                                    Text(note)
                                        .font(.system(size: 12, weight: .bold, design: arch.headingDesign))
                                        .foregroundStyle(isMicro ? p.micro : p.ink)
                                    Spacer()
                                    if matching.isEmpty {
                                        Text("Sem leitura")
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(p.muted.opacity(0.75))
                                    } else {
                                        Text(String(format: "%+.1f¢ · %d%%", degAvg, degOkPct))
                                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(abs(degAvg) <= 15.0 ? p.statusOk : p.micro)
                                    }
                                }

                                GeometryReader { barGeo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(p.line.opacity(0.28))
                                        if !matching.isEmpty {
                                            Capsule()
                                                .fill(degOkPct >= 75 ? p.statusOk : (degOkPct >= 45 ? p.brass : p.micro))
                                                .frame(width: max(4, barGeo.size.width * CGFloat(degOkPct) / 100.0))
                                        }
                                    }
                                }
                                .frame(height: 4)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(isMicro ? p.micro.opacity(0.42) : p.ink.opacity(0.10), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 304)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: sheetRadius,
            material: .popover,
            tintOpacity: p.isLight ? 0.68 : 0.58,
            shadowRadius: 24
        )
    }

    private func drawerKpi(label: String, value: String, color: Color, palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(p.muted)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(p.ink.opacity(0.10), lineWidth: 0.75))
    }

    // MARK: - Bottom Floating Liquid-Glass Dock (Native NSVisualEffectView)

    private func floatingGlassDock(isOffline: Bool, entity: ActiveEntitySnapshot, maxWidth: CGFloat, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let activeLayersCount = (ui.showLoupe ? 1 : 0) + (ui.showGhostSayr ? 1 : 0) + (ui.showHistogram ? 1 : 0) + (state.melographShowSpectrogram ? 1 : 0) + (ui.refDeckOpen ? 1 : 0)

        let dockPill = HStack(spacing: 8) {
            // Grupo 1: Lente Óptica (3 modos)
            HStack(spacing: 2) {
                lensPill("Linear", icon: "waveform.path.ecg", active: ui.lens == 0, palette: p) { withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { ui.lens = 0 } }
                lensPill("Polar", icon: "circle.dashed", active: ui.lens == 1, palette: p) { withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { ui.lens = 1 } }
                lensPill("Microscópio", icon: "scope", active: ui.lens == 2, palette: p) { withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { ui.lens = 2 } }
            }

            Rectangle().fill(p.line.opacity(0.42)).frame(width: 1, height: 18)

            // Grupo 2: Fluxo de Estúdio (3 modos)
            HStack(spacing: 2) {
                lensPill("Espelho", icon: "waveform", active: ui.dockMode == 0, palette: p) {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        ui.dockMode = 0
                    }
                }
                lensPill("Vocal", icon: "waveform.and.mic", active: ui.dockMode == 1, palette: p) {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        ui.dockMode = 1
                        ui.lens = 0
                    }
                }
                lensPill("Gravação", icon: "slowmo", active: ui.dockMode == 2, palette: p) {
                    ui.dockMode = 2
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        ui.refDeckOpen = true
                        ui.drawerOpen = true
                    }
                }
            }

            Rectangle().fill(p.line.opacity(0.42)).frame(width: 1, height: 18)

            // Grupo 3: Camadas & Ferramentas agrupadas + Ações Diretas
            Menu {
                if ui.lens == 0 {
                    Button {
                        ui.showLoupe.toggle()
                    } label: {
                        Label(ui.showLoupe ? "Lupa ±55¢ ✓" : "Lupa ±55¢", systemImage: "magnifyingglass.circle")
                    }
                    Button {
                        ui.showGhostSayr.toggle()
                    } label: {
                        Label(ui.showGhostSayr ? "Ghost Sayr ✓" : "Ghost Sayr", systemImage: "sparkles")
                    }
                    Button {
                        ui.showHistogram.toggle()
                    } label: {
                        Label(ui.showHistogram ? "Histograma ✓" : "Histograma", systemImage: "chart.bar.xaxis")
                    }
                    Button {
                        state.melographShowSpectrogram.toggle()
                    } label: {
                        Label(state.melographShowSpectrogram ? "Espectrograma ✓" : "Espectrograma", systemImage: "waveform.path.ecg.rectangle")
                    }
                    Divider()
                }
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.refDeckOpen.toggle() }
                } label: {
                    Label(ui.refDeckOpen ? "Áudio de Referência (Loop A–B) ✓" : "Áudio de Referência (Loop A–B)", systemImage: "slowmo")
                }
                Button {
                    state.runIntiqalTimelineAnalysis()
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.drawerOpen = true }
                } label: {
                    Label("Analisar Modulações (Intiqal)", systemImage: "point.3.connected.trianglepath.dotted")
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "square.3.layers.3d")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text("Camadas (\(activeLayersCount))")
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(p.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                .overlay(Capsule().stroke(p.line.opacity(0.40), lineWidth: 0.85))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help("Alternar Lupa, Ghost Sayr, Histograma, Espectrograma, Áudio de Referência e Intiqal")

            Button {
                state.melographFrozen.toggle()
            } label: {
                Label(state.melographFrozen ? "Retomar" : "Congelar", systemImage: state.melographFrozen ? "play.fill" : "pause.fill")
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 9.5)
                    .padding(.vertical, 5.5)
                    .background(Capsule().fill(state.melographFrozen ? p.accentBlue.opacity(0.20) : Color.clear))
                    .overlay(Capsule().stroke(state.melographFrozen ? p.accentBlue.opacity(0.65) : p.line.opacity(0.32), lineWidth: 0.85))
                    .foregroundStyle(state.melographFrozen ? p.accentBlue : p.ink)
            }
            .buttonStyle(.plain)
            .fixedSize()

            Button {
                state.pitchHistory.removeAll()
                state.melographOnsets.removeAll()
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.muted)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
            }
            .buttonStyle(.plain)
            .help("Limpar traçado")

            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.drawerOpen.toggle() }
            } label: {
                Label("Diagnóstico", systemImage: "chart.bar.doc.horizontal")
                    .font(.system(size: 10.5, weight: ui.drawerOpen ? .bold : .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .background(Capsule().fill(ui.drawerOpen ? p.brass.opacity(0.20) : Color.clear))
                    .overlay(Capsule().stroke(ui.drawerOpen ? p.brass.opacity(0.62) : p.line.opacity(0.35), lineWidth: 0.85))
                    .foregroundStyle(ui.drawerOpen ? p.brass : p.ink)
            }
            .buttonStyle(.plain)
            .fixedSize()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.66 : 0.56,
            borderAccent: p.brass.opacity(0.38),
            shadowRadius: 18
        )

        return VStack(spacing: 6) {
            if ui.lens == 0 && (isOffline || state.melographFrozen) {
                HStack(spacing: 8) {
                    Text("ZOOM \(String(format: "%.1fx", state.melographZoom))")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Slider(value: $state.melographZoom, in: 1.0...6.0)
                        .frame(width: 90)
                        .tint(p.brass)
                    if state.melographZoom > 1.05 {
                        Slider(value: $state.melographScroll, in: 0.0...1.0)
                            .frame(width: 80)
                            .tint(p.micro)
                    }
                    Button {
                        state.autoCalibrateA4FromOffline()
                    } label: {
                        Text("Auto-A4")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(p.brass.opacity(0.18)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.8))
                            .foregroundStyle(p.brass)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.62 : 0.52, shadowRadius: 12)
            }

            ViewThatFits(in: .horizontal) {
                dockPill
                    .frame(maxWidth: .infinity, alignment: .center)
                ScrollView(.horizontal, showsIndicators: false) {
                    dockPill
                }
                .frame(maxWidth: maxWidth)
            }
        }
    }

    private func pickNextCallAndLockTarget(entity: ActiveEntitySnapshot) {
        let candidates = entity.steps24.filter { $0 != ui.targetStepQ }
        let chosen = candidates.randomElement() ?? (entity.steps24.first ?? 0)
        ui.targetStepQ = chosen
        ui.lastCountedTargetQ = nil
        let targetQ = 96 + state.rootQ + chosen
        state.playNote(quarterTone: targetQ, velocity: 0.88, recordToMotif: false)
    }

    // MARK: - 4 Floating Popovers (5-Entity Parity)

    @ViewBuilder
    private func melographPopoverContent(index: Int, isOffline: Bool, palette p: SayrPalette) -> some View {
        switch index {
        case 0:
            SayrEntityCatalogBrowser(
                state: state,
                showModulation: false,
                showRootControls: true,
                onSelect: { capsule.close() }
            )
        case 1:
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], alignment: .leading, spacing: 10) {
                    SayrPopoverField("Temperamento", palette: p) {
                        Picker("Temperamento", selection: Binding(
                            get: { state.temperament },
                            set: { state.selectTemperament($0) }
                        )) {
                            ForEach(TemperamentProfile.allCases) { prof in
                                Text(prof.name).tag(prof)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    SayrPopoverField("Comparar com (A/B)", palette: p) {
                        Picker("Comparar com", selection: $state.melographCompareTemperament) {
                            Text("Nenhum").tag(TemperamentProfile?.none)
                            ForEach(TemperamentProfile.allCases) { prof in
                                Text(prof.name).tag(Optional(prof))
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                SayrPopoverField("Calibração A4 (\(String(format: "%.1f", state.a4Hz)) Hz)", palette: p) {
                    Slider(value: $state.a4Hz, in: 415...446, step: 0.5)
                        .tint(p.brass)
                        .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                }
            }
        case 2:
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    SayrPopoverField("Dispositivo CoreAudio", palette: p) {
                        HStack(spacing: 6) {
                            Picker("Entrada", selection: Binding(
                                get: { state.selectedInputDeviceID },
                                set: { state.selectInputDevice($0) }
                            )) {
                                Text("Padrão do Sistema").tag(AudioDeviceID(0))
                                ForEach(state.availableInputDevices) { dev in
                                    Text("\(dev.name) (\(dev.channelCount)ch)").tag(dev.id)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: 230)

                            Button {
                                state.refreshInputDevices()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 10.5, weight: .semibold))
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .help("Atualizar lista de interfaces de áudio")
                        }
                    }

                    SayrPopoverField("Canal de Entrada", palette: p) {
                        HStack(spacing: 4) {
                            ForEach(MicInputChannelMode.allCases) { mode in
                                SayrPopoverChip(mode.label, isActive: state.micPreprocess.channelMode == mode, palette: p) {
                                    state.micPreprocess.channelMode = mode
                                    state.syncMicPreprocess()
                                }
                            }
                        }
                    }

                    Spacer()
                }

                HStack(spacing: 10) {
                    SayrPopoverField("Perfil Acústico (YIN + HPF)", palette: p) {
                        HStack(spacing: 4) {
                            ForEach(MicAcousticProfile.allCases) { prof in
                                SayrPopoverChip(prof.shortLabel, isActive: state.micPreprocess.profile == prof, palette: p, accent: p.micro) {
                                    state.applyMicAcousticProfile(prof)
                                }
                            }
                        }
                    }

                    Spacer()

                    Button {
                        state.calibrateRoomNoiseFloor()
                    } label: {
                        Label(state.isCalibratingRoom ? "Calibrando..." : "Calibrar Sala", systemImage: "waveform.badge.magnifyingglass")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(p.accentBlue)
                    .controlSize(.small)
                    .disabled(state.isCalibratingRoom)
                    .accessibilityLabel("Calibrar piso de ruído ambiente da sala")
                }

                HStack(spacing: 14) {
                    Toggle("HPF \(Int(state.micPreprocess.hpfCutoffHz))Hz", isOn: Binding(
                        get: { state.micPreprocess.hpfEnabled },
                        set: { state.micPreprocess.hpfEnabled = $0; state.syncMicPreprocess() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .font(.system(size: 10.5, weight: .semibold))

                    Slider(value: Binding(
                        get: { state.micPreprocess.hpfCutoffHz },
                        set: { state.micPreprocess.hpfCutoffHz = $0; state.syncMicPreprocess() }
                    ), in: 60...120, step: 5)
                    .frame(width: 90)
                    .tint(p.brass)
                    .disabled(!state.micPreprocess.hpfEnabled)

                    Toggle("Gate \(Int(state.micPreprocess.noiseGateThresholdDb))dB", isOn: Binding(
                        get: { state.micPreprocess.noiseGateEnabled },
                        set: { state.micPreprocess.noiseGateEnabled = $0; state.syncMicPreprocess() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .font(.system(size: 10.5, weight: .semibold))

                    Slider(value: Binding(
                        get: { state.micPreprocess.noiseGateThresholdDb },
                        set: { state.micPreprocess.noiseGateThresholdDb = $0; state.syncMicPreprocess() }
                    ), in: -65...(-20), step: 1)
                    .frame(width: 90)
                    .tint(p.micro)
                    .disabled(!state.micPreprocess.noiseGateEnabled)

                    // Live Pre-YIN Peak / RMS / Clip Meter
                    HStack(spacing: 5) {
                        GeometryReader { mGeo in
                            let rmsFrac = CGFloat(min(1.0, max(0.0, state.micInputRms * 3.2)))
                            let peakFrac = CGFloat(min(1.0, max(0.0, state.micInputPeak)))
                            ZStack(alignment: .leading) {
                                Capsule().fill(p.ink.opacity(0.12))
                                Capsule().fill(p.statusOk.opacity(0.85)).frame(width: mGeo.size.width * rmsFrac)
                                Rectangle().fill(state.micInputClipped ? p.statusDanger : p.brass).frame(width: 2.5).offset(x: max(0, mGeo.size.width * peakFrac - 2))
                            }
                        }
                        .frame(width: 78, height: 7)
                        Text(state.micInputClipped ? "CLIP" : String(format: "%.0f%%", min(100, state.micInputPeak * 100)))
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(state.micInputClipped ? p.statusDanger : p.muted)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        capsule.close()
                        state.importAudioForMelographPanel()
                    } label: {
                        Label("Importar Áudio...", systemImage: "waveform.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(p.brass)
                    .controlSize(.small)

                    if state.lastTake != nil {
                        Button("Analisar Último Take") {
                            capsule.close()
                            state.analyzeLatestTakeInMelograph()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    if isOffline {
                        Button("Auto-Calibrar A4") {
                            capsule.close()
                            state.autoCalibrateA4FromOffline()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        Button("Voltar ao Vivo") {
                            capsule.close()
                            state.clearOfflineMelograph()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Spacer()
                }
            }
        default:
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 10) {
                    Toggle("Drone 3:2", isOn: Binding(
                        get: { state.droneEnabled },
                        set: { _ in state.toggleDrone() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    Spacer()

                    Menu {
                        Button("Curva Vetorial (SVG)...") { capsule.close(); state.exportMelographSVGPanel() }
                        Button("Transcrição 24-TET (MusicXML)...") { capsule.close(); state.transcribeMelographToMusicXmlPanel() }
                        Button("Áudio Estéreo (WAV 24-bit)...") { capsule.close(); state.exportActiveSequenceWav24Panel() }
                        Button("Folha de Estudo (PDF)...") { capsule.close(); state.exportVectorPDFPanel() }
                        Button("Captura Alta Resolução (PNG)...") { capsule.close(); state.exportSnapshotPNGPanel() }
                        if state.lastTake != nil {
                            Divider()
                            Button("Último Take Gravado (.WAV)...") { capsule.close(); state.exportWavPanel() }
                        }
                        Divider()
                        Menu("Avançado (Pesquisa / Dados)") {
                            Button("Curva de Pitch (CSV)...") { capsule.close(); state.exportMelographCSVPanel() }
                            Button("Curva de Pitch (JSON)...") { capsule.close(); state.exportMelographJSONPanel() }
                        }
                    } label: {
                        Label("Exportar…", systemImage: "square.and.arrow.up")
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(p.brass))
                            .foregroundStyle(p.ground)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }

                HStack(spacing: 8) {
                    Label("Ponte .sayrpack/v3", systemImage: "icloud.and.arrow.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.brass)
                    Button("Sync iCloud ↑") { state.syncSayrPackToSharedFolder() }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    Button("Puxar iCloud ↓") { state.pullSayrPackFromSharedFolder() }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    if !state.lastCloudSyncStatus.isEmpty {
                        Text(state.lastCloudSyncStatus)
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(p.statusOk)
                    }
                    Spacer()
                }
            }
        }
    }

    private func lensPill(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10, weight: active ? .semibold : .medium))
                .lineLimit(1)
                .padding(.horizontal, 8.5)
                .padding(.vertical, 5)
                .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.22 : 0.20) : Color.clear))
                .overlay(Capsule().stroke(active ? p.brass.opacity(0.62) : Color.clear, lineWidth: 0.85))
                .foregroundStyle(active ? p.ink : p.muted)
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    func handleCanvasScrub(at loc: CGPoint, in size: CGSize, samples: [PitchSample], audition: Bool) {
        guard !samples.isEmpty else { return }
        let padL: CGFloat = 58
        let padR: CGFloat = 20
        let plotW = max(10, size.width - padL - padR)
        let normX = max(0.0, min(1.0, Double((loc.x - padL) / plotW)))

        let totalCount = samples.count
        let visibleCount = max(2, Int(round(Double(totalCount) / max(1.0, state.melographZoom))))
        let maxStart = max(0, totalCount - visibleCount)
        let startIdx = Int(round(Double(maxStart) * state.melographScroll))
        let targetIdx = min(totalCount - 1, startIdx + Int(round(normX * Double(visibleCount - 1))))
        let sample = samples[targetIdx]
        state.melographCursorSec = sample.timestamp
        if audition {
            state.audio.playPluck(frequencyHz: sample.frequencyHz, velocity: 0.80)
        }
    }
}
