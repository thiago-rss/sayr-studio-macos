import Combine
import CoreAudio
import SwiftUI

private final class MelographPortalUI: ObservableObject {
    @Published var lens: Int = 0 // 0 = Linear, 1 = Polar 360°, 2 = Microscópio ±105¢
    @Published var dockMode: Int = 0 // 0 = Ao Vivo, 1 = Ouvir e Cravar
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
    @StateObject private var ui = MelographPortalUI()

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
        let targetNoteLabel = MicrotonalTheory.noteLabel(forQuarterTone: targetAbsQ)
        let targetLocked: Bool = {
            guard ui.dockMode == 1, let cur = cursorSample else { return false }
            return abs(cur.quarterTone - Double(targetAbsQ)) <= 0.30
        }()

        // CELESTIAL V7: Full-Bleed Edge-to-Edge Optical Sanctuary (Metal GPU + Native NSVisualEffectView)
        ZStack {
            // Subtle ambient radial sanctuary glow
            RadialGradient(
                colors: [p.stageSpot.opacity(0.65), p.stageSpot.opacity(0.14), Color.clear],
                center: .center,
                startRadius: 30,
                endRadius: 540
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
            if showIdleOverlay {
                idleAstrolabeSanctuary(entity: entity, palette: p, arch: arch)
                    .transition(.opacity)
                    .zIndex(15)
            }

            // LAYER 2: Top Floating Chrome (Command Capsule + Contextual Strobe HUD + Call & Lock)
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    SayrCommandCapsuleBar(
                        palette: p,
                        architecture: arch,
                        segments: [
                            SayrCommandSegment(id: 0, icon: "music.note.list", kicker: entity.mode.label, value: "\(entity.shortName) · \(state.currentRoot.label)"),
                            SayrCommandSegment(id: 1, icon: "tuningfork", kicker: "Sistema & A4", value: "\(state.temperament.name) · \(Int(state.a4Hz))Hz"),
                            SayrCommandSegment(id: 2, icon: "mic", kicker: "Captura & Análise", value: isOffline ? "Áudio Offline" : (state.micListening ? "Microfone Ativo" : "Em Espera")),
                            SayrCommandSegment(id: 3, icon: "square.and.arrow.up", kicker: "Drone & Exportar", value: state.droneEnabled ? "Drone Ativo" : "PDF / PNG / WAV")
                        ],
                        controller: capsule
                    ) { idx in
                        melographPopoverContent(index: idx, isOffline: isOffline, palette: p)
                    }
                    .zIndex(60)

                    // Compact Floating Mic / Offline Status Pod (Native Vibrancy)
                    if isOffline {
                        Button {
                            state.clearOfflineMelograph()
                        } label: {
                            Label("Voltar ao Vivo", systemImage: "arrow.uturn.backward")
                                .font(.system(size: 11, weight: .semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.60 : 0.48, borderAccent: p.brass.opacity(0.55), shadowRadius: 12)
                                .foregroundStyle(p.ink)
                        }
                        .buttonStyle(.plain)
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
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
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
                    }

                    // Listen & See Comparative Mode + Pitch Contour CSV/SVG Exporter
                    Button {
                        ui.dockMode = (ui.dockMode == 1) ? 0 : 1
                        if ui.dockMode == 1 {
                            let steps = entity.orderedIntervalsQ.isEmpty ? [0, 4, 7, 10] : Array(entity.orderedIntervalsQ.prefix(4))
                            for (i, q) in steps.enumerated() {
                                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.28) {
                                    state.playNote(quarterTone: 48 + state.rootQ + q, velocity: 0.78, recordToMotif: false)
                                }
                            }
                            state.whisper("Listen & See ativo · repita a frase de \(entity.shortName) (precisão: \(accuracyPct)%)")
                        }
                    } label: {
                        HStack(spacing: 5) {
                            SayrIcon(.earTrainer, size: 13, palette: p, active: ui.dockMode == 1)
                            Text(ui.dockMode == 1 ? "Listen & See · \(accuracyPct)%" : "Listen & See")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .sayrSmokeGlass(
                            palette: p,
                            cornerRadius: 999,
                            material: .hudWindow,
                            tintOpacity: ui.dockMode == 1 ? 0.36 : (p.isLight ? 0.60 : 0.48),
                            borderAccent: ui.dockMode == 1 ? p.statusOk.opacity(0.8) : p.brass.opacity(0.4),
                            shadowRadius: 10
                        )
                        .foregroundStyle(ui.dockMode == 1 ? p.statusOk : p.ink)
                    }
                    .buttonStyle(.plain)

                    Button {
                        exportMelographContour(samples: activeSamples, title: entity.shortName)
                    } label: {
                        HStack(spacing: 4) {
                            SayrIcon(.melograph, size: 13, palette: p, active: false)
                            Text("CSV/SVG")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.60 : 0.48, borderAccent: p.line, shadowRadius: 10)
                        .foregroundStyle(p.ink)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .zIndex(60)

                // Contextual Floating Smoked-Mirror Strobe HUD (Native NSVisualEffectView)
                if showIdleOverlay {
                    HStack(spacing: 8) {
                        Circle().fill(p.brass.opacity(0.82)).frame(width: 6, height: 6)
                        Text(entity.title)
                            .font(.system(size: 11.5, weight: .semibold, design: arch.headingDesign))
                            .foregroundStyle(p.ink)
                        Text("· \(state.currentRoot.label) · \(state.temperament.name) · A4 \(Int(state.a4Hz)) Hz")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    .padding(.horizontal, 15)
                    .padding(.vertical, 6)
                    .sayrSmokeGlass(palette: p, cornerRadius: 999, material: .hudWindow, tintOpacity: p.isLight ? 0.56 : 0.44, shadowRadius: 12)
                    .zIndex(20)
                } else {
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
                    .padding(.horizontal, 24)
                    .zIndex(20)
                }

                // Floating Call & Lock ("Ouvir e Cravar") Pill with Hit Counter
                if ui.dockMode == 1 {
                    HStack(spacing: 12) {
                        Label("OUVIR E CRAVAR", systemImage: "target")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(p.brass)

                        Text("Alvo: \(targetNoteLabel)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(targetLocked ? p.statusOk : p.ink)

                        if targetLocked {
                            Text("CRAVADO ±15¢")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(p.statusOk.opacity(0.22)))
                                .foregroundStyle(p.statusOk)
                        }

                        if ui.targetHits > 0 {
                            Text("Acertos: \(ui.targetHits)")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.statusOk)
                        }

                        Button {
                            state.playNote(quarterTone: targetAbsQ, velocity: 0.88, recordToMotif: false)
                        } label: {
                            Label("Ouvir Alvo", systemImage: "speaker.wave.2.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4.5)
                                .background(Capsule().fill(p.brass.opacity(0.18)))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)

                        Button {
                            if targetLocked && ui.lastCountedTargetQ != targetAbsQ {
                                ui.targetHits += 1
                                ui.lastCountedTargetQ = targetAbsQ
                            }
                            pickNextCallAndLockTarget(entity: entity)
                        } label: {
                            Label("Próxima", systemImage: "forward.fill")
                                .font(.system(size: 10.5, weight: .bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4.5)
                                .background(Capsule().fill(p.brass))
                                .foregroundStyle(p.ground)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7)
                    .sayrSmokeGlass(
                        palette: p,
                        cornerRadius: 999,
                        material: .hudWindow,
                        tintOpacity: p.isLight ? 0.64 : 0.54,
                        borderAccent: targetLocked ? p.statusOk : p.brass.opacity(0.48),
                        shadowRadius: 16
                    )
                    .onChange(of: targetLocked) { _, locked in
                        if locked && ui.lastCountedTargetQ != targetAbsQ {
                            ui.targetHits += 1
                            ui.lastCountedTargetQ = targetAbsQ
                            ui.lastLockBurstAt = Date().timeIntervalSinceReferenceDate
                        }
                    }
                    .zIndex(20)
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

            // LAYER 4: Bottom Floating Liquid-Glass Dock (sayr-dock) + Reference Audio / Loopback Bar
            VStack(spacing: 8) {
                Spacer()
                if ui.refDeckOpen {
                    referenceAudioLoopbackDeck(palette: p, arch: arch)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                floatingGlassDock(isOffline: isOffline, entity: entity, palette: p, arch: arch)
                    .padding(.bottom, 14)
                    .padding(.horizontal, 16)
            }
            .zIndex(45)
        }
    }

    private func referenceAudioLoopbackDeck(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let ref = state.referenceAudio
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Label("ÁUDIO DE REFERÊNCIA & LOOPBACK", systemImage: "waveform.and.magnifyingglass")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)

                Spacer()

                // Smart Taqsim Companion toggle
                Button {
                    state.smartCompanionEnabled.toggle()
                    state.whisper(state.smartCompanionEnabled ? "Acompanhador Inteligente (Auto-Jins) ativado" : "Acompanhador Inteligente desativado")
                } label: {
                    Label(state.smartCompanionEnabled ? "Auto-Jins Ativo" : "Auto-Jins", systemImage: "sparkles")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(state.smartCompanionEnabled ? p.micro.opacity(0.22) : p.ink.opacity(0.06)))
                        .overlay(Capsule().stroke(state.smartCompanionEnabled ? p.micro.opacity(0.6) : p.ink.opacity(0.12), lineWidth: 0.8))
                        .foregroundStyle(state.smartCompanionEnabled ? p.micro : p.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Alternar Acompanhador Inteligente de Modulações")

                if let sug = state.smartCompanionSuggestedMaqam {
                    Text("Sugestão: \(sug)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.statusOk)
                }

                Button {
                    state.loadReferenceAudioPanel()
                } label: {
                    Label(ref.loadedFileName ?? "Carregar Áudio (.wav/.mp3/.m4a)", systemImage: "folder.badge.plus")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.8))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Carregar áudio de referência para estudo lento")
            }

            HStack(spacing: 12) {
                // Play/Stop Reference Audio
                Button {
                    ref.togglePlay()
                } label: {
                    Label(ref.isPlaying ? "Pausar" : "Tocar", systemImage: ref.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(ref.loadedFileName != nil ? p.brass : p.ink.opacity(0.10)))
                        .foregroundStyle(ref.loadedFileName != nil ? p.ground : p.muted)
                }
                .buttonStyle(.plain)
                .disabled(ref.loadedFileName == nil)
                .accessibilityLabel("Reproduzir ou pausar áudio de referência")

                // Pitch-Preserving Slowdown Presets (0.50x .. 1.00x)
                HStack(spacing: 4) {
                    Text("VELOCIDADE:")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(p.muted)
                    ForEach([0.50, 0.75, 0.85, 1.0], id: \.self) { rate in
                        let sel = abs(ref.playbackRate - rate) < 0.03
                        Button {
                            ref.setRate(rate)
                        } label: {
                            Text(String(format: "%.2gx", rate))
                                .font(.system(size: 9.5, weight: sel ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(sel ? p.micro.opacity(0.22) : p.ink.opacity(0.05)))
                                .foregroundStyle(sel ? p.micro : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Loop A-B Toggle
                Button {
                    ref.loopEnabled.toggle()
                } label: {
                    Label("Loop A–B", systemImage: "repeat")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(ref.loopEnabled ? p.accentBlue.opacity(0.22) : p.ink.opacity(0.05)))
                        .overlay(Capsule().stroke(ref.loopEnabled ? p.accentBlue.opacity(0.6) : p.ink.opacity(0.12), lineWidth: 0.8))
                        .foregroundStyle(ref.loopEnabled ? p.accentBlue : p.muted)
                }
                .buttonStyle(.plain)

                if ref.loopEnabled {
                    HStack(spacing: 6) {
                        Text("A \(Int(ref.loopStartFrac * 100))%")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Slider(value: Binding(get: { ref.loopStartFrac }, set: { ref.setLoopBounds(startFrac: $0, endFrac: ref.loopEndFrac) }), in: 0.0...0.90)
                            .frame(width: 65)
                            .tint(p.accentBlue)
                        Text("B \(Int(ref.loopEndFrac * 100))%")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(p.muted)
                        Slider(value: Binding(get: { ref.loopEndFrac }, set: { ref.setLoopBounds(startFrac: ref.loopStartFrac, endFrac: $0) }), in: 0.10...1.0)
                            .frame(width: 65)
                            .tint(p.accentBlue)
                    }
                }

                Spacer()

                // System Audio Loopback Detector
                HStack(spacing: 6) {
                    if let firstLoopback = ref.detectedLoopbackDevices.first {
                        Button {
                            state.selectLoopbackDevice(firstLoopback)
                        } label: {
                            Label("Loopback: \(firstLoopback.name)", systemImage: "arrow.triangle.2.circlepath.circle.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(p.statusOk.opacity(0.18)))
                                .overlay(Capsule().stroke(p.statusOk.opacity(0.55), lineWidth: 0.8))
                                .foregroundStyle(p.statusOk)
                        }
                        .buttonStyle(.plain)
                        .help("Usar driver de loopback virtual detectado como entrada do Melograph")
                    } else {
                        Label(SayrReferenceAudioEngine.supportsNativeProcessTap ? "Process Tap macOS 14.2+ pronto" : "BlackHole/Loopback não detectado", systemImage: "cable.connector")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(p.muted)
                            .help("Instale BlackHole 2ch ou ative captura de áudio do sistema (macOS 14.2+)")
                    }
                    Button {
                        ref.refreshLoopbackDevices()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                    .help("Reescanear dispositivos de loopback CoreAudio")
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.64 : 0.56, shadowRadius: 14)
    }

    // MARK: - Open-Air Sacred Astrolabe Idle Sanctuary (Zero Card Box)

    private func idleAstrolabeSanctuary(entity: ActiveEntitySnapshot, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        ZStack {
            RadialGradient(
                colors: [
                    p.ground.opacity(p.isLight ? 0.84 : 0.78),
                    p.ground.opacity(p.isLight ? 0.50 : 0.42),
                    Color.clear
                ],
                center: .center,
                startRadius: 20,
                endRadius: 290
            )
            .frame(width: 580, height: 390)
            .allowsHitTesting(false)

            VStack(spacing: 13) {
                // 132pt Animated Dual-Rotation Sacred Astrolabe (Metal GPU)
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, sz in
                        let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
                        let outerR: CGFloat = 58
                        let innerR: CGFloat = 42
                        let corePulse: CGFloat = 1.0 + 0.08 * CGFloat(sin(t * 2.2))

                        ctx.fill(
                            Path(ellipseIn: CGRect(x: c.x - outerR * 1.12, y: c.y - outerR * 1.12, width: outerR * 2.24, height: outerR * 2.24)),
                            with: .radialGradient(
                                Gradient(colors: [p.brass.opacity(0.22), p.brass.opacity(0.04), Color.clear]),
                                center: c,
                                startRadius: 8,
                                endRadius: outerR * 1.12
                            )
                        )

                        let cw = t * 0.16
                        ctx.stroke(
                            Path(ellipseIn: CGRect(x: c.x - outerR, y: c.y - outerR, width: outerR * 2, height: outerR * 2)),
                            with: .color(p.brass.opacity(0.65)),
                            lineWidth: 1.2
                        )
                        ctx.stroke(
                            Path(ellipseIn: CGRect(x: c.x - (outerR - 6), y: c.y - (outerR - 6), width: (outerR - 6) * 2, height: (outerR - 6) * 2)),
                            with: .color(p.brass.opacity(0.30)),
                            style: StrokeStyle(lineWidth: 0.9, dash: [3, 4])
                        )
                        for i in 0..<36 {
                            let a = cw + (Double(i) / 36.0) * 2.0 * .pi
                            let major = i % 9 == 0
                            let r0 = outerR - (major ? 7 : 3)
                            let r1 = outerR + (major ? 3 : 1)
                            var tick = Path()
                            tick.move(to: CGPoint(x: c.x + cos(a) * r0, y: c.y + sin(a) * r0))
                            tick.addLine(to: CGPoint(x: c.x + cos(a) * r1, y: c.y + sin(a) * r1))
                            ctx.stroke(tick, with: .color(p.brass.opacity(major ? 0.85 : 0.35)), lineWidth: major ? 1.4 : 0.8)
                        }

                        let ccw = -t * 0.22
                        var star = Path()
                        for i in 0..<16 {
                            let a = ccw + Double(i) * (.pi / 8.0)
                            let r = (i % 2 == 0) ? innerR : innerR * 0.56
                            let pt = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
                            if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
                        }
                        star.closeSubpath()
                        ctx.fill(star, with: .color(p.brass.opacity(0.08)))
                        ctx.stroke(star, with: .color(p.micro.opacity(0.62)), lineWidth: 1.1)

                        let coreR: CGFloat = 10.5 * corePulse
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: c.x - coreR * 1.9, y: c.y - coreR * 1.9, width: coreR * 3.8, height: coreR * 3.8)),
                            with: .color(p.brass.opacity(0.24))
                        )
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: c.x - coreR, y: c.y - coreR, width: coreR * 2, height: coreR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [Color(hex: 0xFFFDF8), p.brass]),
                                center: CGPoint(x: c.x - 2, y: c.y - 2),
                                startRadius: 1,
                                endRadius: coreR
                            )
                        )
                    }
                    .drawingGroup()
                    .frame(width: 132, height: 132)
                }

                Text("DETECTOR SUB-CENT YIN · CORREDORES ±15¢")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.8)
                    .foregroundStyle(p.brass)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(p.brass.opacity(0.12)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.35), lineWidth: 0.8))

                Text("\(entity.title) em \(state.currentRoot.label)")
                    .font(.system(size: 24, weight: .semibold, design: arch.headingDesign))
                    .foregroundStyle(p.ink)

                Text("Ative o microfone, ouça a referência microtonal ou importe uma gravação para inspecionar entonação em cents e komas.")
                    .font(.system(size: 12.5))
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
                            .background(
                                Capsule().fill(
                                    LinearGradient(
                                        colors: [p.brass, p.brass.opacity(0.82)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            )
                            .foregroundStyle(p.ground)
                            .shadow(color: p.brass.opacity(0.35), radius: 10, y: 4)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.playSayrPreview()
                    } label: {
                        Label("Ouvir Escala", systemImage: "play.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8.5)
                            .background(Capsule().fill(p.micro.opacity(0.16)))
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
        }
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
                    Text(cursorSample != nil ? String(format: "%.2f Hz", cursorSample!.frequencyHz) : (state.lastPlayedHz > 0 ? String(format: "%.2f Hz", state.lastPlayedHz) : "— Hz"))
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
                            state.playNote(quarterTone: 120 + state.rootQ + step, velocity: 0.85, recordToMotif: false)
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

    private func floatingGlassDock(isOffline: Bool, entity: ActiveEntitySnapshot, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 2) {
                lensPill("Linear", icon: "waveform.path.ecg", active: ui.lens == 0, palette: p) { withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { ui.lens = 0 } }
                lensPill("Polar 360°", icon: "circle.dashed", active: ui.lens == 1, palette: p) { withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { ui.lens = 1 } }
                lensPill("Microscópio ±105¢", icon: "scope", active: ui.lens == 2, palette: p) { withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { ui.lens = 2 } }
            }

            Rectangle().fill(p.line.opacity(0.42)).frame(width: 0.9, height: 18)

            HStack(spacing: 2) {
                lensPill("Ao Vivo", icon: "waveform", active: ui.dockMode == 0, palette: p) {
                    ui.dockMode = 0
                }
                lensPill("Ouvir e Cravar", icon: "target", active: ui.dockMode == 1, palette: p) {
                    ui.dockMode = 1
                    pickNextCallAndLockTarget(entity: entity)
                }
            }

            if ui.lens == 0 {
                Rectangle().fill(p.line.opacity(0.42)).frame(width: 0.9, height: 18)
                HStack(spacing: 2) {
                    lensPill("Lupa", icon: "magnifyingglass.circle", active: ui.showLoupe, palette: p) { ui.showLoupe.toggle() }
                    lensPill("Ghost Sayr", icon: "sparkles", active: ui.showGhostSayr, palette: p) { ui.showGhostSayr.toggle() }
                    lensPill("Hist.", icon: "chart.bar.xaxis", active: ui.showHistogram, palette: p) { ui.showHistogram.toggle() }
                    lensPill("Espec.", icon: "waveform.path.ecg.rectangle", active: state.melographShowSpectrogram, palette: p) { state.melographShowSpectrogram.toggle() }
                }
            }

            Button {
                state.runIntiqalTimelineAnalysis()
                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.drawerOpen = true }
            } label: {
                Label("Intiqal v2", systemImage: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.micro.opacity(0.18)))
                    .overlay(Capsule().stroke(p.micro.opacity(0.55), lineWidth: 0.8))
                    .foregroundStyle(p.micro)
            }
            .buttonStyle(.plain)
            .help("Segmentar contorno de pitch em janelas Sayr e detectar modulações Intiqal")

            if ui.lens == 0 && (isOffline || state.melographFrozen) {
                Rectangle().fill(p.line.opacity(0.42)).frame(width: 0.9, height: 18)
                HStack(spacing: 6) {
                    Text(String(format: "%.1fx", state.melographZoom))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Slider(value: $state.melographZoom, in: 1.0...6.0)
                        .frame(width: 70)
                        .tint(p.brass)
                    if state.melographZoom > 1.05 {
                        Slider(value: $state.melographScroll, in: 0.0...1.0)
                            .frame(width: 60)
                            .tint(p.micro)
                    }
                    Button {
                        state.autoCalibrateA4FromOffline()
                    } label: {
                        Text("Auto-A4")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(p.brass.opacity(0.18)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.8))
                            .foregroundStyle(p.brass)
                    }
                    .buttonStyle(.plain)
                    .help("Ajusta automaticamente o A4 pela mediana da gravação")
                }
            }

            Rectangle().fill(p.line.opacity(0.42)).frame(width: 0.9, height: 18)

            Button {
                state.melographFrozen.toggle()
            } label: {
                Label(state.melographFrozen ? "Retomar" : "Congelar", systemImage: state.melographFrozen ? "play.fill" : "pause.fill")
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(state.melographFrozen ? p.accentBlue.opacity(0.20) : Color.clear))
                    .overlay(Capsule().stroke(state.melographFrozen ? p.accentBlue.opacity(0.65) : Color.clear, lineWidth: 0.85))
                    .foregroundStyle(state.melographFrozen ? p.accentBlue : p.ink)
            }
            .buttonStyle(.plain)

            Button {
                state.pitchHistory.removeAll()
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.muted)
                    .frame(width: 28, height: 26)
            }
            .buttonStyle(.plain)
            .help("Limpar traçado")

            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.refDeckOpen.toggle() }
            } label: {
                Label("Ref / Loopback", systemImage: "slowmo")
                    .font(.system(size: 10, weight: ui.refDeckOpen ? .bold : .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(ui.refDeckOpen ? p.accentBlue.opacity(0.20) : Color.clear))
                    .overlay(Capsule().stroke(ui.refDeckOpen ? p.accentBlue.opacity(0.62) : p.line.opacity(0.35), lineWidth: 0.85))
                    .foregroundStyle(ui.refDeckOpen ? p.accentBlue : p.ink)
            }
            .buttonStyle(.plain)
            .help("Player de referência com slowdown 0.5x–1.0x, Loop A–B, Auto-Jins e Loopback")

            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) { ui.drawerOpen.toggle() }
            } label: {
                Label("Diagnóstico", systemImage: "sidebar.right")
                    .font(.system(size: 10.5, weight: ui.drawerOpen ? .bold : .semibold))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(ui.drawerOpen ? p.brass.opacity(0.20) : Color.clear))
                    .overlay(Capsule().stroke(ui.drawerOpen ? p.brass.opacity(0.62) : p.line.opacity(0.35), lineWidth: 0.85))
                    .foregroundStyle(ui.drawerOpen ? p.brass : p.ink)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.64 : 0.54,
            shadowRadius: 20
        )
    }

    private func pickNextCallAndLockTarget(entity: ActiveEntitySnapshot) {
        let candidates = entity.steps24.filter { $0 != ui.targetStepQ }
        let chosen = candidates.randomElement() ?? (entity.steps24.first ?? 0)
        ui.targetStepQ = chosen
        ui.lastCountedTargetQ = nil
        let targetQ = 96 + state.rootQ + chosen
        state.playNote(quarterTone: targetQ, velocity: 0.88, recordToMotif: false)
    }

    // MARK: - Dynamic Intonation Color Helper

    private func intonationColor(forCents cents: Double, palette p: SayrPalette) -> Color {
        let absC = abs(cents)
        if absC <= 15.0 { return p.statusOk }
        if absC <= 30.0 { return p.brass }
        return p.micro
    }

    // MARK: - Lens 0: Full-Bleed Linear Corridors (Metal GPU + Smooth Bezier + Intonation Glow)

    private func linearLensView(
        entity: ActiveEntitySnapshot,
        activeSamples: [PitchSample],
        isOffline: Bool,
        highlightedTargetQ: Int?,
        palette p: SayrPalette
    ) -> some View {
        let useMetalSpec = SayrMetalRuntime.shared.isAvailable
        return GeometryReader { geo in
            let showHistogram = ui.showHistogram && activeSamples.count >= 4
            let histW: CGFloat = showHistogram ? 82 : 0
            let padL: CGFloat = 58
            let padR: CGFloat = 20 + histW
            let padTop: CGFloat = 122
            let padBot: CGFloat = 72
            let plotW = max(10, geo.size.width - padL - padR)
            let plotH = max(10, geo.size.height - padTop - padBot)
            let rmsBoost = CGFloat(min(1.0, max(0.0, state.micInputRms * 4.5)))

            ZStack(alignment: .topLeading) {
                // Fase 3: GPU-Accelerated Fluid Bilinear Harmonic Spectrogram (Metal Shader)
                if useMetalSpec && state.melographShowSpectrogram && !state.melographSpectrumHistory.isEmpty {
                    SayrSpectrogramMetalView(history: state.melographSpectrumHistory, palette: p)
                        .frame(width: plotW, height: plotH)
                        .offset(x: padL, y: padTop)
                        .allowsHitTesting(false)
                }

                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        let minQ = 96.0 + Double(state.rootQ)
                        let maxQ = minQ + 36.0
                        let bandH = max(4, plotH * CGFloat(0.60 / (maxQ - minQ))) // ±15¢ corridor
                        let tightBandH = max(2.5, plotH * CGFloat(0.48 / (maxQ - minQ))) // ±12¢ precision zone

                        // Pre-bucket samples by nearest quarter-tone for the live intonation histogram
                        var degreeCounts: [Int: Int] = [:]
                        var degreeAvgAbs: [Int: Double] = [:]
                        if showHistogram {
                            var sumAbs: [Int: Double] = [:]
                            for s in activeSamples {
                                let qKey = Int(round(s.quarterTone))
                                degreeCounts[qKey, default: 0] += 1
                                sumAbs[qKey, default: 0.0] += abs(s.centsDeviation)
                            }
                            for (k, cnt) in degreeCounts where cnt > 0 {
                                degreeAvgAbs[k] = (sumAbs[k] ?? 0.0) / Double(cnt)
                            }
                        }
                        let maxHistCount = max(1, degreeCounts.values.max() ?? 1)

                        // Fallback 2D spectrogram if Metal is unavailable
                        if !useMetalSpec && state.melographShowSpectrogram && !state.melographSpectrumHistory.isEmpty {
                            let slices = state.melographSpectrumHistory
                            let colW = plotW / CGFloat(max(1, slices.count))
                            for (sIdx, bands) in slices.enumerated() {
                                let bandCount = max(1, bands.count)
                                let cellH = plotH / CGFloat(bandCount)
                                let x = padL + CGFloat(sIdx) * colW
                                for (bIdx, mag) in bands.enumerated() where mag > 0.03 {
                                    let norm = Double(min(1.0, mag))
                                    let y = padTop + plotH - CGFloat(bIdx + 1) * cellH
                                    let cellColor = norm > 0.55 ? p.brass : (norm > 0.25 ? p.micro : p.accentBlue)
                                    let alpha = norm * (p.isLight ? 0.24 : 0.30)
                                    ctx.fill(Path(CGRect(x: x, y: y, width: colW + 0.6, height: cellH + 0.5)), with: .color(cellColor.opacity(alpha)))
                                }
                            }
                        }

                // Subtle archival vertical time-grid hairlines
                for col in 1...5 {
                    let gx = padL + plotW * CGFloat(col) / 6.0
                    var vLine = Path()
                    vLine.move(to: CGPoint(x: gx, y: padTop))
                    vLine.addLine(to: CGPoint(x: gx, y: padTop + plotH))
                    ctx.stroke(vLine, with: .color(p.line.opacity(p.isLight ? 0.16 : 0.14)), style: StrokeStyle(lineWidth: 0.7, dash: [2, 5]))
                }

                // Right-margin live intonation histogram divider & header
                if showHistogram {
                    let histX = padL + plotW + 10
                    var div = Path()
                    div.move(to: CGPoint(x: histX - 4, y: padTop))
                    div.addLine(to: CGPoint(x: histX - 4, y: padTop + plotH))
                    ctx.stroke(div, with: .color(p.line.opacity(0.32)), style: StrokeStyle(lineWidth: 0.8, dash: [3, 4]))
                    ctx.draw(
                        Text("HIST.")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.muted.opacity(0.85)),
                        at: CGPoint(x: histX + (histW - 14) * 0.5, y: padTop - 10)
                    )
                }

                for qInt in Int(minQ)...Int(maxQ) {
                    let rel = ((qInt - state.rootQ) % 24 + 24) % 24
                    guard entity.contains(quarterToneFromRoot: rel) else { continue }
                    let normY = (Double(qInt) - minQ) / (maxQ - minQ)
                    let y = padTop + plotH * CGFloat(1.0 - normY)
                    let isRoot = rel == entity.activeRootOffsetQ
                    let isMicro = rel % 2 != 0
                    let isTarget = (highlightedTargetQ == qInt)

                    let corridorColor = isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.accentBlue))
                    let corridor = Path(CGRect(x: padL, y: y - bandH / 2, width: plotW, height: bandH))
                    ctx.fill(corridor, with: .color(corridorColor.opacity(isTarget ? 0.24 : (p.isLight ? 0.11 : 0.075))))

                    // Inner ±12¢ microtonal sweet-spot zone
                    let innerZone = Path(CGRect(x: padL, y: y - tightBandH / 2, width: plotW, height: tightBandH))
                    ctx.fill(innerZone, with: .color(p.statusOk.opacity(isTarget ? 0.18 : (p.isLight ? 0.07 : 0.05))))

                    var line = Path()
                    line.move(to: CGPoint(x: padL, y: y))
                    line.addLine(to: CGPoint(x: padL + plotW, y: y))
                    ctx.stroke(
                        line,
                        with: .color(isTarget ? p.statusOk : (isRoot ? p.brass.opacity(0.72) : (isMicro ? p.micro.opacity(0.46) : p.ink.opacity(0.18)))),
                        style: StrokeStyle(lineWidth: (isTarget || isRoot) ? 1.5 : 0.9, dash: isMicro ? [4, 4] : [])
                    )

                    if let cmp = state.melographCompareTemperament {
                        let deltaCents = cmp.centsOffset(forRelativeQ: rel) - state.temperament.centsOffset(forRelativeQ: rel)
                        if abs(deltaCents) >= 1.0 {
                            let cmpQ = Double(qInt) + deltaCents / 50.0
                            let cmpNormY = (cmpQ - minQ) / (maxQ - minQ)
                            let cmpY = padTop + plotH * CGFloat(1.0 - cmpNormY)
                            var cmpLine = Path()
                            cmpLine.move(to: CGPoint(x: padL, y: cmpY))
                            cmpLine.addLine(to: CGPoint(x: padL + plotW, y: cmpY))
                            ctx.stroke(cmpLine, with: .color(p.accentBlue.opacity(0.75)), style: StrokeStyle(lineWidth: 1.15, dash: [2, 3]))
                            ctx.draw(
                                Text(String(format: "%+.0f¢", deltaCents))
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.accentBlue),
                                at: CGPoint(x: padL + plotW - 18, y: cmpY - 6)
                            )
                        }
                    }

                    // Crisp frosted Y-axis note pill badge
                    let pillRect = CGRect(x: 8, y: y - 8.5, width: 42, height: 17)
                    let pillPath = Path(roundedRect: pillRect, cornerRadius: 8.5)
                    let pillAccent = isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.line))
                    ctx.fill(pillPath, with: .color(p.panel.opacity(isRoot || isTarget ? 0.88 : 0.68)))
                    ctx.stroke(pillPath, with: .color(pillAccent.opacity(isRoot || isTarget || isMicro ? 0.62 : 0.28)), lineWidth: (isRoot || isTarget) ? 1.1 : 0.7)
                    ctx.draw(
                        Text(MicrotonalTheory.noteLabel(forQuarterTone: qInt))
                            .font(.system(size: 9.0, weight: (isRoot || isTarget) ? .bold : .semibold, design: .monospaced))
                            .foregroundStyle(isTarget ? p.statusOk : (isRoot ? p.brass : (isMicro ? p.micro : p.ink.opacity(0.84)))),
                        at: CGPoint(x: 29, y: y)
                    )

                    // Live intonation distribution bar aligned to this degree corridor
                    if showHistogram, let cnt = degreeCounts[qInt], cnt > 0 {
                        let histX = padL + plotW + 10
                        let maxBarW = max(16, histW - 34)
                        let barW = max(4, maxBarW * CGFloat(cnt) / CGFloat(maxHistCount))
                        let barH = max(5.0, min(11.0, bandH * 0.72))
                        let avgErr = degreeAvgAbs[qInt] ?? 0.0
                        let barColor = intonationColor(forCents: avgErr, palette: p)
                        let barRect = CGRect(x: histX, y: y - barH / 2, width: barW, height: barH)
                        ctx.fill(Path(roundedRect: barRect, cornerRadius: barH / 2), with: .color(barColor.opacity(0.82)))
                        ctx.draw(
                            Text("\(cnt)")
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(p.muted),
                            at: CGPoint(x: histX + barW + 11, y: y)
                        )
                    }
                }

                let totalCount = activeSamples.count
                guard totalCount >= 1 else { return }
                let visibleCount = max(2, Int(round(Double(totalCount) / max(1.0, state.melographZoom))))
                let maxStart = max(0, totalCount - visibleCount)
                let startIdx = Int(round(Double(maxStart) * state.melographScroll))
                let endIdx = min(totalCount, startIdx + visibleCount)
                let pts = Array(activeSamples[startIdx..<endIdx])
                guard !pts.isEmpty else { return }

                let coords: [CGPoint] = pts.enumerated().map { i, sample in
                    let x = padL + plotW * CGFloat(i) / CGFloat(max(1, pts.count - 1))
                    let clampedQ = max(minQ, min(maxQ, sample.quarterTone))
                    let y = padTop + plotH * CGFloat(1.0 - (clampedQ - minQ) / (maxQ - minQ))
                    return CGPoint(x: x, y: y)
                }

                // Smooth quadratic area fill
                var area = Path()
                area.move(to: CGPoint(x: coords[0].x, y: padTop + plotH))
                area.addLine(to: coords[0])
                if coords.count > 1 {
                    for i in 1..<coords.count {
                        let prev = coords[i - 1]
                        let curr = coords[i]
                        let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                        area.addQuadCurve(to: mid, control: prev)
                    }
                    area.addLine(to: coords[coords.count - 1])
                }
                area.addLine(to: CGPoint(x: coords[coords.count - 1].x, y: padTop + plotH))
                area.closeSubpath()

                ctx.fill(area, with: .linearGradient(
                    Gradient(colors: [p.brass.opacity(0.24), Color.clear]),
                    startPoint: CGPoint(x: 0, y: padTop),
                    endPoint: CGPoint(x: 0, y: padTop + plotH)
                ))

                        // Fase 3: Confidence + RMS-modulated glowing pitch ribbon + incandescent ±4¢ core
                        if coords.count > 1 {
                            for i in 1..<coords.count {
                                let p0 = coords[i - 1]
                                let p1 = coords[i]
                                var seg = Path()
                                seg.move(to: p0)
                                if i < coords.count - 1 {
                                    let p2 = coords[i + 1]
                                    let mid = CGPoint(x: (p1.x + p2.x) * 0.5, y: (p1.y + p2.y) * 0.5)
                                    seg.addQuadCurve(to: mid, control: p1)
                                } else {
                                    seg.addLine(to: p1)
                                }
                                let centsDev = pts[i].centsDeviation
                                let absC = abs(centsDev)
                                let isEmeraldLock = absC <= 4.0
                                let confAlpha = max(0.32, min(1.0, pts[i].confidence))
                                let tailWeight: CGFloat = i > coords.count - 12 ? (1.0 + rmsBoost * 0.42) : 1.0
                                let widthBoost: CGFloat = (0.85 + CGFloat(confAlpha) * 0.35) * tailWeight
                                let segColor = intonationColor(forCents: centsDev, palette: p)

                                ctx.stroke(seg, with: .color(segColor.opacity((isEmeraldLock ? 0.22 : 0.14) * confAlpha)), style: StrokeStyle(lineWidth: 13.5 * widthBoost, lineCap: .round, lineJoin: .round))
                                ctx.stroke(seg, with: .color(segColor.opacity((isEmeraldLock ? 0.44 : 0.32) * confAlpha)), style: StrokeStyle(lineWidth: 6.2 * widthBoost, lineCap: .round, lineJoin: .round))
                                ctx.stroke(seg, with: .color(segColor.opacity(confAlpha)), style: StrokeStyle(lineWidth: 2.4 * widthBoost, lineCap: .round, lineJoin: .round))
                                if absC <= 12.0 {
                                    ctx.stroke(seg, with: .color(Color(hex: 0xFFFDF8).opacity((isEmeraldLock ? 0.88 : 0.55) * confAlpha)), style: StrokeStyle(lineWidth: isEmeraldLock ? 1.25 : 0.9, lineCap: .round, lineJoin: .round))
                                }
                            }
                        }

                        // Ghost Sayr Reference Track (ascending/descending modal guide contour)
                        if ui.showGhostSayr && !entity.steps24.isEmpty {
                            let seq = entity.steps24 + entity.steps24.reversed().dropFirst()
                            var ghost = Path()
                            for (idx, st) in seq.enumerated() {
                                let gx = padL + plotW * CGFloat(idx) / CGFloat(max(1, seq.count - 1))
                                let gq = 108.0 + Double(state.rootQ + st)
                                let gy = padTop + plotH * CGFloat(1.0 - (max(minQ, min(maxQ, gq)) - minQ) / (maxQ - minQ))
                                let pt = CGPoint(x: gx, y: gy)
                                if idx == 0 { ghost.move(to: pt) } else { ghost.addLine(to: pt) }
                            }
                            ctx.stroke(ghost, with: .color(p.brass.opacity(0.42)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, dash: [6, 5]))
                        }

                        // v31.0 Intiqal v2 Modulation Timeline Strip along bottom of Linear stage
                        if let rep = state.intiqalReport, !rep.segments.isEmpty, rep.totalDurationSec > 0.1 {
                            let stripY = padTop + plotH - 22
                            for (sIdx, seg) in rep.segments.enumerated() {
                                let x0 = padL + plotW * CGFloat(max(0.0, min(1.0, seg.startSec / rep.totalDurationSec)))
                                let x1 = padL + plotW * CGFloat(max(0.0, min(1.0, seg.endSec / rep.totalDurationSec)))
                                let segW = max(18, x1 - x0)
                                let segColor = seg.isModulation ? p.micro : (sIdx % 2 == 0 ? p.brass : p.accentBlue)
                                let segRect = CGRect(x: x0 + 1, y: stripY, width: segW - 2, height: 18)
                                ctx.fill(Path(roundedRect: segRect, cornerRadius: 5), with: .color(segColor.opacity(0.24)))
                                ctx.stroke(Path(roundedRect: segRect, cornerRadius: 5), with: .color(segColor.opacity(0.70)), lineWidth: 0.9)
                                ctx.draw(
                                    Text("\(seg.maqamName) (\(seg.confidencePct)%)")
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.ink),
                                    at: CGPoint(x: segRect.midX, y: segRect.midY)
                                )
                                if seg.isModulation {
                                    var modLine = Path()
                                    modLine.move(to: CGPoint(x: x0, y: padTop))
                                    modLine.addLine(to: CGPoint(x: x0, y: stripY))
                                    ctx.stroke(modLine, with: .color(p.micro.opacity(0.65)), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                                    ctx.draw(
                                        Text("INTIQAL")
                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.micro),
                                        at: CGPoint(x: x0 + 22, y: padTop + 10)
                                    )
                                }
                            }
                        }

                        if isOffline, let firstT = pts.first?.timestamp, let lastT = pts.last?.timestamp, lastT > firstT {
                            let normC = (state.melographCursorSec - firstT) / (lastT - firstT)
                            if normC >= 0.0 && normC <= 1.0 {
                                let cx = padL + plotW * CGFloat(normC)
                                var curLine = Path()
                                curLine.move(to: CGPoint(x: cx, y: padTop))
                                curLine.addLine(to: CGPoint(x: cx, y: padTop + plotH))
                                ctx.stroke(curLine, with: .color(p.micro), style: StrokeStyle(lineWidth: 1.6, dash: [4, 3]))
                                ctx.draw(
                                    Text(String(format: "%.2fs", state.melographCursorSec))
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.micro),
                                    at: CGPoint(x: min(size.width - padR - 20, max(padL + 24, cx)), y: padTop - 10)
                                )
                            }
                        } else if let last = pts.last, let lastPt = coords.last {
                            let isEmeraldLock = abs(last.centsDeviation) <= 4.0
                            let headColor = intonationColor(forCents: last.centsDeviation, palette: p)
                            let haloR: CGFloat = isEmeraldLock ? (24.0 + CGFloat(sin(now * 7.0)) * 3.5) : 16.0
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: lastPt.x - haloR, y: lastPt.y - haloR, width: haloR * 2, height: haloR * 2)),
                                with: .radialGradient(Gradient(colors: [headColor.opacity(isEmeraldLock ? 0.65 : 0.48), Color.clear]), center: lastPt, startRadius: 2, endRadius: haloR)
                            )
                            if isEmeraldLock {
                                let phase = (now * 1.4).truncatingRemainder(dividingBy: 1.0)
                                let convR = 26.0 - CGFloat(phase) * 18.0
                                ctx.stroke(
                                    Path(ellipseIn: CGRect(x: lastPt.x - convR, y: lastPt.y - convR, width: convR * 2, height: convR * 2)),
                                    with: .color(p.statusOk.opacity((1.0 - phase) * 0.85)),
                                    lineWidth: 1.6
                                )
                            }
                            let burstAge = now - ui.lastLockBurstAt
                            if burstAge >= 0 && burstAge < 0.85 {
                                for ptcl in SayrVisualPhysics.lockInBurstParticles(age: burstAge, count: 16, maxRadius: 56) {
                                    let px = lastPt.x + ptcl.dx
                                    let py = lastPt.y + ptcl.dy
                                    let pr = ptcl.radius
                                    let pCol = ptcl.isGold ? p.brass : p.statusOk
                                    ctx.fill(
                                        Path(ellipseIn: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2)),
                                        with: .color(pCol.opacity(ptcl.opacity))
                                    )
                                }
                            }
                            let head = Path(ellipseIn: CGRect(x: lastPt.x - 5.5, y: lastPt.y - 5.5, width: 11, height: 11))
                            ctx.fill(head, with: .color(Color(hex: 0xFFFDF8)))
                            ctx.stroke(head, with: .color(headColor), lineWidth: 2.4)
                        }
                    }
                    .drawingGroup()
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { val in
                        handleCanvasScrub(at: val.location, in: geo.size, samples: activeSamples, audition: false)
                    }
                    .onEnded { val in
                        handleCanvasScrub(at: val.location, in: geo.size, samples: activeSamples, audition: true)
                    }
            )
        }
    }

    // MARK: - Lens 1: Polar 360° 24-TET Optical Compass (Metal GPU)

    private func polarLensView(
        entity: ActiveEntitySnapshot,
        activeSamples: [PitchSample],
        cursorSample: PitchSample?,
        palette p: SayrPalette
    ) -> some View {
        Canvas { ctx, sz in
            let center = CGPoint(x: sz.width / 2, y: sz.height / 2 + 20)
            let radius = max(40, min(sz.width, sz.height - 180) * 0.41)

            // Ambient radial halo
            ctx.fill(
                Path(ellipseIn: CGRect(x: center.x - radius * 1.15, y: center.y - radius * 1.15, width: radius * 2.3, height: radius * 2.3)),
                with: .radialGradient(
                    Gradient(colors: [p.brass.opacity(0.14), p.stageSpot.opacity(0.18), Color.clear]),
                    center: center,
                    startRadius: radius * 0.15,
                    endRadius: radius * 1.15
                )
            )

            // Subtle inner cardinal crosshairs
            var cross = Path()
            cross.move(to: CGPoint(x: center.x - radius * 0.96, y: center.y))
            cross.addLine(to: CGPoint(x: center.x + radius * 0.96, y: center.y))
            cross.move(to: CGPoint(x: center.x, y: center.y - radius * 0.96))
            cross.addLine(to: CGPoint(x: center.x, y: center.y + radius * 0.96))
            ctx.stroke(cross, with: .color(p.line.opacity(0.24)), style: StrokeStyle(lineWidth: 0.75, dash: [3, 4]))

            for frac in [0.55, 0.78, 1.0] {
                let r = max(20, radius * frac)
                let ring = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                ctx.stroke(ring, with: .color(p.lineStrong.opacity(frac == 1.0 ? 0.75 : 0.32)), style: StrokeStyle(lineWidth: frac == 1.0 ? 1.4 : 0.9, dash: frac < 1.0 ? [4, 4] : []))
            }

            // 24-TET perimeter compass graduation ticks (12-TET major vs 24-TET minor)
            for tick in 0..<24 {
                let a = -Double.pi / 2.0 + (Double(tick) / 24.0) * 2.0 * Double.pi
                let isSemi = (tick % 2 == 0)
                let r0 = radius + (isSemi ? 2.0 : 4.0)
                let r1 = radius + (isSemi ? 9.0 : 6.5)
                var tp = Path()
                tp.move(to: CGPoint(x: center.x + cos(a) * r0, y: center.y + sin(a) * r0))
                tp.addLine(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
                ctx.stroke(tp, with: .color((isSemi ? p.brass : p.micro).opacity(isSemi ? 0.54 : 0.30)), lineWidth: isSemi ? 1.2 : 0.75)
            }

            var poly = Path()
            for (idx, step) in entity.steps24.enumerated() {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                if idx == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
            }
            poly.closeSubpath()
            ctx.fill(poly, with: .color(p.brass.opacity(0.10)))
            ctx.stroke(poly, with: .color(p.brass.opacity(0.60)), lineWidth: 1.4)

            for step in 0..<24 {
                let angle = -Double.pi / 2.0 + (Double(step) / 24.0) * 2.0 * Double.pi
                let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                let inScale = entity.contains(quarterToneFromRoot: step)
                let isRoot = step == entity.activeRootOffsetQ
                let isMicro = step % 2 != 0
                let dotR: CGFloat = isRoot ? 7.5 : (inScale ? 5.5 : 2.5)
                let dot = Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2))
                ctx.fill(dot, with: .color(isRoot ? p.luthier.rootGem : (inScale ? (isMicro ? p.luthier.microGem : p.ink) : p.muted.opacity(0.32))))

                if inScale {
                    let lblPt = CGPoint(x: center.x + cos(angle) * (radius + 18), y: center.y + sin(angle) * (radius + 18))
                    let lbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: state.rootQ + step)
                    ctx.draw(Text(lbl).font(.system(size: 10, weight: .bold)).foregroundStyle(isRoot ? p.brass : (isMicro ? p.micro : p.ink)), at: lblPt)
                }
            }

            for (idx, s) in activeSamples.suffix(24).enumerated() {
                let relQ = (s.quarterTone - Double(state.rootQ)).truncatingRemainder(dividingBy: 24.0)
                let normQ = relQ < 0 ? relQ + 24.0 : relQ
                let angle = -Double.pi / 2.0 + (normQ / 24.0) * 2.0 * Double.pi
                let rTrail = radius * (0.62 + 0.30 * CGFloat(idx) / 24.0)
                let pt = CGPoint(x: center.x + cos(angle) * rTrail, y: center.y + sin(angle) * rTrail)
                let alpha = Double(idx + 1) / 25.0
                let trailColor = intonationColor(forCents: s.centsDeviation, palette: p)
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 3.2, y: pt.y - 3.2, width: 6.4, height: 6.4)), with: .color(trailColor.opacity(alpha * 0.78)))
            }

            if let cur = cursorSample {
                let relQ = (cur.quarterTone - Double(state.rootQ)).truncatingRemainder(dividingBy: 24.0)
                let normQ = relQ < 0 ? relQ + 24.0 : relQ
                let angle = -Double.pi / 2.0 + (normQ / 24.0) * 2.0 * Double.pi
                let tip = CGPoint(x: center.x + cos(angle) * (radius * 0.94), y: center.y + sin(angle) * (radius * 0.94))
                let rayColor = intonationColor(forCents: cur.centsDeviation, palette: p)

                var ray = Path()
                ray.move(to: center)
                ray.addLine(to: tip)
                ctx.stroke(ray, with: .color(rayColor.opacity(0.28)), lineWidth: 7.0)
                ctx.stroke(ray, with: .color(rayColor), lineWidth: 2.6)
                ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 14, y: tip.y - 14, width: 28, height: 28)), with: .radialGradient(Gradient(colors: [rayColor.opacity(0.42), Color.clear]), center: tip, startRadius: 2, endRadius: 14))
                ctx.fill(Path(ellipseIn: CGRect(x: tip.x - 6, y: tip.y - 6, width: 12, height: 12)), with: .color(rayColor))
            }

            ctx.draw(
                Text(cursorSample?.noteLabel ?? entity.shortName)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundStyle(p.brass),
                at: CGPoint(x: center.x, y: center.y - 7)
            )
            ctx.draw(
                Text(cursorSample != nil ? String(format: "%+.1f¢", cursorSample!.centsDeviation) : "POLAR 24-TET")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(p.muted),
                at: CGPoint(x: center.x, y: center.y + 13)
            )
        }
        .drawingGroup()
    }

    // MARK: - Lens 2: Sub-Cent Microscope (±105¢ Scope, Metal GPU + Smooth Intonation Glow)

    private func microscopeLensView(
        activeSamples: [PitchSample],
        cursorSample: PitchSample?,
        palette p: SayrPalette
    ) -> some View {
        Canvas { ctx, sz in
            let padL: CGFloat = 58
            let padR: CGFloat = 20
            let padTop: CGFloat = 122
            let padBot: CGFloat = 72
            let plotW = max(10, sz.width - padL - padR)
            let plotH = max(10, sz.height - padTop - padBot)
            let maxRange = 105.0

            // Subtle vertical time-grid hairlines
            for col in 1...5 {
                let gx = padL + plotW * CGFloat(col) / 6.0
                var vLine = Path()
                vLine.move(to: CGPoint(x: gx, y: padTop))
                vLine.addLine(to: CGPoint(x: gx, y: padTop + plotH))
                ctx.stroke(vLine, with: .color(p.line.opacity(p.isLight ? 0.16 : 0.14)), style: StrokeStyle(lineWidth: 0.7, dash: [2, 5]))
            }

            let yTop15 = padTop + plotH * CGFloat(0.5 - 15.0 / (2.0 * maxRange))
            let yBot15 = padTop + plotH * CGFloat(0.5 + 15.0 / (2.0 * maxRange))
            ctx.fill(
                Path(CGRect(x: padL, y: yTop15, width: plotW, height: yBot15 - yTop15)),
                with: .color(p.statusOk.opacity(p.isLight ? 0.16 : 0.12))
            )

            // Soft luminous glow along the 0¢ axis
            let yZero = padTop + plotH * 0.5
            ctx.fill(
                Path(CGRect(x: padL, y: yZero - 6, width: plotW, height: 12)),
                with: .linearGradient(
                    Gradient(colors: [Color.clear, p.statusOk.opacity(0.18), Color.clear]),
                    startPoint: CGPoint(x: 0, y: yZero - 6),
                    endPoint: CGPoint(x: 0, y: yZero + 6)
                )
            )

            for tick in [100.0, 50.0, 15.0, 0.0, -15.0, -50.0, -100.0] {
                let y = padTop + plotH * CGFloat(0.5 - tick / (2.0 * maxRange))
                var line = Path()
                line.move(to: CGPoint(x: padL, y: y))
                line.addLine(to: CGPoint(x: padL + plotW, y: y))
                let isZero = tick == 0.0
                let isTol = abs(tick) == 15.0
                ctx.stroke(
                    line,
                    with: .color(isZero ? p.statusOk : (isTol ? p.statusOk.opacity(0.45) : p.line)),
                    style: StrokeStyle(lineWidth: isZero ? 1.8 : 0.9, dash: isZero ? [] : [4, 4])
                )
                let pillRect = CGRect(x: 6, y: y - 8.5, width: 46, height: 17)
                let pillPath = Path(roundedRect: pillRect, cornerRadius: 8.5)
                ctx.fill(pillPath, with: .color(p.panel.opacity(isZero ? 0.90 : 0.66)))
                ctx.stroke(pillPath, with: .color((isZero ? p.statusOk : (isTol ? p.statusOk.opacity(0.42) : p.line)).opacity(0.65)), lineWidth: isZero ? 1.1 : 0.7)
                ctx.draw(
                    Text(String(format: "%+.0f¢", tick))
                        .font(.system(size: 9.0, weight: isZero ? .bold : .semibold, design: .monospaced))
                        .foregroundStyle(isZero ? p.statusOk : p.muted),
                    at: CGPoint(x: 29, y: y)
                )
            }

            let pts = Array(activeSamples.suffix(80))
            guard !pts.isEmpty else { return }

            let coords: [CGPoint] = pts.enumerated().map { i, sample in
                let x = padL + plotW * CGFloat(i) / CGFloat(max(1, pts.count - 1))
                let clamped = max(-maxRange, min(maxRange, sample.centsDeviation))
                let y = padTop + plotH * CGFloat(0.5 - clamped / (2.0 * maxRange))
                return CGPoint(x: x, y: y)
            }

            if coords.count > 1 {
                for i in 1..<coords.count {
                    var seg = Path()
                    seg.move(to: coords[i - 1])
                    seg.addLine(to: coords[i])
                    let segColor = intonationColor(forCents: pts[i].centsDeviation, palette: p)
                    ctx.stroke(seg, with: .color(segColor.opacity(0.28)), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
                    ctx.stroke(seg, with: .color(segColor), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                }
            }

            if let cur = cursorSample {
                let clamped = max(-maxRange, min(maxRange, cur.centsDeviation))
                let y = padTop + plotH * CGFloat(0.5 - clamped / (2.0 * maxRange))
                let headPt = CGPoint(x: padL + plotW, y: y)
                let headColor = intonationColor(forCents: cur.centsDeviation, palette: p)
                ctx.fill(Path(ellipseIn: CGRect(x: headPt.x - 14, y: headPt.y - 14, width: 28, height: 28)), with: .radialGradient(Gradient(colors: [headColor.opacity(0.45), Color.clear]), center: headPt, startRadius: 2, endRadius: 14))
                let head = Path(ellipseIn: CGRect(x: headPt.x - 6, y: headPt.y - 6, width: 12, height: 12))
                ctx.fill(head, with: .color(headColor))
                ctx.stroke(head, with: .color(Color(hex: 0xFFFDF8)), lineWidth: 1.6)
            }
        }
        .drawingGroup()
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
            HStack(spacing: 14) {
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
                    .frame(maxWidth: .infinity)
                }
                SayrPopoverField("Comparar com (A/B)", palette: p) {
                    Picker("Comparar com", selection: $state.melographCompareTemperament) {
                        Text("Nenhum").tag(TemperamentProfile?.none)
                        ForEach(TemperamentProfile.allCases) { prof in
                            Text(prof.name).tag(Optional(prof))
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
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

                    Button("CSV Curva") { capsule.close(); state.exportMelographCSVPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("JSON Curva") { capsule.close(); state.exportMelographJSONPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("MusicXML") { capsule.close(); state.transcribeMelographToMusicXmlPanel() }
                        .buttonStyle(.borderedProminent)
                        .tint(p.accentBlue)
                        .controlSize(.small)
                    Button("WAV 24-bit") { capsule.close(); state.exportActiveSequenceWav24Panel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("PDF") { capsule.close(); state.exportVectorPDFPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("PNG") { capsule.close(); state.exportSnapshotPNGPanel() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    if state.lastTake != nil {
                        Button("Take WAV") { capsule.close(); state.exportWavPanel() }
                            .buttonStyle(.borderedProminent)
                            .tint(p.brass)
                            .controlSize(.small)
                    }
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
                .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.22 : 0.20) : Color.clear))
                .overlay(Capsule().stroke(active ? p.brass.opacity(0.62) : Color.clear, lineWidth: 0.85))
                .foregroundStyle(active ? p.ink : p.muted)
        }
        .buttonStyle(.plain)
    }

    private func handleCanvasScrub(at loc: CGPoint, in size: CGSize, samples: [PitchSample], audition: Bool) {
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
    private func exportMelographContour(samples: [PitchSample], title: String) {
        let safe = title.replacingOccurrences(of: " ", with: "_")
        let desktop = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        var csv = "timestamp_sec,hz,quarter_tone,cents_deviation\n"
        for smp in samples {
            csv += String(format: "%.4f,%.2f,%.3f,%.2f\n", smp.timestamp, smp.frequencyHz, smp.quarterTone, smp.centsDeviation)
        }
        var polyPts: [String] = []
        let n = max(1, samples.count - 1)
        for (idx, smp) in samples.enumerated() {
            let x = Double(idx) / Double(n) * 760.0 + 20.0
            let normY = max(0.0, min(1.0, (smp.quarterTone - 48.0) / 48.0))
            let y = 260.0 - normY * 220.0
            polyPts.append(String(format: "%.1f,%.1f", x, y))
        }
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 300">
          <rect width="800" height="300" fill="#141210"/>
          <text x="20" y="26" fill="#d8b46c" font-family="monospace" font-size="13">Sayr Melograph · \(title) (\(samples.count) amostras)</text>
          <polyline fill="none" stroke="#e4c27a" stroke-width="2" points="\(polyPts.joined(separator: " "))"/>
        </svg>
        """
        do {
            try csv.write(to: desktop.appendingPathComponent("Sayr_Melograph_\(safe).csv"), atomically: true, encoding: .utf8)
            try svg.write(to: desktop.appendingPathComponent("Sayr_Melograph_\(safe).svg"), atomically: true, encoding: .utf8)
            state.whisper("Contorno Melograph (CSV + SVG) exportado para a Mesa")
        } catch {
            state.whisper("Erro ao exportar contorno Melograph")
        }
    }

}
