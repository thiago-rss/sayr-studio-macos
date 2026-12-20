import Combine
import SwiftUI
import UniformTypeIdentifiers

extension MicroLabPortalView {
    // MARK: - Computer QWERTY Engine (7 Selectable Profiles + Custom Key-Rebinding + ABNT2)

    var qwertyRowZ: [String] { ["z", "x", "c", "v", "b", "n", "m", ",", ".", "/"] }
    var qwertyRowA: [String] { ["a", "s", "d", "f", "g", "h", "j", "k", "l", ";"] }
    var qwertyRowQ: [String] { ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"] }
    var qwertyRow1: [String] { ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"] }

    var linear4RowSequence: [String] {
        qwertyRowZ + qwertyRowA + qwertyRowQ + qwertyRow1
    }

    func rowAnchoredSequence(for profile: MicroLabQwertyProfile) -> [String]? {
        switch profile {
        case .rowZ: return qwertyRowZ + qwertyRowA + qwertyRowQ + qwertyRow1
        case .rowA: return qwertyRowA + qwertyRowQ + qwertyRow1 + qwertyRowZ
        case .rowQ: return qwertyRowQ + qwertyRow1 + qwertyRowA + qwertyRowZ
        case .row1: return qwertyRow1 + qwertyRowQ + qwertyRowA + qwertyRowZ
        default: return nil
        }
    }

    func activeDynamicEntries() -> [(step: Int, cents: Double, label: String)] {
        if state.useCustomCentsMode && !state.customCentsTable.isEmpty {
            var entries: [(Int, Double, String)] = state.customCentsTable.enumerated().map { idx, c in
                (idx, c, "G\(idx + 1)")
            }
            if let last = state.customCentsTable.last, last < 1199.0 {
                entries.append((entries.count, 1200.0, "2:1"))
            }
            return entries
        }
        let n = max(5, min(72, state.customEdoDivisions))
        return (0...n).map { step in
            (step, (Double(step) / Double(n)) * 1200.0, step == 0 ? "1:1" : (step == n ? "2:1" : "\(step)/\(n)"))
        }
    }

    func presetQwertyMap(for profile: MicroLabQwertyProfile, layout: MicroKeyboardLayout) -> [Int: String] {
        let effective: MicroLabQwertyProfile
        if profile == .auto {
            switch layout {
            case .piano12: effective = .pianoHomeRow
            case .piano24: effective = .pianoHomeRow
            case .keyboard32: effective = .linear4Row
            case .keyboard53: effective = .linear4Row
            case .isomorphic: effective = .isomorphic4Row
            case .dynamicEDO: effective = .linear4Row
            }
        } else {
            effective = profile
        }

        var map: [Int: String] = [:]

        // Quick row-anchor presets (P1 = Z, P1 = A, P1 = Q, P1 = 1) work across all 6 keyboard models
        if let seq = rowAnchoredSequence(for: effective) {
            let maxCount: Int
            switch layout {
            case .piano12: maxCount = 25
            case .piano24: maxCount = 40
            case .keyboard32: maxCount = 33
            case .keyboard53: maxCount = 18
            case .isomorphic: maxCount = 30
            case .dynamicEDO: maxCount = min(40, activeDynamicEntries().count)
            }
            for (i, k) in seq.prefix(maxCount).enumerated() { map[i] = k }
            return map
        }

        switch layout {
        case .piano12:
            // Steps 0...24 (semitone offsets in 2 octaves)
            switch effective {
            case .piano2Row:
                let pairs: [(Int, String)] = [
                    (0, "z"), (1, "s"), (2, "x"), (3, "d"), (4, "c"), (5, "v"), (6, "g"), (7, "b"), (8, "h"), (9, "n"), (10, "j"), (11, "m"),
                    (12, "q"), (13, "2"), (14, "w"), (15, "3"), (16, "e"), (17, "r"), (18, "5"), (19, "t"), (20, "6"), (21, "y"), (22, "7"), (23, "u"), (24, "i")
                ]
                for (st, k) in pairs { map[st] = k }
            case .linear4Row:
                for (i, k) in linear4RowSequence.prefix(25).enumerated() { map[i] = k }
            case .abnt2:
                let pairs: [(Int, String)] = [
                    (0, "a"), (1, "w"), (2, "s"), (3, "e"), (4, "d"), (5, "f"), (6, "t"), (7, "g"), (8, "y"), (9, "h"), (10, "u"), (11, "j"),
                    (12, "k"), (13, "o"), (14, "l"), (15, "p"), (16, "ç"), (17, "~"), (18, "]")
                ]
                for (st, k) in pairs { map[st] = k }
            default: // pianoHomeRow / isomorphic4Row
                let pairs: [(Int, String)] = [
                    (0, "a"), (1, "w"), (2, "s"), (3, "e"), (4, "d"), (5, "f"), (6, "t"), (7, "g"), (8, "y"), (9, "h"), (10, "u"), (11, "j"),
                    (12, "k"), (13, "o"), (14, "l"), (15, "p"), (16, ";"), (17, "'")
                ]
                for (st, k) in pairs { map[st] = k }
            }

        case .piano24:
            // Quarter-tone offsets 0...47
            switch effective {
            case .linear4Row:
                for (i, k) in linear4RowSequence.prefix(36).enumerated() { map[i] = k }
            case .piano2Row:
                let pairs: [(Int, String)] = [
                    (0, "z"), (2, "s"), (4, "x"), (6, "d"), (8, "c"), (10, "v"), (12, "g"), (14, "b"), (16, "h"), (18, "n"), (20, "j"), (22, "m"),
                    (24, "q"), (26, "2"), (28, "w"), (30, "3"), (32, "e"), (34, "r"), (36, "5"), (38, "t"), (40, "6"), (42, "y"), (44, "7"), (46, "u"),
                    (1, "1"), (3, "4"), (5, "8"), (7, "9"), (9, "0"), (11, "-"), (13, "=")
                ]
                for (st, k) in pairs { map[st] = k }
            case .abnt2:
                let whites: [(Int, String)] = [(0,"a"),(4,"s"),(8,"d"),(10,"f"),(14,"g"),(18,"h"),(22,"j"),(24,"k"),(28,"l"),(32,"ç"),(34,"~")]
                let blacks: [(Int, String)] = [(2,"w"),(6,"e"),(12,"t"),(16,"y"),(20,"u"),(26,"o"),(30,"p")]
                let quarters: [(Int, String)] = [(1,"1"),(3,"2"),(5,"3"),(7,"4"),(9,"5"),(11,"6"),(13,"7"),(15,"8"),(17,"9"),(19,"0"),(21,"-"),(23,"=")]
                for (st, k) in whites + blacks + quarters { map[st] = k }
            default: // pianoHomeRow
                let whites: [(Int, String)] = [(0,"a"),(4,"s"),(8,"d"),(10,"f"),(14,"g"),(18,"h"),(22,"j"),(24,"k"),(28,"l"),(32,";"),(34,"'")]
                let blacks: [(Int, String)] = [(2,"w"),(6,"e"),(12,"t"),(16,"y"),(20,"u"),(26,"o"),(30,"p")]
                let quarters: [(Int, String)] = [(1,"1"),(3,"2"),(5,"3"),(7,"4"),(9,"5"),(11,"6"),(13,"7"),(15,"8"),(17,"9"),(19,"0"),(21,"-"),(23,"=")]
                for (st, k) in whites + blacks + quarters { map[st] = k }
            }

        case .keyboard32:
            // Steps 0...32
            if effective == .linear4Row {
                for (i, k) in linear4RowSequence.prefix(33).enumerated() { map[i] = k }
            } else {
                let evens = effective == .abnt2
                    ? ["a","s","d","f","g","h","j","k","l","ç","~"]
                    : ["a","s","d","f","g","h","j","k","l",";","'"]
                let odds = ["q","w","e","r","t","y","u","i","o","p"]
                let highs = ["1","2","3","4","5","6","7","8","9","0","-"]
                for (i, k) in evens.enumerated() { map[i * 2] = k }
                for (i, k) in odds.enumerated() { map[i * 2 + 1] = k }
                for (i, k) in highs.enumerated() { map[22 + i] = k }
            }

        case .keyboard53:
            // 18 steps in active bank (0...17)
            let seq = effective == .linear4Row
                ? ["a","s","d","f","g","h","j","k","l","q","w","e","r","t","y","u","i","o"]
                : ["q","w","e","r","t","y","u","i","o","a","s","d","f","g","h","j","k","l"]
            for (i, k) in seq.enumerated() { map[i] = k }

        case .isomorphic:
            // 3 rows x 10 cols => index = row * 10 + col
            let row0 = effective == .abnt2 ? ["a","s","d","f","g","h","j","k","l","ç"] : ["a","s","d","f","g","h","j","k","l",";"]
            let row1 = ["q","w","e","r","t","y","u","i","o","p"]
            let row2 = ["1","2","3","4","5","6","7","8","9","0"]
            for (c, k) in row0.enumerated() { map[c] = k }
            for (c, k) in row1.enumerated() { map[10 + c] = k }
            for (c, k) in row2.enumerated() { map[20 + c] = k }

        case .dynamicEDO:
            let count = min(40, activeDynamicEntries().count)
            for (i, k) in linear4RowSequence.prefix(count).enumerated() { map[i] = k }
        }
        return map
    }

    func activeQwertyStepMap() -> [Int: String] {
        let base = presetQwertyMap(for: state.microLabQwertyProfile == .custom ? .auto : state.microLabQwertyProfile, layout: ui.keyboardLayout)
        if state.microLabQwertyProfile == .custom && !state.microLabCustomQwertyBindings.isEmpty {
            return state.microLabCustomQwertyBindings
        }
        return base
    }

    func qwertyBadgeLabel(forStep step: Int) -> String? {
        guard state.qwertyPlayEnabled else { return nil }
        guard let raw = activeQwertyStepMap()[step], !raw.isEmpty else { return nil }
        return raw.uppercased()
    }

    func qwertyKeyBadge(_ label: String, darkSurface: Bool, palette p: SayrPalette) -> some View {
        Text(label)
            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
            .foregroundStyle(darkSurface ? Color(hex: 0xFFFDF8).opacity(0.88) : p.luthier.ebonyDark.opacity(0.75))
            .padding(.horizontal, 4)
            .padding(.vertical, 1.5)
            .background(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .fill(darkSurface ? Color.white.opacity(0.14) : Color.black.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .stroke(darkSurface ? Color.white.opacity(0.24) : Color.black.opacity(0.16), lineWidth: 0.5)
            )
    }

    func qwertyLabelFor32Step(_ step: Int) -> String? {
        qwertyBadgeLabel(forStep: step)
    }

    func qwertyLabelFor53Koma(_ koma: Int) -> String? {
        let bankBase = ui.koma53Bank * 18
        let offset = koma - bankBase
        guard offset >= 0 && offset < 18 else { return nil }
        return qwertyBadgeLabel(forStep: offset)
    }

    func qwertyLabelForIso(row: Int, col: Int) -> String? {
        guard row >= 0 && row < 3 && col >= 0 && col < 10 else { return nil }
        return qwertyBadgeLabel(forStep: row * 10 + col)
    }

    func qwertyCustomEditorStrip(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let activeMap = activeQwertyStepMap()
        let stepCount: Int
        switch ui.keyboardLayout {
        case .piano12: stepCount = 18
        case .piano24: stepCount = 24
        case .keyboard32: stepCount = 33
        case .keyboard53: stepCount = 18
        case .isomorphic: stepCount = 20
        case .dynamicEDO: stepCount = min(36, max(12, activeDynamicEntries().count))
        }

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("EDITOR QWERTY (\(state.microLabQwertyProfile.label.uppercased()))")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass)
                if let learn = state.microLabQwertyLearnStep {
                    Text("AGUARDANDO TECLA PARA PASSO \(learn + 1)... (ESC CANCELA)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.micro)
                } else {
                    Text("Clique em qualquer passo abaixo e pressione a tecla física desejada · Barra de Espaço = Sustain")
                        .font(.system(size: 9))
                        .foregroundStyle(p.muted)
                }
                Spacer()
                Button("Clonar Preset") {
                    state.clonePresetToCustomQwertyBindings(presetQwertyMap(for: state.microLabQwertyProfile == .custom ? .auto : state.microLabQwertyProfile, layout: ui.keyboardLayout))
                }
                .font(.system(size: 9.5, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(p.brass.opacity(0.18)))
                .foregroundStyle(p.brass)
                .buttonStyle(.plain)

                Button("Restaurar Padrão") {
                    state.resetCustomQwertyBindings()
                    state.setMicroLabQwertyProfile(.auto)
                }
                .font(.system(size: 9.5, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(p.ink.opacity(0.08)))
                .foregroundStyle(p.ink)
                .buttonStyle(.plain)

                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        ui.showQwertyEditor = false
                        state.microLabQwertyLearnStep = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(0..<stepCount, id: \.self) { step in
                        let isLearning = state.microLabQwertyLearnStep == step
                        let assigned = activeMap[step]?.uppercased() ?? "—"
                        Button {
                            state.microLabQwertyLearnStep = isLearning ? nil : step
                        } label: {
                            VStack(spacing: 2) {
                                Text("P\(step + 1)")
                                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(isLearning ? p.ground : p.muted)
                                Text(isLearning ? "..." : assigned)
                                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(isLearning ? p.ground : p.ink)
                            }
                            .frame(width: 40, height: 34)
                            .background(RoundedRectangle(cornerRadius: 8).fill(isLearning ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isLearning ? p.brass : p.line.opacity(0.45), lineWidth: 0.9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .sayrCardSurface(palette: p, arch: arch, highlighted: true, showPurfling: false)
    }

    func installMicroLabQwertyHandler() {
        state.microLabKeyHandler = { ch in
            let keyStr = String(ch)
            let altStr: String = (ch == "ç") ? ";" : keyStr
            let activeMap = activeQwertyStepMap()

            // First check if the pressed key is explicitly mapped in the active profile/custom map
            if let matchedStep = activeMap.first(where: { $0.value == keyStr || ($0.value == altStr && state.microLabQwertyProfile != .abnt2 && state.microLabQwertyProfile != .custom) })?.key {
                switch ui.keyboardLayout {
                case .piano12:
                    let q = state.microOctaveBaseQ + matchedStep * 2
                    ui.pulseKeyPress("12-\(q)")
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    state.playNote(quarterTone: q)
                    return true
                case .piano24:
                    let q = state.microOctaveBaseQ + matchedStep
                    ui.pulseKeyPress("24-\(q)")
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    state.playNote(quarterTone: q)
                    return true
                case .keyboard32:
                    let step = min(32, max(0, matchedStep))
                    let hz = playEdoStep(step, divisions: 32, keyId: "32-\(step)", milestone: milestone32Label(for: step))
                    ui.activeQwertyHzByKey[keyStr] = hz
                    return true
                case .keyboard53:
                    let koma = min(53, ui.koma53Bank * 18 + matchedStep)
                    let hz = playEdoStep(koma, divisions: 53, keyId: "53-\(koma)", milestone: milestone53Label(for: koma))
                    ui.activeQwertyHzByKey[keyStr] = hz
                    return true
                case .isomorphic:
                    let row = matchedStep / 10
                    let col = matchedStep % 10
                    let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                    let q = state.microOctaveBaseQ + stepOffset
                    ui.pulseKeyPress("iso-\(row)-\(col)")
                    let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    state.playNote(quarterTone: q)
                    return true
                case .dynamicEDO:
                    let entries = activeDynamicEntries()
                    guard matchedStep >= 0 && matchedStep < entries.count else { return false }
                    let entry = entries[matchedStep]
                    let hz = playDynamicEntry(entry)
                    ui.activeQwertyHzByKey[keyStr] = hz
                    return true
                }
            }

            // Global MicroLab octave shift (Z / X when not bound by profile, or '-' / '=' / '[' / ']')
            if ch == "z" {
                state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24)
                state.whisper("MicroLab −8ª (\(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)))")
                return true
            }
            if ch == "x" {
                state.microOctaveBaseQ = min(168, state.microOctaveBaseQ + 24)
                state.whisper("MicroLab +8ª (\(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)))")
                return true
            }
            if ui.keyboardLayout == .keyboard53 {
                if ch == "[" {
                    ui.koma53Bank = max(0, ui.koma53Bank - 1)
                    let labels = ["0K–17K", "18K–35K", "36K–53K"]
                    state.whisper("53-TET Banco QWERTY: \(labels[ui.koma53Bank])")
                    return true
                }
                if ch == "]" {
                    ui.koma53Bank = min(2, ui.koma53Bank + 1)
                    let labels = ["0K–17K", "18K–35K", "36K–53K"]
                    state.whisper("53-TET Banco QWERTY: \(labels[ui.koma53Bank])")
                    return true
                }
            }
            return false
        }

        state.microLabModifierKeyHandler = { ch, vel, extraCents in
            let keyStr = String(ch)
            let altStr: String = (ch == "ç") ? ";" : keyStr
            let activeMap = activeQwertyStepMap()
            guard let matchedStep = activeMap.first(where: { $0.value == keyStr || ($0.value == altStr && state.microLabQwertyProfile != .abnt2 && state.microLabQwertyProfile != .custom) })?.key else {
                return false
            }
            let bendFactor = pow(2.0, extraCents / 1200.0)
            let baseQ = state.microOctaveBaseQ + state.rootQ
            let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
            switch ui.keyboardLayout {
            case .piano12:
                let q = state.microOctaveBaseQ + matchedStep * 2
                ui.pulseKeyPress("12-\(q)")
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz) * bendFactor
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = MicrotonalTheory.noteLabel(forQuarterTone: q) + (extraCents > 0 ? " (+¼t)" : "")
                state.lastPlayedHz = hz
                return true
            case .piano24:
                let q = state.microOctaveBaseQ + matchedStep
                ui.pulseKeyPress("24-\(q)")
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz) * bendFactor
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = MicrotonalTheory.noteLabel(forQuarterTone: q) + (extraCents > 0 ? " (+¼t)" : "")
                state.lastPlayedHz = hz
                return true
            case .keyboard32:
                let step = min(32, max(0, matchedStep))
                ui.pulseKeyPress("32-\(step)")
                let cents = (Double(step) / 32.0) * 1200.0 + extraCents
                let hz = rootHz * pow(2.0, cents / 1200.0)
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = String(format: "%d/32 (%.0f¢)", step, cents)
                state.lastPlayedHz = hz
                return true
            case .keyboard53:
                let koma = min(53, ui.koma53Bank * 18 + matchedStep)
                ui.pulseKeyPress("53-\(koma)")
                let cents = (Double(koma) / 53.0) * 1200.0 + extraCents
                let hz = rootHz * pow(2.0, cents / 1200.0)
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = String(format: "%dK (%.0f¢)", koma, cents)
                state.lastPlayedHz = hz
                return true
            case .isomorphic:
                let row = matchedStep / 10
                let col = matchedStep % 10
                let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                let q = state.microOctaveBaseQ + stepOffset
                ui.pulseKeyPress("iso-\(row)-\(col)")
                let hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz) * bendFactor
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = MicrotonalTheory.noteLabel(forQuarterTone: q) + (extraCents > 0 ? " (+¼t)" : "")
                state.lastPlayedHz = hz
                return true
            case .dynamicEDO:
                let entries = activeDynamicEntries()
                guard matchedStep >= 0 && matchedStep < entries.count else { return false }
                let entry = entries[matchedStep]
                let cents = entry.cents + extraCents
                let hz = rootHz * pow(2.0, cents / 1200.0)
                ui.pulseKeyPress("dyn-\(entry.step)")
                ui.activeQwertyHzByKey[keyStr] = hz
                state.audio.playPluck(frequencyHz: hz, velocity: vel)
                state.lastPlayedLabel = String(format: "%@ (%.0f¢)", entry.label, cents)
                state.lastPlayedHz = hz
                return true
            }
        }

        state.microLabKeyUpHandler = { ch in
            let keyStr = String(ch)
            if let exactHz = ui.activeQwertyHzByKey.removeValue(forKey: keyStr) {
                state.noteOff(frequencyHz: exactHz)
                return
            }
            let altStr: String = (ch == "ç") ? ";" : keyStr
            let activeMap = activeQwertyStepMap()
            guard let matchedStep = activeMap.first(where: { $0.value == keyStr || ($0.value == altStr && state.microLabQwertyProfile != .abnt2 && state.microLabQwertyProfile != .custom) })?.key else {
                return
            }
            let baseQ = state.microOctaveBaseQ + state.rootQ
            let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
            let hz: Double
            switch ui.keyboardLayout {
            case .piano12:
                let q = state.microOctaveBaseQ + matchedStep * 2
                hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            case .piano24:
                let q = state.microOctaveBaseQ + matchedStep
                hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            case .keyboard32:
                let step = min(32, max(0, matchedStep))
                hz = rootHz * pow(2.0, (Double(step) / 32.0))
            case .keyboard53:
                let koma = min(53, ui.koma53Bank * 18 + matchedStep)
                hz = rootHz * pow(2.0, (Double(koma) / 53.0))
            case .isomorphic:
                let row = matchedStep / 10
                let col = matchedStep % 10
                let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                let q = state.microOctaveBaseQ + stepOffset
                hz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(q), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)
            case .dynamicEDO:
                let entries = activeDynamicEntries()
                guard matchedStep >= 0 && matchedStep < entries.count else { return }
                hz = rootHz * pow(2.0, entries[matchedStep].cents / 1200.0)
            }
            state.noteOff(frequencyHz: hz)
        }
    }

    /// Teclado Tradicional 12-TET de Concerto (15 teclas brancas seda-alabastro + 10 pretas obsidiana lapidada, zero ¼-tom)
    func sculptural12TETKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rmsEnergy = min(1.0, Double(state.dspRmsLevel) * 2.2)
        return VStack(spacing: 0) {
            // Liquid-Obsidian & Spun-Brass Concert Keybed Rail
            ZStack(alignment: .bottom) {
                UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [p.luthier.ebonyLight, p.luthier.ebony, p.luthier.ebonyDark],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(alignment: .top) {
                        LinearGradient(
                            colors: [p.brass.opacity(0.25), p.luthier.sadaf.opacity(0.82), p.brass.opacity(0.68), p.accentBlue.opacity(0.35)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(height: 1.3)
                    }
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [p.luthier.rootGemDark, p.brass.opacity(0.88), p.luthier.rootGem, p.luthier.rootGemDark],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 3.0)
                    .shadow(color: p.brass.opacity(0.35 + rmsEnergy * 0.45), radius: 5, y: 1)
            }
            .frame(height: 13)

            GeometryReader { geo in
                let w = max(360, geo.size.width)
                let h = max(120, geo.size.height)
                let whiteCount = CGFloat(whiteOffsets.count)
                let keyW = w / whiteCount
                let blackW = keyW * 0.60
                let blackH = h * 0.62

                ZStack(alignment: .topLeading) {
                    // 15 Translucent Alabaster-Silk Natural Keys (2 full octaves C..C)
                    HStack(spacing: 2) {
                        ForEach(Array(whiteOffsets.enumerated()), id: \.offset) { idx, off in
                            let q = state.microOctaveBaseQ + off
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            let inScale = entity.contains(quarterToneFromRoot: rel)
                            let isRoot = rel == entity.activeRootOffsetQ
                            let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                            let isPressed = ui.pressedKeyId == "12-\(q)"
                            let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (off / 2) : off)

                            Button {
                                ui.pulseKeyPress("12-\(q)")
                                state.playNote(quarterTone: q)
                            } label: {
                                VStack(spacing: 4) {
                                    Spacer()
                                    if inScale {
                                        ZStack {
                                            Circle()
                                                .fill((isRoot ? p.luthier.rootGem : p.accentBlue).opacity(isLastPlayed ? 0.42 : 0.24))
                                                .frame(width: isRoot ? 20 : 15, height: isRoot ? 20 : 15)
                                            Circle()
                                                .fill(
                                                    RadialGradient(
                                                        colors: [Color.white.opacity(0.78), isRoot ? p.luthier.rootGem : p.accentBlue, isRoot ? p.luthier.rootGemDark : p.accentBlue.opacity(0.80)],
                                                        center: .topLeading,
                                                        startRadius: 0.4,
                                                        endRadius: 8
                                                    )
                                                )
                                                .frame(width: isRoot ? 12.5 : 9.0, height: isRoot ? 12.5 : 9.0)
                                        }
                                    }
                                    if let keycap {
                                        qwertyKeyBadge(keycap, darkSurface: false, palette: p)
                                    }
                                    Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                        .font(.system(size: 11, weight: isRoot || isLastPlayed ? .heavy : .bold))
                                        .foregroundStyle(isLastPlayed ? p.luthier.rootGemDark : Color(hex: 0x261E16))
                                        .padding(.bottom, isPressed ? 9 : 12)
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(
                                    ZStack(alignment: .bottom) {
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color(hex: 0xEAE4DA), Color(hex: 0xFCF9F4), Color(hex: 0xF3ECE1), Color(hex: 0xE2D6C5)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.34), Color.clear, p.brass.opacity(inScale ? 0.08 : 0.02)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                        VStack {
                                            LinearGradient(
                                                colors: [Color.black.opacity(isPressed ? 0.32 : 0.20), Color.clear],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                            .frame(height: 11)
                                            Spacer()
                                        }
                                        UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 0)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.70), Color(hex: 0xC8B9A3), Color(hex: 0xA8967D)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .frame(height: isPressed ? 3.0 : (isLastPlayed ? 5.0 : 8.5))
                                        if isLastPlayed || isPressed {
                                            UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                                .fill(LinearGradient(colors: [p.brass.opacity(isPressed ? 0.44 : 0.30), p.brass.opacity(0.10)], startPoint: .top, endPoint: .bottom))
                                        }
                                    }
                                )
                                .overlay(
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                        .stroke(isLastPlayed || isPressed ? p.brass : (isRoot ? p.luthier.rootGem : Color.black.opacity(0.20)), lineWidth: isLastPlayed || isPressed ? 2.2 : (isRoot ? 2.0 : 0.7))
                                )
                                .scaleEffect(y: isPressed ? 0.985 : 1.0, anchor: .top)
                                .offset(y: isPressed ? 2.8 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // 10 Faceted Obsidian-Glass Semitone Black Keys
                    ForEach(Array(blackKeys.enumerated()), id: \.offset) { idx, bk in
                        let q = state.microOctaveBaseQ + bk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == entity.activeRootOffsetQ
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyId == "12-\(q)"
                        let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (bk.q / 2) : bk.q)

                        Button {
                            ui.pulseKeyPress("12-\(q)")
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 4) {
                                Spacer()
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: true, palette: p)
                                }
                                if inScale {
                                    Circle()
                                        .fill(
                                            RadialGradient(
                                                colors: [Color.white.opacity(0.75), isRoot ? p.luthier.rootGem : p.luthier.sadaf],
                                                center: .topLeading,
                                                startRadius: 0.4,
                                                endRadius: 6
                                            )
                                        )
                                        .frame(width: isRoot ? 10 : 8.2, height: isRoot ? 10 : 8.2)
                                        .shadow(color: (isRoot ? p.luthier.rootGem : p.luthier.sadaf).opacity(0.65), radius: 3.5)
                                        .padding(.bottom, 10)
                                } else {
                                    Spacer().frame(height: 8)
                                }
                            }
                            .frame(width: blackW, height: blackH)
                            .background(
                                ZStack(alignment: .top) {
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                        .fill(LinearGradient(colors: [Color(hex: 0x26222B), p.luthier.ebonyDark, Color(hex: 0x070609)], startPoint: .top, endPoint: .bottom))
                                    UnevenRoundedRectangle(topLeadingRadius: 1.5, bottomLeadingRadius: 5, bottomTrailingRadius: 5, topTrailingRadius: 1.5)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.24), p.luthier.ebonyLight.opacity(0.92), p.luthier.ebony],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .padding(.horizontal, 3.2)
                                        .padding(.top, 2)
                                        .padding(.bottom, isPressed ? 7 : 10)
                                    if isLastPlayed || isPressed {
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                            .fill(p.brass.opacity(isPressed ? 0.42 : 0.30))
                                    }
                                }
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                    .stroke(isLastPlayed || isPressed ? p.brass : (isRoot ? p.luthier.rosetteRing : Color.white.opacity(0.20)), lineWidth: isLastPlayed || isPressed ? 2.0 : (isRoot ? 1.8 : 0.7))
                            )
                            .shadow(color: isLastPlayed || isPressed ? p.brass.opacity(0.55) : .black.opacity(0.56), radius: isPressed ? 2.5 : 6, x: isPressed ? 0.6 : 1.5, y: isPressed ? 2.0 : 5.2)
                            .scaleEffect(y: isPressed ? 0.975 : 1.0, anchor: .top)
                        }
                        .buttonStyle(.plain)
                        .offset(x: bk.pos * keyW, y: isPressed ? 2.4 : 0)
                    }
                }
            }

            HStack(spacing: 12) {
                Text("TECLADO 12-TET CLÁSSICO · 100¢ / SEMITOM (2 OITAVAS)")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.brass.opacity(0.88))
                Text(state.qwertyPlayEnabled ? "QWERTY: Brancas A–L, ;/' · Pretas W, E, T, Y, U, O, P · Oitava Z / X" : "Ative QWERTY acima para tocar pelo teclado do computador")
                    .font(.system(size: 8.5, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.top, 4)
        }
    }

    /// Teclado Isomórfico Microtonal (grade Wicki-Hayden 24-TET: +2q/+1q horizontal, +10q vertical)
    func isomorphicWickiHaydenKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rows = 5
        let cols = 12
        return VStack(spacing: 5) {
            ForEach((0..<rows).reversed(), id: \.self) { row in
                let stagger: CGFloat = (row % 2 == 1) ? 18 : 0
                HStack(spacing: 5) {
                    ForEach(0..<cols, id: \.self) { col in
                        let stepOffset = (row * 10) + (col * 2) + (row % 2 == 1 ? 1 : 0)
                        let q = state.microOctaveBaseQ + stepOffset
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == entity.activeRootOffsetQ
                        let isMicro = rel % 2 != 0
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let keyId = "iso-\(row)-\(col)"
                        let isPressed = ui.pressedKeyId == keyId
                        let keycap = state.qwertyPlayEnabled ? qwertyLabelForIso(row: row, col: col) : nil

                        Button {
                            ui.pulseKeyPress(keyId)
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 1.5) {
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: isRoot || isMicro || !p.isLight, palette: p)
                                }
                                Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                    .font(.system(size: 10.5, weight: isRoot || inScale || isLastPlayed ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(isRoot || isMicro ? Color(hex: 0xFFFDF8) : (inScale ? p.ink : p.muted.opacity(0.65)))
                                Text(isMicro ? "½" : "\(rel * 50)¢")
                                    .font(.system(size: 7.5, design: .monospaced))
                                    .foregroundStyle(isRoot || isMicro ? Color(hex: 0xFFFDF8).opacity(0.84) : p.muted.opacity(0.68))
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(
                                            isPressed ? p.brass
                                            : (isRoot ? p.luthier.rootGem
                                               : (inScale && isMicro ? p.luthier.microGem
                                                  : (inScale ? p.accentBlue.opacity(p.isLight ? 0.22 : 0.28)
                                                     : p.panel.opacity(p.isLight ? 0.55 : 0.34))))
                                        )
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(isRoot || inScale ? 0.16 : 0.05), Color.clear],
                                                startPoint: .top,
                                                endPoint: .center
                                            )
                                        )
                                    if isLastPlayed && !isPressed {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(p.brass.opacity(0.28))
                                    }
                                }
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        isLastPlayed || isPressed ? p.brass : (isRoot ? p.brass : (inScale ? (isMicro ? p.luthier.sadaf : p.accentBlue.opacity(0.65)) : p.line.opacity(0.32))),
                                        lineWidth: isLastPlayed || isPressed ? 2.1 : (isRoot ? 1.8 : (inScale ? 1.1 : 0.6))
                                    )
                            )
                            .shadow(color: isLastPlayed || isPressed ? p.brass.opacity(0.42) : Color.clear, radius: 8)
                            .scaleEffect(isPressed ? 0.95 : 1.0)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.leading, stagger)
                .padding(.trailing, 18 - stagger)
            }

            HStack(spacing: 12) {
                Text("GRADE ISOMÓRFICA WICKI-HAYDEN 24-TET")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass.opacity(0.85))
                Text(state.qwertyPlayEnabled ? "QWERTY: A–; (Linha 1) · Q–P (Linha 2) · 1–0 (Linha 3) · Z/X Oitava" : "→ +2q (Semitom) · ↗ +1q (¼ Tom) · ↑ +10q (4ª Justa)")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(p.muted)
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
    }

    /// Fase 4D: Teclado 24-TET em Matéria dos Sonhos (seda-alabastro translúcida, obsidiana lapidada, cristais ½-tom e depressão física por mola)
    func sculpturalMicrotonalKeyboard(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let rmsEnergy = min(1.0, Double(state.dspRmsLevel) * 2.2)
        return VStack(spacing: 0) {
            // Liquid-Obsidian & Spun-Brass Dream Keybed Rail with Luminous Harmonic Filament
            ZStack(alignment: .bottom) {
                UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [p.luthier.ebonyLight, p.luthier.ebony, p.luthier.ebonyDark],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(alignment: .top) {
                        LinearGradient(
                            colors: [p.brass.opacity(0.25), p.luthier.sadaf.opacity(0.80), p.brass.opacity(0.65), p.accentBlue.opacity(0.35)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(height: 1.3)
                    }
                // Luminous crimson-gold energy filament reacting to audio RMS
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [p.luthier.rootGemDark, p.luthier.rootGem, p.brass.opacity(0.85), p.luthier.rootGemDark],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 3.0)
                    .shadow(color: p.brass.opacity(0.35 + rmsEnergy * 0.45), radius: 5, y: 1)
            }
            .frame(height: 13)

            GeometryReader { geo in
                let w = max(360, geo.size.width)
                let h = max(120, geo.size.height)
                let whiteCount = CGFloat(whiteOffsets.count)
                let keyW = w / whiteCount
                let blackW = keyW * 0.56
                let blackH = h * 0.58
                let microW = keyW * 0.34
                let microH = h * 0.36

                ZStack(alignment: .topLeading) {
                    // Translucent Alabaster-Silk Natural Keys with spring depression & celestial degree orbs
                    HStack(spacing: 2) {
                        ForEach(Array(whiteOffsets.enumerated()), id: \.offset) { idx, off in
                            let q = state.microOctaveBaseQ + off
                            let rel = ((q - state.rootQ) % 24 + 24) % 24
                            let inScale = entity.contains(quarterToneFromRoot: rel)
                            let isRoot = rel == entity.activeRootOffsetQ
                            let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                            let isPressed = ui.pressedKeyId == "24-\(q)"
                            let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (off / 2) : off)

                            Button {
                                ui.pulseKeyPress("24-\(q)")
                                state.playNote(quarterTone: q)
                            } label: {
                                VStack(spacing: 3.5) {
                                    Spacer()
                                    if inScale {
                                        ZStack {
                                            Circle()
                                                .fill((isRoot ? p.luthier.rootGem : p.accentBlue).opacity(isLastPlayed ? 0.42 : 0.24))
                                                .frame(width: isRoot ? 19 : 14, height: isRoot ? 19 : 14)
                                            Circle()
                                                .fill(
                                                    RadialGradient(
                                                        colors: [Color.white.opacity(0.75), isRoot ? p.luthier.rootGem : p.accentBlue, isRoot ? p.luthier.rootGemDark : p.accentBlue.opacity(0.80)],
                                                        center: .topLeading,
                                                        startRadius: 0.4,
                                                        endRadius: 8
                                                    )
                                                )
                                                .frame(width: isRoot ? 12 : 8.5, height: isRoot ? 12 : 8.5)
                                        }
                                    }
                                    if let keycap {
                                        qwertyKeyBadge(keycap, darkSurface: false, palette: p)
                                    }
                                    Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                        .font(.system(size: 10.5, weight: isRoot || isLastPlayed ? .heavy : .bold))
                                        .foregroundStyle(isLastPlayed ? p.luthier.rootGemDark : Color(hex: 0x261E16))
                                        .padding(.bottom, isPressed ? 9 : 12)
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(
                                    ZStack(alignment: .bottom) {
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color(hex: 0xEAE4DA), Color(hex: 0xFCF9F4), Color(hex: 0xF3ECE1), Color(hex: 0xE2D6C5)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                        // Subtle opalescent silk sheen across key face
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.32), Color.clear, p.brass.opacity(inScale ? 0.08 : 0.02)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                        // Top cast shadow under the luminous rail
                                        VStack {
                                            LinearGradient(
                                                colors: [Color.black.opacity(isPressed ? 0.32 : 0.22), Color.clear],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                            .frame(height: 11)
                                            Spacer()
                                        }
                                        // Sculpted alabaster-glass front lip bevel (compresses on press)
                                        UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 0)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color.white.opacity(0.68), Color(hex: 0xC8B9A3), Color(hex: 0xA8967D)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                            .frame(height: isPressed ? 3.0 : (isLastPlayed ? 5.0 : 8.0))
                                        if isLastPlayed || isPressed {
                                            UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                                .fill(LinearGradient(colors: [p.brass.opacity(isPressed ? 0.44 : 0.30), p.brass.opacity(0.10)], startPoint: .top, endPoint: .bottom))
                                        }
                                    }
                                )
                                .overlay(
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 2)
                                        .stroke(isLastPlayed || isPressed ? p.brass : (isRoot ? p.luthier.rootGem : Color.black.opacity(0.20)), lineWidth: isLastPlayed || isPressed ? 2.2 : (isRoot ? 2.0 : 0.7))
                                )
                                .scaleEffect(y: isPressed ? 0.985 : 1.0, anchor: .top)
                                .offset(y: isPressed ? 2.8 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Faceted Obsidian-Glass Black Keys with opalescent top plane & physical spring depression
                    ForEach(Array(blackKeys.enumerated()), id: \.offset) { idx, bk in
                        let q = state.microOctaveBaseQ + bk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isRoot = rel == entity.activeRootOffsetQ
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyId == "24-\(q)"
                        let keycap = qwertyBadgeLabel(forStep: ui.keyboardLayout == .piano12 ? (bk.q / 2) : bk.q)

                        Button {
                            ui.pulseKeyPress("24-\(q)")
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 3) {
                                Spacer()
                                if let keycap {
                                    qwertyKeyBadge(keycap, darkSurface: true, palette: p)
                                }
                                if inScale {
                                    Circle()
                                        .fill(
                                            RadialGradient(
                                                colors: [Color.white.opacity(0.75), isRoot ? p.luthier.rootGem : p.luthier.sadaf],
                                                center: .topLeading,
                                                startRadius: 0.4,
                                                endRadius: 6
                                            )
                                        )
                                        .frame(width: isRoot ? 9.5 : 7.8, height: isRoot ? 9.5 : 7.8)
                                        .shadow(color: (isRoot ? p.luthier.rootGem : p.luthier.sadaf).opacity(0.65), radius: 3.5)
                                        .padding(.bottom, 8)
                                } else {
                                    Spacer().frame(height: 6)
                                }
                            }
                            .frame(width: blackW, height: blackH)
                            .background(
                                ZStack(alignment: .top) {
                                    // Outer obsidian-glass body
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                        .fill(LinearGradient(colors: [Color(hex: 0x26222B), p.luthier.ebonyDark, Color(hex: 0x070609)], startPoint: .top, endPoint: .bottom))
                                    // Inner carved opalescent prism facet
                                    UnevenRoundedRectangle(topLeadingRadius: 1.5, bottomLeadingRadius: 5, bottomTrailingRadius: 5, topTrailingRadius: 1.5)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.22), p.luthier.ebonyLight.opacity(0.92), p.luthier.ebony],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .padding(.horizontal, 3.2)
                                        .padding(.top, 2)
                                        .padding(.bottom, isPressed ? 7 : 10)
                                    if isLastPlayed || isPressed {
                                        UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                            .fill(p.brass.opacity(isPressed ? 0.42 : 0.30))
                                    }
                                }
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7, bottomTrailingRadius: 7, topTrailingRadius: 2)
                                    .stroke(isLastPlayed || isPressed ? p.brass : (isRoot ? p.luthier.rosetteRing : Color.white.opacity(0.20)), lineWidth: isLastPlayed || isPressed ? 2.0 : (isRoot ? 1.8 : 0.7))
                            )
                            .shadow(color: isLastPlayed || isPressed ? p.brass.opacity(0.55) : .black.opacity(0.56), radius: isPressed ? 2.5 : 6, x: isPressed ? 0.6 : 1.5, y: isPressed ? 2.0 : 5.2)
                            .scaleEffect(y: isPressed ? 0.975 : 1.0, anchor: .top)
                        }
                        .buttonStyle(.plain)
                        .offset(x: bk.pos * keyW, y: isPressed ? 2.4 : 0)
                    }

                    // Luminous Opalescent Crystal Quarter-Tone (½) Keys with internal caustic glow
                    ForEach(Array(quarterKeys.enumerated()), id: \.offset) { idx, mk in
                        let q = state.microOctaveBaseQ + mk.q
                        let rel = ((q - state.rootQ) % 24 + 24) % 24
                        let inScale = entity.contains(quarterToneFromRoot: rel)
                        let isLastPlayed = state.lastPlayedHz > 0 && MicrotonalTheory.noteLabel(forQuarterTone: q) == state.lastPlayedLabel
                        let isPressed = ui.pressedKeyId == "24-\(q)"
                        let keycap = qwertyBadgeLabel(forStep: mk.q)

                        Button {
                            ui.pulseKeyPress("24-\(q)")
                            state.playNote(quarterTone: q)
                        } label: {
                            VStack(spacing: 1) {
                                if let keycap {
                                    Text(keycap)
                                        .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color(hex: 0xFFFDF8).opacity(0.85))
                                        .padding(.top, 3)
                                }
                                Spacer()
                                Text("½")
                                    .font(.system(size: 8.5, weight: .heavy))
                                    .foregroundStyle(Color(hex: 0xFFFDF8))
                                    .padding(.bottom, 4)
                            }
                            .frame(width: microW, height: microH)
                            .background(
                                ZStack(alignment: .top) {
                                    UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 2)
                                        .fill(
                                            LinearGradient(
                                                colors: isLastPlayed || isPressed
                                                    ? [Color(hex: 0xFFF6D6), p.brass, p.brass.opacity(0.82)]
                                                    : (inScale
                                                        ? [p.luthier.microGem, p.luthier.microGemDark]
                                                        : [p.luthier.ebonyLight.opacity(0.90), p.luthier.ebonyDark.opacity(0.95)]),
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                    // Top crystal refraction facet
                                    UnevenRoundedRectangle(topLeadingRadius: 1.5, bottomLeadingRadius: 4, bottomTrailingRadius: 4, topTrailingRadius: 1.5)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.white.opacity(inScale || isLastPlayed || isPressed ? 0.44 : 0.16), Color.clear],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .padding(.horizontal, 2)
                                        .padding(.top, 1.5)
                                        .padding(.bottom, isPressed ? 7 : 10)
                                }
                            )
                            .overlay(
                                UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: 2)
                                    .stroke(isLastPlayed || isPressed ? Color(hex: 0xFFFDF8) : (inScale ? p.luthier.sadaf : p.micro.opacity(0.48)), lineWidth: isLastPlayed || isPressed ? 1.7 : (inScale ? 1.25 : 0.7))
                            )
                            .shadow(color: isLastPlayed || isPressed ? p.brass.opacity(0.65) : (inScale ? p.luthier.microGem.opacity(0.35) : .black.opacity(0.42)), radius: isPressed ? 2.0 : 4.2, x: 0.8, y: isPressed ? 1.2 : 2.8)
                            .scaleEffect(y: isPressed ? 0.96 : 1.0, anchor: .top)
                        }
                        .buttonStyle(.plain)
                        .offset(x: mk.pos * keyW, y: isPressed ? 2.2 : 0)
                    }
                }
            }
        }
    }

}
