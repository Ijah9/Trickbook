import SwiftUI
import TrickCore

struct PracticeView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss

    let startingTrickID: Trick.ID?

    @State private var queue: [Trick] = []
    @State private var index = 0
    @State private var problem: PracticeProblem?
    @State private var revealed = false
    @State private var completed = 0
    @State private var rng = SplitMix64(seed: UInt64(Date().timeIntervalSince1970))
    @State private var started = false
    @State private var mode: PracticeMode = .drills

    enum PracticeMode: String, CaseIterable, Identifiable {
        case drills = "Drills"
        case flashcards = "Flashcards"
        var id: String { rawValue }
    }

    private var current: Trick? {
        index < queue.count ? queue[index] : nil
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
            Divider()
            footer
        }
        .frame(width: 700, height: 580)
        .onAppear {
            guard !started else { return }
            started = true
            start()
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "graduationcap")
            Text("Practice").font(.headline)
            Picker("Mode", selection: $mode) {
                ForEach(PracticeMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 180)
            .onChange(of: mode) { _, _ in start() }
            Spacer()
            if !queue.isEmpty {
                Text("\(min(index + 1, queue.count)) of \(queue.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button("Done") { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(14)
    }

    @ViewBuilder
    private var content: some View {
        if queue.isEmpty {
            ContentUnavailableView(
                "Nothing to Practice",
                systemImage: "checkmark.seal",
                description: Text("Add a trick with a drill generator, or import a content pack.")
            )
        } else if let trick = current {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text(trick.title).font(.title3.bold())
                        Spacer()
                        Text(CategoryCatalog.info(for: trick.category).name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: Double(index), total: Double(queue.count))
                        .progressViewStyle(.linear)

                    if let problem {
                        MathView(latex: problem.prompt, fontSize: 28, display: true)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 10)
                        if !revealed, let hint = problem.hint {
                            Text(hint)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    } else if mode == .flashcards {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(trick.title).font(.title.bold())
                            Text("Recall the statement, when it applies, and a quick example.")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                    } else {
                        MathRichText(text: trick.statement, fontSize: 18)
                    }

                    if revealed {
                        solution
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(.green)
                Text("Session complete").font(.title2.bold())
                Text("\(completed) trick\(completed == 1 ? "" : "s") reviewed.")
                    .foregroundStyle(.secondary)
                Button("Practice Again") { start() }
                    .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var solution: some View {
        if let trick = current {
            VStack(alignment: .leading, spacing: 12) {
                if let problem {
                    Text("Solution").font(.headline)
                    ForEach(Array(problem.steps.enumerated()), id: \.offset) { stepIndex, step in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(stepIndex + 1)")
                                .font(.caption.bold())
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(Color.accentColor.opacity(0.15)))
                            MathRichText(text: step, fontSize: 14)
                        }
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("Answer").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        MathRichText(text: problem.answer, fontSize: 17)
                    }
                } else {
                    Text("Tutorial").font(.headline)
                    if mode == .flashcards {
                        MathRichText(text: trick.statement, fontSize: 16)
                    }
                    ForEach(Array(trick.tutorial.enumerated()), id: \.offset) { _, step in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(step.title).font(.subheadline.bold())
                            MathRichText(text: step.body, fontSize: 14)
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.07)))
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if current != nil {
                if !revealed {
                    Button(mode == .flashcards ? "Show Answer" : "Show Solution") { revealed = true }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.space, modifiers: [])
                } else {
                    ForEach(ReviewGrade.allCases, id: \.self) { grade in
                        Button(grade.label) { gradeCurrent(grade) }
                            .buttonStyle(.bordered)
                    }
                }
            }
            Spacer()
        }
        .padding(14)
    }

    private func start() {
        var seen: Set<Trick.ID> = []
        var ordered: [Trick] = []

        if let id = startingTrickID, let trick = store.trick(id: id) {
            ordered.append(trick)
            seen.insert(trick.id)
        }
        let due = store.dueTricks().filter { mode == .flashcards || $0.practice != nil }
        for trick in due where seen.insert(trick.id).inserted {
            ordered.append(trick)
        }
        for trick in store.tricks.shuffled()
        where (mode == .flashcards || trick.practice != nil) && seen.insert(trick.id).inserted {
            ordered.append(trick)
        }

        queue = Array(ordered.prefix(20))
        index = 0
        completed = 0
        loadProblem()
    }

    private func loadProblem() {
        revealed = false
        guard index < queue.count else {
            problem = nil
            return
        }
        if mode == .flashcards {
            problem = nil
            return
        }
        var generator = rng
        problem = PracticeRegistry.problem(for: queue[index], using: &generator)
        rng = generator
    }

    private func gradeCurrent(_ grade: ReviewGrade) {
        guard let trick = current else { return }
        store.review(id: trick.id, grade: grade)
        completed += 1
        index += 1
        loadProblem()
    }
}
