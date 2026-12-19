import AppKit
import SwiftUI

private struct SayrWindowMenuCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandMenu("Janelas") {
            Button("Abrir Melograph em Nova Janela") {
                openWindow(id: "melograph-window")
            }
            .keyboardShortcut("1", modifiers: [.command, .option])

            Button("Abrir Iqa' Studio em Nova Janela") {
                openWindow(id: "iqa-window")
            }
            .keyboardShortcut("2", modifiers: [.command, .option])

            Button("Abrir Academia / Estudos em Nova Janela") {
                openWindow(id: "study-window")
            }
            .keyboardShortcut("3", modifiers: [.command, .option])
        }
    }
}

@main
struct SayrStudioApp: App {
    private let state = StudioState()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Sayr Studio") {
            SanctuaryShellView(state: state)
                .frame(minWidth: 720, minHeight: 540)
                .onOpenURL { url in
                    state.handleIncomingURL(url)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1440, height: 900)
        .commands {
            SayrWindowMenuCommands()

            CommandGroup(replacing: .newItem) {
                Button("Abrir .sayrpack ou .scl...") {
                    state.openSayrPackPanel()
                }
                .keyboardShortcut("o", modifiers: .command)

                Button("Salvar .sayrpack...") {
                    state.saveSayrPackPanel()
                }
                .keyboardShortcut("s", modifiers: .command)

                Divider()

                Button("Importar Escala Scala (.scl)...") {
                    state.importScalaPanel()
                }

                Button("Exportar Maqam como Scala (.scl)...") {
                    state.exportScalaPanel()
                }

                Button("Importar Mapeamento (.kbm)...") {
                    state.importKbmPanel()
                }

                Button("Exportar Mapeamento (.kbm)...") {
                    state.exportKbmPanel()
                }

                Button("Exportar Afinação AnaMark (.tun)...") {
                    state.exportTunPanel()
                }

                Button("Exportar Tabela MIDI MTS (.syx)...") {
                    state.exportMtsSysexPanel()
                }

                Button("Importar Partitura MusicXML 4.0 (.musicxml)...") {
                    state.importMusicXmlRepertoirePanel()
                }

                Button("Transcrever Melograph para MusicXML 4.0...") {
                    state.transcribeMelographToMusicXmlPanel()
                }

                Button("Exportar Curva Melograph (.csv)...") {
                    state.exportMelographCSVPanel()
                }

                Button("Exportar Curva Melograph (.json)...") {
                    state.exportMelographJSONPanel()
                }

                Button("Exportar Sequência WAV 24-bit Estéreo...") {
                    state.exportActiveSequenceWav24Panel()
                }

                Button("Exportar Stems WAV 24-bit do Looper (4 Pistas)...") {
                    state.exportLooperStemsWav24Panel()
                }

                Divider()

                Button("Exportar Stems WAV do Iqa'...") {
                    state.exportIqaStemsPanel()
                }

                Button("Exportar Escala/Maqam em WAV Offline...") {
                    state.exportActiveScaleWAV()
                }

                Button("Exportar Folha de Estudo (PDF Vetorial)...") {
                    state.exportVectorPDFPanel()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])

                Button("Exportar Workbook Didático (PDF 2 Págs)...") {
                    state.exportWorkbookPDFPanel()
                }

                Button("Exportar Relatório de Campo (PDF)...") {
                    state.exportSessionFieldReportPDF()
                }

                Divider()

                Button("Desfazer Edição Melódica") {
                    state.undoMelodicEdit()
                }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(!state.canUndoMelodic)

                Button("Refazer Edição Melódica") {
                    state.redoMelodicEdit()
                }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!state.canRedoMelodic)

                Button("Copiar Link Compartilhável (sayr://)") {
                    state.copyShareableURLToClipboard()
                }

                Button("Exportar Captura PNG (Alta Resolução)...") {
                    state.exportSnapshotPNGPanel()
                }

                Divider()

                Button(state.isRecording ? "Parar Gravação WAV" : "Gravar Sessão PCM WAV") {
                    state.toggleRecording()
                }
                .keyboardShortcut("r", modifiers: .command)

                Button("Exportar Último Take (.wav)...") {
                    state.exportWavPanel()
                }
                .disabled(state.lastTake == nil)
            }

            CommandMenu("Estúdios") {
                Button("Tela Inicial") {
                    state.showSanctuary()
                }
                .keyboardShortcut("0", modifiers: .command)

                Divider()

                ForEach(Array(PortalKind.allCases.enumerated()), id: \.element.id) { idx, portal in
                    Button("\(portal.numeral) · \(portal.title)") {
                        state.enterPortal(portal)
                    }
                    .keyboardShortcut(KeyEquivalent(Character("\(idx + 1)")), modifiers: .command)
                }

                Divider()

                Button("Dossiês de Estudo Interativos") {
                    state.studyDrawerOpen.toggle()
                }
                .keyboardShortcut("j", modifiers: .command)

                Button("Dicionário de Acordes & Equivalentes") {
                    state.chordDictionaryOpen.toggle()
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])

                Button("Mapa Constelação de Modulação (Intiqal)") {
                    state.intiqalMapOpen.toggle()
                }
                .keyboardShortcut("i", modifiers: [.command, .shift])

                Button("Modo Palco / Zen Full-Bleed") {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        state.zenMode.toggle()
                    }
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])

                Button("Alternar Tela Dividida") {
                    state.toggleMirror()
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Button("Expandir / Recolher Barra Lateral") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        state.railExpanded.toggle()
                    }
                }
                .keyboardShortcut("\\", modifiers: .command)

                Button("Abrir / Fechar Inspetor Lateral") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        state.rightInspectorOpen.toggle()
                    }
                }
                .keyboardShortcut("i", modifiers: .command)

                Button("Paleta de Comandos") {
                    state.commandMirrorOpen.toggle()
                }
                .keyboardShortcut("k", modifiers: .command)

                Divider()

                Button("Palco · Vamps, Setlists & Pedal") {
                    state.stageWorkflowSheetOpen.toggle()
                }
                .keyboardShortcut("v", modifiers: [.command, .shift])

                Button("Sala de Aula, Vault, Repertório & Manual") {
                    state.classroomVaultSheetOpen.toggle()
                }
                .keyboardShortcut("b", modifiers: [.command, .shift])

                Button("Ponte OSC & BLE-MIDI") {
                    state.connectivitySheetOpen.toggle()
                }
                .keyboardShortcut("u", modifiers: [.command, .shift])
            }

            CommandMenu("Áudio & Visual") {
                Button(state.transportRunning ? "Pausar Transporte" : "Iniciar Transporte Sync") {
                    state.toggleTransport()
                }
                .keyboardShortcut(.space, modifiers: [])

                Button("Ouvir Jins / Sayr Atual") {
                    state.playSayrPreview()
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])

                Button(state.droneEnabled ? "Desligar Drone 3:2" : "Ligar Drone 3:2") {
                    state.toggleDrone()
                }
                .keyboardShortcut("d", modifiers: [.command, .shift])

                Button("Abrir Mini-Mixer & EQ Master") {
                    state.mixerSheetOpen.toggle()
                }
                .keyboardShortcut("x", modifiers: [.command, .shift])

                Divider()

                Button(state.modalBackingTrackEnabled ? "Desativar Backing Track Modal 24-TET" : "Ativar Backing Track Modal 24-TET") {
                    state.modalBackingTrackEnabled.toggle()
                    state.whisper(state.modalBackingTrackEnabled ? "Backing Track Modal 24-TET ativado" : "Backing Track Modal desativado")
                }
                .keyboardShortcut("b", modifiers: [.command, .option])

                Button(state.smartCompanionEnabled ? "Desativar Acompanhador Inteligente" : "Ativar Acompanhador Inteligente (Auto-Jins)") {
                    state.smartCompanionEnabled.toggle()
                    state.whisper(state.smartCompanionEnabled ? "Acompanhador Inteligente ativado" : "Acompanhador Inteligente desativado")
                }
                .keyboardShortcut("a", modifiers: [.command, .option])

                Button("Sincronizar Sessão com iCloud") {
                    state.syncToiCloud()
                }

                Button("Integração DAW / Audio Unit v3 (AUv3) & Diagnóstico...") {
                    state.auv3SheetOpen.toggle()
                }

                Button("Exportar Diagnóstico de Distribuição (.json)...") {
                    state.exportDiagnosticsJSONPanel()
                }

                Button("Assistente de Calibração de Áudio & Boas-Vindas...") {
                    state.onboardingSheetOpen.toggle()
                }

                Button(state.midiClockOutEnabled ? "Desativar MIDI Clock Out (24 PPQN)" : "Ativar MIDI Clock Out (24 PPQN)") {
                    state.midiClockOutEnabled.toggle()
                    state.midi.midiClockOutEnabled = state.midiClockOutEnabled
                    if state.transportRunning {
                        if state.midiClockOutEnabled { state.midi.startMidiClock(bpm: state.bpm) } else { state.midi.stopMidiClock() }
                    }
                    state.whisper(state.midiClockOutEnabled ? "MIDI Clock Master 24 PPQN ativo" : "MIDI Clock Master pausado")
                }

                Menu("Temperamentos Históricos (MicroLab)") {
                    Button("Al-Farabi (3ª Neutra 27:22 · 354,5¢)") { state.applyHistoricalTemperamentPreset("al_farabi") }
                    Button("Safi al-Din (17 Limas Pitagóricas)") { state.applyHistoricalTemperamentPreset("safi_al_din") }
                    Button("Arel-Ezgi-Uzdilek (53-TET · Komas)") { state.applyHistoricalTemperamentPreset("arel_ezgi_53") }
                    Button("Entonação Justa 5-Limit (Pura)") { state.applyHistoricalTemperamentPreset("just_5") }
                }

                Button("Carregar Impulse Response (.wav)...") {
                    state.loadCustomIRPanel()
                }

                Button("Silenciar Tudo (Panic)") {
                    state.panicStopAll()
                }
                .keyboardShortcut(.escape, modifiers: [])

                Divider()

                Button("Galeria de 16 Paletas & 4 Arquiteturas") {
                    state.themeGalleryOpen.toggle()
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])

                Button("Próxima Paleta WCAG") {
                    state.cyclePalette()
                }
                .keyboardShortcut("t", modifiers: [.command, .option])

                Button(state.highContrastEnabled ? "Desativar Alto Contraste (WCAG AAA)" : "Ativar Alto Contraste (WCAG AAA)") {
                    state.highContrastEnabled.toggle()
                    state.persistPrefs()
                    state.whisper(state.highContrastEnabled ? "Alto Contraste WCAG AAA ativo" : "Alto Contraste desativado")
                }

                Menu("Idioma da Interface (\(state.appLanguage.shortCode))") {
                    ForEach(SayrLanguage.allCases, id: \.self) { lang in
                        Button(lang.displayName) {
                            state.setAppLanguage(lang)
                        }
                    }
                }
            }
        }

        Window("Sayr Melograph", id: "melograph-window") {
            MelographPortalView(state: state)
                .frame(minWidth: 680, minHeight: 460)
                .background(state.palette.ground)
                .preferredColorScheme(state.palette.isLight ? .light : .dark)
        }
        .defaultSize(width: 1080, height: 680)

        Window("Sayr Iqa' Studio", id: "iqa-window") {
            IqaPortalView(state: state)
                .padding(14)
                .frame(minWidth: 680, minHeight: 500)
                .background(state.palette.ground)
                .preferredColorScheme(state.palette.isLight ? .light : .dark)
        }
        .defaultSize(width: 1080, height: 720)

        Window("Academia Sayr", id: "study-window") {
            StudyDossiersView(state: state)
                .frame(minWidth: 960, minHeight: 640)
                .background(state.palette.ground)
                .preferredColorScheme(state.palette.isLight ? .light : .dark)
        }
        .defaultSize(width: 1120, height: 760)
    }
}
