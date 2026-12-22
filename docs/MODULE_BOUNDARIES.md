# Sayr Audio — Fronteiras de Módulos (ADR-002 / ADR-003 · v47.0.0)

Este mapa define a separação arquitetural oficial do ecossistema **Sayr Audio** em `sayr-studio-macos`, garantindo reutilização máxima do motor sem acoplamento indevido entre Pedagogia, Plugins DAW e Laboratório Experimental.

## 1. Camada 0 — Núcleo Compartilhado (`SayrCore`)
Não pode depender de Views de pedagogia, fluxos de sala de aula ou painéis de DAW.

| Subcamada | Localização | Responsabilidade |
| :--- | :--- | :--- |
| **DSP C++20 Puro** | `Sources/SayrDSPKernel/SayrDSPKernel.*` + `SayrDreamDSPKernel.*` + `SayrOudRigKernel.*` | Síntese física/modal (28 timbres), percussão (28 vozes), IR 4ch True Stereo, FX v2/v3, Multi-Bus + motores Dream Suite v4.0 + **Oud Real Rig** (`DoubleCoursePitchTracker`, De-Piezo, Body IR, Modal Harmonizer 24-TET, Sympathetic Bank e Audio-to-MPE), todos com ceiling `-1.0 dBTP` e zero dependências Swift/AppKit. |
| **Teoria & Microtonalidade** | `MicrotonalTheory.swift`, `ScalaCodec.swift`, `ChordDictionaryEngine.swift`, `BassLabModels.swift`, `LuthierTensionEngine.swift` | Matemática 24-TET/53-TET/Justo/Scala, catálogos SSOT (43 Maqamat, Ajnas, 84 Iqa'at, 27 acordes). |
| **Áudio, YIN & Ponte MPE** | `Sources/SayrStudio/Audio/SayrAudioEngine*.swift`, `SayrCoreAudioDSP.swift`, `SayrAudioToMPEBridge.swift`, `AudioAnalysisProEngines.swift` | CoreAudio HAL, YIN vDSP (`~0,07 ms`), CoreMIDI Virtual Source `Sayr Audio-to-MPE Out`, gravação 24-bit WAV e render offline. |
| **Contrato Compartilhado** | `group.labs.sayraudio.studio.shared` (`shared-presets.json`, `shared-scala.json`, `shared-irs/*.wav`) + `SayrPackSyncEngine.swift` | Ponte bidirecional de presets, escalas Scala `.scl` e IRs acústicos `.wav` entre Standalone, os **8 AUv3s**, Web e **Sayr Dream Suite** (Tauri v2). |

## 2. Pilar 1 — Pedagogia & Prática (`Web Oficial` + Companion no Mac)
Foco em ensino de música, percepção microtonal, afinação, repertório e estudo guiado.

- **Casa Oficial da Pedagogia (`sayr-audio-labs` + 6 PWAs):** acesso democrático em celular, tablet, Chromebook e navegador sem instalação, sincronizado ao Desktop via `.scl`, `.sayrpack/v3` e MusicXML 4.0.
- **Modelos Pedagógicos (Companion no Mac):** `StudyCurriculumData.swift`, `StudyDossiers.swift`, `StudyEtudeGenerator.swift`, `StudyAnalyticsStore.swift`, `GuidedStudySessionEngine.swift`, `ClassroomAndHelpEngines.swift`, `ExtendedRepertoireCatalog.swift`, `RepertoireAndIqaPro.swift`, `FretLabPedagogyEngines.swift`, `MicroLabWebDatabase.swift`, `SayrVocalCompanionEngine.swift`, `SayrTeachingRubricEngine.swift`, `TaqsimArcEngine.swift`, `StudySheetExporter.swift`.
- **Perfis de Superfície (`SayrWorkspaceProfile`):**
  - `.production` (*Estúdio & Produção DAW*): **padrão oficial no Desktop (ADR-003 Fase C)** — abre o Hub de Produção Microtonal, 8 AUv3s, Oud Real Rig, Audio-to-MPE, Rack FX, Looper e Arranjador.
  - `.pedagogy` (*Pedagogia & Aula*): modo enxuto no Mac para demonstrações presenciais.
  - `.classroomBoard` (*Modo Lousa / Projeção*): barra recolhida, alto contraste e controles mínimos de demonstração.

## 3. Pilar 2 — Plugins DAW (`Sayr Audio Plugins` — 8 AUv3s)
Foco em produção em Logic Pro, Reaper, Ableton Live e GarageBand. Compilação independente via `scripts/build-plugins-only.sh`.

- **Núcleo Acústico, Microtonal & Oud Real:**
  - `Sources/SayrAUv3/` (`aumu/s24t/Sayr` — Instrumento 24-TET/53-TET/Scala, 64 parâmetros)
  - `Sources/SayrRetunerAUv3/` (`aumi/sret/Sayr` — MIDI FX MPE + Scala `.scl` do App Group)
  - `Sources/SayrResonatorAUv3/` (`aufx/sres/Sayr` — Ressonador Simpático + IR True Stereo 4ch + `shared-irs/`)
  - `Sources/SayrOudRigAUv3/` (`aufx/soud/Sayr` — Oud Real Rig para cordas duplas: De-Piezo, Body IR, Double-Course Tracker, Harmonizer 24-TET, Sympathetic Bank e Audio-to-MPE)
- **Sayr Dream Suite Promovida (v44.0.0 → v45.0.0):**
  - `Sources/SayrTapeAUv3/` (`aufx/stpe/Sayr` — Fita magnética 4 rolos, Host/Iqa' Sync, Hermite varispeed, wow/flutter, wear, freeze)
  - `Sources/SayrBodyAUv3/` (`aufx/sbdy/Sayr` — Escultor modal 16 modos + Modal Pitch Lock + FDN Householder 8ch + exportação de IR)
  - `Sources/SayrKinetixAUv3/` (`aumi/sknx/Sayr` — MIDI FX gerativo físico multi-partícula + Gate Note-Off + MPE 24-TET + CC74/CC1/CC11)
  - `Sources/SayrOpticAUv3/` (`aumu/sopt/Sayr` — Sintetizador aditivo 32 parciais, 6 paletas, ADSR, ZDF SVF, Per-Voice MPE + Scala 128 notas)
- **Regra Estrita (verificada por `scripts/audit-module-boundaries.sh`):** nenhum arquivo nos 8 diretórios AUv3 pode referenciar símbolos de Pedagogia (`StudyDossier`, `ClassroomAssignment`, `MicroLabWebDatabase`, `TakhtArrangement`, `SayrWorkspaceProfile`).

## 4. Pilar 3 — Laboratório Experimental (`Sayr Labs` & `Sayr Dream Suite` v4.0.0)
- **Suíte Unificada (`app-sayr-dream-suite` v4.0.0):** laboratório visual e interativo (Tauri v2 + Web Audio/WASM) unindo **Sayr Tape**, **Sayr Body**, **Sayr Optic** e **Sayr Kinetix**, sincronizado à Camada 0 via `read_shared_vault_scala` e `write_shared_vault_ir`.
- **Repositórios Experimentais Independentes:** `app-sayr-tape`, `app-sayr-kinetix`, `app-sayr-body` e `app-sayr-optic` permanecem livres para pesquisa visual/DSP sem impactar a estabilidade dos Pilares 1 e 2.

## 5. Diretriz ADR-003 (Separação Definitiva Web Pedagógica vs. Desktop DAW & Papéis da Dream Suite)
- **Web (`sayr-audio-labs` + 6 PWAs):** casa oficial e democrática da **Pedagogia** (sem dependência de motor C++20/DAW).
- **Desktop (`sayr-studio-macos` + 8 AUv3s):** hub nativo de **Produção Microtonal e Ponte Instrumento Real ↔ DAW** (com destaque para o `SayrOudRigAUv3` tolerante a cordas duplas e `SayrAudioToMPEBridge`).
- **Papéis da Sayr Dream Suite:**
  - `SayrTapeAUv3` (`aufx/stpe`): **Processador de Áudio & Live Tape Looper**.
  - `SayrBodyAUv3` (`aufx/sbdy`): **Processador Modal Acústico** (com excitação MIDI opcional e IRs para `SharedVault`).
  - `SayrOpticAUv3` (`aumu/sopt`): **Instrumento Digital Aditivo Microtonal** (com futuro modo Filtro Espectral via Sidechain).
  - `SayrKinetixAUv3` (`aumi/sknx`): **Modulador & Gerador MIDI-MPE / CC / OSC**.
