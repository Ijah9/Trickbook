import Foundation

public struct ContentIssue: Hashable, Sendable, Identifiable {
    public enum Severity: String, Sendable { case warning, error }
    public let severity: Severity
    public let trickID: String
    public let message: String
    public var id: String { "\(severity.rawValue)|\(trickID)|\(message)" }

    public init(severity: Severity, trickID: String, message: String) {
        self.severity = severity
        self.trickID = trickID
        self.message = message
    }
}

/// Structural checks for the seed corpus and imported packs. Math correctness
/// is a human responsibility; this catches everything a machine can.
public enum ContentValidator {
    public static func validate(_ tricks: [Trick]) -> [ContentIssue] {
        var issues: [ContentIssue] = []
        var seen: Set<String> = []
        let ids = Set(tricks.map(\.id))

        for trick in tricks {
            if trick.id.isEmpty {
                issues.append(.init(severity: .error, trickID: trick.id, message: "Empty id."))
            }
            if !seen.insert(trick.id).inserted {
                issues.append(.init(severity: .error, trickID: trick.id, message: "Duplicate id."))
            }
            if trick.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(.init(severity: .error, trickID: trick.id, message: "Missing title."))
            }
            if trick.statement.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(.init(severity: .error, trickID: trick.id, message: "Missing statement."))
            }
            if !(1...5).contains(trick.difficulty) {
                issues.append(.init(severity: .warning, trickID: trick.id, message: "Difficulty \(trick.difficulty) is outside 1...5."))
            }
            if trick.category.isEmpty {
                issues.append(.init(severity: .warning, trickID: trick.id, message: "Missing category."))
            }
            if trick.tutorial.isEmpty {
                issues.append(.init(severity: .warning, trickID: trick.id, message: "No tutorial steps."))
            }
            for step in trick.tutorial where step.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(.init(severity: .warning, trickID: trick.id, message: "Empty tutorial step '\(step.title)'."))
            }
            for related in trick.related where !ids.contains(related) {
                issues.append(.init(severity: .warning, trickID: trick.id, message: "Related trick '\(related)' not found."))
            }
            if let practice = trick.practice, !PracticeRegistry.names.contains(practice.generator) {
                issues.append(.init(severity: .warning, trickID: trick.id, message: "Unknown practice generator '\(practice.generator)'."))
            }
            for text in [trick.statement] + trick.examples.flatMap({ [$0.prompt, $0.work, $0.answer] }) + trick.tutorial.map(\.body) {
                if !balancedMathDelimiters(text) {
                    issues.append(.init(severity: .warning, trickID: trick.id, message: "Unbalanced $ math delimiters."))
                }
                if text.contains("$"), latexOutsideMath(text) {
                    issues.append(.init(severity: .warning, trickID: trick.id, message: "LaTeX outside $ math delimiters."))
                }
            }
        }
        return issues
    }

    /// Counts unescaped `$` delimiters; `$$` counts as two and is fine.
    public static func balancedMathDelimiters(_ text: String) -> Bool {
        var count = 0
        var escaped = false
        for ch in text {
            if escaped { escaped = false; continue }
            if ch == "\\" { escaped = true; continue }
            if ch == "$" { count += 1 }
        }
        return count % 2 == 0
    }

    /// True when a backslash appears outside `$…$`/`$$…$$`, which means raw
    /// LaTeX would be shown to the reader as literal text.
    public static func latexOutsideMath(_ text: String) -> Bool {
        var inMath = false
        var escaped = false
        let chars = Array(text)
        let count = chars.count
        var i = 0
        while i < count {
            let ch = chars[i]
            if escaped {
                escaped = false
            } else if ch == "\\" {
                if !inMath { return true }
                escaped = true
            } else if ch == "$" {
                while i + 1 < chars.count, chars[i + 1] == "$" { i += 1 }
                inMath.toggle()
            }
            i += 1
        }
        return false
    }
}
