import AppKit
import SwiftUI
import TrickCore
import UniformTypeIdentifiers

struct TrickDetailView: View {
    @EnvironmentObject private var store: LibraryStore
    let trick: Trick
    let onEdit: () -> Void
    let onPractice: () -> Void
    let onSelectRelated: (Trick.ID) -> Void

    @State private var confirmDelete = false

    private var related: [Trick] {
        trick.related.compactMap { store.trick(id: $0) }
    }

    private var reviewState: ReviewState {
        store.reviewState(for: trick.id)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if !trick.statement.isEmpty {
                    DetailSection(title: "The Trick", symbol: "sparkles") {
                        MathRichText(text: trick.statement, fontSize: 16)
                    }
                }
                if !trick.examples.isEmpty {
                    DetailSection(title: "Examples", symbol: "text.book.closed") {
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(Array(trick.examples.enumerated()), id: \.offset) { index, example in
                                if index > 0 { Divider() }
                                exampleView(example)
                            }
                        }
                    }
                }
                if !trick.tutorial.isEmpty {
                    DetailSection(title: "Tutorial", symbol: "graduationcap") {
                        VStack(alignment: .leading, spacing: 16) {
                            ForEach(Array(trick.tutorial.enumerated()), id: \.offset) { index, step in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 8) {
                                        Text("\(index + 1)")
                                            .font(.caption.bold())
                                            .frame(width: 18, height: 18)
                                            .background(Circle().fill(Color.accentColor.opacity(0.15)))
                                        Text(step.title).font(.headline)
                                    }
                                    MathRichText(text: step.body, fontSize: 14)
                                }
                            }
                        }
                    }
                }
                if !trick.pitfalls.isEmpty {
                    DetailSection(title: "Watch Out", symbol: "exclamationmark.triangle") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(trick.pitfalls.enumerated()), id: \.offset) { _, pitfall in
                                HStack(alignment: .top, spacing: 7) {
                                    Text("•").foregroundStyle(.orange)
                                    MathRichText(text: pitfall, fontSize: 14)
                                }
                            }
                        }
                    }
                }
                if !related.isEmpty {
                    DetailSection(title: "Related", symbol: "link") {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(related) { item in
                                Button { onSelectRelated(item.id) } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "arrow.turn.down.right")
                                        Text(item.title)
                                        Spacer()
                                        Text(CategoryCatalog.info(for: item.category).name)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                                .padding(.vertical, 3)
                            }
                        }
                    }
                }
                footer
            }
            .padding(24)
            .frame(maxWidth: 780, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .navigationTitle(trick.title)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { store.toggleFavorite(id: trick.id) } label: {
                    Label(trick.isFavorite ? "Unfavorite" : "Favorite",
                          systemImage: trick.isFavorite ? "star.fill" : "star")
                }
                .help("Toggle favorite")
                Menu {
                    if store.collections.isEmpty {
                        Text("No collections yet")
                    } else {
                        ForEach(store.collections) { collection in
                            Button {
                                store.toggle(trick.id, in: collection.id)
                            } label: {
                                Label(
                                    collection.name,
                                    systemImage: store.contains(trick.id, in: collection.id) ? "checkmark" : "folder"
                                )
                            }
                        }
                    }
                } label: {
                    Label("Collections", systemImage: "folder.badge.plus")
                }
                .help("Add to a collection")
                Menu {
                    Button("Copy as Markdown") { copyMarkdown() }
                    Button("Export Markdown…") { exportMarkdown() }
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .help("Share this trick")
                Button(action: onPractice) {
                    Label("Practice", systemImage: "graduationcap")
                }
                .help("Practice this trick")
                Button(action: onEdit) {
                    Label("Edit", systemImage: "pencil")
                }
                .help("Edit trick")
                Button(role: .destructive) { confirmDelete = true } label: {
                    Label("Delete", systemImage: "trash")
                }
                .help("Delete trick")
            }
        }
        .confirmationDialog("Delete “\(trick.title)”?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { store.delete(id: trick.id) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the trick and its review history from your library.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label(CategoryCatalog.info(for: trick.category).name,
                      systemImage: CategoryCatalog.info(for: trick.category).symbol)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.accentColor.opacity(0.12)))
                DifficultyDots(level: trick.difficulty)
                Spacer()
                if reviewState.isNew {
                    Text("New")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Due \(reviewState.due, style: .relative)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(trick.title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .textSelection(.enabled)
            if !trick.tags.isEmpty {
                FlowLayout(spacing: 6, lineSpacing: 6) {
                    ForEach(trick.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.secondary.opacity(0.12)))
                    }
                }
            }
        }
    }

    private func exampleView(_ example: TrickExample) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            MathRichText(text: example.prompt, fontSize: 15)
            if !example.work.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "arrow.turn.down.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                    MathRichText(text: example.work, fontSize: 14)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Answer")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                MathRichText(text: example.answer, fontSize: 15)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            if let source = trick.source, !source.isEmpty {
                Label(source, systemImage: "bookmark")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let updated = trick.updatedAt {
                Text("Updated \(updated.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 4)
    }

    private func copyMarkdown() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(trick.markdown(), forType: .string)
    }

    private func exportMarkdown() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        panel.nameFieldStringValue = "\(trick.id).md"
        panel.title = "Export Trick as Markdown"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? trick.markdown().write(to: url, atomically: true, encoding: .utf8)
    }
}

struct DetailSection<Content: View>: View {
    let title: String
    let symbol: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: symbol)
                .font(.headline)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06))
        )
    }
}
