# SayrDSP Core — Arquitetura do Motor de Áudio Nativo macOS (v40.0.0)

Este documento registra a arquitetura consolidada do motor de áudio nativo do **Sayr Studio macOS** (`SayrDSPKernel` C++20 + `SayrAudioEngine.swift` + 3 extensões AUv3) e a diretriz arquitetural do ecossistema Sayr Audio Labs.

## ADR-001: Diretriz Arquitetural do Ecossistema (Native-First macOS & Web LTS)
- **Decisão (2026-12):** concentrar toda nova evolução de síntese física, DSP, efeitos, roteamento multi-bus, produção musical e integração DAW exclusivamente em **`sayr-studio-macos`** e nos seus **3 plug-ins AUv3** (`aumu/s24t/Sayr`, `aumi/sret/Sayr`, `aufx/sres/Sayr`).
- **Suíte Web (`sayr-audio-labs` + 6 PWAs) em Modo LTS / Estável:** o motor de áudio Web (`sayr-core` v3.0.0 / `sayrSynthWorklet.js`) permanece congelado em estado estável e 100% offline para estudo portátil (iPad/mobile), vitrine zero-install e compartilhamento por link/`#s=`. A Web recebe apenas:
  1. correções de bugs e segurança;
  2. paridade de catálogo SSOT (Maqamat, Ajnas, Iqa'at e contrato `.sayrpack`);
  3. expansões pedagógicas e de repertório (lições, dossiês e peças).
- **Desktop Multiplataforma (`sayr-desktop-tauri`):** mantido em modo de manutenção sob demanda para distribuição Windows/Linux, sem competir por ciclos de engenharia com o app nativo macOS.
- **Item em Suspenso:** gravação de notas reais do Oud físico para o pacote híbrido `.sayrinst` (`sayr_dsp_load_sample_zone`), aguardando momento oportuno de captação.

## Arquitetura Consolidada (Fases 1–10D · v40.0.0)
- **Núcleo C++20 Lock-Free & Allocation-Free (`Sources/SayrDSPKernel/`):**
  - 28 modelos físicos de timbres + motor percussivo paramétrico de 28 vozes com dispersão allpass, 8×512-tap Body IRs (`vDSP_conv`), camada híbrida Hermite (`sayr_dsp_load_sample_zone`), MPE por voz, Spectral Freeze, Audio-Through Resonator e limiter `-1.0 dBTP` (RMS spread `3.60 dB`).
  - Cadeia modular de FX: `SayrFXModulation.hpp` (SVF, Phaser, Tremolo, Spring, LFO/Envelope), `SayrFXPhase8.hpp` (Harmonizer 24-TET, Granular Cloud, Tape Echo, Mid/Side, Matriz de Modulação 6 slots, Palco 2D) e `SayrFXPhase9.hpp` (Micro-Realismo Acústico e 5 perfis de Microfone/Pré-Amp).
  - Roteamento **True Multi-Bus** (`sayr_dsp_render_multibus`: Master, Instrumento, Percussão, Mic) com monitoramento ao vivo e Feedback Guard.
- **Host & Ecossistema AUv3 (Apple `auval` 3/3 PASS):**
  - `SayrAUv3.appex` (`aumu/s24t/Sayr`): instrumento microtonal 24-TET/53-TET/Scala com 59 parâmetros automatizáveis, 8 factory presets e UI SwiftUI em 2 abas.
  - `SayrRetunerAUv3.appex` (`aumi/sret/Sayr`): MIDI FX microtonal com 6 parâmetros e 4 factory presets.
  - `SayrResonatorAUv3.appex` (`aufx/sres/Sayr`): efeito de áudio com 27 parâmetros, 6 factory presets, `fullState` e UI SwiftUI em 2 abas.
  - Host AUv3 interno (`SayrAUv3PluginHost.swift`) para encadear efeitos (`aufx`) e instrumentos (`aumu`) externos por barramento.
- **Fluxo de Estúdio & Performance:**
  - Captura Retroativa (90s), Audio Looper sincronizado ao Iqa' (24-bit WAV), MIDI Learn Universal, Partitura/Tablatura 24-TET ao vivo, Preset Vault (`.sayrpreset`), `⌘K` Command Palette, 3 Perfis de Onboarding e detecção de afinação vDSP YIN (`~0.04–0.07 ms/window`).

## Roadmap macOS — Fase 11 (Planejamento Native-First)
- **11A — Expressividade Real-Time & Áudio Pro:**
  - *True Stereo Convolution (4 canais L→L, L→R, R→L, R→R)* via `vDSP_conv` para salas acústicas reais e IRs de luthieria importáveis pelo usuário (`.wav` drag-and-drop).
  - *Articulação Avançada de Mão Direita/Esquerda:* detecção de velocidade/legato para *hammer-on*, *pull-off*, *glissando/zahfa* contínuo e *tremolo rash* acionável por aftertouch/CC ou pedal de expressão.
- **11B — Arranjo Multi-Pista & Exportação de Estúdio:**
  - *Arranger / Pattern Timeline Nativo* acoplando o Looper 24-bit, DrumLab 1–16 pistas e Takht Companion com exportação simultânea de Stems 24-bit WAV + MIDI 24-TET (MPE/Pitch-Bend) + MusicXML 24-TET.
  - *Snapshots de Mixagem & Automação por Cena* (transição suave sem estalos entre seções de Taqsim/Sama'i/Bashraf).
- **11C — Integração DAW & Ecossistema Apple:**
  - *Drag-and-Drop Direto para DAW:* arrastar frases do Melograph, padrões do Iqa'/DrumLab ou loops gravados diretamente como `.mid` ou `.wav` para Logic Pro / Reaper / Ableton Live.
  - *Preset Sync Compartilhado (App Group):* compartilhar presets `.sayrpreset` e escalas Scala `.scl` automaticamente entre o app standalone e os 3 plug-ins AUv3.
- **11D — Acabamento Visual Metal & Distribuição:**
  - *Espectrograma / Melograph Acelerado por Metal* a 120 Hz (ProMotion) com baixa carga de CPU durante gravações longas.
  - *Pipeline de Release Externo:* assinatura Developer ID, notarização Apple (`notarize-and-certify.sh`), DMG Universal (`arm64` + `x86_64`) e pacote `.sayrinst` com amostras reais do Oud físico quando a etapa de gravação for retomada.
