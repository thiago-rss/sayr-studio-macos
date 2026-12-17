# SayrDSP Core — Arquitetura do Motor de Áudio Proprietário CoreAudio

Este documento registra a arquitetura progressiva do motor de áudio nativo do **Sayr Studio macOS** (`SayrCoreAudioDSP.swift` + `SayrAudioEngine.swift`), projetado para tirar proveito direto das camadas de baixa latência do **CoreAudio**, **CoreAudio HAL** e **AVAudioEngine**.

## Fase 1 (Implementada na v5.0)
- **Síntese Física por Guia de Ondas (Karplus-Strong Fracionário)**:
  - Linha de atraso com interpolação fracionária para precisão microtonal sub-cent em 24-TET, 53-TET (Istambul), Escolas Egípcia/Levantina e Entonação Justa.
  - Modelagem do ponto de ataque da **Risha / Palheta** (*Roseta ↔ Cavalete*) via filtro pente na excitação inicial.
  - **Cordas Duplas Simpáticas** no Oud e no Qanun com leve desafinação acústica orgânica (`±1.2 Hz`) para riqueza de batimento natural.
- **Ressonador de Corpo Acústico (Banco Biquad de 3 Formantes)**:
  - Perfis calibrados de ressonância de cavidade e tampo para **Oud** (`105 / 245 / 680 Hz`), **Violão/Guitarra** (`98 / 210 / 1150 Hz`) e **Qanun** (`320 / 1450 / 3100 Hz`).
- **Reverb de Câmara do Ateliê (Zero-Allocation)**:
  - 4 filtros pente em paralelo com amortecimento de agudos e saída estéreo espacializada sem alocações na thread de renderização.
- **Controle Direto CoreAudio HAL (`CoreAudioHAL`)**:
  - Leitura em tempo real do dispositivo de saída padrão, *Sample Rate*, *Buffer Frame Size* e latência estimada em `ms`.
  - Troca ao vivo de tamanho de buffer (`64 / 128 / 256 / 512 frames`) diretamente no hardware CoreAudio.

## Fase 2 (Próximas Evoluções Planejadas)
- **Núcleo C++20 / Accelerate (`vDSP`)**: migrar o loop de renderização dos guias de onda e filtros para SIMD vetorizado com `AudioUnit` (`AUAudioUnit`) sem lock (*lock-free SPSC ring buffer* entre UI e thread de áudio).
- **Convolução de Resposta ao Impulso (IR)**: carregar IRs reais gravados de tampos de Oud sírio, egípcio e turco via `AVAudioUnitReverb` / `vDSP_convD` particionado.
- **Extensão AUv3 (Audio Unit Plugin)**: empacotar o `SayrDSP Core` como instrumento **AUv3** utilizável dentro de Logic Pro, GarageBand, MainStage e Reaper com suporte completo a MPE e 24-TET.
