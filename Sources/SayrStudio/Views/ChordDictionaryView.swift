import Combine
import SwiftUI

private final class ChordDictionaryVM: ObservableObject {
    @Published var activeTab: Int = 0 // 0 = Catálogo Completo, 1 = Construtor & Identificador
    @Published var searchText: String = ""
    @Published var selectedCategory: ChordCategory? = nil // nil = Todas as categorias agrupadas
    @Published var microFilter: Int = 0 // 0 = Todos, 1 = Microtonal ¼, 2 = 12-TET

    // Active chord inspection & builder state
    @Published var selectedIntervalsQ: [Int] = [0, 7, 14]
    @Published var selectedCatalogId: String? = "chord_neutral"
    @Published var localRootQ: Int = 0
    @Published var useCustomMatrix: Bool = false

    // Recipe builder state
    @Published var recipeQuality: ChordRecipeQuality = .neutral
    @Published var recipeSeventh: ChordRecipeSeventh = .none
    @Published var recipeExtensions: Set<ChordRecipeExtension> = []

    func syncFromRecipe() {
        useCustomMatrix = false
        selectedIntervalsQ = ChordDictionaryEngine.buildRecipe(
            quality: recipeQuality,
            seventh: recipeSeventh,
            extensions: recipeExtensions
        )
        let id = ChordDictionaryEngine.identify(intervalsQ: selectedIntervalsQ, rootQ: localRootQ)
        selectedCatalogId = id.matchedCatalogId
    }

    func selectCatalogChord(_ chord: ChordDefinition) {
        useCustomMatrix = false
        selectedCatalogId = chord.id
        selectedIntervalsQ = ChordDictionaryEngine.normalizeIntervals(chord.intervalsQ)
    }

    func togglePitchClass(_ q: Int) {
        guard q != 0 else { return } // Root always included
        useCustomMatrix = true
        var set = Set(selectedIntervalsQ)
        if set.contains(q) {
            set.remove(q)
        } else {
            set.insert(q)
        }
        selectedIntervalsQ = ChordDictionaryEngine.normalizeIntervals(Array(set))
        let id = ChordDictionaryEngine.identify(intervalsQ: selectedIntervalsQ, rootQ: localRootQ)
        selectedCatalogId = id.matchedCatalogId
    }
}

struct ChordDictionaryView: View {
    @ObservedObject var state: StudioState
    @StateObject private var vm = ChordDictionaryVM()

    private var identification: ChordIdentification {
        ChordDictionaryEngine.identify(intervalsQ: vm.selectedIntervalsQ, rootQ: vm.localRootQ)
    }

    private var equivalents: [ChordEquivalent] {
        ChordDictionaryEngine.findEquivalentsAndInversions(intervalsQ: vm.selectedIntervalsQ, rootQ: vm.localRootQ)
    }

    private var compatibleModes: [CompatibleModeMatch] {
        ChordDictionaryEngine.findCompatibleModes(intervalsQ: vm.selectedIntervalsQ, maqamat: state.allMaqamat)
    }

    var body: some View {
        let p = state.palette
        let arch = state.architecture
        let id = identification

        ZStack {
            Color.black.opacity(p.isLight ? 0.36 : 0.62)
                .ignoresSafeArea()
                .onTapGesture { state.chordDictionaryOpen = false }

            VStack(spacing: 0) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "pianokeys.inverse")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(p.brass)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(p.brass.opacity(0.16)))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("DICIONÁRIO DE ACORDES & EQUIVALENTES · 12-TET & 24-TET")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.3)
                            .foregroundStyle(p.brass)
                        Text("Catálogo completo (\(MicrotonalTheory.chordsCatalog.count)), construtor interativo, inversões e modos compatíveis")
                            .font(.system(size: 12.5, weight: .semibold, design: arch.headingDesign))
                            .foregroundStyle(p.ink)
                    }

                    Spacer()

                    // Mode Switcher
                    HStack(spacing: 4) {
                        modeTabButton("Catálogo Completo (\(MicrotonalTheory.chordsCatalog.count))", icon: "square.grid.2x2", active: vm.activeTab == 0, palette: p) {
                            vm.activeTab = 0
                        }
                        modeTabButton("Construtor & Identificador", icon: "slider.horizontal.3", active: vm.activeTab == 1, palette: p) {
                            vm.activeTab = 1
                        }
                    }

                    Button {
                        state.chordDictionaryOpen = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(p.muted)
                    }
                    .buttonStyle(.plain)
                    .help("Fechar (Esc)")
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 13)
                .background(p.elevated)

                Divider().overlay(p.line.opacity(0.6))

                // Root Bar (synced with StudioState or custom)
                HStack(spacing: 8) {
                    Text("TÔNICA")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(MicrotonalTheory.roots) { r in
                                let active = vm.localRootQ == r.id
                                Button {
                                    vm.localRootQ = r.id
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

                    Spacer(minLength: 8)

                    HStack(spacing: 6) {
                        Button {
                            state.playChordStrum(intervalsQ: vm.selectedIntervalsQ, rootQ: vm.localRootQ)
                        } label: {
                            Label("Strum", systemImage: "waveform")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(p.brass)
                        .controlSize(.small)

                        Button {
                            state.playChordArpeggio(intervalsQ: vm.selectedIntervalsQ, rootQ: vm.localRootQ)
                        } label: {
                            Label("Arpejo", systemImage: "play.fill")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button {
                            state.rootQ = vm.localRootQ
                            state.applyChordFromDictionary(
                                intervalsQ: vm.selectedIntervalsQ,
                                name: "\(id.symbol) (\(id.name))",
                                catalogId: id.matchedCatalogId
                            )
                            state.chordDictionaryOpen = false
                        } label: {
                            Label("Destacar no App", systemImage: "sparkles")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(p.ground.opacity(0.96))

                Divider().overlay(p.line.opacity(0.5))

                // Main Split Body: Left = Catalog or Builder, Right = Live Identification + Equivalents + Compatible Modes
                HStack(spacing: 0) {
                    // LEFT PANE
                    Group {
                        if vm.activeTab == 0 {
                            catalogPane(palette: p, arch: arch)
                        } else {
                            builderPane(palette: p, arch: arch)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Divider().overlay(p.line.opacity(0.6))

                    // RIGHT INSPECTOR PANE
                    inspectorPane(id: id, palette: p, arch: arch)
                        .frame(width: 340)
                        .frame(maxHeight: .infinity)
                        .background(p.ground.opacity(0.75))
                }
            }
            .frame(minWidth: 760, idealWidth: 1020, maxWidth: 1280, minHeight: 540, idealHeight: 670, maxHeight: 840)
            .background(p.ground)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(p.brass.opacity(0.42), lineWidth: 1.2))
            .shadow(color: Color.black.opacity(0.45), radius: 34, y: 14)
        }
        .onAppear {
            vm.localRootQ = state.rootQ
            if let current = MicrotonalTheory.chordsCatalog.first(where: { $0.id == state.selectedChordId }) {
                vm.selectCatalogChord(current)
            }
        }
    }

    // MARK: - Left Pane 1: Full Categorized Catalog

    private func catalogPane(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let q = vm.searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let groups = ChordDictionaryEngine.categorizedCatalog()
            .filter { vm.selectedCategory == nil || $0.category == vm.selectedCategory }
            .compactMap { entry -> (category: ChordCategory, items: [ChordDefinition])? in
                let filtered = entry.items.filter { ch in
                    let isMicro = ch.intervalsQ.contains { $0 % 2 != 0 }
                    if vm.microFilter == 1 && !isMicro { return false }
                    if vm.microFilter == 2 && isMicro { return false }
                    if q.isEmpty { return true }
                    return ch.name.lowercased().contains(q)
                        || ch.shortSymbol.lowercased().contains(q)
                        || ch.description.lowercased().contains(q)
                        || ch.bridgeText.lowercased().contains(q)
                }
                return filtered.isEmpty ? nil : (entry.category, filtered)
            }

        return VStack(alignment: .leading, spacing: 10) {
            // Search + Microtonal filter
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(p.muted)
                    TextField("Buscar acorde, cifra (m7, maj7, dim, Rast7, Hijaz)...", text: $vm.searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.ink)
                    if !vm.searchText.isEmpty {
                        Button { vm.searchText = "" } label: {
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

                HStack(spacing: 4) {
                    pillButton("Todos", active: vm.microFilter == 0, tint: p.brass, palette: p) { vm.microFilter = 0 }
                    pillButton("¼ Tom", active: vm.microFilter == 1, tint: p.micro, palette: p) { vm.microFilter = 1 }
                    pillButton("12-TET", active: vm.microFilter == 2, tint: p.accentBlue, palette: p) { vm.microFilter = 2 }
                }
            }

            // Category Pills (includes "Todas as Categorias")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    pillButton("Todas as Categorias (\(MicrotonalTheory.chordsCatalog.count))", active: vm.selectedCategory == nil, tint: p.brass, palette: p) {
                        vm.selectedCategory = nil
                    }
                    ForEach(ChordCategory.allCases) { cat in
                        let count = MicrotonalTheory.chordsCatalog.filter { ChordDictionaryEngine.category(for: $0) == cat }.count
                        pillButton("\(cat.rawValue) (\(count))", active: vm.selectedCategory == cat, tint: p.accentBlue, palette: p) {
                            vm.selectedCategory = cat
                        }
                    }
                }
            }

            // Grouped Full List
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(groups, id: \.category.id) { group in
                        VStack(alignment: .leading, spacing: 7) {
                            HStack(spacing: 6) {
                                Text(group.category.rawValue.uppercased())
                                    .font(.system(size: 9.5, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(group.category == .microtonal ? p.micro : p.brass)
                                Text("\(group.items.count)")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.muted)
                                Spacer()
                            }

                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 7) {
                                ForEach(group.items) { ch in
                                    let isSel = vm.selectedCatalogId == ch.id
                                    let isMicro = ch.intervalsQ.contains { $0 % 2 != 0 }
                                    let rootLbl = MicrotonalTheory.pitchClassLabel(forQuarterTone: vm.localRootQ)
                                    let fullSym = "\(rootLbl)\(ch.shortSymbol)"
                                    let noteNames = ch.intervalsQ.map { MicrotonalTheory.pitchClassLabel(forQuarterTone: vm.localRootQ + $0) }.joined(separator: " ")

                                    HStack(spacing: 8) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 5) {
                                                Text(fullSym)
                                                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                                                    .foregroundStyle(isSel ? p.brass : p.ink)
                                                Text(ch.name)
                                                    .font(.system(size: 11.5, weight: .semibold, design: arch.headingDesign))
                                                    .foregroundStyle(p.ink.opacity(0.9))
                                                    .lineLimit(1)
                                                Spacer(minLength: 2)
                                                if isMicro {
                                                    Text("¼")
                                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                                        .padding(.horizontal, 4.5)
                                                        .padding(.vertical, 1)
                                                        .background(Capsule().fill(p.micro.opacity(0.18)))
                                                        .foregroundStyle(p.micro)
                                                }
                                            }
                                            Text("\(ch.degrees.joined(separator: " – "))  ·  \(noteNames)")
                                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                                .foregroundStyle(p.brass.opacity(0.92))
                                                .lineLimit(1)
                                            Text(ch.description)
                                                .font(.system(size: 9.5))
                                                .foregroundStyle(p.muted)
                                                .lineLimit(1)
                                        }

                                        Button {
                                            vm.selectCatalogChord(ch)
                                            state.playChordStrum(intervalsQ: ch.intervalsQ, rootQ: vm.localRootQ)
                                        } label: {
                                            Image(systemName: "play.fill")
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(isSel ? p.ground : p.brass)
                                                .frame(width: 24, height: 24)
                                                .background(Circle().fill(isSel ? p.brass : p.brass.opacity(0.15)))
                                        }
                                        .buttonStyle(.plain)
                                        .help("Ouvir acorde")
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(isSel ? p.brass.opacity(p.isLight ? 0.14 : 0.18) : p.ink.opacity(p.isLight ? 0.035 : 0.055)))
                                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(isSel ? p.brass.opacity(0.72) : p.ink.opacity(0.10), lineWidth: isSel ? 1.2 : 0.8))
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        vm.selectCatalogChord(ch)
                                        state.playChordArpeggio(intervalsQ: ch.intervalsQ, rootQ: vm.localRootQ)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.trailing, 4)
            }
        }
        .padding(16)
    }

    // MARK: - Left Pane 2: Interactive 12-TET & 24-TET Chord Builder & Identifier

    private func builderPane(palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 14) {
                // 1. Recipe Quality
                VStack(alignment: .leading, spacing: 6) {
                    Text("1. QUALIDADE BASE")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.brass)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 6)], spacing: 6) {
                        ForEach(ChordRecipeQuality.allCases) { qual in
                            let active = !vm.useCustomMatrix && vm.recipeQuality == qual
                            pillButton(qual.rawValue, active: active, tint: qual == .neutral ? p.micro : p.brass, palette: p) {
                                vm.recipeQuality = qual
                                vm.syncFromRecipe()
                                state.playChordStrum(intervalsQ: vm.selectedIntervalsQ, rootQ: vm.localRootQ)
                            }
                        }
                    }
                }

                // 2. Seventh / Sixth
                VStack(alignment: .leading, spacing: 6) {
                    Text("2. SÉTIMA / SEXTA")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.accentBlue)
                    HStack(spacing: 6) {
                        ForEach(ChordRecipeSeventh.allCases) { sev in
                            let active = !vm.useCustomMatrix && vm.recipeSeventh == sev
                            pillButton(sev.rawValue, active: active, tint: sev == .neutral7 ? p.micro : p.accentBlue, palette: p) {
                                vm.recipeSeventh = sev
                                vm.syncFromRecipe()
                                state.playChordStrum(intervalsQ: vm.selectedIntervalsQ, rootQ: vm.localRootQ)
                            }
                        }
                    }
                }

                // 3. Extensions
                VStack(alignment: .leading, spacing: 6) {
                    Text("3. EXTENSÕES & TENSÕES")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.ink)
                    HStack(spacing: 6) {
                        ForEach(ChordRecipeExtension.allCases) { ext in
                            let active = !vm.useCustomMatrix && vm.recipeExtensions.contains(ext)
                            pillButton(ext.rawValue, active: active, tint: ext == .neutral9 ? p.micro : p.brass, palette: p) {
                                if vm.recipeExtensions.contains(ext) {
                                    vm.recipeExtensions.remove(ext)
                                } else {
                                    vm.recipeExtensions.insert(ext)
                                }
                                vm.syncFromRecipe()
                                state.playChordStrum(intervalsQ: vm.selectedIntervalsQ, rootQ: vm.localRootQ)
                            }
                        }
                    }
                }

                Divider().overlay(p.line.opacity(0.5))

                // 4. Direct 24-TET Quarter-Tone Interval Matrix
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text("4. MATRIZ LIVRE 24-TET (CLIQUE PARA ATIVAR/DESATIVAR QUALQUER QUARTO DE TOM)")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(p.micro)
                        Spacer()
                        Button("Resetar para Tríade") {
                            vm.recipeQuality = .maj
                            vm.recipeSeventh = .none
                            vm.recipeExtensions.removeAll()
                            vm.syncFromRecipe()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 8), spacing: 6) {
                        ForEach(0..<24, id: \.self) { relQ in
                            let active = vm.selectedIntervalsQ.contains(relQ)
                            let isMicro = relQ % 2 != 0
                            let noteName = MicrotonalTheory.pitchClassLabel(forQuarterTone: vm.localRootQ + relQ)
                            let ivLbl = relQ == 0 ? "1" : MicrotonalTheory.intervalShortLabel(forRelativeQ: relQ)

                            Button {
                                vm.togglePitchClass(relQ)
                                state.playNote(quarterTone: state.playbackBaseOctaveQ(rootQ: vm.localRootQ, isChord: true) + vm.localRootQ + relQ, velocity: 0.80, recordToMotif: false)
                            } label: {
                                VStack(spacing: 2) {
                                    Text(ivLbl)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    Text(noteName)
                                        .font(.system(size: 9, design: .monospaced))
                                        .opacity(0.85)
                                    Text("+\(relQ * 50)¢")
                                        .font(.system(size: 7.5, design: .monospaced))
                                        .opacity(0.7)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(active ? (relQ == 0 ? p.brass : (isMicro ? p.micro : p.accentBlue)) : p.ink.opacity(p.isLight ? 0.04 : 0.07))
                                )
                                .foregroundStyle(active ? p.ground : (isMicro ? p.micro : p.ink))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(active ? Color.clear : (isMicro ? p.micro.opacity(0.32) : p.ink.opacity(0.12)), lineWidth: 0.8)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    // MARK: - Right Inspector Pane (Identification + Equivalents + Compatible Modes)

    private func inspectorPane(id: ChordIdentification, palette p: SayrPalette, arch: SayrArchitecture) -> some View {
        let eqs = equivalents
        let modes = compatibleModes
        let absNotes = vm.selectedIntervalsQ.map { MicrotonalTheory.pitchClassLabel(forQuarterTone: vm.localRootQ + $0) }

        return ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 14) {
                // Active Chord Card
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(id.symbol)
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .foregroundStyle(p.brass)
                        Spacer()
                        Text(id.isMicrotonal ? "24-TET ¼ TOM" : "12-TET")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill((id.isMicrotonal ? p.micro : p.accentBlue).opacity(0.18)))
                            .foregroundStyle(id.isMicrotonal ? p.micro : p.accentBlue)
                    }
                    Text(id.name)
                        .font(.system(size: 13.5, weight: .semibold, design: arch.headingDesign))
                        .foregroundStyle(p.ink)
                    Text(id.description)
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.muted)

                    HStack(spacing: 4) {
                        ForEach(Array(zip(id.degrees, absNotes).enumerated()), id: \.offset) { _, pair in
                            VStack(spacing: 1) {
                                Text(pair.1)
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(p.ink)
                                Text(pair.0)
                                    .font(.system(size: 8.5, design: .monospaced))
                                    .foregroundStyle(p.brass)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 7).fill(p.ink.opacity(p.isLight ? 0.05 : 0.08)))
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.elevated))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.brass.opacity(0.35), lineWidth: 0.9))

                // Equivalents & Inversions
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text("EQUIVALENTES & INVERSÕES (\(eqs.count))")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(p.brass)
                        Spacer()
                    }

                    if eqs.isEmpty {
                        Text("Adicione pelo menos 2 intervalos para calcular inversões e acordes equivalentes.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                    } else {
                        ForEach(eqs) { eq in
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(eq.symbol)
                                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                                        .foregroundStyle(p.ink)
                                    Text(eq.relation)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                Button {
                                    state.playChordStrum(intervalsQ: eq.intervalsQ, rootQ: eq.rootQ)
                                } label: {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 9))
                                        .foregroundStyle(p.brass)
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(p.brass.opacity(0.16)))
                                }
                                .buttonStyle(.plain)
                                .help("Ouvir equivalente / inversão")
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 9).fill(p.ink.opacity(p.isLight ? 0.035 : 0.06)))
                        }
                    }
                }

                // Compatible Maqamat & Scales
                VStack(alignment: .leading, spacing: 7) {
                    Text("MAQAMAT & ESCALAS COMPATÍVEIS (\(modes.count))")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(p.accentBlue)

                    if modes.isEmpty {
                        Text("Combinação cromática/microtonal rara fora dos modos padrão.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(p.muted)
                    } else {
                        ForEach(modes.prefix(18)) { m in
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 1.5) {
                                    HStack(spacing: 5) {
                                        Text(m.name)
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(p.ink)
                                            .lineLimit(1)
                                        if m.isMicrotonal {
                                            Text("¼")
                                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                                .foregroundStyle(p.micro)
                                        }
                                    }
                                    Text(m.subtitle)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(p.muted)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                Button("Aplicar") {
                                    state.rootQ = vm.localRootQ
                                    if m.kind == .maqam {
                                        state.entityMode = .maqam
                                        state.maqamId = m.entityId
                                    } else {
                                        state.entityMode = .scale
                                        state.selectedScaleId = m.entityId
                                    }
                                    state.highlightedChordId = id.matchedCatalogId ?? "custom_dict"
                                    state.highlightedChordSteps = Set(ChordDictionaryEngine.normalizeIntervals(vm.selectedIntervalsQ))
                                    state.syncDrone()
                                    state.persistPrefs()
                                    state.chordDictionaryOpen = false
                                    state.whisper("\(m.name) aplicado com destaque de \(id.symbol)")
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 9).fill(p.ink.opacity(p.isLight ? 0.035 : 0.06)))
                        }
                    }
                }
            }
            .padding(14)
        }
    }

    private func modeTabButton(_ title: String, icon: String, active: Bool, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10.5))
                Text(title)
                    .font(.system(size: 11, weight: active ? .semibold : .medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(Capsule().fill(active ? p.brass.opacity(p.isLight ? 0.18 : 0.24) : p.ink.opacity(p.isLight ? 0.04 : 0.07)))
            .overlay(Capsule().stroke(active ? p.brass.opacity(0.65) : p.ink.opacity(0.10), lineWidth: 0.85))
            .foregroundStyle(active ? p.brass : p.ink)
        }
        .buttonStyle(.plain)
    }

    private func pillButton(_ title: String, active: Bool, tint: Color, palette p: SayrPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                .padding(.horizontal, 9)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(active ? tint.opacity(p.isLight ? 0.18 : 0.24) : p.ink.opacity(p.isLight ? 0.04 : 0.06)))
                .overlay(Capsule().stroke(active ? tint.opacity(0.62) : p.ink.opacity(0.10), lineWidth: 0.8))
                .foregroundStyle(active ? tint : p.ink)
        }
        .buttonStyle(.plain)
    }
}
