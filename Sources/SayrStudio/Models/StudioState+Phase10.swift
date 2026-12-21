import Foundation

/// Phase 10A: Quick-Start User Profile for frictionless 1-click studio configuration.
public enum SayrUserProfilePreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case oudist = "Oudista & Maqam"
    case microtonalComposer = "Compositor Microtonal"
    case dawProducer = "Produtor DAW & Live"

    public var id: String { rawValue }

    public var subtitle: String {
        switch self {
        case .oudist:
            return "Oud + Maqam Rast (Cairo) + Micro-Realismo natural + Pré-Amp Ribbon"
        case .microtonalComposer:
            return "Qanun + 24-TET + Harmonizer Modal + Partitura 24-TET ao Vivo"
        case .dawProducer:
            return "Oud + Multi-Bus AUv3 + Tape Echo + Tube Preamp"
        }
    }
}

/// Phase 10A: Unified Command Palette item for instant navigation & tool discovery.
public struct SayrCommandAction: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let category: String
    public let detail: String
    public let shortcutHint: String

    public init(id: String, title: String, category: String, detail: String, shortcutHint: String = "") {
        self.id = id
        self.title = title
        self.category = category
        self.detail = detail
        self.shortcutHint = shortcutHint
    }
}

extension StudioState {
    public var allCommandPaletteActions: [SayrCommandAction] {
        [
            SayrCommandAction(id: "workspace_pedagogy", title: "Modo de Trabalho: Pedagogia & Aula", category: "Modos de Superfície", detail: SayrWorkspaceProfile.pedagogy.subtitle, shortcutHint: "Pedagogia"),
            SayrCommandAction(id: "workspace_classroom", title: "Modo de Trabalho: Modo Lousa (Projetor)", category: "Modos de Superfície", detail: SayrWorkspaceProfile.classroomBoard.subtitle, shortcutHint: "Lousa"),
            SayrCommandAction(id: "workspace_production", title: "Modo de Trabalho: Estúdio & Produção (DAW)", category: "Modos de Superfície", detail: SayrWorkspaceProfile.production.subtitle, shortcutHint: "Produção"),
            SayrCommandAction(id: "open_phase11_expressive", title: "Expressividade (Legato/Zahfa/Rash) & IR True Stereo 4ch", category: "Acústica & Expressão", detail: "Convolução 4 canais vDSP, legato físico, zahfa, tremolo rash e pré-amp", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase11_arranger", title: "Arranjador Timeline, Cenas & Bundle de Estúdio", category: "Arranjador & Cenas", detail: "Seções Khana/Taslim sincronizadas ao Iqa', crossfade sem clique e Stems 24-bit", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase11_daw", title: "DAW Drag-and-Drop, MIDI Learn & App Group AUv3 Sync", category: "DAW & Vault", detail: "Arrastar .mid/.wav direto para DAW e sincronizar Presets/Scala com os 3 AUv3", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase11_metal", title: "Melograph ProMotion 120 Hz Metal & Sistema", category: "GPU & Sistema", detail: "Espectrograma GPU 120 Hz e certificação Universal Binary / Notarization", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase9_looper", title: "Audio Looper Sincronizado ao Iqa'", category: "Looper & Partitura", detail: "Gravar, overdub e exportar loops 24-bit WAV no ciclo rítmico", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase9_midilearn", title: "MIDI Learn Universal", category: "DAW & Vault", detail: "Mapear CCs MIDI para timbre, FX, pré-amp e micro-realismo", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase9_score", title: "Partitura & Tablatura 24-TET ao Vivo", category: "Looper & Partitura", detail: "Notação microtonal em tempo real com quartos de tom", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase9_vault", title: "Preset Vault Unificado (.sayrpreset)", category: "DAW & Vault", detail: "6 presets de fábrica e snapshots completos sincronizados via App Group", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_phase8_fx", title: "Laboratório FX v3, Mod Matrix & Palco 2D", category: "Áudio & FX", detail: "Harmonizer 24-TET, Granular Cloud, Tape Echo, Mid/Side e Palco 2D", shortcutHint: "Studio Rack"),
            SayrCommandAction(id: "open_stage_deck", title: "Modo Palco (Live Stage Deck)", category: "Performance", detail: "Interface minimalista de palco com bloqueio de toque acidental", shortcutHint: "Palco"),
            SayrCommandAction(id: "toggle_live_mic", title: "Alternar Monitoramento Live Mic/Linha", category: "Áudio & FX", detail: "Monitoramento de entrada com Feedback Guard e AUv3 de entrada", shortcutHint: "Live Mic"),
            SayrCommandAction(id: "capture_retro", title: "Capturar Últimos 60s (Retroactive Capture)", category: "Performance", detail: "Salvar improviso recente automaticamente no Looper", shortcutHint: "60s"),
            SayrCommandAction(id: "profile_oudist", title: "Perfil Rápido: Oudista & Maqam", category: "Perfis Rápidos", detail: SayrUserProfilePreset.oudist.subtitle, shortcutHint: "1-Click"),
            SayrCommandAction(id: "profile_composer", title: "Perfil Rápido: Compositor Microtonal", category: "Perfis Rápidos", detail: SayrUserProfilePreset.microtonalComposer.subtitle, shortcutHint: "1-Click"),
            SayrCommandAction(id: "profile_producer", title: "Perfil Rápido: Produtor DAW & Live", category: "Perfis Rápidos", detail: SayrUserProfilePreset.dawProducer.subtitle, shortcutHint: "1-Click"),
            SayrCommandAction(id: "panic_audio", title: "Pânico de Áudio (Silenciar Tudo)", category: "Sistema", detail: "Interrompe imediatamente todas as vozes e delays ativos", shortcutHint: "Esc")
        ]
    }

    public func filteredCommandPaletteActions() -> [SayrCommandAction] {
        let q = commandPaletteQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return allCommandPaletteActions }
        return allCommandPaletteActions.filter {
            $0.title.lowercased().contains(q)
                || $0.category.lowercased().contains(q)
                || $0.detail.lowercased().contains(q)
        }
    }

    public func applyUserProfile(_ profile: SayrUserProfilePreset) {
        activeUserProfile = profile
        switch profile {
        case .oudist:
            acousticTimbre = .oud
            temperament = .cairo
            microRealism = SayrMicroRealismSettings(amount: 0.34, fretNoise: 0.52, keyRelease: 0.36, breathNoise: 0.15)
            micPreamp = SayrMicPreampSettings(profile: .warmRibbon, drive: 0.18, color: 0.58)
            syncMicroRealismAndPreamp()
            whisper("Perfil aplicado: Oudista & Maqam (Oud + Cairo + Ribbon Preamp)")
        case .microtonalComposer:
            acousticTimbre = .qanun
            temperament = .tet24
            microRealism = SayrMicroRealismSettings(amount: 0.24, fretNoise: 0.25, keyRelease: 0.45, breathNoise: 0.10)
            micPreamp = SayrMicPreampSettings(profile: .condenserLdc, drive: 0.12, color: 0.62)
            syncMicroRealismAndPreamp()
            phase9StudioTab = 2
            whisper("Perfil aplicado: Compositor Microtonal (Qanun + 24-TET + Condenser LDC)")
        case .dawProducer:
            acousticTimbre = .oud
            temperament = .tet24
            microRealism = SayrMicroRealismSettings(amount: 0.28, fretNoise: 0.40, keyRelease: 0.30, breathNoise: 0.20)
            micPreamp = SayrMicPreampSettings(profile: .tubePreamp, drive: 0.36, color: 0.64)
            syncMicroRealismAndPreamp()
            whisper("Perfil aplicado: Produtor DAW & Live (Tube Preamp + Multi-Bus AUv3)")
        }
    }

    public func executeCommandAction(_ action: SayrCommandAction) {
        showCommandPaletteSheet = false
        switch action.id {
        case "workspace_pedagogy":
            setWorkspaceProfile(.pedagogy)
        case "workspace_classroom":
            setWorkspaceProfile(.classroomBoard)
        case "workspace_production":
            setWorkspaceProfile(.production)
        case "open_phase11_expressive":
            phase11StudioTab = 0
            unifiedStudioRackTab = 0
            showUnifiedStudioRack = true
        case "open_phase11_arranger":
            phase11StudioTab = 1
            unifiedStudioRackTab = 3
            showUnifiedStudioRack = true
        case "open_phase11_daw":
            phase11StudioTab = 2
            unifiedStudioRackTab = 4
            showUnifiedStudioRack = true
        case "open_phase11_metal":
            phase11StudioTab = 3
            unifiedStudioRackTab = 5
            showUnifiedStudioRack = true
        case "open_phase9_looper":
            phase9StudioTab = 0
            unifiedStudioRackTab = 2
            showUnifiedStudioRack = true
        case "open_phase9_midilearn":
            phase9StudioTab = 1
            unifiedStudioRackTab = 4
            showUnifiedStudioRack = true
        case "open_phase9_score":
            phase9StudioTab = 2
            unifiedStudioRackTab = 2
            showUnifiedStudioRack = true
        case "open_phase9_vault":
            phase9StudioTab = 3
            unifiedStudioRackTab = 4
            showUnifiedStudioRack = true
        case "open_phase8_fx":
            unifiedStudioRackTab = 1
            showUnifiedStudioRack = true
        case "open_stage_deck":
            showLiveStageDeck = true
        case "toggle_live_mic":
            liveMonitor.enabled.toggle()
            syncLiveMicMonitoring()
        case "capture_retro":
            captureRetroactiveLastMinute(seconds: 60.0)
        case "profile_oudist":
            applyUserProfile(.oudist)
        case "profile_composer":
            applyUserProfile(.microtonalComposer)
        case "profile_producer":
            applyUserProfile(.dawProducer)
        case "panic_audio":
            audio.panicStopAll()
            whisper("Áudio silenciado (Panic)")
        default:
            break
        }
    }
}
