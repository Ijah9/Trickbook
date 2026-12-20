import Foundation

/// Lightweight offline full-text ranking. Every query token must match at
/// least one field (AND semantics); fields are weighted so titles win.
public enum TrickSearch {
    private static let weights: [(keyPath: KeyPath<Trick, String>, weight: Int)] = [
        (\.title, 12),
    ]

    public static func rank(_ tricks: [Trick], query: String) -> [Trick] {
        let tokens = tokenize(query)
        guard !tokens.isEmpty else { return tricks }
        return tricks
            .compactMap { trick -> (Trick, Int)? in
                let score = score(trick, tokens: tokens)
                return score > 0 ? (trick, score) : nil
            }
            .sorted { a, b in
                a.1 == b.1 ? a.0.title.localizedStandardCompare(b.0.title) == .orderedAscending : a.1 > b.1
            }
            .map(\.0)
    }

    public static func score(_ trick: Trick, tokens: [String]) -> Int {
        let title = normalize(trick.title)
        let tags = normalize(trick.tags.joined(separator: " "))
        let category = normalize(CategoryCatalog.info(for: trick.category).name + " " + trick.category)
        let statement = normalize(trick.statement)
        let examples = normalize(trick.examples.map { "\($0.prompt) \($0.work) \($0.answer)" }.joined(separator: " "))
        let tutorial = normalize(trick.tutorial.map { "\($0.title) \($0.body)" }.joined(separator: " "))

        var total = 0
        for token in tokens {
            var tokenScore = 0
            if title.contains(token) { tokenScore += 12 }
            if title.hasPrefix(token) { tokenScore += 8 }
            if tags.contains(token) { tokenScore += 8 }
            if category.contains(token) { tokenScore += 6 }
            if statement.contains(token) { tokenScore += 4 }
            if examples.contains(token) { tokenScore += 2 }
            if tutorial.contains(token) { tokenScore += 1 }
            guard tokenScore > 0 else { return 0 }
            total += tokenScore
        }
        if trick.isFavorite { total += 1 }
        return total
    }

    public static func tokenize(_ query: String) -> [String] {
        normalize(query).split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .lowercased()
    }
}
