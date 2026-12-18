import SwiftUI
import Foundation

// MARK: - Iqa' Studio Parity Extensions (Live Tap/Onset, Custom Builder, Setlist, Rhythm Lessons + SRS)

private struct CustomIqaEntry: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var meterLabel: String
    var beatsRaw: [String] // "D", "T", "k", "."
}

private struct IqaSetlistItem: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var iqaId: String?
    var customBeatsRaw: [String]?
    var bpm: Int
    var ornamented: Bool
}

private struct IqaLessonItem: Identifiable {
    let id: String
    let title: String
    let iqaId: String
    let targetBpm: Int
    let focus: String
    let drillPt: String
}

private let iqaLessonCatalog: [IqaLessonItem] = [
    IqaLessonItem(
        id: "maqsum_core",
        title: "1. Maqsum (4/4) — Esqueleto D T · T D · T ·",
        iqaId: "maqsum",
        targetBpm: 96,
        focus: "Acentuação no tempo 1 e contratempo 2-e",
        drillPt: "Toque apenas Duns e Taks limpos durante 4 compassos antes de adicionar preenchimentos (ka)."
    ),
    IqaLessonItem(
        id: "baladi_double_dum",
        title: "2. Baladi / Masmudi Saghir (4/4) — Duplo Dum",
        iqaId: "baladi",
        targetBpm: 92,
        focus: "Peso nos dois Duns iniciais (D D · T D · T ·)",
        drillPt: "Mantenha o segundo Dum com o mesmo grave profundo do primeiro sem acelerar o Tak seguinte."
    ),
    IqaLessonItem(
        id: "saidi_groove",
        title: "3. Saidi (4/4) — Impulso Central",
        iqaId: "saidi",
        targetBpm: 100,
        focus: "Par de Duns no meio do compasso (D T · D D · T ·)",
        drillPt: "Apoie a frase de Oud no segundo par de Duns para caracterizar o balanço do Alto Egito."
    ),
    IqaLessonItem(
        id: "samai_thaqil_10_8",
        title: "4. Sama'i Thaqil (10/8) — Agrupamento 3+2+2+3",
        iqaId: "samai_thaqil",
        targetBpm: 112,
        focus: "Ciclo clássico de 10 pulsos (D · · T · D D T · ·)",
        drillPt: "Conte 1-2-3 / 1-2 / 1-2 / 1-2-3 e pratique o preenchimento suave nos últimos 3 tempos."
    ),
    IqaLessonItem(
        id: "jurjina_10_16",
        title: "5. Jurjina / Curcuna (10/16) — Balanço Iraquiano",
        iqaId: "jurjina",
        targetBpm: 124,
        focus: "Subdivisão assimétrica 3+2+2+3 ágil",
        drillPt: "Mantenha a mão esquerda relaxada nos 'ka' entre o Dum inicial e os Taks centrais."
    ),
    IqaLessonItem(
        id: "dawr_hindi_7_8",
        title: "6. Dawr Hindi (7/8) — Ciclo de 7 Tempos",
        iqaId: "dawr_hindi",
        targetBpm: 118,
        focus: "Agrupamento 3+2+2 (D T T D · T ·)",
        drillPt: "Articule o par de Taks nos pulsos 2 e 3 para sustentar a assimetria sem perder o 1."
    )
]

private final class IqaPracticeUIState: ObservableObject {
    @Published var lastErrorMs: Double? = nil
    @Published var recentErrorsMs: [Double] = []
    @Published var totalHits: Int = 0
    @Published var inPocketHits: Int = 0
    @Published var srsMastery: [String: Int] = [:] // lessonId -> 0...3
    @Published var selectedLessonId: String = iqaLessonCatalog[0].id
    @Published var micOnsetEnabled: Bool = false
    var lastMicOnsetAt: TimeInterval = 0

    private let srsKey = "labs.sayraudio.studio.iqa.srs.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: srsKey),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            srsMastery = decoded
        }
    }

    func recordTap(bpm: Int, lastStepAt: TimeInterval) {
        let now = Date().timeIntervalSinceReferenceDate
        let stepDur = max(0.08, 60.0 / Double(max(40, bpm)) / 2.0) // eighth-note step
        let errMs: Double
        if lastStepAt > 0 {
            let elapsed = now - lastStepAt
            let mod = elapsed.truncatingRemainder(dividingBy: stepDur)
            let signedSec = mod > stepDur * 0.5 ? (mod - stepDur) : mod
            errMs = max(-140, min(140, signedSec * 1000.0))
        } else {
            errMs = 0
        }
        lastErrorMs = errMs
        recentErrorsMs.append(errMs)
        if recentErrorsMs.count > 16 {
            recentErrorsMs.removeFirst(recentErrorsMs.count - 16)
        }
        totalHits += 1
        if abs(errMs) <= 28.0 {
            inPocketHits += 1
        }
    }

    func resetTelemetry() {
        lastErrorMs = nil
        recentErrorsMs = []
        totalHits = 0
        inPocketHits = 0
    }

    func bumpMastery(for lessonId: String) {
        let cur = srsMastery[lessonId] ?? 0
        srsMastery[lessonId] = (cur + 1) % 4
        if let data = try? JSONEncoder().encode(srsMastery) {
            UserDefaults.standard.set(data, forKey: srsKey)
        }
    }

    var accuracyPct: Int {
        guard totalHits > 0 else { return 0 }
        return Int((Double(inPocketHits) / Double(totalHits) * 100.0).rounded())
    }
}

struct IqaPracticeAndLessonsDeckView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = IqaPracticeUIState()

    var body: some View {
        let p = state.palette
        HStack(alignment: .top, spacing: 14) {
            // LEFT: Live Tap / Onset Timing Telemetry
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("TELEMETRIA DE ONSET / TAP", systemImage: "waveform.path.ecg")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Text("\(ui.accuracyPct)% no bolso · \(ui.totalHits) toques")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Button("Zerar") { ui.resetTelemetry() }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(p.muted)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(p.control))
                }

                // Timing meter bar (-120ms ... 0 ... +120ms)
                GeometryReader { geo in
                    let w = geo.size.width
                    let mid = w * 0.5
                    let pocketW = w * (56.0 / 240.0)
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(p.ground.opacity(0.65))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.line, lineWidth: 1))
                        Rectangle()
                            .fill(p.statusOk.opacity(0.18))
                            .frame(width: pocketW)
                            .offset(x: mid - pocketW * 0.5)
                        Rectangle()
                            .fill(p.brass.opacity(0.75))
                            .frame(width: 1.5)
                            .offset(x: mid)

                        ForEach(Array(ui.recentErrorsMs.enumerated()), id: \.offset) { idx, err in
                            let norm = max(-1, min(1, err / 120.0))
                            let x = mid + CGFloat(norm) * (w * 0.46)
                            let isLatest = idx == ui.recentErrorsMs.count - 1
                            let col: Color = abs(err) <= 28 ? p.statusOk : (abs(err) <= 55 ? p.statusWarn : p.statusDanger)
                            Circle()
                                .fill(col.opacity(isLatest ? 1.0 : 0.42))
                                .frame(width: isLatest ? 11 : 6, height: isLatest ? 11 : 6)
                                .offset(x: x - (isLatest ? 5.5 : 3))
                        }
                    }
                }
                .frame(height: 28)

                HStack {
                    Text("ADIANTADO (-120ms)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Spacer()
                    if let err = ui.lastErrorMs {
                        let sign = err >= 0 ? "+" : ""
                        let verdict = abs(err) <= 28 ? "No bolso" : (err < 0 ? "Adiantado" : "Atrasado")
                        Text("\(sign)\(Int(err.rounded())) ms · \(verdict)")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(abs(err) <= 28 ? p.statusOk : p.statusWarn)
                    } else {
                        Text(state.transportRunning ? "Toque no pad sincronizado ao pulso" : "Inicie o transporte ou toque no pad")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(p.muted)
                    }
                    Spacer()
                    Text("ATRASADO (+120ms)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                }

                HStack(spacing: 8) {
                    Button {
                        state.audio.triggerDrum(.dum, velocity: 0.92)
                        ui.recordTap(bpm: state.bpm, lastStepAt: state.lastIqaStepAt)
                    } label: {
                        Label("Tap DUM (Pulso)", systemImage: "hand.tap.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(p.ground)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 9).fill(p.brass))
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.audio.triggerDrum(.tak, velocity: 0.85)
                        ui.recordTap(bpm: state.bpm, lastStepAt: state.lastIqaStepAt)
                    } label: {
                        Label("Tap TAK", systemImage: "circle.dotted")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(p.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 9).fill(p.control))
                            .overlay(RoundedRectangle(cornerRadius: 9).stroke(p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.toggleTransport()
                    } label: {
                        Label(state.transportRunning ? "Pausar" : "Iniciar", systemImage: state.transportRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(state.transportRunning ? p.statusOk : p.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 9).fill(p.elevated))
                            .overlay(RoundedRectangle(cornerRadius: 9).stroke(p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                // Mic Onset Bridge + 2nd Ring Polyrhythm Layer
                HStack(spacing: 8) {
                    Button {
                        ui.micOnsetEnabled.toggle()
                        if ui.micOnsetEnabled && !state.micListening {
                            state.toggleMic()
                        }
                        state.whisper(ui.micOnsetEnabled ? "Onset via Microfone ativado" : "Onset via Microfone pausado")
                    } label: {
                        HStack(spacing: 5) {
                            SayrIcon(.onsetPulse, size: 12, palette: p, active: ui.micOnsetEnabled)
                            Text(ui.micOnsetEnabled ? "Mic Onset: ATIVO" : "Onset via Microfone")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .foregroundStyle(ui.micOnsetEnabled ? p.statusOk : p.ink)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(ui.micOnsetEnabled ? p.statusOk.opacity(0.16) : p.control))
                        .overlay(Capsule().stroke(ui.micOnsetEnabled ? p.statusOk.opacity(0.6) : p.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("2º Anel:")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                    Picker("Polirritmia", selection: Binding(
                        get: { state.iqaPolyrhythmLayer },
                        set: { state.iqaPolyrhythmLayer = $0; state.persistPrefs() }
                    )) {
                        Text("Desligado").tag(0)
                        Text("Riqq Contínuo (1:1)").tag(1)
                        Text("Contratempo (2:1)").tag(2)
                        Text("Hemiola (3:2)").tag(3)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: 128)
                }
                .onChange(of: state.pitchHistory.count) { _, _ in
                    guard ui.micOnsetEnabled, state.micListening, let latest = state.pitchHistory.last else { return }
                    let now = Date().timeIntervalSinceReferenceDate
                    if now - ui.lastMicOnsetAt >= 0.16 && latest.frequencyHz > 55.0 {
                        ui.lastMicOnsetAt = now
                        ui.recordTap(bpm: state.bpm, lastStepAt: state.lastIqaStepAt)
                    }
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)

            // RIGHT: Rhythm Lessons + SRS Mastery
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("LIÇÕES DE IQA' + REVISÃO ESPAÇADA (SRS)", systemImage: "graduationcap")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    let mastered = iqaLessonCatalog.filter { (ui.srsMastery[$0.id] ?? 0) >= 3 }.count
                    Text("\(mastered)/\(iqaLessonCatalog.count) dominadas")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.statusOk)
                }

                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(iqaLessonCatalog) { lesson in
                            let lvl = ui.srsMastery[lesson.id] ?? 0
                            let isSelected = ui.selectedLessonId == lesson.id
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lesson.title)
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundStyle(p.ink)
                                    Text(lesson.drillPt)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(2)
                                }
                                Spacer()
                                Button {
                                    ui.bumpMastery(for: lesson.id)
                                } label: {
                                    Text(lvl == 0 ? "Novo" : (lvl == 1 ? "Em treino" : (lvl == 2 ? "Firme" : "Dominado")))
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(lvl >= 3 ? p.statusOk : (lvl > 0 ? p.brass : p.muted))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(lvl >= 3 ? p.statusOk.opacity(0.16) : p.control))
                                }
                                .buttonStyle(.plain)

                                Button("Praticar") {
                                    ui.selectedLessonId = lesson.id
                                    state.selectIqa(lesson.iqaId)
                                    state.bpm = lesson.targetBpm
                                    state.rescheduleTransportIfRunning()
                                    if !state.transportRunning { state.toggleTransport() }
                                    state.whisper("Lição ativa: \(lesson.title) · \(lesson.targetBpm) BPM")
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(p.ground)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(p.brass))
                            }
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(isSelected ? p.brass.opacity(0.10) : p.ground.opacity(0.45)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? p.brass.opacity(0.45) : p.line, lineWidth: 1))
                        }
                    }
                }
                .frame(maxHeight: 158)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)
        }
    }
}

private final class IqaCustomAndSetlistUIState: ObservableObject {
    @Published var draftName: String = "Meu Ciclo Personalizado"
    @Published var draftSteps: [IqaBeatKind] = [.dum, .tak, .rest, .tak, .dum, .rest, .tak, .rest]
    @Published var savedCycles: [CustomIqaEntry] = []
    @Published var setlist: [IqaSetlistItem] = []
    @Published var activeSetlistIdx: Int = 0

    private let cyclesKey = "labs.sayraudio.studio.iqa.customCycles.v1"
    private let setlistKey = "labs.sayraudio.studio.iqa.setlist.v1"

    init() {
        if let d = UserDefaults.standard.data(forKey: cyclesKey),
           let dec = try? JSONDecoder().decode([CustomIqaEntry].self, from: d) {
            savedCycles = dec
        }
        if let d = UserDefaults.standard.data(forKey: setlistKey),
           let dec = try? JSONDecoder().decode([IqaSetlistItem].self, from: d) {
            setlist = dec
        }
    }

    func encodeBeat(_ b: IqaBeatKind) -> String {
        switch b {
        case .dum: return "D"
        case .tak: return "T"
        case .ka: return "k"
        case .rest: return "."
        }
    }

    func decodeBeat(_ s: String) -> IqaBeatKind {
        switch s {
        case "D": return .dum
        case "T": return .tak
        case "k": return .ka
        default: return .rest
        }
    }

    func cycleStep(at idx: Int) {
        guard idx >= 0 && idx < draftSteps.count else { return }
        switch draftSteps[idx] {
        case .dum: draftSteps[idx] = .tak
        case .tak: draftSteps[idx] = .ka
        case .ka: draftSteps[idx] = .rest
        case .rest: draftSteps[idx] = .dum
        }
    }

    func setLength(_ n: Int) {
        let clamped = max(4, min(16, n))
        if draftSteps.count < clamped {
            draftSteps.append(contentsOf: Array(repeating: .rest, count: clamped - draftSteps.count))
        } else if draftSteps.count > clamped {
            draftSteps = Array(draftSteps.prefix(clamped))
        }
    }

    func saveDraft() {
        let cleanName = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = CustomIqaEntry(
            id: UUID().uuidString,
            name: cleanName.isEmpty ? "Ciclo \(savedCycles.count + 1)" : cleanName,
            meterLabel: "\(draftSteps.count)/8",
            beatsRaw: draftSteps.map(encodeBeat)
        )
        savedCycles.insert(entry, at: 0)
        persistCycles()
    }

    func deleteCycle(id: String) {
        savedCycles.removeAll { $0.id == id }
        persistCycles()
    }

    func addCurrentToSetlist(title: String, iqaId: String?, beats: [IqaBeatKind], bpm: Int, ornamented: Bool) {
        let item = IqaSetlistItem(
            id: UUID().uuidString,
            title: title,
            iqaId: iqaId,
            customBeatsRaw: beats.map(encodeBeat),
            bpm: bpm,
            ornamented: ornamented
        )
        setlist.append(item)
        persistSetlist()
    }

    func deleteSetlistItem(id: String) {
        setlist.removeAll { $0.id == id }
        activeSetlistIdx = max(0, min(activeSetlistIdx, max(0, setlist.count - 1)))
        persistSetlist()
    }

    private func persistCycles() {
        if let d = try? JSONEncoder().encode(savedCycles) {
            UserDefaults.standard.set(d, forKey: cyclesKey)
        }
    }

    private func persistSetlist() {
        if let d = try? JSONEncoder().encode(setlist) {
            UserDefaults.standard.set(d, forKey: setlistKey)
        }
    }
}

struct IqaCustomBuilderAndSetlistDeckView: View {
    @ObservedObject var state: StudioState
    @StateObject private var ui = IqaCustomAndSetlistUIState()

    var body: some View {
        let p = state.palette
        HStack(alignment: .top, spacing: 14) {
            // LEFT: Custom Cycle Builder + Persistent Library
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Label("CONSTRUTOR DE CICLOS (4–16 PULSOS)", systemImage: "hammer")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Stepper("Pulsos: \(ui.draftSteps.count)", value: Binding(
                        get: { ui.draftSteps.count },
                        set: { ui.setLength($0) }
                    ), in: 4...16)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                }

                HStack(spacing: 8) {
                    TextField("Nome do ciclo", text: $ui.draftName)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11.5))

                    Button("Aplicar ao Palco") {
                        state.activeIqaBeats = ui.draftSteps
                        state.whisper("Ciclo personalizado aplicado (\(ui.draftSteps.count) pulsos)")
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.control))
                    .overlay(Capsule().stroke(p.line, lineWidth: 1))

                    Button("Salvar") {
                        ui.saveDraft()
                        state.whisper("Ciclo salvo na biblioteca local")
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(p.ground)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.brass))
                }

                // Step grid
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 8), spacing: 5) {
                    ForEach(Array(ui.draftSteps.enumerated()), id: \.offset) { idx, beat in
                        let sym = ui.encodeBeat(beat)
                        let col: Color = beat == .dum ? p.brass : (beat == .tak ? p.accentBlue : (beat == .ka ? p.micro : p.muted))
                        Button {
                            ui.cycleStep(at: idx)
                        } label: {
                            VStack(spacing: 1) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 8, design: .monospaced))
                                    .foregroundStyle(p.muted)
                                Text(sym)
                                    .font(.system(size: 12, weight: .black, design: .monospaced))
                                    .foregroundStyle(beat == .rest ? p.muted : col)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 7).fill(beat == .rest ? p.ground.opacity(0.45) : col.opacity(0.16)))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(beat == .rest ? p.line : col.opacity(0.5), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if !ui.savedCycles.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(ui.savedCycles) { entry in
                                HStack(spacing: 5) {
                                    Button("\(entry.name) (\(entry.meterLabel))") {
                                        let beats = entry.beatsRaw.map(ui.decodeBeat)
                                        ui.draftName = entry.name
                                        ui.draftSteps = beats
                                        state.activeIqaBeats = beats
                                        state.whisper("Ciclo carregado: \(entry.name)")
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(p.ink)

                                    Button {
                                        ui.deleteCycle(id: entry.id)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 8.5, weight: .bold))
                                            .foregroundStyle(p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(p.elevated))
                                .overlay(Capsule().stroke(p.line, lineWidth: 1))
                            }
                        }
                    }
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)

            // RIGHT: Iqa' Setlist Queue
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Label("SETLIST DE PALCO", systemImage: "list.number")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.brass)
                    Spacer()
                    Button("+ Adicionar Atual") {
                        ui.addCurrentToSetlist(
                            title: state.currentIqa.name,
                            iqaId: state.currentIqa.id,
                            beats: state.activeIqaBeats,
                            bpm: state.bpm,
                            ornamented: state.iqaOrnamented
                        )
                        state.whisper("Adicionado ao setlist: \(state.currentIqa.name) · \(state.bpm) BPM")
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(p.ground)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(p.brass))
                }

                if ui.setlist.isEmpty {
                    Text("Adicione o Iqa' atual (com BPM e preenchimentos) para montar uma fila de ensaio ou apresentação.")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                        .padding(.vertical, 16)
                } else {
                    HStack(spacing: 6) {
                        Button {
                            let prev = max(0, ui.activeSetlistIdx - 1)
                            applySetlistItem(at: prev)
                        } label: {
                            Label("Anterior", systemImage: "backward.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(p.ink)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(p.control))
                        }
                        .buttonStyle(.plain)

                        Button {
                            let next = min(ui.setlist.count - 1, ui.activeSetlistIdx + 1)
                            applySetlistItem(at: next)
                        } label: {
                            Label("Próximo", systemImage: "forward.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(p.ink)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(p.control))
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView {
                        VStack(spacing: 5) {
                            ForEach(Array(ui.setlist.enumerated()), id: \.element.id) { idx, item in
                                let active = idx == ui.activeSetlistIdx
                                HStack(spacing: 8) {
                                    Text("\(idx + 1).")
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(active ? p.brass : p.muted)
                                    Text(item.title)
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(p.ink)
                                    Text("\(item.bpm) BPM")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                    if item.ornamented {
                                        Text("ORN")
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .foregroundStyle(p.micro)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(p.micro.opacity(0.16)))
                                    }
                                    Spacer()
                                    Button("Ativar") { applySetlistItem(at: idx) }
                                        .buttonStyle(.plain)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(p.brass)
                                    Button {
                                        ui.deleteSetlistItem(id: item.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 10))
                                            .foregroundStyle(p.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(active ? p.brass.opacity(0.12) : p.ground.opacity(0.42)))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? p.brass.opacity(0.5) : p.line, lineWidth: 1))
                            }
                        }
                    }
                    .frame(maxHeight: 118)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line, lineWidth: 1))
            .frame(maxWidth: .infinity)
        }
    }

    private func applySetlistItem(at idx: Int) {
        guard idx >= 0 && idx < ui.setlist.count else { return }
        ui.activeSetlistIdx = idx
        let item = ui.setlist[idx]
        if let id = item.iqaId {
            state.selectIqa(id)
        }
        if let raw = item.customBeatsRaw, !raw.isEmpty {
            state.activeIqaBeats = raw.map(ui.decodeBeat)
        }
        state.bpm = item.bpm
        state.iqaOrnamented = item.ornamented
        state.rescheduleTransportIfRunning()
        state.whisper("Setlist #\(idx + 1): \(item.title) · \(item.bpm) BPM")
    }
}
