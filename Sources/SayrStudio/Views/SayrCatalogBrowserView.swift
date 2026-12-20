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

    private var orderedEntityModes: [EntityMode] {
        switch state.effectiveInstrumentPortal() {
        case .fretlab, .basslab:
            return [.free, .scale, .chord, .maqam, .cadence, .jins]
        case .microlab:
            return [.free, .maqam, .scale, .jins, .chord, .cadence]
        default:
            return [.free, .maqam, .jins, .scale, .chord, .cadence]
        }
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
            // 1. Entity Mode Category Bar with Live Counts (ordem idiomática por instrumento)
            HStack(spacing: 5) {
                ForEach(orderedEntityModes) { mode in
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
                        ForEach(orderedEntityModes.filter { $0 != .free }, id: \.self) { quickMode in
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

