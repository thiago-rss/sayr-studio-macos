# Sayr Audio — Arquitetura Nativa macOS & Ecossistema Modular (v43.0.0)

Este documento registra a arquitetura consolidada do motor de áudio nativo do **Sayr Studio macOS** (`SayrDSPKernel` C++20 + `SayrAudioEngine.swift` + 3 extensões AUv3) e as diretrizes arquiteturais (ADRs) do ecossistema **Sayr Audio**.

## ADR-001: Diretriz Arquitetural do Ecossistema (Native-First macOS & Web LTS)
- **Decisão (2026-12):** concentrar toda nova evolução de síntese física, DSP, efeitos, roteamento multi-bus, produção musical e integração DAW exclusivamente em **`sayr-studio-macos`** e nos seus **3 plug-ins AUv3** (`aumu/s24t/Sayr`, `aumi/sret/Sayr`, `aufx/sres/Sayr`).
- **Suíte Web (`sayr-audio-labs` + 6 PWAs) em Modo LTS / Estável:** o motor de áudio Web (`sayr-core` v3.0.0 / `sayrSynthWorklet.js`) permanece congelado em estado estável e 100% offline para estudo portátil (iPad/mobile), acesso de alunos sem instalação e compartilhamento por link/`#s=`. A Web recebe apenas:
  1. correções de bugs e segurança;
  2. paridade de catálogo SSOT (Maqamat, Ajnas, Iqa'at e contrato `.sayrpack`);
  3. expansões pedagógicas e de repertório (lições, dossiês e peças).
- **Desktop Multiplataforma (`sayr-desktop-tauri`):** mantido em modo de manutenção sob demanda para distribuição Windows/Linux, sem competir por ciclos de engenharia com o app nativo macOS.
- **Item em Suspenso:** gravação de notas reais do Oud físico para o pacote híbrido `.sayrinst` (`sayr_dsp_load_sample_zone`), aguardando momento oportuno de captação.

## ADR-002: Modularização em 3 Pilares & Núcleo Compartilhado (2026-12 · v43.0.0)
- **Contexto:** após atingir maturidade técnica (v42.0.0), empilhar ferramentas pedagógicas, produção DAW pesada e experimentação DSP na mesma superfície de produto dilui a identidade e sobrecarrega o fluxo de ensino e prática microtonal.
- **Decisão:** adotar o modelo **"Núcleo Único, Produtos Cirúrgicos"** sob o guarda-chuva **Sayr Audio**, separando responsabilidades em **1 Núcleo Compartilhado + 3 Pilares** (detalhados em `docs/MODULE_BOUNDARIES.md`):
  1. **Núcleo Compartilhado (`SayrCore`):** `SayrDSPKernel` (C++20 puro, lock-free) + `SayrTheory` (24-TET/53-TET/Just/Scala, Maqamat, Ajnas, Iqa'at, Acordes, YIN) + **App Group Shared Vault** (`group.labs.sayraudio.studio.shared`).
  2. **Pilar 1 — Pedagogia & Prática (`Sayr Studio` + `Web LTS`):** foco em ensino de música, aprofundamento microtonal, Melograph 120 Hz + YIN, TakeLab A/B, Vocal Companion, Iqa' + Drone 3:2, 78 lições, 27 peças e tarefas (`.sayrassign`). No app macOS, `SayrWorkspaceProfile` separa a interface em **Pedagogia & Aula** (padrão enxuto), **Modo Lousa / Projeção** (alto contraste e foco em sala de aula) e **Estúdio & Produção** (bancada completa sob demanda).
  3. **Pilar 2 — Plugins DAW (`Sayr Audio Plugins`):** `SayrRetunerAUv3` (`aumi/sret/Sayr`), `SayrResonatorAUv3` (`aufx/sres/Sayr`) e `SayrAUv3` (`aumu/s24t/Sayr`), compiláveis e validáveis de forma independente (`scripts/build-plugins-only.sh`), 100% desacoplados de código pedagógico e sincronizados ao app via App Group Shared Vault.
  4. **Pilar 3 — Laboratório Experimental (`Sayr Labs`):** projetos autorais independentes (`sayr-tape`, `sayr-kinetix`, `sayr-body`, `sayr-optic`) para pesquisa DSP/visual livre, podendo graduar conceitos maduros para o Pilar 2.
- **Reserva de Integração Futura — Sayr Dream Suite:** uma vez estabilizadas as fronteiras entre Núcleo Compartilhado e os 3 Pilares, o **Sayr Dream Suite** será integrado como módulo de primeira classe consumindo o mesmo `SayrDSPKernel`, `SayrTheory` e contrato de App Group Shared Vault, sem duplicação de motor.
- **Governança Automatizada:** `scripts/audit-module-boundaries.sh` é executado dentro de `scripts/run-tests.sh` para impedir vazamento de dependências entre os 3 AUv3s, o kernel C++20 e a camada pedagógica.

## Arquitetura Consolidada (v40.0.0 – v43.0.0)
- **Núcleo C++20 Lock-Free & Allocation-Free (`Sources/SayrDSPKernel/`):**
  - 28 modelos físicos de timbres + motor percussivo paramétrico de 28 vozes com dispersão allpass, 8×512-tap Body IRs + **True Stereo 4 canais (`LL`/`LR`/`RL`/`RR` via `vDSP_conv`)**, articulação expressiva (*Legato/Hammer-on/Pull-off*, *Zahfa glide* e *Tremolo Rash*), camada híbrida Hermite (`sayr_dsp_load_sample_zone`), MPE por voz, Spectral Freeze, Audio-Through Resonator e limiter `-1.0 dBTP` (RMS spread `3.60 dB`).
  - Cadeia modular de FX: `SayrFXModulation.hpp` (SVF, Phaser, Tremolo, Spring, LFO/Envelope), `SayrFXPhase8.hpp` (Harmonizer 24-TET, Granular Cloud, Tape Echo, Mid/Side, Matriz de Modulação 6 slots, Palco 2D) e `SayrFXPhase9.hpp` (Micro-Realismo Acústico e 5 perfis de Microfone/Pré-Amp).
  - Roteamento **True Multi-Bus** (`sayr_dsp_render_multibus`: Master, Instrumento, Percussão, Mic) com monitoramento ao vivo e Feedback Guard.
- **Pilar 2 — Plugins AUv3 (`auval` 3/3 PASS):**
  - `SayrAUv3.appex` (`aumu/s24t/Sayr`): instrumento microtonal 24-TET/53-TET/Scala com **64 parâmetros** (incluindo Legato/Zahfa/Rash + IR 4ch), leitura do App Group Shared Vault e UI SwiftUI em 2 abas.
  - `SayrRetunerAUv3.appex` (`aumi/sret/Sayr`): MIDI FX microtonal MPE com suporte a escalas Scala `.scl` customizadas via `shared-scala.json` do App Group.
  - `SayrResonatorAUv3.appex` (`aufx/sres/Sayr`): efeito de áudio com **28 parâmetros** (incluindo IR True Stereo 4ch) e leitura do App Group Shared Vault.
- **Pilar 1 — Estúdio Pedagógico & Produção Modular:**
  - `SayrWorkspaceProfile` (*Pedagogia & Aula*, *Modo Lousa / Projeção*, *Estúdio & Produção*), `SayrUnifiedStudioRackView` (6 abas por domínio musical), Arranjador Timeline sincronizado ao ciclo do Iqa', Melograph ProMotion Metal 120 Hz, Audio Looper 24-bit WAV, Partitura 24-TET ao vivo, Preset Vault e vDSP YIN (`~0,068 ms/window`).
