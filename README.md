# Sayr Studio macOS (v49.0.0 · Native Swift + C++20 + 8 AUv3s · ADR-003)

Hub desktop nativo macOS (SwiftUI/AppKit + 3 kernels DSP C++20 lock-free + Accelerate vDSP + Metal) do ecossistema **Sayr Audio Labs**, voltado à produção microtonal 24-TET/53-TET/Scala, ponte instrumento real ↔ DAW e suíte integrada de **8 plugins AUv3**.

## Arquitetura & Recursos Principais (v49.0.0)
- **7 Estúdios Nativos Integrados:** *Oud Visualizer*, *Sayr FretLab*, *Sayr BassLab*, *Sayr MicroLab*, *Sayr Melograph* (YIN vDSP sub-milissegundo), *Sayr Iqa' Studio & DrumLab* e *Sayr Ensemble*, com Tela Dividida, 16 paletas WCAG AA/AAA × 4 arquiteturas e 6 idiomas (`PT/EN/ES/FR/AR-RTL/TR`).
- **3 Kernels DSP C++20 Lock-Free (`Sources/SayrDSPKernel/`):**
  - `SayrDSPKernel` — 28 modelos físicos/modais/teclados, 28 vozes de percussão, IR estéreo verdadeiro 4ch (512 taps), amostrador híbrido Hermite, MPE por voz, rack de FX completo e limitador óptico `-1.0 dBTP`.
  - `SayrDreamDSPKernel v4.1` — motor compartilhado (também em WASM na *Sayr Dream Suite*) com Tape polimétrico de Iqa' + varispeed 24-TET, Body modal + exportação de IR, Optic aditivo + *Sidechain Spectral Filter* 16 bandas e Kinetix com *Audio-Driven Physics*.
  - `SayrOudRigKernel v48.0` — rastreador de afinação dedicado a cordas duplas (*DoubleCoursePitchTracker*), *De-Piezo*, *Jawari*, Harmonizer Modal 24-TET de 2 vozes, Delay/Shimmer travado no Maqam e emissão Audio-to-MPE.
- **Ponte DAW & Afinação Global:**
  - **ODDSound MTS-ESP Master (`SayrMTSESPMasterBridge`):** carrega dinamicamente `libMTS.dylib` (quando presente), publica tabelas microtonais de 128 notas para synths MTS-ESP na DAW, grava snapshot em `SayrSharedVault/mts-esp-active.json` e suporta MTS Bulk Dump SysEx (408 bytes).
  - **Audio-to-MPE v2 (`SayrAudioToMPEBridge`):** porta CoreMIDI virtual `Sayr Audio-to-MPE Out` com 4 perfis de calibração e canal 15 dedicado a Drone/Bordão.
  - **Guia de Roteamento DAW:** consulte [`docs/DAW_ROUTING_TEMPLATES.md`](docs/DAW_ROUTING_TEMPLATES.md) para templates em Logic Pro, Reaper e Ableton Live.
- **Integração Nativa `.sayrpack/v3` (Web ↔ macOS):**
  - Codec universal (`SayrPackSyncEngine.swift`) com suporte completo a trilhas multi-estúdio (`SayrPackTrail`/`SayrPackTrailStep`) e normalização automática de aliases de temperamento e Iqa' vindos do Portal Web.
  - Catálogo offline (`SayrCommunityPacksCatalog.swift`) com as 4 trilhas oficiais do Portal, seletor visual 2×2 na Home (`SanctuaryHomeView.swift`) e barra de navegação ativa dentro dos estúdios (`SayrActiveTrailBarView.swift`) com sincronização automática no MTS-ESP Master.

## 8 Plugins AUv3 Embutidos (`Contents/PlugIns/`)

| Plugin AUv3 | Tipo / Subtipo / Fabricante | Função Principal |
| :--- | :--- | :--- |
| `SayrAUv3.appex` | `aumu` / `s24t` / `Sayr` | Instrumento microtonal 24-TET/Scala com MPE por voz e IR True Stereo |
| `SayrRetunerAUv3.appex` | `aumi` / `sret` / `Sayr` | MIDI FX Retuner 24-TET/53-TET/Scala (.scl via SharedVault) com MPE 14-bit |
| `SayrResonatorAUv3.appex` | `aufx` / `sres` / `Sayr` | Audio FX Ressonador simpático e convolução IR (SharedVault) |
| `SayrOudRigAUv3.appex` | `aufx` / `soud` / `Sayr` | Audio FX para Oud real (cordas duplas, De-Piezo, Jawari, Harmonizer 24-TET) |
| `SayrTapeAUv3.appex` | `aufx` / `stpe` / `Sayr` | Live Tape Looper com loops polimétricos de Iqa' e varispeed 24-TET |
| `SayrBodyAUv3.appex` | `aufx` / `sbdy` / `Sayr` | Ressonador modal acústico com Pitch Lock e exportação de IR para SharedVault |
| `SayrKinetixAUv3.appex` | `aumi` / `sknx` / `Sayr` | Modulador físico MIDI-MPE/CC/OSC com *Audio-Driven Physics* |
| `SayrOpticAUv3.appex` | `aumu` / `sopt` / `Sayr` | Sintetizador aditivo microtonal + *Sidechain Spectral Filter* de 16 bandas |

## Comandos Principais

```bash
# Bateria completa de testes (C++20 DSP + DreamDSP v4.1 + OudRig v48.0 + 38 blocos Swift + QA ADR-002/003)
bash scripts/run-tests.sh

# Build do app nativo (.app) e das 8 extensões AUv3
bash scripts/build-app.sh
bash scripts/build-auv3.sh

# Smoke test de distribuição (app + 8 AUv3s + DocumentTypes) e validação auval
bash scripts/smoke-test.sh
bash scripts/validate-auv3.sh --auval

# Pipeline completo de release (testes + app + 8 AUv3s + assinatura + smoke + DMG SHA-256)
bash scripts/release-macos.sh
```
