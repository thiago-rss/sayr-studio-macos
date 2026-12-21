# Sayr Audio — Fronteiras de Módulos (ADR-002)

Este mapa define a separação arquitetural oficial do ecossistema **Sayr Audio** em `sayr-studio-macos`, garantindo reutilização máxima do motor sem acoplamento indevido entre Pedagogia, Plugins DAW e Laboratório Experimental.

## 1. Camada 0 — Núcleo Compartilhado (`SayrCore`)
Não pode depender de Views de pedagogia, fluxos de sala de aula ou painéis de DAW.

| Subcamada | Localização | Responsabilidade |
| :--- | :--- | :--- |
| **DSP C++20 Puro** | `Sources/SayrDSPKernel/` | Síntese física/modal (28 timbres), percussão (28 vozes), IR 4ch True Stereo, Legato/Zahfa/Rash, FX v2/v3, Multi-Bus, Limiter `-1.0 dBTP`. Zero dependências Swift/AppKit. |
| **Teoria & Microtonalidade** | `MicrotonalTheory.swift`, `ScalaCodec.swift`, `ChordDictionaryEngine.swift`, `BassLabModels.swift`, `LuthierTensionEngine.swift` | Matemática 24-TET/53-TET/Justo/Scala, catálogos SSOT (43 Maqamat, Ajnas, 84 Iqa'at, 27 acordes). |
| **Áudio & Análise YIN** | `Sources/SayrStudio/Audio/SayrAudioEngine*.swift`, `SayrCoreAudioDSP.swift`, `AudioAnalysisProEngines.swift` | CoreAudio HAL, YIN vDSP (`~0,07 ms`), gravação 24-bit WAV e render offline. |
| **Contrato Compartilhado** | `group.labs.sayraudio.studio.shared` (`shared-presets.json`, `shared-scala.json`) + `SayrPackSyncEngine.swift` | Ponte de presets e escalas Scala entre Standalone, os 3 AUv3s, Web LTS e futuros módulos (ex.: *Sayr Dream Suite*). |

## 2. Pilar 1 — Pedagogia & Prática (`Sayr Studio · Modo Pedagogia & Lousa` + `Web LTS`)
Foco em ensino de música, percepção microtonal, afinação, repertório e estudo guiado.

- **Modelos Pedagógicos:** `StudyCurriculumData.swift`, `StudyDossiers.swift`, `StudyEtudeGenerator.swift`, `StudyAnalyticsStore.swift`, `GuidedStudySessionEngine.swift`, `ClassroomAndHelpEngines.swift`, `ExtendedRepertoireCatalog.swift`, `RepertoireAndIqaPro.swift`, `FretLabPedagogyEngines.swift`, `MicroLabWebDatabase.swift`, `SayrVocalCompanionEngine.swift`, `SayrTeachingRubricEngine.swift`, `TaqsimArcEngine.swift`, `StudySheetExporter.swift`.
- **Perfis de Superfície (`SayrWorkspaceProfile`):**
  - `.pedagogy` (*Pedagogia & Aula*): padrão enxuto para prática e ensino.
  - `.classroomBoard` (*Modo Lousa / Projeção*): barra recolhida, alto contraste e controles mínimos de demonstração.
  - `.production` (*Estúdio & Produção*): desbloqueia Rack FX v2/v3, Host AUv3 externo, Looper, Arranjador e DAW Drag.
- **Parceiro Web LTS (`sayr-audio-labs` + 6 PWAs):** caderno portátil para alunos em celular/iPad/navegador sem instalação.

## 3. Pilar 2 — Plugins DAW (`Sayr Audio Plugins`)
Foco em produção em Logic Pro, Reaper, Ableton Live e GarageBand. Compilação independente via `scripts/build-plugins-only.sh`.

- `Sources/SayrAUv3/` (`aumu/s24t/Sayr` — Instrumento 24-TET/53-TET/Scala, 64 parâmetros)
- `Sources/SayrRetunerAUv3/` (`aumi/sret/Sayr` — MIDI FX MPE + Scala `.scl` do App Group)
- `Sources/SayrResonatorAUv3/` (`aufx/sres/Sayr` — Ressonador Simpático + IR True Stereo 4ch, 28 parâmetros)
- **Regra Estrita (verificada por `scripts/audit-module-boundaries.sh`):** nenhum arquivo de `SayrAUv3`, `SayrRetunerAUv3` ou `SayrResonatorAUv3` pode referenciar símbolos de Pedagogia (`StudyDossier`, `ClassroomAssignment`, `MicroLabWebDatabase`, `TakhtArrangement`).

## 4. Pilar 3 — Laboratório Experimental (`Sayr Labs`)
Projetos desacoplados fora do monólito (`sayr-tape`, `sayr-kinetix`, `sayr-body`, `sayr-optic`) para pesquisa livre de DSP e interface. Experimentos amadurecidos podem ser promovidos ao Pilar 2 como novos plugins AUv3.

## 5. Reserva de Expansão — Sayr Dream Suite
Ponto de encaixe reservado para a próxima fase do ecossistema:
- Consome **Camada 0 (`SayrDSPKernel` + `SayrTheory` + App Group Shared Vault)** sem duplicar motor de áudio ou afinação.
- Define sua própria superfície dedicada (ou perfil de workspace / plugin) após o fechamento das fronteiras dos Pilares 1–3.
