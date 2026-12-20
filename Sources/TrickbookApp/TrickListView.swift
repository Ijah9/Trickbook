import SwiftUI
import TrickCore

struct TrickListView: View {
    @EnvironmentObject private var store: LibraryStore
    let tricks: [Trick]
    @Binding var query: String
    let title: String
    let onNew: () -> Void

    var body: some View {
        List(selection: $store.selectedTrickID) {
            ForEach(tricks) { trick in
                TrickRow(trick: trick)
                    .tag(trick.id)
            }
        }
        .listStyle(.inset)
        .navigationTitle(title)
        .searchable(text: $query, placement: .toolbar, prompt: "Search title, tags, examples")
        .overlay {
            if tricks.isEmpty {
                if query.isEmpty {
                    ContentUnavailableView(
                        "Nothing Here Yet",
                        systemImage: "tray",
                        description: Text("Create a trick with the + button, or restore the seed content in Settings.")
                    )
                } else {
                    ContentUnavailableView.search(text: query)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: onNew) {
                    Label("New Trick", systemImage: "square.and.pencil")
                }
                .help("New trick")
            }
        }
    }
}

struct TrickRow: View {
    @EnvironmentObject private var store: LibraryStore
    let trick: Trick

    private var due: Bool {
        SpacedRepetition.isDue(store.reviewState(for: trick.id))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(trick.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if trick.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }
                if due {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 8) {
                Text(CategoryCatalog.info(for: trick.category).name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                DifficultyDots(level: trick.difficulty)
            }
        }
        .padding(.vertical, 4)
    }
}

struct DifficultyDots: View {
    let level: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...5, id: \.self) { index in
                Circle()
                    .fill(index <= level ? Color.accentColor : Color.secondary.opacity(0.25))
                    .frame(width: 5, height: 5)
            }
        }
        .accessibilityLabel("Difficulty \(level) of 5")
    }
}
