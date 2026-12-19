import SwiftUI

// MARK: - Isolated High-Frequency VU Meter Subview (Observing StudioTelemetry Only)

struct SayrTelemetryMeterPill: View {
    @ObservedObject var telemetry: StudioTelemetry
    let palette: SayrPalette

    var body: some View {
        SayrLiveLevelMeterView(peak: telemetry.peakLevel, rms: telemetry.rmsLevel, palette: palette)
            .accessibilityLabel("Medidor de nível de áudio")
            .accessibilityValue("\(Int(telemetry.peakLevel * 100)) por cento")
    }
}

// MARK: - Global ⌘K Command Palette

private final class CommandPaletteUIState: ObservableObject {
    @Published var query: String = ""
}

private struct PaletteActionItem: Identifiable {
    let id: String
    let category: String
    let title: String
    let subtitle: String
    let icon: String
    let execute: () -> Void
}

struct SayrCommandPaletteView: View {
    @ObservedObject var state: StudioState
    @Binding var isPresented: Bool
    @StateObject private var ui = CommandPaletteUIState()

    private func buildResults() -> [PaletteActionItem] {
        let q = ui.query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var items: [PaletteActionItem] = []

        // 1. Studios
        for portal in PortalKind.allCases {
            let sfIcon: String = {
                switch portal {
                case .oud: return "guitars"
                case .fretlab: return "music.note.list"
                case .basslab: return "guitars.fill"
                case .microlab: return "dial.medium"
                case .melograph: return "waveform.path.ecg"
                case .iqa: return "metronome"
                case .takht: return "rectangle.stack.badge.play"
                }
            }()
            items.append(PaletteActionItem(
                id: "portal_\(portal.rawValue)",
                category: "Estúdio",
                title: portal.title,
                subtitle: "Abrir \(portal.title)",
                icon: sfIcon,
                execute: { state.enterPortal(portal) }
            ))
        }

        // 2. Quick Actions
        items.append(PaletteActionItem(
            id: "act_play_iqa", category: "Ação",
            title: state.transportRunning ? "Parar Iqa' / Bateria" : "Tocar Iqa' / Bateria",
            subtitle: "\(state.currentIqa.name) · \(state.bpm) BPM",
            icon: state.transportRunning ? "stop.fill" : "play.fill",
            execute: { state.toggleTransport() }
        ))
        items.append(PaletteActionItem(
            id: "act_backing", category: "Ação",
            title: state.modalBackingTrackEnabled ? "Desativar Backing Track Modal" : "Ativar Backing Track Modal 24-TET",
            subtitle: "Iqa' + Baixo Modal (Qarar ↔ Ghammaz)",
            icon: "music.quarternote.3",
            execute: { state.modalBackingTrackEnabled.toggle(); state.whisper(state.modalBackingTrackEnabled ? "Backing Track Modal ativado" : "Backing Track Modal desativado") }
        ))
        items.append(PaletteActionItem(
            id: "act_companion", category: "Ação",
            title: state.smartCompanionEnabled ? "Desativar Acompanhador Inteligente" : "Ativar Acompanhador Inteligente (Auto-Jins)",
            subtitle: "Melograph detecta modulações e atualiza braço/drone",
            icon: "sparkles",
            execute: { state.smartCompanionEnabled.toggle(); state.whisper(state.smartCompanionEnabled ? "Acompanhador Inteligente ativado" : "Acompanhador Inteligente desativado") }
        ))

        items.append(PaletteActionItem(
            id: "act_wav", category: "Exportar",
            title: "Exportar Escala/Maqam em WAV Offline",
            subtitle: "Renderização estéreo 48 kHz pelo SayrDSPKernel",
            icon: "waveform.badge.plus",
            execute: { state.exportActiveScaleWAV() }
        ))
        items.append(PaletteActionItem(
            id: "act_field", category: "Exportar",
            title: "Exportar Relatório de Campo (Field Report PDF)",
            subtitle: "Métricas consolidadas de entonação e ritmo",
            icon: "doc.richtext",
            execute: { state.exportSessionFieldReportPDF() }
        ))
        items.append(PaletteActionItem(
            id: "act_icloud", category: "Sistema",
            title: "Sincronizar Sessão com iCloud",
            subtitle: "Salva Maqam, ritmo, tema e lições concluídas",
            icon: "icloud.and.arrow.up",
            execute: { state.syncToiCloud() }
        ))

        // 3. Maqamat
        for m in MicrotonalTheory.maqamat {
            items.append(PaletteActionItem(
                id: "maqam_\(m.id)", category: "Maqam",
                title: m.name,
                subtitle: "\(m.ajnas) · \(m.arabicName)",
                icon: "tuningfork",
                execute: {
                    state.pushMelodicUndoSnapshot()
                    state.entityMode = .maqam
                    state.maqamId = m.id
                    state.persistPrefs()
                }
            ))
        }

        // 4. Iqa'at (84+)
        for iqa in MicrotonalTheory.iqaPatterns {
            items.append(PaletteActionItem(
                id: "iqa_\(iqa.id)", category: "Iqa'",
                title: "\(iqa.name) (\(iqa.meterLabel))",
                subtitle: iqa.region,
                icon: "circle.dashed.inset.filled",
                execute: { state.selectIqa(iqa.id) }
            ))
        }

        // 5. 16 Percussion Kits
        for kit in PercussionKitProfile.allCases {
            items.append(PaletteActionItem(
                id: "kit_\(kit.rawValue)", category: "Kit Percussivo",
                title: kit.label,
                subtitle: kit.category.label,
                icon: "metronome",
                execute: {
                    state.percussionKit = kit
                    state.persistPrefs()
                }
            ))
        }

        // 6. 16 Themes
        for pal in SayrPalette.all {
            items.append(PaletteActionItem(
                id: "theme_\(pal.id)", category: "Tema",
                title: pal.name,
                subtitle: pal.isLight ? "Tema Claro" : "Tema Escuro",
                icon: "paintpalette",
                execute: {
                    state.paletteId = pal.id
                    state.persistPrefs()
                }
            ))
        }

        if q.isEmpty {
            return Array(items.prefix(16))
        }
        return Array(items.filter {
            $0.title.lowercased().contains(q)
                || $0.subtitle.lowercased().contains(q)
                || $0.category.lowercased().contains(q)
        }.prefix(24))
    }

    var body: some View {
        let p = state.palette
        let results = buildResults()

        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(p.brass)
                TextField("Buscar estúdio, Maqam, Iqa', kit, tema ou ação (⌘K)...", text: $ui.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .foregroundStyle(p.ink)
                Button {
                    isPresented = false
                } label: {
                    Text("ESC")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.elevated))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().overlay(p.line.opacity(0.45))

            ScrollView {
                LazyVStack(spacing: 3) {
                    ForEach(results) { item in
                        Button {
                            item.execute()
                            isPresented = false
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(p.brass)
                                    .frame(width: 22)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(p.ink)
                                    Text(item.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Text(item.category.uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2.5)
                                    .background(Capsule().fill(p.elevated))
                                    .foregroundStyle(p.muted)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.clear))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(item.category): \(item.title)")
                    }
                }
                .padding(8)
            }
            .frame(maxHeight: 340)
        }
        .frame(width: 540)
        .background(p.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(p.brass.opacity(0.45), lineWidth: 1.1))
        .shadow(color: Color.black.opacity(0.35), radius: 24, y: 10)
    }
}

// MARK: - Isolated Reference Audio Deck (Slowdown 0.5x-1.0x, Loop A-B, Auto-Jins)

struct SayrReferenceAudioDeckView: View {
    @ObservedObject var state: StudioState
    @ObservedObject var ref: SayrReferenceAudioEngine
    let palette: SayrPalette
    let maxWidth: CGFloat

    var body: some View {
        let p = palette
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label("ÁUDIO DE REFERÊNCIA", systemImage: "waveform.and.magnifyingglass")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                    .lineLimit(1)

                Spacer(minLength: 6)

                Button {
                    state.smartCompanionEnabled.toggle()
                    state.whisper(state.smartCompanionEnabled ? "Acompanhador Inteligente (Auto-Jins) ativado" : "Acompanhador Inteligente desativado")
                } label: {
                    Label(state.smartCompanionEnabled ? "Auto-Jins Ativo" : "Auto-Jins", systemImage: "sparkles")
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(state.smartCompanionEnabled ? p.micro.opacity(0.22) : p.ink.opacity(0.06)))
                        .overlay(Capsule().stroke(state.smartCompanionEnabled ? p.micro.opacity(0.6) : p.ink.opacity(0.12), lineWidth: 0.8))
                        .foregroundStyle(state.smartCompanionEnabled ? p.micro : p.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Alternar Acompanhador Inteligente de Modulações")

                if let sug = state.smartCompanionSuggestedMaqam {
                    Text(sug)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.statusOk)
                        .lineLimit(1)
                }

                Button {
                    state.loadReferenceAudioPanel()
                } label: {
                    Label(ref.loadedFileName ?? "Abrir Áudio...", systemImage: "folder.badge.plus")
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(p.brass.opacity(0.18)))
                        .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.8))
                        .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Carregar áudio de referência para estudo lento")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    Button {
                        ref.togglePlay()
                    } label: {
                        Label(ref.isPlaying ? "Pausar" : "Tocar", systemImage: ref.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(ref.loadedFileName != nil ? p.brass : p.ink.opacity(0.10)))
                            .foregroundStyle(ref.loadedFileName != nil ? p.ground : p.muted)
                    }
                    .buttonStyle(.plain)
                    .disabled(ref.loadedFileName == nil)

                    HStack(spacing: 3) {
                        ForEach([0.50, 0.75, 0.85, 1.0], id: \.self) { rate in
                            let sel = abs(ref.playbackRate - rate) < 0.03
                            Button {
                                ref.setRate(rate)
                            } label: {
                                Text(String(format: "%.2gx", rate))
                                    .font(.system(size: 9.5, weight: sel ? .bold : .medium, design: .monospaced))
                                    .lineLimit(1)
                                    .padding(.horizontal, 6.5)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(sel ? p.micro.opacity(0.22) : p.ink.opacity(0.05)))
                                    .foregroundStyle(sel ? p.micro : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        ref.loopEnabled.toggle()
                    } label: {
                        Label("Loop A–B", systemImage: "repeat")
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(ref.loopEnabled ? p.accentBlue.opacity(0.22) : p.ink.opacity(0.05)))
                            .overlay(Capsule().stroke(ref.loopEnabled ? p.accentBlue.opacity(0.6) : p.ink.opacity(0.12), lineWidth: 0.8))
                            .foregroundStyle(ref.loopEnabled ? p.accentBlue : p.muted)
                    }
                    .buttonStyle(.plain)

                    if ref.loopEnabled {
                        HStack(spacing: 5) {
                            Text("A \(Int(ref.loopStartFrac * 100))%")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(p.muted)
                            Slider(value: Binding(get: { ref.loopStartFrac }, set: { ref.setLoopBounds(startFrac: $0, endFrac: ref.loopEndFrac) }), in: 0.0...0.90)
                                .frame(width: 58)
                                .tint(p.accentBlue)
                            Text("B \(Int(ref.loopEndFrac * 100))%")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(p.muted)
                            Slider(value: Binding(get: { ref.loopEndFrac }, set: { ref.setLoopBounds(startFrac: ref.loopStartFrac, endFrac: $0) }), in: 0.10...1.0)
                                .frame(width: 58)
                                .tint(p.accentBlue)
                        }
                    }

                    // Frente 2: Zoom 1x..8x + Auto-A4 + Transcrição Assistida (MusicXML / MIDI)
                    if let off = state.offlineAnalysis, !off.waveformEnvelope.isEmpty {
                        HStack(spacing: 3) {
                            ForEach([1.0, 2.0, 4.0, 8.0], id: \.self) { z in
                                let active = abs(state.melographZoom - z) < 0.1
                                Button("\(Int(z))x") {
                                    state.melographZoom = z
                                    if z <= 1.01 { state.melographScroll = 0.0 }
                                }
                                .font(.system(size: 9, weight: active ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(active ? p.brass.opacity(0.24) : p.ink.opacity(0.05)))
                                .foregroundStyle(active ? p.brass : p.muted)
                                .buttonStyle(.plain)
                            }
                        }

                        Button {
                            state.autoCalibrateA4FromOffline()
                        } label: {
                            Label(String(format: "Auto-A4 %.1fHz", off.estimatedA4Hz), systemImage: "tuningfork")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .lineLimit(1)
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(p.statusOk.opacity(0.18)))
                                .overlay(Capsule().stroke(p.statusOk.opacity(0.5), lineWidth: 0.8))
                                .foregroundStyle(p.statusOk)
                        }
                        .buttonStyle(.plain)
                        .help("Aplicar calibração automática de A4 detectada na gravação")

                        Button {
                            state.exportOfflineTranscriptionMusicXMLPanel()
                        } label: {
                            Label("MusicXML (\(off.transcribedNotes.count))", systemImage: "music.note.list")
                                .font(.system(size: 9.5, weight: .semibold))
                                .lineLimit(1)
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(p.brass.opacity(0.16)))
                                .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)
                        .help("Exportar transcrição microtonal assistida em MusicXML 4.0")

                        Button {
                            state.exportOfflineTranscriptionMidiPanel()
                        } label: {
                            Label("MIDI", systemImage: "pianokeys")
                                .font(.system(size: 9.5, weight: .semibold))
                                .lineLimit(1)
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(p.accentBlue.opacity(0.16)))
                                .overlay(Capsule().stroke(p.accentBlue.opacity(0.45), lineWidth: 0.8))
                                .foregroundStyle(p.accentBlue)
                        }
                        .buttonStyle(.plain)
                        .help("Exportar transcrição microtonal assistida em MIDI (.mid com Pitch Bend)")
                    }
                }
            }

            // Frente 2: Interactive Full-Track Waveform + F0 Sparkline + Intiqal Timeline Strip
            if ref.isPrecomputingAnalysis {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Pré-computando forma de onda, curva F0, A4 e linha temporal de Maqam/Intiqal...")
                        .font(.system(size: 10))
                        .foregroundStyle(p.muted)
                }
            } else if let off = state.offlineAnalysis, !off.waveformEnvelope.isEmpty {
                let dur = max(0.1, off.durationSec)
                let zoom = max(1.0, state.melographZoom)
                let winDur = dur / zoom
                let maxStart = max(0.0, dur - winDur)
                let winStart = max(0.0, min(maxStart, state.melographScroll * maxStart))
                let winEnd = winStart + winDur

                VStack(alignment: .leading, spacing: 5) {
                    GeometryReader { geo in
                        let w = max(1.0, geo.size.width)
                        let h = max(1.0, geo.size.height)
                        Canvas { ctx, sz in
                            // 1. Maqam / Intiqal background bands
                            let bandColors: [Color] = [p.brass, p.micro, p.accentBlue, p.statusOk]
                            for (idx, seg) in off.detectedModulations.enumerated() {
                                let x0 = CGFloat((seg.startSec - winStart) / winDur) * sz.width
                                let x1 = CGFloat((seg.endSec - winStart) / winDur) * sz.width
                                guard x1 > 0 && x0 < sz.width else { continue }
                                let rect = CGRect(x: max(0, x0), y: 0, width: max(1, min(sz.width, x1) - max(0, x0)), height: sz.height)
                                ctx.fill(Path(rect), with: .color(bandColors[idx % bandColors.count].opacity(0.11)))
                                if seg.isModulation && x0 > 1 && x0 < sz.width - 1 {
                                    var div = Path()
                                    div.move(to: CGPoint(x: x0, y: 0))
                                    div.addLine(to: CGPoint(x: x0, y: sz.height))
                                    ctx.stroke(div, with: .color(p.micro.opacity(0.65)), style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                                }
                            }

                            // 2. Loop A–B shaded region
                            if ref.loopEnabled {
                                let lx0 = CGFloat((ref.loopStartFrac * dur - winStart) / winDur) * sz.width
                                let lx1 = CGFloat((ref.loopEndFrac * dur - winStart) / winDur) * sz.width
                                if lx1 > 0 && lx0 < sz.width {
                                    let lRect = CGRect(x: max(0, lx0), y: 0, width: max(1, min(sz.width, lx1) - max(0, lx0)), height: sz.height)
                                    ctx.fill(Path(lRect), with: .color(p.accentBlue.opacity(0.16)))
                                }
                            }

                            // 3. Waveform envelope bars
                            let bins = off.waveformEnvelope.count
                            let midY = sz.height * 0.54
                            for b in 0..<bins {
                                let tSec = (Double(b) / Double(max(1, bins - 1))) * dur
                                guard tSec >= winStart && tSec <= winEnd else { continue }
                                let x = CGFloat((tSec - winStart) / winDur) * sz.width
                                let amp = CGFloat(off.waveformEnvelope[b]) * (sz.height * 0.42)
                                var bar = Path()
                                bar.move(to: CGPoint(x: x, y: midY - amp))
                                bar.addLine(to: CGPoint(x: x, y: midY + amp))
                                ctx.stroke(bar, with: .color(p.ink.opacity(0.32)), lineWidth: max(1.2, (sz.width / CGFloat(bins)) * CGFloat(zoom) * 0.65))
                            }

                            // 4. F0 Contour Sparkline
                            let visSamples = off.samples.filter { $0.timestamp >= winStart && $0.timestamp <= winEnd }
                            if visSamples.count >= 2 {
                                let minQ = (visSamples.map(\.quarterTone).min() ?? 96.0) - 2.0
                                let maxQ = (visSamples.map(\.quarterTone).max() ?? 144.0) + 2.0
                                let spanQ = max(8.0, maxQ - minQ)
                                var f0Path = Path()
                                var penDown = false
                                var prevT = -1.0
                                for s in visSamples {
                                    let x = CGFloat((s.timestamp - winStart) / winDur) * sz.width
                                    let normY = (s.quarterTone - minQ) / spanQ
                                    let y = sz.height - 4 - CGFloat(normY) * (sz.height - 8)
                                    if !penDown || (s.timestamp - prevT) > 0.20 {
                                        f0Path.move(to: CGPoint(x: x, y: y))
                                        penDown = true
                                    } else {
                                        f0Path.addLine(to: CGPoint(x: x, y: y))
                                    }
                                    prevT = s.timestamp
                                }
                                ctx.stroke(f0Path, with: .color(p.brass), lineWidth: 1.5)
                            }

                            // 5. Playhead cursor
                            let playSec = ref.loadedFileName != nil ? ref.currentTimeSec : state.melographCursorSec
                            if playSec >= winStart && playSec <= winEnd {
                                let px = CGFloat((playSec - winStart) / winDur) * sz.width
                                var line = Path()
                                line.move(to: CGPoint(x: px, y: 0))
                                line.addLine(to: CGPoint(x: px, y: sz.height))
                                ctx.stroke(line, with: .color(p.statusWarn), lineWidth: 1.8)
                            }
                        }
                        .background(RoundedRectangle(cornerRadius: 8).fill(p.ground.opacity(0.55)))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(p.line.opacity(0.45), lineWidth: 0.8))
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { val in
                                    let frac = max(0.0, min(1.0, Double(val.location.x / w)))
                                    let targetSec = winStart + frac * winDur
                                    state.seekReferenceAudio(toSec: targetSec)
                                }
                        )
                        .frame(width: w, height: h)
                    }
                    .frame(height: 54)

                    if zoom > 1.05 {
                        Slider(value: $state.melographScroll, in: 0.0...1.0)
                            .tint(p.brass)
                            .controlSize(.mini)
                    }

                    // Clickable Temporal Maqam / Sayr / Intiqal Pills
                    if !off.detectedModulations.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 5) {
                                ForEach(off.detectedModulations) { seg in
                                    let mins = Int(seg.startSec) / 60
                                    let secs = Int(seg.startSec) % 60
                                    let ts = String(format: "%d:%02d", mins, secs)
                                    Button {
                                        state.seekReferenceAudio(toSec: seg.startSec)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text(ts)
                                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(p.muted)
                                            Text("\(seg.maqamName) (\(seg.rootLabel))")
                                                .font(.system(size: 9.5, weight: .semibold))
                                                .foregroundStyle(seg.isModulation ? p.micro : p.ink)
                                            if seg.isModulation {
                                                Text("Intiqal")
                                                    .font(.system(size: 8, weight: .bold))
                                                    .padding(.horizontal, 4)
                                                    .padding(.vertical, 1)
                                                    .background(Capsule().fill(p.micro.opacity(0.22)))
                                                    .foregroundStyle(p.micro)
                                            }
                                        }
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(p.elevated.opacity(0.85)))
                                        .overlay(Capsule().stroke((seg.isModulation ? p.micro : p.brass).opacity(0.45), lineWidth: 0.7))
                                    }
                                    .buttonStyle(.plain)
                                    .help(String(format: "Ir para %@ · Confiança %.0f%%", ts, seg.confidence * 100))
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: maxWidth)
        .sayrSmokeGlass(palette: p, cornerRadius: 16, material: .hudWindow, tintOpacity: p.isLight ? 0.68 : 0.58, shadowRadius: 14)
    }
}
