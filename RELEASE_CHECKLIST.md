# Sayr Studio macOS — Release & Distribution Checklist (v42.0.0 · Trilha A+B)

> **Diretriz Arquitetural (ADR-001):** Native-First macOS (`sayr-studio-macos` + 3 AUv3s). A suíte Web (`sayr-audio-labs` + 6 PWAs) permanece em modo LTS (`sayr-core v3.0.0`), e `sayr-desktop-tauri` (`v4.1.0`) sob demanda para Windows/Linux.

## 1. Automated Verification Gate
- [ ] `bash scripts/run-tests.sh` (C++20 DSP Phase 1–11A + Swift 24-TET / Trilha A+B / vDSP YIN / Scala & MusicXML security fuzzing)
- [ ] `bash scripts/render-audition-pack.sh` (18 clipes 24-bit WAV em `build/audition/` + conferência de RMS/Peak/Centroid)
- [ ] `bash scripts/build-auv3.sh && bash scripts/build-app.sh` (zero erros, zero warnings críticos Swift 6)
- [ ] `bash scripts/validate-auv3.sh --auval` (valida `aumu/s24t/Sayr`, `aumi/sret/Sayr`, `aufx/sres/Sayr` no `auval` do macOS)

## 2. Trilha A+B (v42.0.0) — Paridade AUv3 & UX de Estúdio
- [ ] **Expressividade ao vivo (A1):** Legato/Zahfa por sobreposição MIDI/MPE/UI e Aftertouch -> Rash Tremolo no app e no `SayrAUv3`
- [ ] **Arranjador Timeline ao vivo (A2):** Play/Stop sincronizado ao ciclo do Iqa' com troca automática de Maqam, Iqa' e Scene Mix Snapshot sem clique
- [ ] **Melograph 120 Hz Metal (A3):** `SayrProMotionMelographMetalView` ativo na lente Linear do Melograph com fallback automático
- [ ] **Paridade AUv3 + App Group Shared Vault (A4):**
  - `SayrAUv3` (`aumu/s24t/Sayr`): 64 parâmetros (incluindo Legato/Zahfa/Rash + IR True Stereo 4ch) + leitura de Presets e Scala do App Group
  - `SayrResonatorAUv3` (`aufx/sres/Sayr`): 28 parâmetros (incluindo IR True Stereo 4ch) + leitura do App Group Vault
  - `SayrRetunerAUv3` (`aumi/sret/Sayr`): retuning por escala Scala `.scl` customizada + leitura do App Group Vault
- [ ] **Studio Rack Unificado (B1):** 6 abas por domínio musical (*Acústica & Expressão*, *FX, Mod & Palco 2D*, *Looper & Partitura*, *Arranjador & Cenas*, *DAW, MIDI & Vault*, *GPU 120 Hz & Sistema*) sem jargão interno de fases

## 3. Signing, Notarization & DMG Packaging
- [ ] Configurar certificado **Developer ID Application** no Keychain (`security find-identity -v -p codesigning`)
- [ ] Executar `bash scripts/notarize-and-certify.sh` (notarização Apple + stapling)
- [ ] Executar `bash scripts/build-dmg.sh` e validar montagem/instalação limpa em `/Applications`
- [ ] Verificar Gatekeeper: `spctl --assess --type execute --verbose=4 "build/Sayr Studio.app"`

## 4. Itens Sob Demanda / Em Suspenso
- [ ] *(Opcional / Sob demanda)* Baixar `sayr_dsp_kernel.wasm` de `.github/workflows/build-wasm.yml` para `sayr-audio-labs/core/audio/wasm/`
- [ ] *(Em suspenso)* Gravação de notas reais do Oud físico para o pacote `.sayrinst` (`sayr_dsp_load_sample_zone`)
