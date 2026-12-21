# Sayr Studio macOS — Release & Distribution Checklist (Phase 10D)

## 1. Automated Verification Gate
- [ ] `bash scripts/run-tests.sh` (C++20 DSP Phase 1–9C + Swift Phase 7A–10A + vDSP YIN + security fuzzing)
- [ ] `bash scripts/render-audition-pack.sh` (18 clipes 24-bit WAV em `build/audition/` + conferência de RMS/Peak/Centroid)
- [ ] `bash scripts/build-auv3.sh && bash scripts/build-app.sh` (zero erros, zero warnings críticos Swift 6)
- [ ] `bash scripts/validate-auv3.sh --auval` (valida `aumu/s24t/Sayr`, `aumi/sret/Sayr`, `aufx/sres/Sayr` no `auval` do macOS)

## 2. DAW Real-World Smoke Test
- [ ] Carregar **Sayr Studio AUv3** (`aumu/s24t/Sayr`) em Logic Pro / GarageBand / Reaper:
  - Testar abas `Instrumento & FX` e `FX v3 · Micro-Realismo · Pré-Amp` + Presets de Fábrica
  - Testar automação de parâmetros e MPE por voz
- [ ] Carregar **Sayr Resonator AUv3** (`aufx/sres/Sayr`) em pista de áudio real:
  - Testar `Ressonador & Freeze` + `FX v3 & Mic/Pré-Amp`
- [ ] Carregar **Sayr Retuner AUv3** (`aumi/sret/Sayr`) como MIDI FX

## 3. Signing, Notarization & DMG Packaging
- [ ] Configurar certificado **Developer ID Application** no Keychain (`security find-identity -v -p codesigning`)
- [ ] Executar `bash scripts/notarize-and-certify.sh` (notarização Apple + stapling)
- [ ] Executar `bash scripts/build-dmg.sh` e validar montagem/instalação limpa em `/Applications`
- [ ] Verificar Gatekeeper: `spctl --assess --type execute --verbose=4 "build/Sayr Studio.app"`

## 4. Cross-Platform Sync (Web WASM & Tauri)
- [ ] Baixar artefato `sayr_dsp_kernel.wasm` do workflow `.github/workflows/build-wasm.yml` para `sayr-audio-labs/core/audio/wasm/` (ativando o modo `wasm-cpp20` no `workletSynthBridge.js`)
- [ ] Validar `cargo test --locked --manifest-path src-tauri/Cargo.toml` no `sayr-desktop-tauri`
- [ ] *(Em suspenso)* Gravação de notas reais do Oud físico para o pacote `.sayrinst` (`sayr_dsp_load_sample_zone`)
