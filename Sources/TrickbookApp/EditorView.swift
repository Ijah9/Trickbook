import SwiftUI
import TrickCore

struct EditorView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft: Trick
    @State private var tagsText: String

    init(trick: Trick) {
        _draft = State(initialValue: trick)
        _tagsText = State(initialValue: trick.tags.joined(separator: ", "))
    }

    private var isNew: Bool { draft.id.isEmpty }
    private var canSave: Bool { !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                basics
                statement
                examples
                tutorial
                pitfalls
                practice
            }
            .formStyle(.grouped)
            .navigationTitle(isNew ? "New Trick" : "Edit Trick")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .frame(minWidth: 760, minHeight: 700)
    }

    private var basics: some View {
        Section("Basics") {
            TextField("Title", text: $draft.title)
            Picker("Category", selection: $draft.category) {
                ForEach(CategoryCatalog.all) { info in
                    Label(info.name, systemImage: info.symbol).tag(info.id)
                }
                if !CategoryCatalog.ids.contains(draft.category) {
                    Text(draft.category).tag(draft.category)
                }
            }
            Picker("Difficulty", selection: $draft.difficulty) {
                ForEach(1...5, id: \.self) { level in
                    Text("\(level)").tag(level)
                }
            }
            .pickerStyle(.segmented)
            TextField("Tags (comma separated)", text: $tagsText)
            TextField("Source (optional)", text: Binding(
                get: { draft.source ?? "" },
                set: { draft.source = $0.isEmpty ? nil : $0 }
            ))
        }
    }

    private var statement: some View {
        Section("Statement") {
            TextEditor(text: $draft.statement)
                .font(.body.monospaced())
                .frame(minHeight: 70)
            preview(draft.statement)
            Text("Wrap math in $…$ for inline LaTeX, or $$…$$ for display math.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var examples: some View {
        Section {
            ForEach(draft.examples.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Example \(index + 1)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(role: .destructive) {
                            guard draft.examples.indices.contains(index) else { return }
                            draft.examples.remove(at: index)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                    TextField("Prompt", text: $draft.examples[index].prompt)
                    TextField("Working (optional)", text: $draft.examples[index].work)
                    TextField("Answer", text: $draft.examples[index].answer)
                }
                .padding(.vertical, 4)
            }
            Button {
                draft.examples.append(TrickExample(prompt: "", answer: ""))
            } label: {
                Label("Add Example", systemImage: "plus")
            }
        } header: {
            Text("Examples")
        }
    }

    private var tutorial: some View {
        Section {
            ForEach(draft.tutorial.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Step \(index + 1)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(role: .destructive) {
                            guard draft.tutorial.indices.contains(index) else { return }
                            draft.tutorial.remove(at: index)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                    TextField("Title", text: $draft.tutorial[index].title)
                    TextEditor(text: $draft.tutorial[index].body)
                        .font(.body.monospaced())
                        .frame(minHeight: 55)
                    preview(draft.tutorial[index].body)
                }
                .padding(.vertical, 4)
            }
            Button {
                draft.tutorial.append(TutorialStep(title: "", body: ""))
            } label: {
                Label("Add Tutorial Step", systemImage: "plus")
            }
        } header: {
            Text("Tutorial")
        }
    }

    private var pitfalls: some View {
        Section("Pitfalls") {
            ForEach(draft.pitfalls.indices, id: \.self) { index in
                HStack {
                    TextField("Pitfall", text: $draft.pitfalls[index])
                    Button(role: .destructive) {
                        guard draft.pitfalls.indices.contains(index) else { return }
                        draft.pitfalls.remove(at: index)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }
            Button {
                draft.pitfalls.append("")
            } label: {
                Label("Add Pitfall", systemImage: "plus")
            }
        }
    }

    private var practice: some View {
        Section("Practice") {
            Picker("Drill generator", selection: Binding(
                get: { draft.practice?.generator ?? "" },
                set: { draft.practice = $0.isEmpty ? nil : PracticeSpec(generator: $0) }
            )) {
                Text("None").tag("")
                ForEach(PracticeRegistry.ordered, id: \.self) { name in
                    Text(name).tag(name)
                }
            }
            Text("Tricks with a generator can be drilled; all tricks can be reviewed as flashcards.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func preview(_ text: String) -> some View {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            MathRichText(text: text, fontSize: 13)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.secondary.opacity(0.07))
                )
        }
    }

    private func save() {
        var final = draft
        final.title = final.title.trimmingCharacters(in: .whitespacesAndNewlines)
        final.statement = final.statement.trimmingCharacters(in: .whitespacesAndNewlines)
        final.tags = tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        final.examples = final.examples.filter {
            !$0.prompt.trimmingCharacters(in: .whitespaces).isEmpty || !$0.answer.trimmingCharacters(in: .whitespaces).isEmpty
        }
        final.tutorial = final.tutorial.filter {
            !$0.title.trimmingCharacters(in: .whitespaces).isEmpty || !$0.body.trimmingCharacters(in: .whitespaces).isEmpty
        }
        final.pitfalls = final.pitfalls.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        store.upsert(final)
        dismiss()
    }
}
