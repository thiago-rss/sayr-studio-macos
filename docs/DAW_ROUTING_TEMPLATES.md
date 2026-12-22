# Templates de Roteamento DAW — Sayr Studio macOS v48.0.0 (ADR-003)

Guia prático de roteamento microtonal (24-TET / Scala / MTS-ESP / MPE) para integrar um **Oud real (piezo + mic)**, guitarra elétrica e os **8 plugins AUv3** do Sayr Studio em DAWs comerciais.

---

## 1. Logic Pro (Tracks & Live Loops)

### Cadeia A — Oud Real com Processamento Microtonal + Camada de Synth MPE
1. **Faixa de Áudio 1 (`Oud Real`):**
   - Entrada: canal da interface com o captador (ex.: Fishman Presys Blend).
   - Insert 1: **`Sayr Oud Rig` (`aufx/soud/Sayr`)**
     - Selecione o perfil de entrada **Oud Piezo / Fishman Blend** (HPF 75 Hz, De-Piezo dinâmico, alinhamento de fase).
     - Escolha o **Body IR** (ou carregue um IR gravado do seu próprio Oud via *Shared Vault*).
     - Configure o **Maqam 24-TET** (ex.: `C Rast`, `D Bayati`, `D Hijaz`) e ajuste o **Harmonizador Modal (2 vozes)**, **Jawari** e **Delay/Shimmer Maqam-Locked** conforme a textura desejada.
   - Insert 2 (opcional): **`Sayr Body` (`aufx/sbdy/Sayr`)** em *Pitch-Lock* no mesmo Maqam, ou **`Sayr Tape` (`aufx/stpe/Sayr`)** com loop polimétrico em *Iqa'* (`10/8 Sama'i`, `9/8 Aksak`, `7/8 Dawr Hindi`).
2. **Faixa de Instrumento de Software 2 (`Camada MPE — Alchemy / Sculpture / Vital / Sayr Optic`):**
   - No inspetor da faixa, defina **MIDI In Port** para **`Sayr Audio-to-MPE Out`** e **MIDI In Channel** para **All** (MPE Lower Zone Ch 2–15, `±48 st`).
   - Em **Alchemy** ou **Sculpture**: ative **MIDI Mono Mode (with common base channel 1)** e configure **Pitch Bend Range = 48**.
   - Em **Vital** ou **Surge XT**: ative **MPE** (`±48 st`) **ou** ative **MTS-ESP** — o Sayr Studio como *MTS-ESP Master* atualiza a afinação automaticamente quando você troca de Maqam.
3. **Faixa de Instrumento de Software 3 (`Textura Espectral Sidechain — Sayr Optic`):**
   - Insira **`Sayr Optic` (`aumu/sopt/Sayr`)** com **Sidechain** apontando para o Bus do `Oud Real`.
   - Suba o controle **Sidechain Spectral Mix** para filtrar o áudio real do Oud pelas 128 parciais 24-TET desenhadas no Optic.

### Cadeia B — MIDI 12-TET do Teclado Retunado em 24-TET na DAW
1. Crie uma faixa de Instrumento de Software (ex.: **Alchemy**, **Vital** ou **`Sayr Instrumento 24-TET`**).
2. No slot **MIDI FX**, insira **`Sayr Retuner` (`aumi/sret/Sayr`)** ou **`Sayr Kinetix` (`aumi/sknx/Sayr`)**.
3. Escolha o Maqam ou uma escala `.scl` do *Shared Vault*. O plugin emite Pitch Bend MPE 14-bit (`±48 st`) por nota em tempo real.

---

## 2. Reaper (Roteamento Livre Áudio + MIDI Paralelo)

1. Crie **Track 1 (`Oud Real`)** e insira **`Sayr Oud Rig` (`aufx/soud/Sayr`)**.
2. Crie **Track 2 (`Synth MPE`)** com `Sayr Optic`, `Vital` ou `Surge XT`.
3. Em **Track 1 → Routing → Add New Send → Track 2**:
   - **Audio:** `None` (ou `1/2 → 3/4` se quiser alimentar o Sidechain Spectral do `Sayr Optic`).
   - **MIDI:** `All → All` (o `SayrOudRigAUv3` emite eventos MPE diretamente na saída MIDI do AUv3, além da porta virtual CoreMIDI).
4. Para modulação física conduzida pela *risha*, insira **`Sayr Kinetix`** recebendo áudio da Track 1 em modo *Audio-Driven Physics*.

---

## 3. Ableton Live (Session / Arrangement)

1. Em **Preferences → Link / Tempo / MIDI**, ative **Track** e **MPE** na porta **`Sayr Audio-to-MPE Out`**.
2. Crie uma **Audio Track** com **`Sayr Oud Rig`** (+ `Sayr Tape` com *Host Sync* em ciclos ímpares).
3. Crie uma **MIDI Track** com **MIDI From = `Sayr Audio-to-MPE Out`**, **Monitor = In**, e carregue **Drift / Wavetable / Vital / Sayr Optic** em modo MPE (`±48 st`).
4. Para retuning global de todos os synths MTS-ESP na sessão, mantenha o **Sayr Studio** aberto com o **MTS-ESP Master** ativo (requer `libMTS.dylib` instalada em `/Library/Application Support/MTS-ESP/`).
