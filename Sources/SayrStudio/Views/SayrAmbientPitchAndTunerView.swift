import SwiftUI

/// Afinador de Instrumento embutido diretamente nos seletores de afinação (Oud & FretLab).
/// Permite ouvir cada corda solta em Hz, ativar o microfone YIN em tempo real com barra de cents,
/// e abrir o painel completo de Afinador & DSP ou o Melograph com um clique.
struct SayrInlineInstrumentTunerView: View {
    @ObservedObject var state: StudioState
    let instrumentKind: PortalKind // .oud or .fretlab
    let palette: SayrPalette
    var onOpenFullTuner: (() -> Void)? = nil
    var onOpenMelograph: (() -> Void)? = nil

    var body: some View {
        let p = palette
        let tuning = instrumentKind == .fretlab ? state.currentGuitarTuning : state.currentOudTuning
        let latest = state.pitchHistory.last
        let cents = latest?.centsDeviation ?? 0.0
        let absC = abs(cents)
        let isLocked = latest != nil && absC <= 4.0
        let inCorridor = latest != nil && absC <= 15.0
        let accent: Color = isLocked ? p.statusOk : (inCorridor ? p.brass : p.micro)

        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "tuningfork")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.brass)
                    Text(SayrStrings.t("tuner.title", lang: state.appLanguage).uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)
                }

                Spacer()

                Button {
                    state.toggleMic()
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(state.micListening ? p.statusDanger : p.muted.opacity(0.6))
                            .frame(width: 6.5, height: 6.5)
                        Text(state.micListening ? "Mic Ativo (YIN)" : "Ativar Mic")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(state.micListening ? p.statusDanger.opacity(0.18) : p.ink.opacity(0.06)))
                    .overlay(Capsule().stroke(state.micListening ? p.statusDanger.opacity(0.60) : p.ink.opacity(0.14), lineWidth: 0.85))
                    .foregroundStyle(p.ink)
                }
                .buttonStyle(.plain)

                if let onFull = onOpenFullTuner {
                    Button {
                        onFull()
                    } label: {
                        Text("Afinador & DSP")
                            .font(.system(size: 9.5, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(p.brass.opacity(0.14)))
                            .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                            .foregroundStyle(p.brass)
                    }
                    .buttonStyle(.plain)
                }

                if let onMelo = onOpenMelograph {
                    Button {
                        onMelo()
                    } label: {
                        Text("Melograph")
                            .font(.system(size: 9.5, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(p.micro.opacity(0.14)))
                            .overlay(Capsule().stroke(p.micro.opacity(0.45), lineWidth: 0.8))
                            .foregroundStyle(p.micro)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Live YIN Pitch & Cents Meter Strip
            HStack(spacing: 10) {
                Text(latest?.noteLabel ?? "—")
                    .font(.system(size: 17, weight: .bold, design: .serif))
                    .foregroundStyle(latest != nil ? accent : p.muted)
                    .frame(width: 44, alignment: .leading)

                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let mid = w * 0.5
                    let clamped = max(-50.0, min(50.0, cents))
                    let nx = mid + CGFloat(clamped / 50.0) * (w * 0.46)
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(p.ink.opacity(p.isLight ? 0.08 : 0.14))
                        // ±15¢ green corridor
                        Capsule()
                            .fill(p.statusOk.opacity(0.18))
                            .frame(width: w * 0.30)
                            .offset(x: mid - w * 0.15)
                        // Center 0¢ hairline
                        Rectangle()
                            .fill(p.statusOk.opacity(0.85))
                            .frame(width: 1.4, height: h)
                            .offset(x: mid - 0.7)
                        if latest != nil {
                            Capsule()
                                .fill(accent)
                                .frame(width: 4.5, height: h + 2)
                                .offset(x: nx - 2.25)
                        }
                    }
                }
                .frame(height: 12)

                Text(latest != nil ? String(format: "%+.1f¢ · %.1fHz", cents, latest!.frequencyHz) : "Toque uma corda ou ative o Mic")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(latest != nil ? accent : p.muted)
                    .frame(minWidth: 128, alignment: .trailing)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.ink.opacity(p.isLight ? 0.04 : 0.07)))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(latest != nil ? accent.opacity(0.42) : p.ink.opacity(0.10), lineWidth: 0.8))

            // Clickable Open-String Reference Buttons (Hz synced to A4)
            HStack(spacing: 5) {
                ForEach(tuning.courses) { course in
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(course.openQ), a4Hz: state.a4Hz)
                    let isMatched: Bool = {
                        guard let cur = latest else { return false }
                        let diff = abs(cur.quarterTone - Double(course.openQ))
                        return diff <= 0.35
                    }()
                    Button {
                        if instrumentKind == .fretlab {
                            state.triggerGuitarPluck(stringIndex: course.id, fret: 0, quarterTone: course.openQ)
                        } else {
                            state.triggerOudPluck(courseIndex: course.id, stepQ: 0, quarterTone: course.openQ)
                        }
                    } label: {
                        VStack(spacing: 1) {
                            Text(course.name)
                                .font(.system(size: 11.5, weight: .bold, design: .serif))
                                .foregroundStyle(isMatched ? p.statusOk : p.ink)
                            Text(String(format: "%.0f Hz", hz))
                                .font(.system(size: 8.5, design: .monospaced))
                                .foregroundStyle(p.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isMatched ? p.statusOk.opacity(0.16) : p.ink.opacity(p.isLight ? 0.04 : 0.06))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(isMatched ? p.statusOk.opacity(0.68) : p.ink.opacity(0.12), lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Ouvir corda solta \(course.name) (\(String(format: "%.1f", hz)) Hz)")
                }
            }
        }
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(p.panel.opacity(p.isLight ? 0.45 : 0.34)))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(p.brass.opacity(0.28), lineWidth: 0.85))
    }
}

/// Camada transversal ("Ouvido Global") do Melograph: pílula estroboscópica compacta
/// visível no cabeçalho de qualquer portal quando o microfone YIN está ativo.
struct SayrAmbientPitchPill: View {
    @ObservedObject var state: StudioState
    let palette: SayrPalette

    var body: some View {
        let p = palette
        let sample = state.pitchHistory.last
        let cents = sample?.centsDeviation ?? 0.0
        let absC = abs(cents)
        let isLocked = sample != nil && absC <= 4.0
        let inCorridor = sample != nil && absC <= 15.0
        let accent: Color = isLocked ? p.statusOk : (inCorridor ? p.brass : p.micro)

        Button {
            state.enterPortal(.melograph)
        } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(sample != nil ? accent : p.muted.opacity(0.5))
                    .frame(width: 6.5, height: 6.5)
                    .shadow(color: isLocked ? p.statusOk.opacity(0.75) : .clear, radius: 4)

                Text(sample?.noteLabel ?? "YIN")
                    .font(.system(size: 11.5, weight: .bold, design: .serif))
                    .foregroundStyle(sample != nil ? accent : p.muted)
                    .frame(minWidth: 28, alignment: .leading)

                // Micro strobe deviation bar
                GeometryReader { geo in
                    let mid = geo.size.width * 0.5
                    let clamped = max(-50.0, min(50.0, cents))
                    let nx = mid + CGFloat(clamped / 50.0) * (geo.size.width * 0.44)
                    ZStack(alignment: .leading) {
                        Capsule().fill(p.ink.opacity(0.14))
                        Rectangle().fill(p.statusOk.opacity(0.8)).frame(width: 1.2, height: geo.size.height).offset(x: mid - 0.6)
                        if sample != nil {
                            Capsule().fill(accent).frame(width: 3.5, height: geo.size.height + 2).offset(x: nx - 1.75)
                        }
                    }
                }
                .frame(width: 44, height: 6)

                Text(sample != nil ? String(format: "%+.0f¢", cents) : "escutando")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(sample != nil ? accent : p.muted)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6.5)
            .background(Capsule().fill(p.panel.opacity(p.isLight ? 0.68 : 0.56)))
            .overlay(Capsule().stroke(sample != nil ? accent.opacity(0.62) : p.line.opacity(0.40), lineWidth: 0.9))
        }
        .buttonStyle(.plain)
        .help("Ouvido Global do Melograph (YIN) — clique para abrir o portal Melograph completo")
    }
}
