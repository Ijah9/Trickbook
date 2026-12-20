import Darwin
import Foundation
import TrickCore

// A dependency-free headless check runner. `swift run TrickbookCheck`.

var checks = 0
var failures = 0

func check(_ condition: Bool, _ message: @autoclosure () -> String) {
    checks += 1
    if !condition {
        failures += 1
        print("FAIL: \(message())")
    }
}

func section(_ name: String) {
    print("• \(name)")
}

// MARK: Seed corpus

section("seed corpus")
do {
    let tricks = try SeedContent.load()
    check(tricks.count >= 80, "expected at least 80 tricks, got \(tricks.count)")
    check(Set(tricks.map(\.id)).count == tricks.count, "seed ids are not unique")

    let issues = ContentValidator.validate(tricks)
    let errors = issues.filter { $0.severity == .error }
    let warnings = issues.filter { $0.severity == .warning }
    check(errors.isEmpty, "seed errors: \(errors)")
    check(warnings.isEmpty, "seed warnings: \(warnings)")

    let categories = Set(tricks.map(\.category))
    check(categories.count >= 10, "expected at least 10 categories, got \(categories.count)")
    for category in categories {
        check(CategoryCatalog.info(for: category).symbol != "tag",
              "category '\(category)' is missing from the catalog")
    }
} catch {
    check(false, "seed load failed: \(error)")
}

// MARK: Practice generators

section("practice generators")
for name in PracticeRegistry.ordered {
    var rng = SplitMix64(seed: 42)
    guard let problem = PracticeRegistry.problem(generator: name, using: &rng) else {
        check(false, "generator \(name) returned nil")
        continue
    }
    check(!problem.prompt.isEmpty, "generator \(name) has an empty prompt")
    check(!problem.answer.isEmpty, "generator \(name) has an empty answer")
    check(!problem.steps.isEmpty, "generator \(name) has no steps")

    var a = SplitMix64(seed: 99)
    var b = SplitMix64(seed: 99)
    check(PracticeRegistry.problem(generator: name, using: &a)
          == PracticeRegistry.problem(generator: name, using: &b),
          "generator \(name) is not deterministic for a fixed seed")
}

do {
    var rng = SplitMix64(seed: 7)
    for _ in 0..<40 {
        guard let problem = PracticeRegistry.problem(generator: "mult11", using: &rng),
              let n = Int(problem.prompt.split(separator: " ").first ?? ""),
              let answer = Int(problem.answer) else {
            check(false, "unexpected mult11 output")
            break
        }
        check(answer == n * 11, "mult11: \(n) × 11 gave \(answer)")
    }

    var rng2 = SplitMix64(seed: 11)
    for _ in 0..<40 {
        guard let problem = PracticeRegistry.problem(generator: "squareEnding5", using: &rng2),
              let n = Int(problem.prompt.dropLast(2)),
              let answer = Int(problem.answer) else {
            check(false, "unexpected squareEnding5 output")
            break
        }
        check(n % 10 == 5, "squareEnding5 produced \(n)")
        check(answer == n * n, "squareEnding5: \(n)² gave \(answer)")
    }
}

// MARK: Search

section("search")
do {
    let tricks = try SeedContent.load()
    check(TrickSearch.rank(tricks, query: "multiply by 11").first?.id == "mult-by-11",
          "title match should rank first")
    check(TrickSearch.rank(tricks, query: "kaprekar").contains { $0.id == "kaprekar-6174" },
          "tag/tutorial search missed kaprekar")
    check(TrickSearch.rank(tricks, query: "mod-9").contains { $0.id == "casting-out-nines" },
          "tag search missed casting-out-nines")
    check(TrickSearch.rank(tricks, query: "KAPREKAR").map(\.id)
          == TrickSearch.rank(tricks, query: "kaprekar").map(\.id),
          "search should be case-insensitive")
    check(TrickSearch.rank(tricks, query: "kaprekar zzzznotfound").isEmpty,
          "all query tokens should be required")
}

// MARK: Scheduler

section("spaced repetition")
do {
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    var state = ReviewState()
    state = SpacedRepetition.review(state, grade: .good, now: now)
    check(state.repetitions == 1 && state.intervalDays == 1, "first good review should be 1 day")
    state = SpacedRepetition.review(state, grade: .good, now: now)
    check(state.repetitions == 2 && state.intervalDays == 6, "second good review should be 6 days")
    state = SpacedRepetition.review(state, grade: .good, now: now)
    check(state.repetitions == 3 && state.intervalDays >= 6, "third good review should grow")

    state = SpacedRepetition.review(state, grade: .again, now: now)
    check(state.repetitions == 0 && state.lapses == 1 && state.intervalDays == 0,
          "a failure should reset the card")
    check(state.due.timeIntervalSince(now) <= 601, "a failed card should come back within ten minutes")

    var floored = ReviewState()
    for _ in 0..<20 { floored = SpacedRepetition.review(floored, grade: .again, now: now) }
    check(abs(floored.ease - 1.3) < 0.0001, "ease should floor at 1.3")
}

// MARK: Validation & coding

section("validation and coding")
do {
    let a = Trick(id: "a", title: "A", category: "algebra", statement: "x", related: ["missing"])
    let b = Trick(id: "a", title: "B", category: "algebra", statement: "y")
    let issues = ContentValidator.validate([a, b])
    check(issues.contains { $0.message.contains("Duplicate") }, "duplicate ids should be caught")
    check(issues.contains { $0.message.contains("not found") }, "dangling related ids should be caught")

    check(ContentValidator.balancedMathDelimiters("$x^2$ and $y$"), "balanced delimiters")
    check(!ContentValidator.balancedMathDelimiters("$x^2 and $y$"), "unbalanced delimiters")
    check(ContentValidator.balancedMathDelimiters("\\$5 and \\$6"), "escaped dollars")

    let json = #"{"id":"x","title":"X","statement":"$1+1$"}"#.data(using: .utf8)!
    let trick = try JSONDecoder().decode(Trick.self, from: json)
    check(trick.category == "recreational", "default category")
    check(trick.difficulty == 1, "default difficulty")
    check(!trick.isFavorite, "default favorite")
    check(trick.examples.isEmpty, "default examples")

    let packed = Trick(id: "x", title: "X", category: "algebra", statement: "$x$",
                       examples: [TrickExample(prompt: "$1$", work: "$1$", answer: "$1$")],
                       tutorial: [TutorialStep(title: "T", body: "$x$")])
    let data = try JSONEncoder().encode(TrickPack(name: "test", tricks: [packed]))
    let decoded = try JSONDecoder().decode(TrickPack.self, from: data)
    check(decoded.tricks.first == packed, "pack round trip")
}

// MARK: Statistics

section("statistics")
do {
    let calendar = Calendar(identifier: .gregorian)
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    let t1 = Trick(id: "s1", title: "S1", category: "algebra", statement: "x")
    let t2 = Trick(id: "s2", title: "S2", category: "geometry", statement: "y")
    let history = [
        ReviewEvent(trickID: "s1", grade: 4, date: now),
        ReviewEvent(trickID: "s1", grade: 1, date: calendar.date(byAdding: .day, value: -1, to: now)!),
        ReviewEvent(trickID: "s2", grade: 5, date: calendar.date(byAdding: .day, value: -2, to: now)!),
    ]
    let states = [
        "s1": ReviewState(intervalDays: 1, repetitions: 1, due: now, lastReviewed: now),
        "s2": ReviewState(intervalDays: 1, repetitions: 1,
                          due: calendar.date(byAdding: .day, value: 2, to: now)!, lastReviewed: now),
    ]
    let summary = PracticeStatistics.summarize(
        history: history, reviews: states, tricks: [t1, t2], now: now, calendar: calendar
    )
    check(summary.totalReviews == 3, "total reviews")
    check(summary.uniqueTricks == 2, "unique tricks")
    check(summary.streakDays == 3, "streak across three days, got \(summary.streakDays)")
    check(abs(summary.accuracy - 2.0 / 3.0) < 0.0001, "accuracy counts a fail correctly")
    check(summary.dueNow == 1, "only s1 is due now, got \(summary.dueNow)")
    check(summary.reviewsByDay.count == 14, "14-day review window")
    check(summary.reviewsByDay.last?.count == 1, "today's review count")
    check(summary.dueForecast.count == 7, "7-day forecast")
    check(summary.dueForecast.first?.count == 1, "s1 due today")
    check(summary.dueForecast[2].count == 1, "s2 due in two days")
    check(summary.categories.first(where: { $0.id == "algebra" })?.reviewed == 1, "algebra progress")

    let empty = PracticeStatistics.summarize(history: [], reviews: [:], tricks: [], now: now)
    check(empty.totalReviews == 0 && empty.streakDays == 0, "empty summary")

    let collection = TrickCollection(name: "Interview", trickIDs: ["a", "b"])
    let collectionData = try JSONEncoder().encode(collection)
    check(try JSONDecoder().decode(TrickCollection.self, from: collectionData) == collection,
          "collection round trip")
}

// MARK: Markdown export

section("markdown export")
do {
    let trick = Trick(
        id: "md",
        title: "Sample Trick",
        category: "algebra",
        difficulty: 2,
        tags: ["tag"],
        statement: "$x^2$",
        examples: [TrickExample(prompt: "$2+2$", work: "add", answer: "$4$")],
        tutorial: [TutorialStep(title: "Why", body: "$2+2=4$")],
        pitfalls: ["mind the sign"],
        source: "Folklore"
    )
    let markdown = trick.markdown()
    check(markdown.hasPrefix("# Sample Trick"), "markdown title")
    check(markdown.contains("## Examples"), "markdown examples heading")
    check(markdown.contains("Answer: $4$"), "markdown answer")
    check(markdown.contains("## Tutorial"), "markdown tutorial")
    check(markdown.contains("Source: Folklore"), "markdown source")
    check([trick, trick].markdown().contains("\n---\n"), "library markdown separator")
}

// MARK: Summary

print("")
if failures == 0 {
    print("OK: \(checks) checks passed")
    exit(0)
} else {
    print("FAILED: \(failures) of \(checks) checks")
    exit(1)
}
