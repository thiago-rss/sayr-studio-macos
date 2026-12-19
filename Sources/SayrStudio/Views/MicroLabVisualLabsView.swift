import SwiftUI
import AppKit
import UniformTypeIdentifiers

extension MicroLabPortalView {
    // MARK: - Visual Lab 0: Open-Air Polar 360° + Active Entity Degrees

    func polarStructureLabView(height: CGFloat, palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        HStack(alignment: .center, spacing: 22) {
            polarDiagramView(size: max(124, min(height, 166)), palette: p, entity: entity)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text("\(entity.mode.label.uppercased()) · \(entity.title.uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(p.brass)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("\(state.temperament.name) · A4 \(Int(state.a4Hz))Hz · \(state.customEdoDivisions)-EDO")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                }

                Text(entity.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(p.ink)
                    .lineLimit(2)

                if entity.mode == .free {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("ATALHOS RÁPIDOS DE ESCALA")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(p.muted)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach([
                                    ("Maqam Rast", "rast"),
                                    ("Maqam Bayati", "bayati"),
                                    ("Maqam Hijaz", "hijaz"),
                                    ("Maqam Saba", "saba")
                                ], id: \.1) { item in
                                    Button {
                                        if state.allMaqamat.contains(where: { $0.id == item.1 }) {
                                            state.entityMode = .maqam
                                            state.maqamId = item.1
                                            state.syncDrone()
                                        }
                                    } label: {
                                        Text(item.0)
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Capsule().fill(p.brass.opacity(0.14)))
                                            .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.85))
                                            .foregroundStyle(p.ink)
                                    }
                                    .buttonStyle(.plain)
                                }
                                Button {
                                    if let major = MicrotonalTheory.scalesCatalog.first(where: { $0.id == "scale_major" || $0.id == "major" || $0.name.lowercased().contains("maior") }) {
                                        state.entityMode = .scale
                                        state.selectedScaleId = major.id
                                        state.syncDrone()
                                    }
                                } label: {
                                    Text("Escala Maior")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(p.panel.opacity(0.60)))
                                        .overlay(Capsule().stroke(p.line.opacity(0.50), lineWidth: 0.85))
                                        .foregroundStyle(p.ink)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(entity.steps24, id: \.self) { step in
                                let q = state.microOctaveBaseQ + state.rootQ + step
                                let isRoot = step == entity.activeRootOffsetQ
                                let isMicro = step % 2 != 0
                                let adjCents = Double(step * 50) + state.temperament.centsOffset(forRelativeQ: step)
                                Button {
                                    state.playNote(quarterTone: q)
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(MicrotonalTheory.pitchClassLabel(forQuarterTone: q))
                                            .font(.system(size: 12, weight: .bold))
                                        Text(String(format: "%.0f¢", adjCents))
                                            .font(.system(size: 9, design: .monospaced))
                                    }
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(isRoot ? p.luthier.rootGem : (isMicro ? p.luthier.microGem : p.panel.opacity(0.62))))
                                    .overlay(Capsule().stroke(isRoot ? p.brass : (isMicro ? p.micro : p.line.opacity(0.55)), lineWidth: 0.9))
                                    .foregroundStyle((isRoot || isMicro) ? Color(hex: 0xFFFDF8) : p.ink)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if entity.mode == .cadence, let cad = entity.cadence {
                    HStack(spacing: 6) {
                        ForEach(Array(cad.steps.enumerated()), id: \.offset) { idx, step in
                            let active = state.activeCadenceStepIndex == idx
                            Button {
                                state.selectCadenceStep(idx, play: true)
                            } label: {
                                Text(step.roman)
                                    .font(.system(size: 10.5, weight: .bold, design: .serif))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(active ? p.brass : p.panel.opacity(0.55)))
                                    .overlay(Capsule().stroke(active ? p.brass : p.line.opacity(0.45), lineWidth: 0.8))
                                    .foregroundStyle(active ? p.ground : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                        Button {
                            state.playActiveCadence()
                        } label: {
                            Label("Progressão", systemImage: "play.fill")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(p.brass.opacity(0.18)))
                                .foregroundStyle(p.brass)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxWidth: 560, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, 12)
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            guard let provider = providers.first else { return false }
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                var droppedURL: URL?
                if let data = item as? Data {
                    droppedURL = URL(dataRepresentation: data, relativeTo: nil)
                } else if let url = item as? URL {
                    droppedURL = url
                }
                if let url = droppedURL {
                    DispatchQueue.main.async {
                        state.importDroppedTuningFile(url: url)
                    }
                }
            }
            return true
        }
    }

    // MARK: - Visual Lab 1: Interactive Harmonic Series (1–16) (Web Parity)

    func harmonicSeriesLabView(palette p: SayrPalette) -> some View {
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let f0 = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), rootQ: state.rootQ, temperament: state.temperament, a4Hz: state.a4Hz)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SÉRIE HARMÔNICA PURA (1–16) · FUNDAMENTAL \(MicrotonalTheory.noteLabel(forQuarterTone: baseQ)) (\(String(format: "%.1f Hz", f0)))")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)
                Spacer()
                Text("Clique em qualquer parcial para ouvir a razão pura vs. 12-TET")
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
            }

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(1...16, id: \.self) { n in
                    let freq = f0 * Double(n)
                    let exactSemis = 12.0 * log2(Double(n))
                    let devCents = (exactSemis - round(exactSemis)) * 100.0
                    let isMicroPartial = abs(devCents) >= 18.0
                    let isSelected = ui.activeHarmonic == n
                    let barFrac = max(0.24, 1.0 - (Double(n - 1) / 18.0) * 0.72)

                    Button {
                        ui.activeHarmonic = n
                        state.audio.playPluck(frequencyHz: freq, velocity: 0.86)
                        state.lastPlayedLabel = "H\(n) (\(n):1)"
                        state.lastPlayedHz = freq
                    } label: {
                        VStack(spacing: 3) {
                            Text(String(format: "%+.0f¢", devCents))
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .foregroundStyle(isMicroPartial ? p.micro : p.muted)

                            RoundedRectangle(cornerRadius: 5)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            isSelected ? p.brass : (isMicroPartial ? p.luthier.microGem : p.accentBlue),
                                            (isSelected ? p.brass : (isMicroPartial ? p.luthier.microGemDark : p.accentBlue)).opacity(0.45)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(isSelected ? p.ink : Color.clear, lineWidth: 1.2)
                                )
                                .frame(height: max(22, 86 * barFrac))

                            Text("\(n)")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(isSelected ? p.brass : p.ink)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Visual Lab 2: Temperament A/B Comparator

    func temperamentComparatorView(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let targetStep = entity.steps24.first { $0 % 2 != 0 } ?? (entity.steps24.count > 2 ? entity.steps24[2] : 7)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("COMPARADOR A/B DE TEMPERAMENTO · DÍADE TÔNICA + GRAU CARACTERÍSTICO")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(p.brass)
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TemperamentProfile.allCases) { prof in
                        let active = state.temperament == prof
                        let offset = prof.centsOffset(forRelativeQ: targetStep)
                        Button {
                            state.selectTemperament(prof)
                            state.playNote(quarterTone: baseQ, velocity: 0.78, recordToMotif: false)
                            state.playNote(quarterTone: baseQ + targetStep, velocity: 0.88, recordToMotif: false)
                        } label: {
                            VStack(alignment: .leading, spacing: 3.5) {
                                Text(prof.name)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(active ? p.ground : p.ink)
                                    .lineLimit(1)
                                Text(String(format: "Desvio: %+.1f¢", offset))
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(active ? p.ground.opacity(0.85) : p.micro)
                                if let wolf = prof.wolfInterval {
                                    Text("Lobo: \(wolf)")
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(active ? p.ground.opacity(0.90) : p.statusDanger)
                                        .lineLimit(1)
                                } else {
                                    Text("Sem Quinta do Lobo")
                                        .font(.system(size: 8.5))
                                        .foregroundStyle(active ? p.ground.opacity(0.75) : p.muted)
                                }
                            }
                            .padding(10)
                            .frame(width: 152, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(active ? p.brass : p.panel.opacity(0.55)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? p.brass : p.line.opacity(0.45), lineWidth: 0.9))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Visual Lab 3: Interactive Visual Temperament Curve Editor (v20.0) — Cents, Holdrian Komas & Beat Hz

    func temperamentCurveEditorView(palette p: SayrPalette, entity: ActiveEntitySnapshot) -> some View {
        let baseQ = state.microOctaveBaseQ + state.rootQ
        let rootHz = MicrotonalTheory.frequencyHz(forQuarterTone: Double(baseQ), a4Hz: state.a4Hz)
        let degreeCount = min(7, max(state.customCentsTable.count, entity.steps24.count))

        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text("CURVA DE ENTONAÇÃO · CENTS / KOMAS HOLDRIANOS (¢/22.64) / BATIMENTOS HZ")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(p.micro)
                Spacer()
                Button(ui.curveCompare24TET ? "A/B: 24-TET" : "A/B: Curva Custom") {
                    ui.curveCompare24TET.toggle()
                }
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(ui.curveCompare24TET ? p.accentBlue.opacity(0.22) : p.micro.opacity(0.22)))
                .foregroundStyle(ui.curveCompare24TET ? p.accentBlue : p.micro)
                .buttonStyle(.plain)

                ForEach([("Al-Farabi", "al_farabi"), ("Safi", "safi_al_din"), ("53-TET", "istanbul53"), ("Just 5-L", "just5")], id: \.1) { preset in
                    Button(preset.0) {
                        state.applyHistoricalTemperamentPreset(preset.1)
                        state.useCustomCentsMode = true
                        ui.curveCompare24TET = false
                    }
                    .font(.system(size: 8.5, weight: .semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                    .foregroundStyle(p.ink)
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 7) {
                ForEach(0..<degreeCount, id: \.self) { idx in
                    let stepQ = idx < entity.steps24.count ? entity.steps24[idx] : idx * 4
                    let ref24Cents = Double(stepQ * 50)
                    let currentCents = idx < state.customCentsTable.count ? state.customCentsTable[idx] : ref24Cents
                    let deltaCents = currentCents - ref24Cents
                    let komas = deltaCents / 22.6415
                    let hzRef = rootHz * pow(2.0, ref24Cents / 1200.0)
                    let hzCur = rootHz * pow(2.0, currentCents / 1200.0)
                    let beatHz = abs(hzCur - hzRef)
                    let activeCents = ui.curveCompare24TET ? ref24Cents : currentCents

                    VStack(spacing: 3) {
                        Button {
                            state.audio.playPluck(frequencyHz: rootHz, velocity: 0.62)
                            state.playCustomCents(activeCents)
                        } label: {
                            Text("G\(idx + 1) · \(MicrotonalTheory.pitchClassLabel(forQuarterTone: baseQ + stepQ))")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(abs(deltaCents) > 1.5 ? p.micro.opacity(0.22) : p.brass.opacity(0.18)))
                                .foregroundStyle(abs(deltaCents) > 1.5 ? p.micro : p.brass)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Ouvir grau \(idx + 1) com \(Int(round(activeCents))) cents")

                        Slider(
                            value: Binding(
                                get: { idx < state.customCentsTable.count ? (state.customCentsTable[idx] - ref24Cents) : 0.0 },
                                set: { newDelta in
                                    if state.customCentsTable.count <= idx {
                                        state.customCentsTable = (0..<degreeCount).map { i in
                                            Double((i < entity.steps24.count ? entity.steps24[i] : i * 4) * 50)
                                        }
                                    }
                                    state.customCentsTable[idx] = max(0, min(1200, ref24Cents + newDelta))
                                    state.useCustomCentsMode = true
                                }
                            ),
                            in: -55...55
                        )
                        .tint(p.micro)

                        Text(String(format: "%.0f¢ (%+.0f¢)", currentCents, deltaCents))
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.ink)
                        Text(String(format: "%+.1fK · %.1fHz", komas, beatHz))
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundStyle(p.muted)
                    }
                    .padding(6)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(abs(deltaCents) > 1.5 ? p.micro.opacity(0.45) : p.ink.opacity(0.08), lineWidth: 0.8))
                }
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Visual Lab 4: Web MicroLab Pedagogical & Theoretical Database (Ouvir & Ver · Currículo · Glossário · Bibliografia)

    func webDatabaseLabView(palette p: SayrPalette) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                ForEach([
                    (0, "Ouvir & Ver (\(MicroLabWebDatabase.listenSeeLessons.count))"),
                    (1, "Currículo (\(MicroLabWebDatabase.curriculumChapters.count) Cap.)"),
                    (2, "Glossário (\(MicroLabWebDatabase.glossaryTerms.count))"),
                    (3, "Bibliografia (\(MicroLabWebDatabase.bibliographyEntries.count))")
                ], id: \.0) { item in
                    let active = ui.theorySubTab == item.0
                    Button(item.1) {
                        ui.theorySubTab = item.0
                    }
                    .font(.system(size: 9.5, weight: active ? .bold : .medium))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(active ? p.brass.opacity(0.24) : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                    .overlay(Capsule().stroke(active ? p.brass.opacity(0.65) : p.line.opacity(0.35), lineWidth: 0.8))
                    .foregroundStyle(active ? p.brass : p.ink)
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("Base Teórica Completa · MicroLab Web → macOS")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.muted)
            }

            if ui.theorySubTab == 0 {
                // 10 Interactive "Ouvir & Ver" Lessons
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MicroLabWebDatabase.listenSeeLessons) { lesson in
                            Button {
                                applyListenSeeWithLayout(lesson)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(lesson.badge)
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(p.brass.opacity(0.20)))
                                            .foregroundStyle(p.brass)
                                        Spacer()
                                        Image(systemName: "play.circle.fill")
                                            .font(.system(size: 12))
                                            .foregroundStyle(p.brass)
                                    }
                                    Text(lesson.title)
                                        .font(.system(size: 11, weight: .bold, design: .serif))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(2)
                                    Text(lesson.summary)
                                        .font(.system(size: 9.2))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(3)
                                    Spacer(minLength: 0)
                                }
                                .padding(9)
                                .frame(width: 214, height: 118, alignment: .topLeading)
                                .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.65 : 0.45)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.brass.opacity(0.28), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else if ui.theorySubTab == 1 {
                // 5 Chapters / 15 Curriculum Lessons
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 9) {
                        ForEach(MicroLabWebDatabase.curriculumChapters) { ch in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("CAP. \(ch.romanNumeral) · \(ch.title.uppercased())")
                                    .font(.system(size: 8.2, weight: .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(p.brass)
                                    .lineLimit(1)
                                ForEach(ch.lessons) { les in
                                    Button {
                                        applyCurriculumLesson(les)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "play.fill")
                                                .font(.system(size: 7.5))
                                                .foregroundStyle(p.micro)
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(les.title)
                                                    .font(.system(size: 9.8, weight: .semibold))
                                                    .foregroundStyle(p.ink)
                                                    .lineLimit(1)
                                                Text(les.summary)
                                                    .font(.system(size: 8.3))
                                                    .foregroundStyle(p.muted)
                                                    .lineLimit(1)
                                            }
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 4)
                                        .background(RoundedRectangle(cornerRadius: 7).fill(p.ink.opacity(p.isLight ? 0.04 : 0.07)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(8)
                            .frame(width: 256, height: 118, alignment: .topLeading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.62 : 0.42)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.line.opacity(0.40), lineWidth: 0.8))
                        }
                    }
                }
            } else if ui.theorySubTab == 2 {
                // 16 Glossary Terms
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MicroLabWebDatabase.glossaryTerms) { item in
                            Button {
                                if let raw = item.temperamentRaw, let prof = TemperamentProfile(rawValue: raw) {
                                    state.selectTemperament(prof)
                                    let q = state.microOctaveBaseQ + (item.rootPc ?? 0) * 2
                                    state.playNote(quarterTone: q, velocity: 0.84, recordToMotif: false)
                                } else {
                                    state.whisper("\(item.term): \(item.definition)")
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.category.uppercased())
                                        .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.micro)
                                    Text(item.term)
                                        .font(.system(size: 11, weight: .bold, design: .serif))
                                        .foregroundStyle(p.ink)
                                        .lineLimit(1)
                                    Text(item.definition)
                                        .font(.system(size: 9.2))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(4)
                                    Spacer(minLength: 0)
                                }
                                .padding(9)
                                .frame(width: 210, height: 118, alignment: .topLeading)
                                .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.65 : 0.45)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.micro.opacity(0.28), lineWidth: 0.85))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else {
                // 39 Academic Bibliography Entries
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MicroLabWebDatabase.bibliographyEntries) { entry in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(entry.domainLabel.uppercased())
                                    .font(.system(size: 7.5, weight: .bold))
                                    .foregroundStyle(p.accentBlue)
                                    .lineLimit(1)
                                Text(entry.title)
                                    .font(.system(size: 10.5, weight: .bold, design: .serif))
                                    .foregroundStyle(p.ink)
                                    .lineLimit(2)
                                Text("\(entry.authors) (\(entry.year)) · \(entry.publisher)")
                                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(p.brass)
                                    .lineLimit(1)
                                Text(entry.note)
                                    .font(.system(size: 8.8))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(3)
                                Spacer(minLength: 0)
                            }
                            .padding(9)
                            .frame(width: 248, height: 118, alignment: .topLeading)
                            .background(RoundedRectangle(cornerRadius: 12).fill(p.panel.opacity(p.isLight ? 0.65 : 0.45)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.accentBlue.opacity(0.28), lineWidth: 0.85))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 8)
    }

    func applyListenSeeWithLayout(_ lesson: MicroLabListenSeeLesson) {
        withAnimation(.easeInOut(duration: 0.16)) {
            if lesson.edo == 53 {
                ui.keyboardLayout = .keyboard53
            } else if lesson.edo == 32 {
                ui.keyboardLayout = .keyboard32
            } else if lesson.visualModel == "isomorphic" {
                ui.keyboardLayout = .isomorphic
            } else if lesson.visualModel == "piano12" {
                ui.keyboardLayout = .piano12
            } else {
                ui.keyboardLayout = .piano24
            }
        }
        state.applyMicroLabListenSeeLesson(lesson)
    }

    func applyCurriculumLesson(_ lesson: MicroLabCurriculumLesson) {
        if let prof = TemperamentProfile(rawValue: lesson.temperamentRaw) {
            state.selectTemperament(prof)
        }
        state.rootQ = (lesson.rootPc * 2) % 24
        if let sid = lesson.scaleId {
            if sid.hasPrefix("maqam_") {
                let mid = String(sid.dropFirst("maqam_".count))
                if state.allMaqamat.contains(where: { $0.id == mid }) {
                    state.entityMode = .maqam
                    state.maqamId = mid
                }
            } else if let match = MicrotonalTheory.scalesCatalog.first(where: { $0.id == sid || $0.id == "scale_\(sid)" }) {
                state.entityMode = .scale
                state.selectedScaleId = match.id
            }
        }
        withAnimation(.easeInOut(duration: 0.16)) {
            if lesson.temperamentRaw == "edo32" {
                ui.keyboardLayout = .keyboard32
            } else if lesson.temperamentRaw == "istanbul53" {
                ui.keyboardLayout = .keyboard53
            } else if lesson.id == "cur_31edo" {
                ui.keyboardLayout = .isomorphic
            }
        }
        state.syncDrone()
        for (i, midi) in lesson.demoMidis.enumerated() {
            let delay = Double(i) * 0.22
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                let q = (midi - 60) * 2 + 120
                state.playNote(quarterTone: q, velocity: i == 0 ? 0.88 : 0.78, recordToMotif: false)
            }
        }
        state.whisper("Currículo: \(lesson.title)")
    }

    // MARK: - 4 Floating Popovers (5-Entity Parity, Contemporary Portuguese)

    @ViewBuilder
    func microPopoverContent(index: Int, palette p: SayrPalette) -> some View {
        switch index {
        case 0: // Sistema & EDO
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], alignment: .leading, spacing: 10) {
                    SayrPopoverField("Perfil de Temperamento", palette: p) {
                        Picker("Temperamento", selection: Binding(
                            get: { state.temperament },
                            set: { state.selectTemperament($0) }
                        )) {
                            ForEach(TemperamentProfile.allCases) { prof in
                                Text(prof.name).tag(prof)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    SayrPopoverField("Divisão de Oitava (EDO)", palette: p) {
                        Picker("EDO", selection: Binding(
                            get: { state.customEdoDivisions },
                            set: { newEdo in
                                state.applyEdoPreset(newEdo)
                                if newEdo == 12 {
                                    ui.keyboardLayout = .piano12
                                } else if newEdo == 32 {
                                    ui.keyboardLayout = .keyboard32
                                } else if newEdo == 53 {
                                    ui.keyboardLayout = .keyboard53
                                } else if newEdo == 24 {
                                    if ui.keyboardLayout == .piano12 || ui.keyboardLayout == .keyboard32 || ui.keyboardLayout == .keyboard53 || ui.keyboardLayout == .dynamicEDO {
                                        ui.keyboardLayout = .piano24
                                    }
                                } else {
                                    ui.keyboardLayout = .dynamicEDO
                                }
                            }
                        )) {
                            Text("12-TET (Clássico)").tag(12)
                            Text("19-EDO").tag(19)
                            Text("24-TET (Padrão)").tag(24)
                            Text("31-EDO").tag(31)
                            Text("32-TET (37.5¢)").tag(32)
                            Text("53-TET (Holdriano)").tag(53)
                        }
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                Divider().overlay(p.line.opacity(0.45))

                VStack(alignment: .leading, spacing: 8) {
                    Toggle("Editor de Cents ao Vivo", isOn: $state.useCustomCentsMode)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    Toggle("MIDI MPE (±48st)", isOn: Binding(
                        get: { state.midiMpeEnabled },
                        set: {
                            state.midiMpeEnabled = $0
                            state.midi.mpeEnabled = $0
                            state.whisper($0 ? "MIDI MPE ativo (±48st + Aftertouch + CC74)" : "MIDI padrão (±2st)")
                        }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    Toggle("MIDI Out Virtual (14-bit)", isOn: Binding(
                        get: { state.midiVirtualOutEnabled },
                        set: {
                            state.midiVirtualOutEnabled = $0
                            state.midi.virtualOutEnabled = $0
                            state.whisper($0 ? "Porta 'Sayr Studio Virtual Out' ativa para DAWs" : "MIDI Out Virtual desativado")
                        }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }
            }
        case 1: // Catálogo de Entidades (5 modos) & Tônica
            SayrEntityCatalogBrowser(
                state: state,
                showModulation: false,
                showRootControls: true,
                onSelect: { capsule.close() }
            )
        case 2: // Teclado, Oitava, QWERTY & Scala (.scl / .kbm / .tun)
            VStack(alignment: .leading, spacing: 12) {
                // 1. Modelo de Teclado em grade 3x2 limpa
                SayrPopoverField("Modelo de Teclado", palette: p) {
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 6),
                        GridItem(.flexible(), spacing: 6),
                        GridItem(.flexible(), spacing: 6)
                    ], spacing: 6) {
                        ForEach(MicroKeyboardLayout.allCases) { mode in
                            let active = ui.keyboardLayout == mode
                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    ui.keyboardLayout = mode
                                    if mode == .piano12 {
                                        state.customEdoDivisions = 12
                                    } else if mode == .keyboard32 {
                                        state.customEdoDivisions = 32
                                    } else if mode == .keyboard53 {
                                        state.customEdoDivisions = 53
                                    } else if mode == .dynamicEDO {
                                        if state.customEdoDivisions < 5 { state.customEdoDivisions = 19 }
                                    } else if state.customEdoDivisions == 12 || state.customEdoDivisions == 32 || state.customEdoDivisions == 53 {
                                        state.customEdoDivisions = 24
                                    }
                                }
                            } label: {
                                Label(mode.rawValue, systemImage: mode.icon)
                                    .font(.system(size: 10, weight: active ? .bold : .medium))
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(active ? p.brass : p.line.opacity(0.35), lineWidth: 0.7))
                                    .foregroundStyle(active ? p.ground : p.ink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 2. Oitava Base & Referência A4 em duas colunas equilibradas
                HStack(alignment: .top, spacing: 14) {
                    SayrPopoverField("Oitava Base (\(MicrotonalTheory.noteLabel(forQuarterTone: state.microOctaveBaseQ)))", palette: p) {
                        HStack(spacing: 4) {
                            Button("−8ª") { state.microOctaveBaseQ = max(72, state.microOctaveBaseQ - 24) }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            ForEach([72, 96, 120, 144, 168], id: \.self) { octQ in
                                let active = state.microOctaveBaseQ == octQ
                                Button(MicrotonalTheory.noteLabel(forQuarterTone: octQ)) {
                                    state.microOctaveBaseQ = octQ
                                }
                                .font(.system(size: 10, weight: active ? .bold : .medium, design: .monospaced))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                                .foregroundStyle(active ? p.ground : p.ink)
                                .buttonStyle(.plain)
                            }
                            Button("+8ª") { state.microOctaveBaseQ = min(168, state.microOctaveBaseQ + 24) }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        }
                    }

                    SayrPopoverField("Referência A4 (\(Int(state.a4Hz)) Hz)", palette: p) {
                        Slider(value: $state.a4Hz, in: 415...446, step: 1)
                            .tint(p.brass)
                            .onChange(of: state.a4Hz) { _, _ in state.syncDrone() }
                    }
                    .frame(maxWidth: .infinity)
                }

                Divider().overlay(p.line.opacity(0.45))

                // 3. Controles QWERTY, Fileira Inicial (P1) & Mapeamento
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        Toggle("Teclado QWERTY", isOn: Binding(
                            get: { state.qwertyPlayEnabled },
                            set: {
                                state.qwertyPlayEnabled = $0
                                state.whisper($0 ? "QWERTY ativo (\(state.microLabQwertyProfile.shortLabel) · Espaço = Sustain)" : "QWERTY desativado")
                            }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)

                        Spacer()

                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                ui.showQwertyEditor.toggle()
                                if !ui.showQwertyEditor {
                                    state.microLabQwertyLearnStep = nil
                                }
                            }
                            capsule.close()
                        } label: {
                            Label(ui.showQwertyEditor ? "Fechar Editor" : "Personalizar Teclas...", systemImage: "slider.horizontal.3")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        SayrPopoverField("Fileira P1", palette: p) {
                            HStack(spacing: 4) {
                                ForEach([MicroLabQwertyProfile.rowZ, .rowA, .rowQ, .row1], id: \.self) { rowProf in
                                    let active = state.microLabQwertyProfile == rowProf
                                    Button(rowProf.shortLabel) {
                                        state.qwertyPlayEnabled = true
                                        state.setMicroLabQwertyProfile(rowProf)
                                    }
                                    .font(.system(size: 9.8, weight: active ? .bold : .semibold, design: .monospaced))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.06 : 0.09)))
                                    .overlay(Capsule().stroke(active ? p.brass : p.line.opacity(0.35), lineWidth: 0.7))
                                    .foregroundStyle(active ? p.ground : p.ink)
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        SayrPopoverField("Perfil Completo QWERTY", palette: p) {
                            Picker("Perfil QWERTY", selection: Binding(
                                get: { state.microLabQwertyProfile },
                                set: { state.setMicroLabQwertyProfile($0) }
                            )) {
                                ForEach(MicroLabQwertyProfile.allCases) { prof in
                                    Text(prof.label).tag(prof)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    Text(state.microLabQwertyProfile.summary)
                        .font(.system(size: 10))
                        .foregroundStyle(p.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Divider().overlay(p.line.opacity(0.45))

                // 4. Arquivos Scala & Tun (.scl / .kbm / .tun)
                SayrPopoverField("Arquivos de Afinação (.scl / .kbm / .tun)", palette: p) {
                    HStack(spacing: 6) {
                        Button("Importar .scl") { capsule.close(); state.importScalaPanel() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        Button("Exportar .scl") { capsule.close(); state.exportScalaPanel() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        Button("Importar .kbm") { capsule.close(); state.importKbmPanel() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        Button("Exportar .kbm") { capsule.close(); state.exportKbmPanel() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        Spacer(minLength: 4)
                        Button("Exportar .tun") { capsule.close(); state.exportTunPanel() }
                            .buttonStyle(.borderedProminent)
                            .tint(p.brass)
                            .controlSize(.small)
                    }
                }
            }
        default: // Timbre & Efeitos + Link para Iqa' Studio
            SayrToneAndEffectsPopoverView(state: state, portal: .microlab) {
                capsule.close()
            }
        }
    }

}
