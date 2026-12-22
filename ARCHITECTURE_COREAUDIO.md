# Sayr Audio — Arquitetura Nativa macOS & Ecossistema Modular (v47.0.0)

Este documento registra a arquitetura consolidada do motor de áudio nativo do **Sayr Studio macOS** (`SayrDSPKernel` + `SayrDreamDSPKernel` + `SayrOudRigKernel` C++20 + `SayrAudioEngine.swift` + `SayrAudioToMPEBridge.swift` + **8 extensões AUv3**) e as diretrizes arquiteturais (ADRs) do ecossistema **Sayr Audio**.

## ADR-001: Diretriz Arquitetural do Ecossistema (Native-First macOS & Web LTS)
- **Decisão (2026-12):** concentrar toda nova evolução de síntese física, DSP, efeitos, roteamento multi-bus, produção musical e integração DAW exclusivamente em **`sayr-studio-macos`** e nos seus plug-ins AUv3.
- **Suíte Web (`sayr-audio-labs` + 6 PWAs) em Modo LTS / Estável:** o motor de áudio Web (`sayr-core` v3.0.0 / `sayrSynthWorklet.js`) permanece congelado em estado estável e 100% offline para estudo portátil (iPad/mobile), acesso de alunos sem instalação e compartilhamento por link/`#s=`. A Web recebe apenas:
  1. correções de bugs e segurança;
  2. paridade de catálogo SSOT (Maqamat, Ajnas, Iqa'at e contrato `.sayrpack`);
  3. expansões pedagógicas e de repertório (lições, dossiês e peças).
- **Desktop Multiplataforma (`sayr-desktop-tauri`):** mantido em modo de manutenção sob demanda para distribuição Windows/Linux, sem competir por ciclos de engenharia com o app nativo macOS.
- **Item em Suspenso:** gravação de notas reais do Oud físico para o pacote híbrido `.sayrinst` (`sayr_dsp_load_sample_zone`), aguardando momento oportuno de captação.

## ADR-002: Modularização em 3 Pilares, Núcleo Compartilhado & Inclusão da Sayr Dream Suite (2026-12 · v43.0.0 → v44.0.0)
- **Contexto:** após atingir maturidade técnica (v42.0.0), empilhar ferramentas pedagógicas, produção DAW pesada e experimentação DSP na mesma superfície de produto dilui a identidade e sobrecarrega o fluxo de ensino e prática microtonal.
- **Decisão:** adotar o modelo **"Núcleo Único, Produtos Cirúrgicos"** sob o guarda-chuva **Sayr Audio**, separando responsabilidades em **1 Núcleo Compartilhado + 3 Pilares** (detalhados em `docs/MODULE_BOUNDARIES.md`):
  1. **Camada 0 — Núcleo Compartilhado (`SayrCore`):** `SayrDSPKernel` + `SayrDreamDSPKernel` (C++20 puro, lock-free, ceiling `-1.0 dBTP`) + `SayrTheory` (24-TET/53-TET/Just/Scala, Maqamat, Ajnas, Iqa'at, Acordes, YIN) + **App Group Shared Vault** (`group.labs.sayraudio.studio.shared`: `shared-presets.json`, `shared-scala.json` e `shared-irs/*.wav`).
  2. **Pilar 1 — Pedagogia & Prática (`Sayr Studio` + `Web LTS`):** foco em ensino de música, aprofundamento microtonal, Melograph 120 Hz + YIN, TakeLab A/B, Vocal Companion, Iqa' + Drone 3:2, 78 lições, 27 peças e tarefas (`.sayrassign`). No app macOS, `SayrWorkspaceProfile` separa a interface em **Pedagogia & Aula** (padrão enxuto), **Modo Lousa / Projeção** (alto contraste e foco em sala de aula) e **Estúdio & Produção** (bancada completa sob demanda).
  3. **Pilar 2 — Plugins DAW (`Sayr Audio Plugins` — 7 AUv3s):** compiláveis e validáveis de forma independente (`scripts/build-plugins-only.sh`), 100% desacoplados de código pedagógico e sincronizados ao app via App Group Shared Vault:
     - **Núcleo Acústico & Microtonal:** `SayrAUv3` (`aumu/s24t/Sayr`), `SayrRetunerAUv3` (`aumi/sret/Sayr`) e `SayrResonatorAUv3` (`aufx/sres/Sayr`).
     - **Sayr Dream Suite Promovida (v44.0.0):** `SayrTapeAUv3` (`aufx/stpe/Sayr`), `SayrBodyAUv3` (`aufx/sbdy/Sayr`), `SayrKinetixAUv3` (`aumi/sknx/Sayr`) e `SayrOpticAUv3` (`aumu/sopt/Sayr`).
  4. **Pilar 3 — Laboratório Experimental (`Sayr Labs` / `app-sayr-dream-suite` v3.8.0):** suíte experimental visual/interativa (Tauri v2 + Web Audio/WASM) integrada ao App Group Shared Vault (lendo `shared-scala.json` no Sayr Optic/Kinetix e exportando IRs acústicos `.wav` do Sayr Body para `shared-irs/`).
- **Governança Automatizada:** `scripts/audit-module-boundaries.sh` é executado dentro de `scripts/run-tests.sh` para impedir vazamento de dependências entre os 7 AUv3s, os kernels C++20 e a camada pedagógica.

## ADR-003: Separação Definitiva Pedagogia (Web) vs. Produção Microtonal & DAW (Desktop) (2026-12)
- **Contexto:** após consolidar os 3 pilares e os 7 plugins AUv3 (v44.0.0), ficou claro que o público pedagógico (alunos em celular, tablet, Chromebook e Windows sem DAW) é melhor servido pela Web democrática sem instalação, enquanto o maior diferencial técnico do Desktop nativo está em **quebrar o teto 12-TET das DAWs** e integrar instrumentos acústicos reais (especialmente o Oud de cordas duplas) ao fluxo de produção.
- **Decisão (atualiza ADR-001 e refina ADR-002):**
  1. **Pedagogia & Ensino → Ecossistema Web (`sayr-audio-labs` + 6 PWAs):** deixa o congelamento estrito do ADR-001 e assume oficialmente o papel de casa primária para ensino, prática guiada, dossiês, repertório, Classroom e acesso democrático sem instalação. A ponte com o Desktop ocorre via `.scl`, `.sayrpack` e MusicXML 4.0.
  2. **Produção, Roteamento & Ponte Microtonal DAW → Desktop Nativo (`sayr-studio-macos` + 7 AUv3s):** foco exclusivo em baixa latência, tradução bidirecional **Instrumento Real ↔ 24-TET/53-TET/Scala ↔ DAW** (Audio-to-MPE, MIDI FX microtonais, Audio-Through ciente de Maqam/Iqa') e remoção gradual de superfícies puramente didáticas do app desktop.
  3. **Oud Desktop Especializado (Instrumento Real & Cordas Duplas):** evoluir o foco do Oud no desktop para um *Rig / Channel Strip* dedicado ao Oud físico captado (piezo/microfone), com modelagem de bojo (IR True Stereo), tracking/harmonização 24-TET tolerante a cordas duplas (*courses*), cordas simpáticas dinâmicas e saída paralela Audio-to-MPE para a DAW.
  4. **Papéis Oficiais da Sayr Dream Suite (Instrumento vs. Processador/Modulador):**
     - **Sayr Tape (`aufx/stpe`):** Processador de Áudio & Live Tape Looper (fita magnética, varispeed, freeze, sincronização a *Iqa'*).
     - **Sayr Body (`aufx/sbdy`):** Processador / Ressonador Modal Acústico afinável no Maqam (peça central para o Oud real + modo secundário de excitação MIDI + exportação de IRs para `SharedVault`).
     - **Sayr Optic (`aumu/sopt`):** Instrumento Digital Microtonal (síntese aditiva/espectral + Scala 128) com evolução prevista para modo secundário de Filtro Espectral / Vocoder via *Sidechain*.
     - **Sayr Kinetix (`aumi/sknx`):** Modulador & Gerador Físico MIDI-MPE / CC / OSC (cérebro de movimento que controla *Optic*, *Tape*, *Body* ou qualquer plugin da DAW).
- **Status de Execução:** **Fase A concluída** (`v45.0.0` / `app-sayr-dream-suite v4.0.0`); **Fase B concluída** (`v46.0.0`: `SayrOudRigKernel`, 8º AUv3 `SayrOudRigAUv3` `aufx/soud/Sayr` e ponte CoreMIDI `SayrAudioToMPEBridge`); **Fase C concluída** (`v47.0.0`: Desktop promovido a Hub de Produção DAW por padrão com diagnóstico completo de 8 AUv3s, e Portal Web `sayr-audio-labs` oficializado como casa democrática da Pedagogia).

## Arquitetura Consolidada (v40.0.0 – v47.0.0)
- **Camada 0 C++20 Lock-Free & Allocation-Free (`Sources/SayrDSPKernel/`):**
  - `SayrDSPKernel`: 28 modelos físicos de timbres + motor percussivo paramétrico de 28 vozes com dispersão allpass, 8×512-tap Body IRs + **True Stereo 4 canais (`LL`/`LR`/`RL`/`RR` via `vDSP_conv`)**, articulação expressiva (*Legato/Hammer-on/Pull-off*, *Zahfa glide* e *Tremolo Rash*), camada híbrida Hermite (`sayr_dsp_load_sample_zone`), MPE por voz, Spectral Freeze, Audio-Through Resonator, FX v2/v3, True Multi-Bus e limiter `-1.0 dBTP` (RMS spread `3.60 dB`).
  - `SayrDreamDSPKernel` (`v4.0`): motor C++20 unificado da **Sayr Dream Suite** (`TapeEngine` v2 com Host/Iqa' Sync + Feedback HPF + Hiss, `BodyEngine` v2 com Modal Pitch Lock + exportação de IR 2048-tap, `OpticEngine` v2 com 6 paletas + ADSR + ZDF SVF + Per-Voice MPE, e `KinetixEngine` v2 multi-partícula + Gate Note-Off + CC74/CC1/CC11).
  - `SayrOudRigKernel` (`v46.0`): channel strip dedicado ao Oud físico com cordas duplas (*courses*): De-Piezo dinâmico 2 bandas (`2.15/3.15 kHz`) + alinhamento de fase `0–2 ms`, 4 Body IRs + custom IR (`shared-irs/`), `DoubleCoursePitchTracker` (YIN/CMNDF dual-window anti-beating e anti-octave-flip), Modal Harmonizer 24-TET/Scala, banco simpático dinâmico com ducking de risha, ceiling `-1.0 dBTP` e fila lock-free Audio-to-MPE.
- **Pilar 2 — 8 Plugins AUv3 (`scripts/build-plugins-only.sh` & `scripts/validate-auv3.sh --auval`):**
  1. `SayrAUv3.appex` (`aumu/s24t/Sayr`): instrumento microtonal 24-TET/53-TET/Scala com 64 parâmetros.
  2. `SayrRetunerAUv3.appex` (`aumi/sret/Sayr`): MIDI FX microtonal MPE + Scala `.scl` do App Group.
  3. `SayrResonatorAUv3.appex` (`aufx/sres/Sayr`): ressonador simpático + IR True Stereo 4ch + descoberta de `shared-irs/`.
  4. `SayrTapeAUv3.appex` (`aufx/stpe/Sayr`): fita magnética de 4 rolos com varispeed (-2x..+2x), Host/Iqa' Sync, wow/flutter, desgaste LP e freeze.
  5. `SayrBodyAUv3.appex` (`aufx/sbdy/Sayr`): escultor modal de 16 modos + Modal Pitch Lock + FDN 8ch + exportação de IR para `shared-irs/`.
  6. `SayrKinetixAUv3.appex` (`aumi/sknx/Sayr`): MIDI FX gerativo físico multi-partícula (Pêndulo, Órbita, Colisor) com saída MPE 24-TET + Gate Note-Off + CC74/CC1/CC11.
  7. `SayrOpticAUv3.appex` (`aumu/sopt/Sayr`): sintetizador aditivo de 32 parciais, 6 paletas, ADSR, ZDF SVF, Per-Voice MPE + tabela Scala 128 notas via App Group Shared Vault.
  8. `SayrOudRigAUv3.appex` (`aufx/soud/Sayr`): Rig para Oud real com cordas duplas (De-Piezo, Body Sculptor IR, Double-Course Pitch Tracker, Modal Harmonizer 24-TET, Sympathetic Bank e saída paralela Audio-to-MPE via `midiOutputEventBlock`).
- **Ponte CoreMIDI Virtual (`Sources/SayrStudio/Audio/SayrAudioToMPEBridge.swift`):** porta virtual `Sayr Audio-to-MPE Out` com configuração MPE Lower Zone (RPN `00 06`, Ch 2–15, `±48 st`) para rotear o Oud físico diretamente a qualquer DAW.
- **Pilar 1 — Estúdio Pedagógico & Produção Modular:**
  - `SayrWorkspaceProfile` (*Pedagogia & Aula*, *Modo Lousa / Projeção*, *Estúdio & Produção*), `SayrUnifiedStudioRackView` (6 abas por domínio musical), Arranjador Timeline sincronizado ao ciclo do Iqa', Melograph ProMotion Metal 120 Hz, Audio Looper 24-bit WAV, Partitura 24-TET ao vivo, Preset Vault e vDSP YIN (`~0,068 ms/window`).
