import SwiftUI
import TrickCore

enum SidebarItem: Hashable {
    case all
    case favorites
    case due
    case category(String)
}

struct EditorContext: Identifiable {
    let trick: Trick
    var id: String { trick.id.isEmpty ? "new" : trick.id }
}

struct RootView: View {
    @EnvironmentObject private var store: LibraryStore
    @State private var selection: SidebarItem? = .all
    @State private var query = ""
    @State private var editorContext: EditorContext?
    @State private var showPractice = false
    @State private var practiceStart: Trick.ID?

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
                .navigationSplitViewColumnWidth(min: 210, ideal: 235)
        } content: {
            TrickListView(
                tricks: filteredTricks,
                query: $query,
                title: contentTitle,
                onNew: newTrick
            )
            .navigationSplitViewColumnWidth(min: 280, ideal: 340)
        } detail: {
            if let id = store.selectedTrickID, let trick = store.trick(id: id) {
                TrickDetailView(
                    trick: trick,
                    onEdit: { editorContext = EditorContext(trick: trick) },
                    onPractice: {
                        practiceStart = trick.id
                        showPractice = true
                    },
                    onSelectRelated: { store.selectedTrickID = $0 }
                )
            } else {
                ContentUnavailableView(
                    "No Trick Selected",
                    systemImage: "function",
                    description: Text("Pick a trick from the list or create a new one.")
                )
            }
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: newTrick) {
                    Label("New Trick", systemImage: "plus")
                }
                .help("New trick (⌘N)")
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    practiceStart = nil
                    showPractice = true
                } label: {
                    Label("Practice", systemImage: "graduationcap")
                }
                .help("Practice due tricks")
            }
        }
        .sheet(item: $editorContext) { context in
            EditorView(trick: context.trick)
                .environmentObject(store)
        }
        .sheet(isPresented: $showPractice) {
            PracticeView(startingTrickID: practiceStart)
                .environmentObject(store)
        }
        .alert(
            "Trickbook",
            isPresented: Binding(
                get: { store.lastError != nil },
                set: { if !$0 { store.lastError = nil } }
            )
        ) {
            Button("OK", role: .cancel) { store.lastError = nil }
        } message: {
            Text(store.lastError ?? "")
        }
        .onChange(of: selection) { _, _ in
            query = ""
            if let first = filteredTricks.first {
                store.selectedTrickID = first.id
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .newTrick)) { _ in
            newTrick()
        }
        .onReceive(NotificationCenter.default.publisher(for: .practiceTricks)) { _ in
            practiceStart = nil
            showPractice = true
        }
    }

    private var filteredTricks: [Trick] {
        let base: [Trick]
        switch selection ?? .all {
        case .all: base = store.tricks
        case .favorites: base = store.favorites
        case .due: base = store.dueTricks()
        case .category(let category): base = store.tricks(in: category)
        }
        return TrickSearch.rank(base, query: query)
    }

    private var contentTitle: String {
        switch selection ?? .all {
        case .all: return "All Tricks"
        case .favorites: return "Favorites"
        case .due: return "Due Today"
        case .category(let category): return CategoryCatalog.info(for: category).name
        }
    }

    private func newTrick() {
        editorContext = EditorContext(
            trick: Trick(
                id: "",
                title: "",
                category: "mental-arithmetic",
                difficulty: 1,
                statement: ""
            )
        )
    }
}

struct SidebarView: View {
    @EnvironmentObject private var store: LibraryStore
    @Binding var selection: SidebarItem?

    var body: some View {
        List(selection: $selection) {
            Section("Library") {
                Label("All Tricks", systemImage: "books.vertical")
                    .badge(store.tricks.count)
                    .tag(SidebarItem.all)
                Label("Favorites", systemImage: "star")
                    .badge(store.favorites.count)
                    .tag(SidebarItem.favorites)
                Label("Due Today", systemImage: "clock")
                    .badge(store.dueCount())
                    .tag(SidebarItem.due)
            }
            Section("Categories") {
                let counts = store.categoryCounts()
                ForEach(CategoryCatalog.all.filter { (counts[$0.id] ?? 0) > 0 }) { info in
                    Label(info.name, systemImage: info.symbol)
                        .badge(counts[info.id] ?? 0)
                        .tag(SidebarItem.category(info.id))
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Trickbook")
    }
}
