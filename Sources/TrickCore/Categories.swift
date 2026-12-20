import Foundation

/// Display metadata for a trick category. Categories are plain strings on
/// `Trick`, so content packs can introduce new ones without a code change;
/// the catalog only supplies nice names and icons for the known set.
public struct CategoryInfo: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let symbol: String
    public let blurb: String

    public init(id: String, name: String, symbol: String, blurb: String) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.blurb = blurb
    }
}

public enum CategoryCatalog {
    public static let all: [CategoryInfo] = [
        .init(id: "mental-arithmetic", name: "Mental Arithmetic", symbol: "brain.head.profile",
              blurb: "Fast multiplication, addition, percentages and division in your head."),
        .init(id: "squares-estimation", name: "Squares & Estimation", symbol: "square.grid.2x2",
              blurb: "Squaring shortcuts, approximate roots, Fermi estimates and sanity checks."),
        .init(id: "number-theory", name: "Number Theory", symbol: "number",
              blurb: "Divisibility, modular arithmetic, digit sums, GCD and check digits."),
        .init(id: "algebra", name: "Algebra", symbol: "function",
              blurb: "Identities, factoring, completing the square and fast expansions."),
        .init(id: "geometry", name: "Geometry & Measurement", symbol: "triangle",
              blurb: "Triangle shortcuts, distances, areas and similar figures."),
        .init(id: "trigonometry", name: "Trigonometry", symbol: "angle",
              blurb: "Unit-circle recall, small-angle approximations and identities."),
        .init(id: "probability", name: "Probability & Combinatorics", symbol: "dice",
              blurb: "Counting principles, complements, expected values and classic puzzles."),
        .init(id: "calculus", name: "Calculus", symbol: "sum",
              blurb: "Derivative and integral shortcuts, series and quick limits."),
        .init(id: "linear-algebra", name: "Linear Algebra", symbol: "grid",
              blurb: "Determinants, eigenvalues and matrix sanity checks."),
        .init(id: "statistics", name: "Statistics", symbol: "chart.bar",
              blurb: "Quick summaries, standard deviation estimates and traps."),
        .init(id: "contest-math", name: "Contest Math", symbol: "trophy",
              blurb: "Olympiad-flavoured tricks, invariants and extremal arguments."),
        .init(id: "vedic-math", name: "Vedic Math", symbol: "sparkles",
              blurb: "Base complements, crosswise multiplication and sutra-style shortcuts."),
        .init(id: "calculator-tricks", name: "Calculator & Digits", symbol: "number.square",
              blurb: "Repunits, digit cycles, Kaprekar and calculator curiosities."),
        .init(id: "recreational", name: "Recreational", symbol: "wand.and.stars",
              blurb: "Party tricks, magic numbers, calendar stunts and puzzles."),
        .init(id: "finance", name: "Finance & Everyday", symbol: "banknote",
              blurb: "Rule of 72, tips, discounts and quick conversions."),
        .init(id: "memory", name: "Memory & Mnemonics", symbol: "lightbulb",
              blurb: "Chunking, pegs, rhymes and other recall aids."),
        .init(id: "logic", name: "Logic & Proof", symbol: "checkmark.seal",
              blurb: "Invariants, parity arguments, pigeonhole and contradiction."),
        .init(id: "physics-chem", name: "Science Shortcuts", symbol: "atom",
              blurb: "Estimation and unit tricks from physics and chemistry."),
    ]

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    public static func info(for id: String) -> CategoryInfo {
        byID[id] ?? CategoryInfo(
            id: id,
            name: id.split(separator: "-").map(\.capitalized).joined(separator: " "),
            symbol: "tag",
            blurb: "Custom category."
        )
    }

    public static var ids: [String] { all.map(\.id) }
}
