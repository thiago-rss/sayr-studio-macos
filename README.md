# Sayr Studio macOS (Native Swift + C++20 + AUv3)

Aplicativo nativo macOS da suíte **Sayr Audio Labs** com motor DSP em C++20, renderização Swift/AppKit de alta precisão e extensões **AUv3** (Instrumento + MIDI FX Retuner).

## Comandos principais
```bash
# Testes C++20 e Swift
bash scripts/run-tests.sh

# Build do app (.app) e extensões AUv3
bash scripts/build-app.sh
bash scripts/build-auv3.sh

# Smoke test e validação AUv3
bash scripts/smoke-test.sh
bash scripts/validate-auv3.sh
```
