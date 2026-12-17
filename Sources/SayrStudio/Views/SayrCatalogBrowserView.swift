import Combine
import SwiftUI

// MARK: - Searchable & Auditionable Entity Database Browser (Maqamat, Blocos, Escalas, Acordes, Cadências)

private final class EntityBrowserUI: ObservableObject {
    @Published var searchText: String = ""
    @Published var subFilter: Int = 0 // 0 = Todos, 1 = Microtonal (¼), 2 = 12-TET
    @Published var showAllSheet: Bool = false
}

struct SayrEntityCatalogBrowser: View {
    @ObservedObject var state: StudioState
    var showModulation: Bool = false
    var showRootControls: Bool = false
    var onSelect: (() -> Void)? = nil

    @StateObject private var ui = EntityBrowserUI()

    private var normalizedQuery: String {
        ui.searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func countForMode(_ mode: EntityMode) -> Int {
        switch mode {
        case .maqam: return state.allMaqamat.count
        case .jins: return MicrotonalTheory.ajnasList.count
        case .scale: return MicrotonalTheory.scalesCatalog.count
        case .chord: return MicrotonalTheory.chordsCatalog.count
        case .cadence: return MicrotonalTheory.cadencesCatalog.count
        }
    }

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let q = normalizedQuery

        VStack(alignment: .leading, spacing: 10) {
            // 1. Entity Mode Category Bar with Live Counts
            HStack(spacing: 5) {
                ForEach(EntityMode.allCases) { mode in
                    let active = state.entityMode == mode
                    Button {
                        withAnimation(.easeOut(duration: 0.14)) {
                            state.entityMode = mode
                            ui.subFilter = 0
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(mode.label)
                                .font(.system(size: 11, weight: active ? .semibold : .medium))
                            Text("\(countForMode(mode))")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(active ? p.accentBlue.opacity(0.24) : p.ink.opacity(0.08)))
                                .foregroundStyle(active ? p.accentBlue : p.muted)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(active ? p.accentBlue.opacity(p.isLight ? 0.15 : 0.20) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                        .overlay(Capsule().stroke(active ? p.accentBlue.opacity(0.62) : p.ink.opacity(0.10), lineWidth: 0.9))
                        .foregroundStyle(active ? p.accentBlue : p.ink)
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 4)
            }

            // 1B. Unified Root (Tônica) Selector directly inside the Entity Menu
            if showRootControls {
                HStack(spacing: 8) {
                    Text("TÔNICA")
                        .font(.system(size: 8.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(MicrotonalTheory.roots) { r in
                                let active = state.rootQ == r.id
                                Button {
                                    state.rootQ = r.id
                                    state.syncDrone()
                                    state.persistPrefs()
                                } label: {
                                    Text(r.label)
                                        .font(.system(size: 10.5, weight: active ? .bold : .medium, design: .monospaced))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3.5)
                                        .background(Capsule().fill(active ? p.brass : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                                        .foregroundStyle(active ? p.ground : p.ink)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button("Tradicional") {
                        state.rootQ = state.activeEntity.traditionalRootQ
                        state.syncDrone()
                        state.persistPrefs()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Voltar à tônica tradicional da entidade ativa")
                }
                .padding(.vertical, 2)
            }

            // 2. Search Bar + Microtonal Filter Chips + Ver Todas (Catálogo Completo)
            HStack(spacing: 7) {
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(p.muted)
                    TextField("Buscar em \(state.entityMode.label.lowercased())...", text: $ui.searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.ink)
                    if !ui.searchText.isEmpty {
                        Button {
                            ui.searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                .overlay(Capsule().stroke(p.ink.opacity(0.12), lineWidth: 0.85))

                if state.entityMode == .maqam || state.entityMode == .chord || state.entityMode == .scale {
                    HStack(spacing: 4) {
                        filterChip("Todos", active: ui.subFilter == 0, tint: p.brass, palette: p) { ui.subFilter = 0 }
                        filterChip("Microtonal ¼", active: ui.subFilter == 1, tint: p.micro, palette: p) { ui.subFilter = 1 }
                        filterChip("12-TET", active: ui.subFilter == 2, tint: p.accentBlue, palette: p) { ui.subFilter = 2 }
                    }
                }

                Button {
                    ui.showAllSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Ver todas (\(countForMode(state.entityMode)))")
                            .font(.system(size: 10, weight: .bold))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 9.5)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.16 : 0.20)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.85))
                    .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
                .help("Exibir todo o catálogo organizado por categorias e estilos")

                if state.entityMode == .chord {
                    Button {
                        state.chordDictionaryOpen = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "pianokeys")
                                .font(.system(size: 10, weight: .semibold))
                            Text("Dicionário")
                                .font(.system(size: 10, weight: .bold))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(p.accentBlue.opacity(p.isLight ? 0.16 : 0.20)))
                        .overlay(Capsule().stroke(p.accentBlue.opacity(0.55), lineWidth: 0.85))
                        .foregroundStyle(p.accentBlue)
                    }
                    .buttonStyle(.plain)
                    .help("Abrir Dicionário de Acordes, Construtor & Equivalentes (⌘⇧C)")
                }
            }

            // 3. Structured 2-Column Database Grid
            ScrollView(.vertical, showsIndicators: true) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 7) {
                    switch state.entityMode {
                    case .maqam:
                        let items = state.allMaqamat.filter { m in
                            let isMicro = m.steps24.contains { $0 % 2 != 0 }
                            if ui.subFilter == 1 && !isMicro { return false }
                            if ui.subFilter == 2 && isMicro { return false }
                            if q.isEmpty { return true }
                            return m.name.lowercased().contains(q)
                                || m.ajnas.lowercased().contains(q)
                                || m.character.lowercased().contains(q)
                        }
                        ForEach(items) { m in
                            let isSelected = state.maqamId == m.id
                            let isMicro = m.steps24.contains { $0 % 2 != 0 }
                            let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: m.traditionalRootQ)
                            let degPreview = m.degreesAsc.isEmpty
                                ? m.steps24.map { MicrotonalTheory.intervalShortLabel(forRelativeQ: $0) }.joined(separator: " ")
                                : m.degreesAsc.prefix(7).joined(separator: " ")
                            catalogRowCard(
                                title: m.name,
                                subtitle: m.character,
                                formula: degPreview,
                                badge: isMicro ? "¼ TOM" : "12-TET",
                                badgeColor: isMicro ? p.micro : p.accentBlue,
                                rootTag: rootLbl,
                                isSelected: isSelected,
                                palette: p,
                                arch: arch,
                                onTap: {
                                    state.maqamId = m.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    onSelect?()
                                },
                                onAudition: {
                                    state.maqamId = m.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    state.playSayrPreview()
                                }
                            )
                        }

                    case .jins:
                        let items = MicrotonalTheory.ajnasList.filter { j in
                            q.isEmpty || j.name.lowercased().contains(q) || j.description.lowercased().contains(q)
                        }
                        ForEach(items) { j in
                            let isSelected = state.selectedJinsId == j.id
                            let isMicro = j.intervalsQ.contains { $0 % 2 != 0 }
                            let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: j.traditionalRootQ)
                            catalogRowCard(
                                title: j.name,
                                subtitle: j.description,
                                formula: j.degrees.joined(separator: " – "),
                                badge: isMicro ? "¼ TOM" : "12-TET",
                                badgeColor: isMicro ? p.micro : p.accentBlue,
                                rootTag: rootLbl,
                                isSelected: isSelected,
                                palette: p,
                                arch: arch,
                                onTap: {
                                    state.selectedJinsId = j.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    onSelect?()
                                },
                                onAudition: {
                                    state.selectedJinsId = j.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    state.playSayrPreview()
                                }
                            )
                        }

                    case .scale:
                        let items = MicrotonalTheory.scalesCatalog.filter { sc in
                            let isMicro = sc.intervalsQ.contains { $0 % 2 != 0 }
                            if ui.subFilter == 1 && !isMicro { return false }
                            if ui.subFilter == 2 && isMicro { return false }
                            if q.isEmpty { return true }
                            return sc.name.lowercased().contains(q)
                                || sc.description.lowercased().contains(q)
                                || sc.bridgeText.lowercased().contains(q)
                        }
                        ForEach(items) { sc in
                            let isSelected = state.selectedScaleId == sc.id
                            let isMicro = sc.intervalsQ.contains { $0 % 2 != 0 }
                            let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: sc.traditionalRootQ)
                            catalogRowCard(
                                title: sc.name,
                                subtitle: "Ponte: \(sc.bridgeText) · \(sc.description)",
                                formula: sc.degrees.prefix(7).joined(separator: " "),
                                badge: isMicro ? "¼ TOM" : "12-TET",
                                badgeColor: isMicro ? p.micro : p.accentBlue,
                                rootTag: rootLbl,
                                isSelected: isSelected,
                                palette: p,
                                arch: arch,
                                onTap: {
                                    state.selectedScaleId = sc.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    onSelect?()
                                },
                                onAudition: {
                                    state.selectedScaleId = sc.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    state.playSayrPreview()
                                }
                            )
                        }

                    case .chord:
                        let items = MicrotonalTheory.chordsCatalog.filter { ch in
                            let isMicro = ch.intervalsQ.contains { $0 % 2 != 0 }
                            if ui.subFilter == 1 && !isMicro { return false }
                            if ui.subFilter == 2 && isMicro { return false }
                            if q.isEmpty { return true }
                            return ch.name.lowercased().contains(q)
                                || ch.shortSymbol.lowercased().contains(q)
                                || ch.description.lowercased().contains(q)
                        }
                        ForEach(items) { ch in
                            let isSelected = state.selectedChordId == ch.id
                            let isMicro = ch.intervalsQ.contains { $0 % 2 != 0 }
                            let sym = ch.shortSymbol.isEmpty ? "Maj" : ch.shortSymbol
                            catalogRowCard(
                                title: ch.name,
                                subtitle: ch.description,
                                formula: ch.degrees.joined(separator: " – "),
                                badge: isMicro ? "¼ TOM" : sym,
                                badgeColor: isMicro ? p.micro : p.brass,
                                rootTag: sym,
                                isSelected: isSelected,
                                palette: p,
                                arch: arch,
                                onTap: {
                                    state.selectedChordId = ch.id
                                    state.highlightedChordId = ch.id
                                    state.highlightedChordSteps = Set(ch.intervalsQ.map { $0 % 24 })
                                    state.persistPrefs()
                                    let voicing = ModalChord(id: ch.id, degreeRoman: ch.shortSymbol, name: ch.name, quality: ch.name, relSteps24: ch.intervalsQ, voicingOffsets: ch.intervalsQ)
                                    state.playChordArpeggio(voicing)
                                    onSelect?()
                                },
                                onAudition: {
                                    state.selectedChordId = ch.id
                                    state.highlightedChordId = ch.id
                                    state.highlightedChordSteps = Set(ch.intervalsQ.map { $0 % 24 })
                                    state.persistPrefs()
                                    let voicing = ModalChord(id: ch.id, degreeRoman: ch.shortSymbol, name: ch.name, quality: ch.name, relSteps24: ch.intervalsQ, voicingOffsets: ch.intervalsQ)
                                    state.playChordArpeggio(voicing)
                                }
                            )
                        }

                    case .cadence:
                        let items = MicrotonalTheory.cadencesCatalog.filter { cad in
                            q.isEmpty || cad.name.lowercased().contains(q) || cad.description.lowercased().contains(q)
                        }
                        ForEach(items) { cad in
                            let isSelected = state.selectedCadenceId == cad.id
                            let prog = cad.steps.map(\.roman).joined(separator: " → ")
                            let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: cad.traditionalRootQ)
                            catalogRowCard(
                                title: cad.name,
                                subtitle: cad.description,
                                formula: prog,
                                badge: "\(cad.steps.count) PASSOS",
                                badgeColor: p.brass,
                                rootTag: rootLbl,
                                isSelected: isSelected,
                                palette: p,
                                arch: arch,
                                onTap: {
                                    state.selectedCadenceId = cad.id
                                    state.selectCadenceStep(0, play: false)
                                    state.persistPrefs()
                                    onSelect?()
                                },
                                onAudition: {
                                    state.selectedCadenceId = cad.id
                                    state.selectCadenceStep(0, play: false)
                                    state.persistPrefs()
                                    state.playActiveCadence()
                                }
                            )
                        }
                    }
                }
                .padding(.trailing, 4)
            }
            .frame(maxHeight: 228)

            // 4. Optional Contextual Footer (Modulation Overlay or Root Selector)
            if showModulation && state.entityMode == .maqam {
                HStack(spacing: 10) {
                    Toggle("Comparar Modulação Visual no Braço", isOn: Binding(
                        get: { state.showIntiqalOverlay },
                        set: { state.showIntiqalOverlay = $0; state.persistPrefs() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.ink)

                    if state.showIntiqalOverlay {
                        Picker("Destino", selection: $state.intiqalTargetMaqamId) {
                            ForEach(state.allMaqamat) { m in
                                Text("Destino: \(m.name)").tag(m.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: 185)
                    }
                    Spacer()
                }
                .padding(.top, 2)
            }

        }
        .sheet(isPresented: $ui.showAllSheet) {
            FullEntityCatalogSheet(state: state, onSelect: onSelect)
        }
    }

    private func filterChip(_ title: String, active: Bool, tint: Color, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: active ? .bold : .medium))
                .padding(.horizontal, 9)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(active ? tint.opacity(p.isLight ? 0.18 : 0.24) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                .overlay(Capsule().stroke(active ? tint.opacity(0.60) : p.ink.opacity(0.10), lineWidth: 0.8))
                .foregroundStyle(active ? tint : p.muted)
        }
        .buttonStyle(.plain)
    }

    private func catalogRowCard(
        title: String,
        subtitle: String,
        formula: String,
        badge: String,
        badgeColor: Color,
        rootTag: String,
        isSelected: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture,
        onTap: @escaping () -> Void,
        onAudition: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(isSelected ? p.brass : p.ink)
                        .lineLimit(1)

                    Text(badge)
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(badgeColor.opacity(0.16)))
                        .foregroundStyle(badgeColor)

                    Spacer(minLength: 2)

                    Text(rootTag)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                }

                Text(formula)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isSelected ? p.ink.opacity(0.92) : p.brass.opacity(0.90))
                    .lineLimit(1)

                Text(subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onAudition) {
                Image(systemName: "play.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(isSelected ? p.ground : p.brass)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(isSelected ? p.brass : p.brass.opacity(0.15)))
                    .overlay(Circle().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .help("Selecionar e ouvir")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? p.brass.opacity(p.isLight ? 0.14 : 0.17) : p.ink.opacity(p.isLight ? 0.035 : 0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isSelected ? p.brass.opacity(0.68) : p.ink.opacity(0.10), lineWidth: isSelected ? 1.15 : 0.8)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

// MARK: - Searchable & Visual Rhythm Database Browser (19 Iqa'at across 7 Regions)

private final class RhythmBrowserUI: ObservableObject {
    @Published var searchText: String = ""
    @Published var showAllSheet: Bool = false
}

struct SayrRhythmCatalogBrowser: View {
    @ObservedObject var state: StudioState
    var showABControls: Bool = false
    var maxListHeight: CGFloat = 196
    var onSelect: (() -> Void)? = nil

    @StateObject private var ui = RhythmBrowserUI()

    private var filteredPatterns: [IqaPattern] {
        let q = ui.searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return state.filteredIqaPatterns.filter { pat in
            if q.isEmpty { return true }
            return pat.name.lowercased().contains(q)
                || pat.meterLabel.lowercased().contains(q)
                || pat.notePt.lowercased().contains(q)
        }
    }

    var body: some View {
        let p = state.palette
        let arch = state.architecture

        VStack(alignment: .leading, spacing: 9) {
            // 1. Cultural Region Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(MicrotonalTheory.culturalRegions) { reg in
                        let active = state.rhythmRegionFilter == reg.id
                        Button {
                            withAnimation(.easeOut(duration: 0.14)) {
                                state.rhythmRegionFilter = reg.id
                            }
                        } label: {
                            Text(reg.label)
                                .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4.5)
                                .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.18 : 0.22) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                                .overlay(Capsule().stroke(active ? p.brass.opacity(0.62) : p.ink.opacity(0.10), lineWidth: 0.85))
                                .foregroundStyle(active ? p.brass : p.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // 2. Compact Search Bar + Ver Todos (Catálogo Completo)
            HStack(spacing: 7) {
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    TextField("Buscar ritmo, compasso (4/4, 10/8, 9/8)...", text: $ui.searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.ink)
                    if !ui.searchText.isEmpty {
                        Button { ui.searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(p.muted)
                        }
                        .buttonStyle(.plain)
                    }
                    Text("\(filteredPatterns.count)/\(MicrotonalTheory.iqaPatterns.count)")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(p.muted)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                .overlay(Capsule().stroke(p.ink.opacity(0.12), lineWidth: 0.85))

                Button {
                    ui.showAllSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Ver todos (\(MicrotonalTheory.iqaPatterns.count))")
                            .font(.system(size: 10, weight: .bold))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 9.5)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.brass.opacity(p.isLight ? 0.16 : 0.20)))
                    .overlay(Capsule().stroke(p.brass.opacity(0.55), lineWidth: 0.85))
                    .foregroundStyle(p.brass)
                }
                .buttonStyle(.plain)
                .help("Exibir todos os \(MicrotonalTheory.iqaPatterns.count) ritmos agrupados por região e estilo")
            }

            // 3. Visual Rhythm Cards with Color-Coded Beat-Dot Strips
            ScrollView(.vertical, showsIndicators: true) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 7) {
                    ForEach(filteredPatterns) { pat in
                        let isSelected = state.iqaId == pat.id
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 5) {
                                    Text(pat.name)
                                        .font(.system(size: 12.5, weight: .semibold, design: arch.headingDesign))
                                        .foregroundStyle(isSelected ? p.brass : p.ink)
                                        .lineLimit(1)
                                    Text(pat.meterLabel)
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1.5)
                                        .background(Capsule().fill(p.brass.opacity(0.16)))
                                        .foregroundStyle(p.brass)
                                    Spacer(minLength: 2)
                                    Text("\(pat.defaultBpm) BPM")
                                        .font(.system(size: 8.5, design: .monospaced))
                                        .foregroundStyle(p.muted)
                                }

                                // Visual Beat-Dots Strip (Dum / Tak / Ka / Rest)
                                HStack(spacing: 3) {
                                    ForEach(Array(pat.beats.enumerated()), id: \.offset) { _, kind in
                                        beatDot(kind, palette: p)
                                    }
                                    Spacer(minLength: 0)
                                }

                                Text(pat.notePt)
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Button {
                                state.selectIqa(pat.id)
                                state.bpm = pat.defaultBpm
                                if !state.transportRunning {
                                    state.startTransport()
                                } else {
                                    state.rescheduleTransportIfRunning()
                                }
                            } label: {
                                Image(systemName: (isSelected && state.transportRunning) ? "waveform" : "play.fill")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(isSelected ? p.ground : p.brass)
                                    .frame(width: 24, height: 24)
                                    .background(Circle().fill(isSelected ? p.brass : p.brass.opacity(0.15)))
                                    .overlay(Circle().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                            .help("Selecionar e tocar ciclo")
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? p.brass.opacity(p.isLight ? 0.14 : 0.17) : p.ink.opacity(p.isLight ? 0.035 : 0.055))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isSelected ? p.brass.opacity(0.68) : p.ink.opacity(0.10), lineWidth: isSelected ? 1.15 : 0.8)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            state.selectIqa(pat.id)
                            state.bpm = pat.defaultBpm
                            state.rescheduleTransportIfRunning()
                            onSelect?()
                        }
                    }
                }
                .padding(.trailing, 4)
            }
            .frame(maxHeight: maxListHeight)

            // 4. Optional A->B Sequencer Row (Iqa' Studio)
            if showABControls {
                HStack(spacing: 12) {
                    Toggle("Sequenciador A→B", isOn: Binding(
                        get: { state.iqaSequencerAB },
                        set: { val in
                            state.iqaSequencerAB = val
                            if !val { state.iqaActiveSlotB = false }
                        }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.ink)

                    if state.iqaSequencerAB {
                        Picker("Padrão B", selection: $state.iqaSecondaryId) {
                            ForEach(MicrotonalTheory.iqaPatterns) { pat in
                                Text("Padrão B: \(pat.name) (\(pat.meterLabel))").tag(pat.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: 220)
                    }
                    Spacer()
                }
                .padding(.top, 2)
            }
        }
        .sheet(isPresented: $ui.showAllSheet) {
            FullRhythmCatalogSheet(state: state, onSelect: onSelect)
        }
    }

    private func beatDot(_ kind: IqaBeatKind, palette p: SayrPalette) -> some View {
        let size: CGFloat = kind == .dum ? 7.0 : (kind == .rest ? 4.5 : 5.5)
        let color: Color = {
            switch kind {
            case .dum: return p.luthier.rootGem
            case .tak: return p.accentBlue
            case .ka: return p.luthier.microGem
            case .rest: return p.muted.opacity(0.35)
            }
        }()
        return Circle()
            .fill(color)
            .frame(width: size, height: size)
    }
}

// MARK: - Interactive Collapsed Bottom Pill Bar (Oud, FretLab, MicroLab)

struct StudioWorkbenchCollapsedPill: View {
    @ObservedObject var state: StudioState
    var onOpenTab: (WorkbenchTab) -> Void

    var body: some View {
        let p = state.palette
        let entity = state.activeEntity

        HStack(spacing: 6) {
            // Direct clickable information tabs on the collapsed pill
            ForEach([WorkbenchTab.about, .neighbors, .guide, .chords], id: \.self) { tab in
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        onOpenTab(tab)
                    }
                } label: {
                    HStack(spacing: 4.5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 10))
                            .foregroundStyle(p.brass.opacity(0.88))
                        Text(tab.title)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(p.ink)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                }
                .buttonStyle(.plain)
            }

            // Tools quick menu right on the pill
            Menu {
                ForEach([WorkbenchTab.earTrainer, .tuner, .repertoire, .motif], id: \.self) { tab in
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            onOpenTab(tab)
                        }
                    } label: {
                        Label(tab.title, systemImage: tab.icon)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "wrench.and.screwdriver")
                        .font(.system(size: 10))
                    Text("Ferramentas")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(p.muted)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Rectangle()
                .fill(p.line.opacity(0.45))
                .frame(width: 1, height: 15)
                .padding(.horizontal, 2)

            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                    onOpenTab(state.activeWorkbenchTab)
                }
            } label: {
                HStack(spacing: 6) {
                    Text("\(entity.shortName) · \(state.currentRoot.label)")
                        .font(.system(size: 11.5, weight: .medium, design: .serif))
                        .italic()
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                    Image(systemName: "chevron.up")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.brass)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
            .help("Expandir painel de estudo")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.62 : 0.50,
            borderAccent: p.brass.opacity(0.36),
            shadowRadius: 16
        )
    }
}

// MARK: - Interactive Collapsed Bottom Pill Bar (Iqa' Studio)

struct IqaCollapsedPill: View {
    @ObservedObject var state: StudioState
    let iqa: IqaPattern
    let beatsCount: Int
    var onOpenTab: (Int) -> Void

    var body: some View {
        let p = state.palette
        let tabs: [(id: Int, title: String, icon: String)] = [
            (0, "Catálogo (\(MicrotonalTheory.iqaPatterns.count))", "list.bullet.rectangle"),
            (1, "Passos (\(beatsCount))", "circle.grid.3x3"),
            (2, "Criador", "slider.horizontal.below.square.filled.and.square"),
            (3, "Mixer", "slider.vertical.3"),
            (4, "Treino", "metronome.fill")
        ]

        HStack(spacing: 6) {
            ForEach(tabs, id: \.id) { tab in
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        onOpenTab(tab.id)
                    }
                } label: {
                    HStack(spacing: 4.5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 10))
                            .foregroundStyle(p.brass.opacity(0.88))
                        Text(tab.title)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(p.ink)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                }
                .buttonStyle(.plain)
            }

            Rectangle()
                .fill(p.line.opacity(0.45))
                .frame(width: 1, height: 15)
                .padding(.horizontal, 2)

            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                    onOpenTab(0)
                }
            } label: {
                HStack(spacing: 6) {
                    Text("\(iqa.name) · \(state.bpm) BPM")
                        .font(.system(size: 11.5, weight: .medium, design: .serif))
                        .italic()
                        .foregroundStyle(p.muted)
                        .lineLimit(1)
                    Image(systemName: "chevron.up")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(p.brass)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
            .help("Expandir painel rítmico")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .sayrSmokeGlass(
            palette: p,
            cornerRadius: 999,
            material: .hudWindow,
            tintOpacity: p.isLight ? 0.62 : 0.50,
            borderAccent: p.brass.opacity(0.36),
            shadowRadius: 16
        )
    }
}

// MARK: - Full Categorized Entity Catalog Sheet (All Maqamat, Ajnas, Scales, Chords, Cadences)

struct FullEntityCatalogSheet: View {
    @ObservedObject var state: StudioState
    var onSelect: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    private var maqamGroups: [(title: String, items: [MaqamDefinition])] {
        let all = state.allMaqamat
        let micro = all.filter { $0.steps24.contains { $0 % 2 != 0 } }
        let twelve = all.filter { !$0.steps24.contains { $0 % 2 != 0 } }
        return [
            ("Maqamat Microtonais (¼ de Tom · \(micro.count))", micro),
            ("Maqamat 12-TET (Semitons · \(twelve.count))", twelve)
        ].filter { !$0.items.isEmpty }
    }

    private var scaleGroups: [(title: String, items: [ScaleModeDefinition])] {
        let all = MicrotonalTheory.scalesCatalog
        let micro = all.filter { $0.intervalsQ.contains { $0 % 2 != 0 } }
        let twelve = all.filter { !$0.intervalsQ.contains { $0 % 2 != 0 } }
        return [
            ("Escalas Modais & Globais (12-TET · \(twelve.count))", twelve),
            ("Escalas Microtonais (¼ de Tom · \(micro.count))", micro)
        ].filter { !$0.items.isEmpty }
    }

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CATÁLOGO COMPLETO · ACESSO DIRETO POR CATEGORIA")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(p.brass)
                    Text("Todas as Opções Disponíveis — \(state.entityMode.label)")
                        .font(.system(size: 18, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                if state.entityMode == .chord {
                    Button {
                        dismiss()
                        state.chordDictionaryOpen = true
                    } label: {
                        Label("Abrir Dicionário & Equivalentes", systemImage: "pianokeys")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(p.accentBlue.opacity(0.18)))
                            .overlay(Capsule().stroke(p.accentBlue.opacity(0.55), lineWidth: 0.9))
                            .foregroundStyle(p.accentBlue)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.muted)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(p.ink.opacity(0.08)))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                ForEach(EntityMode.allCases) { mode in
                    let active = state.entityMode == mode
                    let cnt: Int = {
                        switch mode {
                        case .maqam: return state.allMaqamat.count
                        case .jins: return MicrotonalTheory.ajnasList.count
                        case .scale: return MicrotonalTheory.scalesCatalog.count
                        case .chord: return MicrotonalTheory.chordsCatalog.count
                        case .cadence: return MicrotonalTheory.cadencesCatalog.count
                        }
                    }()
                    Button {
                        state.entityMode = mode
                    } label: {
                        HStack(spacing: 5) {
                            Text(mode.label)
                                .font(.system(size: 11.5, weight: active ? .bold : .medium))
                            Text("\(cnt)")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(active ? p.brass.opacity(0.24) : p.ink.opacity(0.08)))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(active ? p.brass.opacity(0.18) : p.ink.opacity(0.05)))
                        .overlay(Capsule().stroke(active ? p.brass.opacity(0.60) : p.ink.opacity(0.10), lineWidth: 0.9))
                        .foregroundStyle(active ? p.brass : p.ink)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 16) {
                    switch state.entityMode {
                    case .maqam:
                        ForEach(maqamGroups, id: \.title) { grp in
                            sectionHeader(grp.title, palette: p)
                            LazyVGrid(columns: cols, spacing: 8) {
                                ForEach(grp.items) { m in
                                    let sel = state.maqamId == m.id
                                    let isMicro = m.steps24.contains { $0 % 2 != 0 }
                                    fullItemCard(
                                        title: m.name,
                                        formula: m.degreesAsc.prefix(7).joined(separator: " "),
                                        subtitle: m.character,
                                        badge: isMicro ? "¼ TOM" : "12-TET",
                                        badgeColor: isMicro ? p.micro : p.accentBlue,
                                        selected: sel,
                                        palette: p,
                                        arch: arch
                                    ) {
                                        state.maqamId = m.id
                                        state.clearChordHighlight()
                                        state.persistPrefs()
                                        onSelect?()
                                        dismiss()
                                    }
                                }
                            }
                        }

                    case .jins:
                        sectionHeader("Ajnas & Blocos Estruturais (\(MicrotonalTheory.ajnasList.count))", palette: p)
                        LazyVGrid(columns: cols, spacing: 8) {
                            ForEach(MicrotonalTheory.ajnasList) { j in
                                let sel = state.selectedJinsId == j.id
                                let isMicro = j.intervalsQ.contains { $0 % 2 != 0 }
                                fullItemCard(
                                    title: j.name,
                                    formula: j.degrees.joined(separator: " – "),
                                    subtitle: j.description,
                                    badge: isMicro ? "¼ TOM" : "12-TET",
                                    badgeColor: isMicro ? p.micro : p.accentBlue,
                                    selected: sel,
                                    palette: p,
                                    arch: arch
                                ) {
                                    state.selectedJinsId = j.id
                                    state.clearChordHighlight()
                                    state.persistPrefs()
                                    onSelect?()
                                    dismiss()
                                }
                            }
                        }

                    case .scale:
                        ForEach(scaleGroups, id: \.title) { grp in
                            sectionHeader(grp.title, palette: p)
                            LazyVGrid(columns: cols, spacing: 8) {
                                ForEach(grp.items) { sc in
                                    let sel = state.selectedScaleId == sc.id
                                    let isMicro = sc.intervalsQ.contains { $0 % 2 != 0 }
                                    fullItemCard(
                                        title: sc.name,
                                        formula: sc.degrees.prefix(7).joined(separator: " "),
                                        subtitle: "Ponte: \(sc.bridgeText)",
                                        badge: isMicro ? "¼ TOM" : "12-TET",
                                        badgeColor: isMicro ? p.micro : p.accentBlue,
                                        selected: sel,
                                        palette: p,
                                        arch: arch
                                    ) {
                                        state.selectedScaleId = sc.id
                                        state.clearChordHighlight()
                                        state.persistPrefs()
                                        onSelect?()
                                        dismiss()
                                    }
                                }
                            }
                        }

                    case .chord:
                        ForEach(ChordDictionaryEngine.categorizedCatalog(), id: \.category) { grp in
                            sectionHeader("\(grp.category.rawValue) (\(grp.items.count))", palette: p)
                            LazyVGrid(columns: cols, spacing: 8) {
                                ForEach(grp.items) { ch in
                                    let sel = state.selectedChordId == ch.id
                                    let isMicro = ch.intervalsQ.contains { $0 % 2 != 0 }
                                    fullItemCard(
                                        title: ch.name,
                                        formula: ch.degrees.joined(separator: " – "),
                                        subtitle: ch.description,
                                        badge: isMicro ? "¼ TOM" : (ch.shortSymbol.isEmpty ? "Maj" : ch.shortSymbol),
                                        badgeColor: isMicro ? p.micro : p.brass,
                                        selected: sel,
                                        palette: p,
                                        arch: arch
                                    ) {
                                        state.applyChordFromDictionary(intervalsQ: ch.intervalsQ, name: ch.name, catalogId: ch.id)
                                        onSelect?()
                                        dismiss()
                                    }
                                }
                            }
                        }

                    case .cadence:
                        sectionHeader("Cadências & Progressões Modais (\(MicrotonalTheory.cadencesCatalog.count))", palette: p)
                        LazyVGrid(columns: cols, spacing: 8) {
                            ForEach(MicrotonalTheory.cadencesCatalog) { cad in
                                let sel = state.selectedCadenceId == cad.id
                                fullItemCard(
                                    title: cad.name,
                                    formula: cad.steps.map(\.roman).joined(separator: " → "),
                                    subtitle: cad.description,
                                    badge: "\(cad.steps.count) PASSOS",
                                    badgeColor: p.brass,
                                    selected: sel,
                                    palette: p,
                                    arch: arch
                                ) {
                                    state.selectedCadenceId = cad.id
                                    state.selectCadenceStep(0, play: false)
                                    state.persistPrefs()
                                    onSelect?()
                                    dismiss()
                                }
                            }
                        }
                    }
                }
                .padding(.trailing, 6)
            }
        }
        .padding(22)
        .frame(width: 820, height: 600)
        .background(p.ground)
        .preferredColorScheme(p.isLight ? .light : .dark)
    }

    private func sectionHeader(_ title: String, palette p: SayrPalette) -> some View {
        Text(title.uppercased())
            .font(.system(size: 9.5, weight: .bold))
            .tracking(1.3)
            .foregroundStyle(p.brass)
    }

    private func fullItemCard(
        title: String,
        formula: String,
        subtitle: String,
        badge: String,
        badgeColor: Color,
        selected: Bool,
        palette p: SayrPalette,
        arch: SayrArchitecture,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(selected ? p.brass : p.ink)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(badge)
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(badgeColor.opacity(0.16)))
                        .foregroundStyle(badgeColor)
                }
                Text(formula)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(p.brass.opacity(0.90))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(p.muted)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(selected ? p.brass.opacity(0.16) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(selected ? p.brass.opacity(0.68) : p.ink.opacity(0.10), lineWidth: selected ? 1.2 : 0.8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Full Categorized Rhythm Catalog Sheet (All 32 Iqa'at Grouped by Region)

struct FullRhythmCatalogSheet: View {
    @ObservedObject var state: StudioState
    var onSelect: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    private var groupedByRegion: [(region: CulturalRegionOption, items: [IqaPattern])] {
        MicrotonalTheory.culturalRegions
            .filter { $0.id != "all" }
            .compactMap { reg in
                let items = MicrotonalTheory.iqaPatterns.filter { $0.region == reg.id }
                return items.isEmpty ? nil : (reg, items)
            }
    }

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CATÁLOGO COMPLETO DE RITMOS · \(MicrotonalTheory.iqaPatterns.count) CICLOS EM \(groupedByRegion.count) REGIÕES")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(p.brass)
                    Text("Todos os Iqa'at & Padrões Rítmicos Disponíveis")
                        .font(.system(size: 18, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(p.ink)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(p.muted)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(p.ink.opacity(0.08)))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(groupedByRegion, id: \.region.id) { grp in
                        Text("\(grp.region.label.uppercased()) (\(grp.items.count))")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(p.brass)

                        LazyVGrid(columns: cols, spacing: 8) {
                            ForEach(grp.items) { pat in
                                let sel = state.iqaId == pat.id
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 5) {
                                            Text(pat.name)
                                                .font(.system(size: 12.5, weight: .semibold, design: arch.headingDesign))
                                                .foregroundStyle(sel ? p.brass : p.ink)
                                                .lineLimit(1)
                                            Spacer(minLength: 2)
                                            Text(pat.meterLabel)
                                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1.5)
                                                .background(Capsule().fill(p.brass.opacity(0.16)))
                                                .foregroundStyle(p.brass)
                                        }
                                        HStack(spacing: 3) {
                                            ForEach(Array(pat.beats.enumerated()), id: \.offset) { _, kind in
                                                Circle()
                                                    .fill(kind == .dum ? p.luthier.rootGem : (kind == .tak ? p.accentBlue : (kind == .ka ? p.luthier.microGem : p.muted.opacity(0.32))))
                                                    .frame(width: kind == .dum ? 6.5 : 5, height: kind == .dum ? 6.5 : 5)
                                            }
                                            Spacer(minLength: 0)
                                            Text("\(pat.defaultBpm) BPM")
                                                .font(.system(size: 8.5, design: .monospaced))
                                                .foregroundStyle(p.muted)
                                        }
                                        Text(pat.notePt)
                                            .font(.system(size: 9.5))
                                            .foregroundStyle(p.muted)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Button {
                                        state.selectIqa(pat.id)
                                        state.bpm = pat.defaultBpm
                                        if !state.transportRunning { state.startTransport() } else { state.rescheduleTransportIfRunning() }
                                    } label: {
                                        Image(systemName: (sel && state.transportRunning) ? "waveform" : "play.fill")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(sel ? p.ground : p.brass)
                                            .frame(width: 24, height: 24)
                                            .background(Circle().fill(sel ? p.brass : p.brass.opacity(0.15)))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(sel ? p.brass.opacity(0.16) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(sel ? p.brass.opacity(0.68) : p.ink.opacity(0.10), lineWidth: sel ? 1.2 : 0.8))
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    state.selectIqa(pat.id)
                                    state.bpm = pat.defaultBpm
                                    state.rescheduleTransportIfRunning()
                                    onSelect?()
                                    dismiss()
                                }
                            }
                        }
                    }
                }
                .padding(.trailing, 6)
            }
        }
        .padding(22)
        .frame(width: 820, height: 600)
        .background(p.ground)
        .preferredColorScheme(p.isLight ? .light : .dark)
    }
}
