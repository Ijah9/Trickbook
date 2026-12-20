import AppKit
import SwiftUI
import TrickCore
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: LibraryStore
    @State private var message: String?

    var body: some View {
        Form {
            Section("Library") {
                LabeledContent("Location") {
                    HStack(spacing: 8) {
                        Text(store.home.path)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundStyle(.secondary)
                        Button("Reveal") {
                            NSWorkspace.shared.activateFileViewerSelecting([store.home])
                        }
                    }
                }
                Button("Export Library…") { exportLibrary() }
                Button("Export as Markdown…") { exportMarkdown() }
                Button("Import Content Pack…") { importPack() }
                Button("Restore Seed Content") {
                    let count = store.restoreSeedContent()
                    message = "Restored \(count) missing trick\(count == 1 ? "" : "s")."
                }
                Button("Reset Review History", role: .destructive) {
                    store.resetReviews()
                    message = "Review history cleared."
                }
            }
            Section("About") {
                LabeledContent("Trickbook", value: "0.1.0")
                Text("An offline library of math tricks, worked examples and tutorials. No network access, no tracking.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Text("Code MIT · Seed content CC BY-SA 4.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let message {
                Section {
                    Text(message).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 540, height: 400)
    }

    private func exportLibrary() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "trickbook-library.json"
        panel.title = "Export Library"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.exportAll(to: url)
            message = "Exported \(store.tricks.count) tricks."
        } catch {
            message = error.localizedDescription
        }
    }

    private func importPack() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.title = "Import Content Pack"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let result = try store.importPack(from: url)
            message = "Imported \(result.added) new and \(result.updated) updated tricks."
        } catch {
            message = error.localizedDescription
        }
    }

    private func exportMarkdown() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        panel.nameFieldStringValue = "trickbook-library.md"
        panel.title = "Export Library as Markdown"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.exportMarkdown(to: url)
            message = "Exported \(store.tricks.count) tricks as Markdown."
        } catch {
            message = error.localizedDescription
        }
    }
}
