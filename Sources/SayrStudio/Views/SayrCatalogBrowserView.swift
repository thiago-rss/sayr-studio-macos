import Combine
import SwiftUI

// MARK: - Searchable & Hierarchical Entity Database Browser (Maqamat, Blocos, Escalas, Acordes, Cadências)

private struct EntityCardItem: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let formula: String
    let badge: String
    let badgeColor: Color
    let rootTag: String
    let isSelected: Bool
    let onTap: () -> Void
    let onAudition: () -> Void
}

private struct EntityCatalogGroup: Identifiable {
    let id: String
    let tier: String
    let title: String
    let subtitle: String
    let accent: Color
    let items: [EntityCardItem]
}

private final class EntityBrowserUI: ObservableObject {
    @Published var searchText: String = ""
    @Published var subFilter: Int = 0 // 0 = Todos, 1 = Microtonal (¼), 2 = 12-TET
    @Published var showAllSheet: Bool = false
    @Published var expandedHeight: Bool = false
    @Published var selectedGroupByMode: [EntityMode: String] = [:]

    func selectGroup(_ key: String, for mode: EntityMode) {
        selectedGroupByMode[mode] = key
    }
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
        case .free: return 0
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
                        withAnimation(.easeInOut(duration: 0.16)) {
                            state.entityMode = mode
                            ui.subFilter = 0
                            ui.searchText = ""
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(mode.shortLabel)
                                .font(.system(size: 11, weight: active ? .semibold : .medium))
                            if mode != .free {
                                Text("\(countForMode(mode))")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(active ? p.accentBlue.opacity(0.24) : p.ink.opacity(0.08)))
                                    .foregroundStyle(active ? p.accentBlue : p.muted)
                            }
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

            // 2. Modo Livre (Compacto na altura natural, sem espaço vazio) vs. Catálogo Hierárquico
            if state.entityMode == .free {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(p.brass)
                        Text("Modo Livre — Braço & Teclado Sem Guias de Escala")
                            .font(.system(size: 13.5, weight: .semibold, design: arch.headingDesign))
                            .foregroundStyle(p.ink)
                    }
                    Text("Nenhuma escala, maqam ou acorde está sobreposto ao instrumento. Toque livremente ou abra uma categoria do catálogo abaixo para projetar guias 24-TET.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 7) {
                        ForEach([EntityMode.maqam, .scale, .chord, .jins, .cadence], id: \.self) { quickMode in
                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    state.entityMode = quickMode
                                    ui.subFilter = 0
                                    ui.searchText = ""
                                    state.persistPrefs()
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(quickMode.shortLabel)
                                        .font(.system(size: 10.5, weight: .semibold))
                                    Text("\(countForMode(quickMode))")
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .opacity(0.75)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(p.brass.opacity(0.15)))
                                .overlay(Capsule().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
                                .foregroundStyle(p.brass)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .sayrElevatedGlassCard(palette: p, arch: arch, accent: p.brass, isHighlighted: false)
            } else {
                let groups = buildHierarchicalGroups(mode: state.entityMode, query: q, palette: p)
                let totalFiltered = uniqueItemCount(in: groups)
                let effectiveGroupId = resolveSelectedGroupId(for: state.entityMode, groups: groups)
                let activeGroup = groups.first(where: { $0.id == effectiveGroupId })

                // 2A. Search Bar + Microtonal Filter Chips + Expandir / Ver todas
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
                            filterChip("¼ Tom", active: ui.subFilter == 1, tint: p.micro, palette: p) { ui.subFilter = 1 }
                            filterChip("12-TET", active: ui.subFilter == 2, tint: p.accentBlue, palette: p) { ui.subFilter = 2 }
                        }
                    }

                    Button {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                            ui.expandedHeight.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: ui.expandedHeight ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(ui.expandedHeight ? "Compactar" : "Expandir")
                                .font(.system(size: 10, weight: .semibold))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(ui.expandedHeight ? p.brass.opacity(0.22) : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                        .overlay(Capsule().stroke(ui.expandedHeight ? p.brass.opacity(0.55) : p.ink.opacity(0.12), lineWidth: 0.8))
                        .foregroundStyle(ui.expandedHeight ? p.brass : p.ink)
                    }
                    .buttonStyle(.plain)
                    .help(ui.expandedHeight ? "Reduzir altura do catálogo" : "Expandir altura do catálogo")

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
                    .help("Exibir todo o catálogo organizado por categorias e tradições")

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

                // 2B. Two-Pane Hierarchical Browser (Left Taxonomy Rail + Right Focused Grid)
                let browserHeight: CGFloat = ui.expandedHeight ? 420 : 320
                let gridCols = [GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7)]

                HStack(alignment: .top, spacing: 10) {
                    // Left Pane: Tier-1 & Tier-2 Hierarchical Index
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            // Top "Todos" quick view option
                            let allSelected = q.isEmpty && effectiveGroupId == "__all__"
                            Button {
                                withAnimation(.easeOut(duration: 0.14)) {
                                    ui.selectGroup("__all__", for: state.entityMode)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "square.stack.3d.up")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(allSelected ? p.brass : p.muted)
                                    Text("Visão Completa")
                                        .font(.system(size: 10.5, weight: allSelected ? .bold : .semibold))
                                        .foregroundStyle(allSelected ? p.brass : p.ink)
                                        .lineLimit(1)
                                    Spacer(minLength: 4)
                                    Text("\(totalFiltered)")
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(Capsule().fill(allSelected ? p.brass.opacity(0.22) : p.ink.opacity(0.08)))
                                        .foregroundStyle(allSelected ? p.brass : p.muted)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(allSelected ? p.brass.opacity(p.isLight ? 0.14 : 0.18) : Color.clear)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(allSelected ? p.brass.opacity(0.55) : Color.clear, lineWidth: 0.8)
                                )
                            }
                            .buttonStyle(.plain)

                            // Tier-1 Sections & Tier-2 Families
                            ForEach(orderedTiers(from: groups), id: \.tier) { section in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(section.tier)
                                        .font(.system(size: 8, weight: .bold))
                                        .tracking(1.2)
                                        .foregroundStyle(p.muted.opacity(0.88))
                                        .padding(.horizontal, 6)
                                        .padding(.top, 2)

                                    ForEach(section.groups) { grp in
                                        let isSel = q.isEmpty && effectiveGroupId == grp.id
                                        Button {
                                            withAnimation(.easeOut(duration: 0.14)) {
                                                ui.selectGroup(grp.id, for: state.entityMode)
                                            }
                                        } label: {
                                            HStack(spacing: 6) {
                                                RoundedRectangle(cornerRadius: 1.5)
                                                    .fill(isSel ? grp.accent : p.line.opacity(0.35))
                                                    .frame(width: 2.5, height: 14)
                                                Text(grp.title)
                                                    .font(.system(size: 10.5, weight: isSel ? .bold : .medium))
                                                    .foregroundStyle(isSel ? p.ink : p.ink.opacity(0.82))
                                                    .lineLimit(1)
                                                    .truncationMode(.tail)
                                                Spacer(minLength: 4)
                                                Text("\(grp.items.count)")
                                                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                                                    .foregroundStyle(isSel ? grp.accent : p.muted)
                                            }
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 5.5)
                                            .background(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .fill(isSel ? grp.accent.opacity(p.isLight ? 0.14 : 0.18) : Color.clear)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .stroke(isSel ? grp.accent.opacity(0.52) : Color.clear, lineWidth: 0.8)
                                            )
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .padding(6)
                    }
                    .frame(width: 192, height: browserHeight)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(p.ink.opacity(p.isLight ? 0.035 : 0.055))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(p.line.opacity(0.35), lineWidth: 0.8)
                    )

                    // Right Pane: Focused Cards for Active Branch (or Global Search / All View)
                    VStack(alignment: .leading, spacing: 8) {
                        // Context Header Strip
                        HStack(alignment: .center, spacing: 8) {
                            if !q.isEmpty {
                                Text("BUSCA GLOBAL")
                                    .font(.system(size: 9, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(p.brass)
                                Text("· \(totalFiltered) resultado(s) para \"\(ui.searchText)\"")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(p.muted)
                                    .lineLimit(1)
                            } else if let grp = activeGroup {
                                VStack(alignment: .leading, spacing: 1.5) {
                                    HStack(spacing: 6) {
                                        Text(grp.title.uppercased())
                                            .font(.system(size: 9.5, weight: .bold))
                                            .tracking(1.1)
                                            .foregroundStyle(grp.accent)
                                        Text("\(grp.items.count)")
                                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1)
                                            .background(Capsule().fill(grp.accent.opacity(0.16)))
                                            .foregroundStyle(grp.accent)
                                    }
                                    Text(grp.subtitle)
                                        .font(.system(size: 10))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                }
                            } else {
                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text("VISÃO COMPLETA · \(state.entityMode.label.uppercased())")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .tracking(1.1)
                                        .foregroundStyle(p.brass)
                                    Text("Todos os grupos ordenados por tradição e família (\(totalFiltered) itens)")
                                        .font(.system(size: 10))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 4)

                        ScrollView(.vertical, showsIndicators: true) {
                            if groups.isEmpty {
                                VStack(spacing: 6) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 16))
                                        .foregroundStyle(p.muted)
                                    Text("Nenhum item encontrado para esse filtro.")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(p.muted)
                                }
                                .frame(maxWidth: .infinity, minHeight: 160)
                            } else if q.isEmpty, let grp = activeGroup {
                                LazyVGrid(columns: gridCols, spacing: 7) {
                                    ForEach(grp.items) { item in
                                        catalogRowCard(item: item, palette: p, arch: arch)
                                    }
                                }
                                .padding(.trailing, 4)
                            } else {
                                LazyVStack(alignment: .leading, spacing: 10) {
                                    ForEach(groups) { grp in
                                        HStack(spacing: 6) {
                                            RoundedRectangle(cornerRadius: 1.5)
                                                .fill(grp.accent)
                                                .frame(width: 2.5, height: 11)
                                            Text("\(grp.tier) · \(grp.title.uppercased())")
                                                .font(.system(size: 8.5, weight: .bold))
                                                .tracking(1.0)
                                                .foregroundStyle(p.ink.opacity(0.84))
                                            Text("\(grp.items.count)")
                                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                                .foregroundStyle(grp.accent)
                                            Spacer()
                                        }
                                        .padding(.top, 2)

                                        LazyVGrid(columns: gridCols, spacing: 7) {
                                            ForEach(grp.items) { item in
                                                catalogRowCard(item: item, palette: p, arch: arch)
                                            }
                                        }
                                    }
                                }
                                .padding(.trailing, 4)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: browserHeight, idealHeight: browserHeight, maxHeight: browserHeight, alignment: .topLeading)
                }

                // 3. Optional Contextual Footer (Modulation Overlay)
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
                            .frame(maxWidth: 195)
                        }
                        Spacer()
                    }
                    .padding(.top, 2)
                }
            }
        }
        .animation(.easeInOut(duration: 0.16), value: state.entityMode)
        .sheet(isPresented: $ui.showAllSheet) {
            FullEntityCatalogSheet(state: state, onSelect: onSelect)
        }
    }

    // MARK: - Hierarchical Taxonomy Builders

    private func resolveSelectedGroupId(for mode: EntityMode, groups: [EntityCatalogGroup]) -> String {
        if let saved = ui.selectedGroupByMode[mode] {
            if saved == "__all__" || groups.contains(where: { $0.id == saved }) {
                return saved
            }
        }
        if let activeGrp = groups.first(where: { $0.items.contains(where: \.isSelected) }) {
            return activeGrp.id
        }
        return groups.first?.id ?? "__all__"
    }

    private func orderedTiers(from groups: [EntityCatalogGroup]) -> [(tier: String, groups: [EntityCatalogGroup])] {
        var order: [String] = []
        var dict: [String: [EntityCatalogGroup]] = [:]
        for g in groups {
            if dict[g.tier] == nil { order.append(g.tier) }
            dict[g.tier, default: []].append(g)
        }
        return order.map { ($0, dict[$0] ?? []) }
    }

    private func uniqueItemCount(in groups: [EntityCatalogGroup]) -> Int {
        var seen = Set<String>()
        for g in groups {
            for item in g.items { seen.insert(item.id) }
        }
        return seen.count
    }

    private func maqamCard(_ m: MaqamDefinition, palette p: SayrPalette) -> EntityCardItem {
        let isSelected = state.maqamId == m.id
        let isMicro = m.steps24.contains { $0 % 2 != 0 }
        let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: m.traditionalRootQ)
        let degPreview = m.degreesAsc.isEmpty
            ? m.steps24.map { MicrotonalTheory.intervalShortLabel(forRelativeQ: $0) }.joined(separator: " ")
            : m.degreesAsc.prefix(7).joined(separator: " ")
        return EntityCardItem(
            id: m.id,
            title: m.name,
            subtitle: m.character,
            formula: degPreview,
            badge: isMicro ? "¼ TOM" : "12-TET",
            badgeColor: isMicro ? p.micro : p.accentBlue,
            rootTag: rootLbl,
            isSelected: isSelected,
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

    private func buildHierarchicalGroups(mode: EntityMode, query q: String, palette p: SayrPalette) -> [EntityCatalogGroup] {
        switch mode {
        case .free:
            return []

        case .maqam:
            let filtered = state.allMaqamat.filter { m in
                let isMicro = m.steps24.contains { $0 % 2 != 0 }
                if ui.subFilter == 1 && !isMicro { return false }
                if ui.subFilter == 2 && isMicro { return false }
                if q.isEmpty { return true }
                return m.name.lowercased().contains(q)
                    || m.ajnas.lowercased().contains(q)
                    || m.character.lowercased().contains(q)
            }
            let coreIds = ["rast", "bayati", "hijaz", "nahawand", "kurd", "saba", "sikah", "ajam"]
            let coreItems = coreIds.compactMap { cid in filtered.first(where: { $0.id == cid }) }

            let rastIds = Set(["rast", "suznak", "nairuz", "mahur", "jiharkah"])
            let bayatiIds = Set(["bayati", "bayati_shuri", "saba", "saba_zamzam"])
            let hijazIds = Set(["hijaz", "hijaz_kar", "shadd_araban", "nikriz", "nawa_athar", "nikriz_turk"])
            let nahawandIds = Set(["nahawand", "nahawand_murassah", "farahfaza", "sultani_yegah", "kurd", "athar_kurd", "hijazkar_kurd", "lami", "suzidil"])
            let sikahIds = Set(["sikah", "huzam", "huzzam", "bastanikar", "ferahnak", "ajam", "shawq_afza"])
            let fusionIds = Set(["lydian_b7", "dorian_fusion", "phrygian_dom", "melodic_minor"])

            let rastItems = filtered.filter { rastIds.contains($0.id) }
            let bayatiItems = filtered.filter { bayatiIds.contains($0.id) }
            let hijazItems = filtered.filter { hijazIds.contains($0.id) }
            let nahawandItems = filtered.filter { nahawandIds.contains($0.id) }
            let sikahItems = filtered.filter { sikahIds.contains($0.id) }
            let persianItems = filtered.filter { $0.id.hasPrefix("dastgah_") }
            let ragaItems = filtered.filter { $0.id.hasPrefix("raga_") }
            let covered = rastIds.union(bayatiIds).union(hijazIds).union(nahawandIds).union(sikahIds)
            let fusionItems = filtered.filter { fusionIds.contains($0.id) || (!covered.contains($0.id) && !$0.id.hasPrefix("dastgah_") && !$0.id.hasPrefix("raga_")) }

            var result: [EntityCatalogGroup] = []
            if q.isEmpty && !coreItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_core", tier: "DESTAQUE", title: "8 Pilares Clássicos", subtitle: "Os 8 maqamat fundamentais para estudo imediato", accent: p.brass, items: coreItems.map { maqamCard($0, palette: p) }))
            }
            if !rastItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_rast", tier: "FAMÍLIAS ÁRABES & OTOMANAS", title: "Família Rast", subtitle: "Terça neutra (3-) e caráter nobre e equilibrado", accent: p.brass, items: rastItems.map { maqamCard($0, palette: p) }))
            }
            if !bayatiItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_bayati", tier: "FAMÍLIAS ÁRABES & OTOMANAS", title: "Bayati & Saba", subtitle: "Segunda neutra (2-) e expressividade lírica", accent: p.micro, items: bayatiItems.map { maqamCard($0, palette: p) }))
            }
            if !hijazItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_hijaz", tier: "FAMÍLIAS ÁRABES & OTOMANAS", title: "Hijaz & Nikriz", subtitle: "Salto característico de 2ª aumentada", accent: p.brass, items: hijazItems.map { maqamCard($0, palette: p) }))
            }
            if !nahawandItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_nahawand", tier: "FAMÍLIAS ÁRABES & OTOMANAS", title: "Nahawand & Kurd", subtitle: "Modos menores, frígios e cromáticos em 12-TET", accent: p.accentBlue, items: nahawandItems.map { maqamCard($0, palette: p) }))
            }
            if !sikahItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_sikah", tier: "FAMÍLIAS ÁRABES & OTOMANAS", title: "Sikah & Ajam", subtitle: "Tônica microtonal (E-) e modos maiores solares", accent: p.micro, items: sikahItems.map { maqamCard($0, palette: p) }))
            }
            if !persianItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_persian", tier: "TRADIÇÕES IRMÃS & FUSÃO", title: "Dastgah Persa", subtitle: "Sistema Radif iraniano com intervalos Koron", accent: p.micro, items: persianItems.map { maqamCard($0, palette: p) }))
            }
            if !ragaItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_raga", tier: "TRADIÇÕES IRMÃS & FUSÃO", title: "Ragas Hindustani", subtitle: "Modos clássicos do Norte da Índia", accent: p.brass, items: ragaItems.map { maqamCard($0, palette: p) }))
            }
            if !fusionItems.isEmpty {
                result.append(EntityCatalogGroup(id: "maqam_fusion", tier: "TRADIÇÕES IRMÃS & FUSÃO", title: "Fusão & Contemporâneo", subtitle: "Pontes com Jazz Modal, Nordeste e Al-Andalus", accent: p.accentBlue, items: fusionItems.map { maqamCard($0, palette: p) }))
            }
            return result

        case .jins:
            let items = MicrotonalTheory.ajnasList.filter { j in
                q.isEmpty || j.name.lowercased().contains(q) || j.description.lowercased().contains(q)
            }
            let mapJins: (JinsDefinition) -> EntityCardItem = { j in
                let isSelected = state.selectedJinsId == j.id
                let isMicro = j.intervalsQ.contains { $0 % 2 != 0 }
                let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: j.traditionalRootQ)
                return EntityCardItem(
                    id: j.id,
                    title: j.name,
                    subtitle: j.description,
                    formula: j.degrees.joined(separator: " – "),
                    badge: isMicro ? "¼ TOM" : "12-TET",
                    badgeColor: isMicro ? p.micro : p.accentBlue,
                    rootTag: rootLbl,
                    isSelected: isSelected,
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
            let microJ = items.filter { $0.intervalsQ.contains { $0 % 2 != 0 } }
            let twelveJ = items.filter { !$0.intervalsQ.contains { $0 % 2 != 0 } }
            var result: [EntityCatalogGroup] = []
            if !microJ.isEmpty {
                result.append(EntityCatalogGroup(id: "jins_micro", tier: "ESTRUTURA DE BLOCOS", title: "Microtonais (¼ Tom)", subtitle: "Tricordes, tetracordes e pentacordes 24-TET", accent: p.micro, items: microJ.map(mapJins)))
            }
            if !twelveJ.isEmpty {
                result.append(EntityCatalogGroup(id: "jins_12", tier: "ESTRUTURA DE BLOCOS", title: "Temperados (12-TET)", subtitle: "Blocos compatíveis com 12 semitons", accent: p.accentBlue, items: twelveJ.map(mapJins)))
            }
            return result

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
            let mapScale: (ScaleModeDefinition) -> EntityCardItem = { sc in
                let isSelected = state.selectedScaleId == sc.id
                let isMicro = sc.intervalsQ.contains { $0 % 2 != 0 }
                let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: sc.traditionalRootQ)
                return EntityCardItem(
                    id: sc.id,
                    title: sc.name,
                    subtitle: "Ponte: \(sc.bridgeText) · \(sc.description)",
                    formula: sc.degrees.prefix(7).joined(separator: " "),
                    badge: isMicro ? "¼ TOM" : "12-TET",
                    badgeColor: isMicro ? p.micro : p.accentBlue,
                    rootTag: rootLbl,
                    isSelected: isSelected,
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
            let diatonicIds = Set(["scale_ionian", "scale_dorian", "scale_phrygian", "scale_aeolian", "scale_harmonic_minor", "scale_melodic_minor"])
            let pentaBluesIds = Set(["scale_pentatonic_minor", "scale_pentatonic_major", "scale_blues", "scale_blues_micro", "scale_lydian_b7"])
            let globalIds = Set(["scale_phrygian_dom", "scale_flamenco", "scale_persian_shur", "scale_raga_bhairav"])
            let symIds = Set(["scale_whole_tone", "scale_diminished_hw", "scale_chromatic"])

            let diatonic = items.filter { diatonicIds.contains($0.id) }
            let pentaBlues = items.filter { pentaBluesIds.contains($0.id) }
            let global = items.filter { globalIds.contains($0.id) }
            let sym = items.filter { symIds.contains($0.id) || (!diatonicIds.contains($0.id) && !pentaBluesIds.contains($0.id) && !globalIds.contains($0.id)) }

            var result: [EntityCatalogGroup] = []
            if !diatonic.isEmpty {
                result.append(EntityCatalogGroup(id: "scale_diatonic", tier: "SISTEMA MODAL & OCIDENTAL", title: "Diatônicos & Menores", subtitle: "Modos gregos e escalas menores clássicas", accent: p.accentBlue, items: diatonic.map(mapScale)))
            }
            if !pentaBlues.isEmpty {
                result.append(EntityCatalogGroup(id: "scale_penta_blues", tier: "SISTEMA MODAL & OCIDENTAL", title: "Pentatônicas, Blues & Brasil", subtitle: "Improvisação aberta, blues 24-TET e Lídio b7", accent: p.brass, items: pentaBlues.map(mapScale)))
            }
            if !global.isEmpty {
                result.append(EntityCatalogGroup(id: "scale_global", tier: "GLOBAL & SIMÉTRICAS", title: "Mediterrâneo, Persa & Índia", subtitle: "Pontes diretas com maqamat, dastgah e ragas", accent: p.micro, items: global.map(mapScale)))
            }
            if !sym.isEmpty {
                result.append(EntityCatalogGroup(id: "scale_sym", tier: "GLOBAL & SIMÉTRICAS", title: "Simétricas & Referência", subtitle: "Tons inteiros, octatônica e grade cromática", accent: p.muted, items: sym.map(mapScale)))
            }
            return result

        case .chord:
            return ChordDictionaryEngine.categorizedCatalog().compactMap { grp in
                let filtered = grp.items.filter { ch in
                    let isMicro = ch.intervalsQ.contains { $0 % 2 != 0 }
                    if ui.subFilter == 1 && !isMicro { return false }
                    if ui.subFilter == 2 && isMicro { return false }
                    if q.isEmpty { return true }
                    return ch.name.lowercased().contains(q)
                        || ch.shortSymbol.lowercased().contains(q)
                        || ch.description.lowercased().contains(q)
                }
                guard !filtered.isEmpty else { return nil }
                let isMicroCat = grp.category == .microtonal
                return EntityCatalogGroup(
                    id: "chord_\(grp.category.rawValue)",
                    tier: "FAMÍLIAS HARMÔNICAS",
                    title: grp.category.rawValue,
                    subtitle: isMicroCat ? "Voicings 24-TET, quartos de tom e acordes modais" : "Estruturas harmônicas prontas para audição e braço",
                    accent: isMicroCat ? p.micro : p.brass,
                    items: filtered.map { ch in
                        let isSelected = state.selectedChordId == ch.id
                        let isMicro = ch.intervalsQ.contains { $0 % 2 != 0 }
                        let sym = ch.shortSymbol.isEmpty ? "Maj" : ch.shortSymbol
                        return EntityCardItem(
                            id: ch.id,
                            title: ch.name,
                            subtitle: ch.description,
                            formula: ch.degrees.joined(separator: " – "),
                            badge: isMicro ? "¼ TOM" : sym,
                            badgeColor: isMicro ? p.micro : p.brass,
                            rootTag: sym,
                            isSelected: isSelected,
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
                )
            }

        case .cadence:
            let items = MicrotonalTheory.cadencesCatalog.filter { cad in
                q.isEmpty || cad.name.lowercased().contains(q) || cad.description.lowercased().contains(q)
            }
            let mapCad: (CadenceDefinition) -> EntityCardItem = { cad in
                let isSelected = state.selectedCadenceId == cad.id
                let prog = cad.steps.map(\.roman).joined(separator: " → ")
                let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: cad.traditionalRootQ)
                return EntityCardItem(
                    id: cad.id,
                    title: cad.name,
                    subtitle: cad.description,
                    formula: prog,
                    badge: "\(cad.steps.count) PASSOS",
                    badgeColor: p.brass,
                    rootTag: rootLbl,
                    isSelected: isSelected,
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
            let globalCadIds = Set(["cad_shur_persian", "cad_lydian_b7", "cad_dorian_chamber", "cad_raga_yaman"])
            let maqamCads = items.filter { !globalCadIds.contains($0.id) }
            let globalCads = items.filter { globalCadIds.contains($0.id) }
            var result: [EntityCatalogGroup] = []
            if !maqamCads.isEmpty {
                result.append(EntityCatalogGroup(id: "cad_maqam", tier: "PROGRESSÕES MODAIS", title: "Maqamat Clássicos", subtitle: "Cadências idiomáticas respeitando graus neutros", accent: p.brass, items: maqamCads.map(mapCad)))
            }
            if !globalCads.isEmpty {
                result.append(EntityCatalogGroup(id: "cad_global", tier: "PROGRESSÕES MODAIS", title: "Persa, Índia & Fusão", subtitle: "Dastgah, Raga, Baião Modal e Câmara", accent: p.accentBlue, items: globalCads.map(mapCad)))
            }
            return result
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

    private func catalogRowCard(item: EntityCardItem, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(item.title)
                        .font(.system(size: 12, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(item.isSelected ? p.brass : p.ink)
                        .lineLimit(1)

                    Text(item.badge)
                        .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 4.5)
                        .padding(.vertical, 1.5)
                        .background(RoundedRectangle(cornerRadius: arch.badgeRadius, style: .continuous).fill(item.badgeColor.opacity(0.16)))
                        .foregroundStyle(item.badgeColor)

                    Spacer(minLength: 2)

                    Text(item.rootTag)
                        .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                        .foregroundStyle(p.muted)
                }

                Text(item.formula)
                    .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                    .foregroundStyle(item.isSelected ? p.ink.opacity(0.92) : p.brass.opacity(0.90))
                    .lineLimit(1)

                Text(item.subtitle)
                    .font(.system(size: 9.2))
                    .foregroundStyle(p.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: item.onAudition) {
                Image(systemName: "play.fill")
                    .font(.system(size: 8.8, weight: .bold))
                    .foregroundStyle(item.isSelected ? p.ground : p.brass)
                    .frame(width: 23, height: 23)
                    .background(Circle().fill(item.isSelected ? p.brass : p.brass.opacity(0.15)))
                    .overlay(Circle().stroke(p.brass.opacity(0.45), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .help("Selecionar e ouvir")
        }
        .padding(.horizontal, 9.5)
        .padding(.vertical, 7.5)
        .sayrElevatedGlassCard(palette: p, arch: arch, accent: item.isSelected ? p.brass : nil, isHighlighted: item.isSelected)
        .contentShape(Rectangle())
        .onTapGesture(perform: item.onTap)
    }
}

// MARK: - Searchable & Visual Rhythm Database Browser (19 Iqa'at across 7 Regions)

private final class RhythmBrowserUI: ObservableObject {
    @Published var searchText: String = ""
    @Published var showAllSheet: Bool = false
    @Published var collapsedRegions: Set<String> = []
    @Published var expandedHeight: Bool = false

    func toggleRegion(_ key: String) {
        if collapsedRegions.contains(key) {
            collapsedRegions.remove(key)
        } else {
            collapsedRegions.insert(key)
        }
    }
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
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        ui.expandedHeight.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: ui.expandedHeight ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(ui.expandedHeight ? "Compactar" : "Expandir")
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(ui.expandedHeight ? p.brass.opacity(0.22) : p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                    .overlay(Capsule().stroke(ui.expandedHeight ? p.brass.opacity(0.55) : p.ink.opacity(0.12), lineWidth: 0.8))
                    .foregroundStyle(ui.expandedHeight ? p.brass : p.ink)
                }
                .buttonStyle(.plain)
                .help(ui.expandedHeight ? "Reduzir altura da lista" : "Expandir altura da lista")

                Button {
                    withAnimation(.easeOut(duration: 0.16)) {
                        if ui.collapsedRegions.isEmpty {
                            ui.collapsedRegions = Set(MicrotonalTheory.culturalRegions.map(\.id))
                        } else {
                            ui.collapsedRegions.removeAll()
                        }
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: ui.collapsedRegions.isEmpty ? "rectangle.compress.vertical" : "rectangle.expand.vertical")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(ui.collapsedRegions.isEmpty ? "Recolher" : "Abrir Regiões")
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                    .overlay(Capsule().stroke(p.ink.opacity(0.12), lineWidth: 0.8))
                    .foregroundStyle(p.muted)
                }
                .buttonStyle(.plain)
                .help(ui.collapsedRegions.isEmpty ? "Recolher regiões" : "Expandir todas as regiões")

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

            // 3. Context-Grouped Expandable Visual Rhythm Cards
            let grouped: [(id: String, label: String, items: [IqaPattern])] = {
                let regions = MicrotonalTheory.culturalRegions.filter { $0.id != "all" }
                return regions.compactMap { reg in
                    let matched = filteredPatterns.filter { $0.region == reg.id }
                    return matched.isEmpty ? nil : (reg.id, reg.label, matched)
                }
            }()
            let qActive = !ui.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(grouped, id: \.id) { grp in
                        let isExpanded = qActive || state.rhythmRegionFilter != "all" || !ui.collapsedRegions.contains(grp.id)
                        Button {
                            withAnimation(.easeOut(duration: 0.16)) { ui.toggleRegion(grp.id) }
                        } label: {
                            HStack(spacing: 7) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(p.brass.opacity(0.85))
                                    .frame(width: arch.accentBarWidth, height: 12)
                                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(p.brass)
                                    .frame(width: 10)
                                Text(grp.label.uppercased())
                                    .font(.system(size: 9, weight: .bold))
                                    .tracking(1.15)
                                    .foregroundStyle(p.ink.opacity(0.86))
                                Text("\(grp.items.count)")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 1.5)
                                    .background(RoundedRectangle(cornerRadius: arch.badgeRadius, style: .continuous).fill(p.brass.opacity(0.16)))
                                    .foregroundStyle(p.brass)
                                Spacer()
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: max(6, arch.badgeRadius), style: .continuous).fill(p.ink.opacity(p.isLight ? 0.035 : 0.05)))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if isExpanded {
                            LazyVGrid(columns: cols, spacing: 7) {
                                ForEach(grp.items) { pat in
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
                                                    .background(RoundedRectangle(cornerRadius: arch.badgeRadius, style: .continuous).fill(p.brass.opacity(0.16)))
                                                    .foregroundStyle(p.brass)
                                                Spacer(minLength: 2)
                                                Text("\(pat.defaultBpm) BPM")
                                                    .font(.system(size: 8.5, design: .monospaced))
                                                    .foregroundStyle(p.muted)
                                            }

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
                                    .sayrElevatedGlassCard(palette: p, arch: arch, accent: isSelected ? p.brass : nil, isHighlighted: isSelected)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        state.selectIqa(pat.id)
                                        state.bpm = pat.defaultBpm
                                        state.rescheduleTransportIfRunning()
                                        onSelect?()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.trailing, 4)
            }
            .frame(height: ui.expandedHeight ? max(380, maxListHeight + 175) : max(220, maxListHeight + 35))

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

        let pill = HStack(spacing: 6) {
            // Direct clickable information tabs on the collapsed pill
            ForEach([WorkbenchTab.about, .neighbors, .guide, .chords], id: \.self) { tab in
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        onOpenTab(tab)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(p.brass.opacity(0.92))
                        Text(tab.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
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
                HStack(spacing: 4.5) {
                    Image(systemName: "wrench.and.screwdriver")
                        .font(.system(size: 10.5))
                    Text("Ferramentas")
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(p.muted)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Rectangle()
                .fill(p.line.opacity(0.45))
                .frame(width: 1, height: 16)
                .padding(.horizontal, 2)

            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                    onOpenTab(state.activeWorkbenchTab)
                }
            } label: {
                HStack(spacing: 6) {
                    Text("\(entity.shortName) · \(state.currentRoot.label)")
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .italic()
                        .foregroundStyle(p.ink.opacity(0.85))
                        .lineLimit(1)
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.brass)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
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
            tintOpacity: p.isLight ? 0.64 : 0.54,
            borderAccent: p.brass.opacity(0.40),
            shadowRadius: 16
        )

        ViewThatFits(in: .horizontal) {
            pill
                .frame(maxWidth: .infinity, alignment: .center)
            ScrollView(.horizontal, showsIndicators: false) {
                pill
            }
        }
        .padding(.horizontal, 14)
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

        let pill = HStack(spacing: 6) {
            ForEach(tabs, id: \.id) { tab in
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        onOpenTab(tab.id)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(p.brass.opacity(0.92))
                        Text(tab.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.ink)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(p.ink.opacity(p.isLight ? 0.05 : 0.07)))
                }
                .buttonStyle(.plain)
            }

            Rectangle()
                .fill(p.line.opacity(0.45))
                .frame(width: 1, height: 16)
                .padding(.horizontal, 2)

            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                    onOpenTab(0)
                }
            } label: {
                HStack(spacing: 6) {
                    Text("\(iqa.name) · \(state.bpm) BPM")
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .italic()
                        .foregroundStyle(p.ink.opacity(0.85))
                        .lineLimit(1)
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(p.brass)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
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
            tintOpacity: p.isLight ? 0.64 : 0.54,
            borderAccent: p.brass.opacity(0.40),
            shadowRadius: 16
        )

        ViewThatFits(in: .horizontal) {
            pill
                .frame(maxWidth: .infinity, alignment: .center)
            ScrollView(.horizontal, showsIndicators: false) {
                pill
            }
        }
        .padding(.horizontal, 14)
    }
}

// MARK: - Full Categorized Entity Catalog Sheet (All Maqamat, Ajnas, Scales, Chords, Cadences)

struct FullEntityCatalogSheet: View {
    @ObservedObject var state: StudioState
    var onSelect: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    private var maqamGroups: [(title: String, items: [MaqamDefinition])] {
        let all = state.allMaqamat
        let rastIds = Set(["rast", "suznak", "nairuz", "mahur", "jiharkah"])
        let bayatiIds = Set(["bayati", "bayati_shuri", "saba", "saba_zamzam"])
        let hijazIds = Set(["hijaz", "hijaz_kar", "shadd_araban", "nikriz", "nawa_athar", "nikriz_turk"])
        let nahawandIds = Set(["nahawand", "nahawand_murassah", "farahfaza", "sultani_yegah", "kurd", "athar_kurd", "hijazkar_kurd", "lami", "suzidil"])
        let sikahIds = Set(["sikah", "huzam", "huzzam", "bastanikar", "ferahnak", "ajam", "shawq_afza"])
        let covered = rastIds.union(bayatiIds).union(hijazIds).union(nahawandIds).union(sikahIds)
        let rast = all.filter { rastIds.contains($0.id) }
        let bayati = all.filter { bayatiIds.contains($0.id) }
        let hijaz = all.filter { hijazIds.contains($0.id) }
        let nahawand = all.filter { nahawandIds.contains($0.id) }
        let sikah = all.filter { sikahIds.contains($0.id) }
        let persian = all.filter { $0.id.hasPrefix("dastgah_") }
        let raga = all.filter { $0.id.hasPrefix("raga_") }
        let fusion = all.filter { !covered.contains($0.id) && !$0.id.hasPrefix("dastgah_") && !$0.id.hasPrefix("raga_") }
        return [
            ("Família Rast (\(rast.count))", rast),
            ("Bayati & Saba (\(bayati.count))", bayati),
            ("Hijaz & Nikriz (\(hijaz.count))", hijaz),
            ("Nahawand & Kurd (\(nahawand.count))", nahawand),
            ("Sikah & Ajam (\(sikah.count))", sikah),
            ("Dastgah Persa (\(persian.count))", persian),
            ("Ragas Hindustani (\(raga.count))", raga),
            ("Fusão & Contemporâneo (\(fusion.count))", fusion)
        ].filter { !$0.items.isEmpty }
    }

    private var scaleGroups: [(title: String, items: [ScaleModeDefinition])] {
        let all = MicrotonalTheory.scalesCatalog
        let diatonicIds = Set(["scale_ionian", "scale_dorian", "scale_phrygian", "scale_aeolian", "scale_harmonic_minor", "scale_melodic_minor"])
        let pentaBluesIds = Set(["scale_pentatonic_minor", "scale_pentatonic_major", "scale_blues", "scale_blues_micro", "scale_lydian_b7"])
        let globalIds = Set(["scale_phrygian_dom", "scale_flamenco", "scale_persian_shur", "scale_raga_bhairav"])
        let diatonic = all.filter { diatonicIds.contains($0.id) }
        let pentaBlues = all.filter { pentaBluesIds.contains($0.id) }
        let global = all.filter { globalIds.contains($0.id) }
        let sym = all.filter { !diatonicIds.contains($0.id) && !pentaBluesIds.contains($0.id) && !globalIds.contains($0.id) }
        return [
            ("Diatônicos & Menores (\(diatonic.count))", diatonic),
            ("Pentatônicas, Blues & Brasil (\(pentaBlues.count))", pentaBlues),
            ("Mediterrâneo, Persa & Índia (\(global.count))", global),
            ("Simétricas & Referência (\(sym.count))", sym)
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
                        case .free: return 0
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
                    case .free:
                        Text("Modo Livre ativo: nenhuma escala está sendo projetada sobre o instrumento. Escolha Maqam, Escalas, Acordes, Ajnas ou Cadências acima para navegar pelo catálogo completo.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(p.muted)
                            .padding(.vertical, 24)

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
        .frame(minWidth: 640, idealWidth: 820, maxWidth: 960, minHeight: 480, idealHeight: 600, maxHeight: 740)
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
        .frame(minWidth: 640, idealWidth: 820, maxWidth: 960, minHeight: 480, idealHeight: 600, maxHeight: 740)
        .background(p.ground)
        .preferredColorScheme(p.isLight ? .light : .dark)
    }
}
