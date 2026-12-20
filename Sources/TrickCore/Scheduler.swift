import Foundation

/// SM-2 spaced repetition, adapted for a short session: a failed card comes
/// back in ten minutes, everything else is scheduled in whole days.
public struct ReviewState: Codable, Hashable, Sendable {
    public var ease: Double
    public var intervalDays: Int
    public var repetitions: Int
    public var lapses: Int
    public var due: Date
    public var lastReviewed: Date?

    public init(
        ease: Double = 2.5,
        intervalDays: Int = 0,
        repetitions: Int = 0,
        lapses: Int = 0,
        due: Date = .distantPast,
        lastReviewed: Date? = nil
    ) {
        self.ease = ease
        self.intervalDays = intervalDays
        self.repetitions = repetitions
        self.lapses = lapses
        self.due = due
        self.lastReviewed = lastReviewed
    }

    public var isNew: Bool { lastReviewed == nil }
}

public enum ReviewGrade: Int, CaseIterable, Sendable {
    case again = 1
    case hard = 3
    case good = 4
    case easy = 5

    public var label: String {
        switch self {
        case .again: return "Again"
        case .hard: return "Hard"
        case .good: return "Good"
        case .easy: return "Easy"
        }
    }
}

public enum SpacedRepetition {
    /// Standard SM-2 ease update, clamped at 1.3.
    public static func review(_ state: ReviewState, grade: ReviewGrade, now: Date = Date()) -> ReviewState {
        var next = state
        let q = Double(grade.rawValue)
        let easeDelta = 0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)
        next.ease = max(1.3, state.ease + easeDelta)
        next.lastReviewed = now

        if grade == .again {
            next.repetitions = 0
            next.intervalDays = 0
            next.lapses += 1
            next.due = now.addingTimeInterval(10 * 60)
            return next
        }

        next.repetitions = state.repetitions + 1
        switch next.repetitions {
        case 1: next.intervalDays = 1
        case 2: next.intervalDays = 6
        default: next.intervalDays = max(1, Int((Double(state.intervalDays) * next.ease).rounded()))
        }
        if grade == .hard {
            next.intervalDays = max(1, next.intervalDays / 2)
        }
        next.due = Calendar.current.date(byAdding: .day, value: next.intervalDays, to: now) ?? now
        return next
    }

    public static func isDue(_ state: ReviewState, now: Date = Date()) -> Bool {
        state.due <= now
    }
}
