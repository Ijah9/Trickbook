import Foundation

/// One graded review, kept as an append-only log for statistics. The current
/// SM-2 state lives in `ReviewState`; this log records what happened.
public struct ReviewEvent: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var trickID: String
    public var grade: Int
    public var date: Date

    public init(id: UUID = UUID(), trickID: String, grade: Int, date: Date = Date()) {
        self.id = id
        self.trickID = trickID
        self.grade = grade
        self.date = date
    }
}

public struct DayCount: Identifiable, Hashable, Sendable {
    public var day: Date
    public var count: Int
    public var id: Date { day }

    public init(day: Date, count: Int) {
        self.day = day
        self.count = count
    }
}

public struct CategoryProgress: Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var reviewed: Int
    public var total: Int

    public var fraction: Double {
        total == 0 ? 0 : Double(reviewed) / Double(total)
    }

    public init(id: String, name: String, reviewed: Int, total: Int) {
        self.id = id
        self.name = name
        self.reviewed = reviewed
        self.total = total
    }
}

public struct PracticeSummary: Sendable {
    public var totalReviews: Int
    public var uniqueTricks: Int
    public var streakDays: Int
    public var accuracy: Double
    public var dueNow: Int
    public var reviewsByDay: [DayCount]
    public var dueForecast: [DayCount]
    public var categories: [CategoryProgress]

    public static let empty = PracticeSummary(
        totalReviews: 0,
        uniqueTricks: 0,
        streakDays: 0,
        accuracy: 0,
        dueNow: 0,
        reviewsByDay: [],
        dueForecast: [],
        categories: []
    )
}

public enum PracticeStatistics {
    /// Aggregates the review log and current SM-2 states into the numbers the
    /// statistics screen shows. Pure, so it can be checked headlessly.
    public static func summarize(
        history: [ReviewEvent],
        reviews: [String: ReviewState],
        tricks: [Trick],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> PracticeSummary {
        let today = calendar.startOfDay(for: now)

        let correct = history.filter { $0.grade >= ReviewGrade.hard.rawValue }.count
        let accuracy = history.isEmpty ? 0 : Double(correct) / Double(history.count)

        let reviewedIDs = Set(history.map(\.trickID))
            .union(reviews.filter { $0.value.lastReviewed != nil }.keys)
        let uniqueTricks = reviewedIDs.count

        let daysWithReviews = Set(history.map { calendar.startOfDay(for: $0.date) })
        var streak = 0
        var cursor = daysWithReviews.contains(today)
            ? today
            : calendar.date(byAdding: .day, value: -1, to: today) ?? today
        while daysWithReviews.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }

        let reviewsByDay: [DayCount] = (0..<14).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today),
                  let next = calendar.date(byAdding: .day, value: 1, to: day) else { return nil }
            let count = history.filter { $0.date >= day && $0.date < next }.count
            return DayCount(day: day, count: count)
        }

        let dueForecast: [DayCount] = (0..<7).map { offset in
            let day = calendar.date(byAdding: .day, value: offset, to: today) ?? today
            let next = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            let count = tricks.reduce(0) { partial, trick in
                guard let state = reviews[trick.id], state.lastReviewed != nil else { return partial }
                if offset == 0 {
                    return partial + (state.due < next ? 1 : 0)
                }
                return partial + (state.due >= day && state.due < next ? 1 : 0)
            }
            return DayCount(day: day, count: count)
        }

        let dueNow = tricks.reduce(0) { partial, trick in
            guard let state = reviews[trick.id], state.lastReviewed != nil else { return partial }
            return partial + (SpacedRepetition.isDue(state, now: now) ? 1 : 0)
        }

        let grouped = Dictionary(grouping: tricks, by: \.category)
        let orderedIDs = CategoryCatalog.ids + grouped.keys.filter { !CategoryCatalog.ids.contains($0) }.sorted()
        let categories: [CategoryProgress] = orderedIDs.compactMap { id in
            guard let members = grouped[id], !members.isEmpty else { return nil }
            let reviewed = members.filter { reviewedIDs.contains($0.id) }.count
            return CategoryProgress(
                id: id,
                name: CategoryCatalog.info(for: id).name,
                reviewed: reviewed,
                total: members.count
            )
        }

        return PracticeSummary(
            totalReviews: history.count,
            uniqueTricks: uniqueTricks,
            streakDays: streak,
            accuracy: accuracy,
            dueNow: dueNow,
            reviewsByDay: reviewsByDay,
            dueForecast: dueForecast,
            categories: categories
        )
    }
}
