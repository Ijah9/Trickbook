import Foundation

public struct PracticeProblem: Hashable, Sendable {
    public var prompt: String
    public var answer: String
    public var steps: [String]
    public var hint: String?

    public init(prompt: String, answer: String, steps: [String], hint: String? = nil) {
        self.prompt = prompt
        self.answer = answer
        self.steps = steps
        self.hint = hint
    }
}

/// Deterministic RNG so generated drills are reproducible in tests and can be
/// replayed from a session seed.
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64 = 0x9E37_79B9_7F4A_7C15) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

public enum PracticeRegistry {
    public static let ordered: [String] = [
        "mult11", "multiply5", "multiply9", "multiply25",
        "squareEnding5", "differenceOfSquares", "percent",
        "divisibility3", "sumConsecutive", "squareNear100",
        "castOutNines", "multiplyNear100",
    ]

    public static let names: Set<String> = Set(ordered)

    public static func problem(for trick: Trick, using rng: inout SplitMix64) -> PracticeProblem? {
        guard let spec = trick.practice else { return nil }
        return problem(generator: spec.generator, min: spec.min, max: spec.max, using: &rng)
    }

    public static func problem(
        generator: String,
        min: Int? = nil,
        max: Int? = nil,
        using rng: inout SplitMix64
    ) -> PracticeProblem? {
        switch generator {
        case "mult11": return mult11(&rng)
        case "multiply5": return multiply5(&rng)
        case "multiply9": return multiply9(&rng)
        case "multiply25": return multiply25(&rng)
        case "squareEnding5": return squareEnding5(&rng)
        case "differenceOfSquares": return differenceOfSquares(&rng)
        case "percent": return percent(&rng)
        case "divisibility3": return divisibility3(&rng)
        case "sumConsecutive": return sumConsecutive(&rng)
        case "squareNear100": return squareNear100(&rng)
        case "castOutNines": return castOutNines(&rng)
        case "multiplyNear100": return multiplyNear100(&rng)
        default: return nil
        }
    }

    // MARK: Generators

    private static func mult11(_ rng: inout SplitMix64) -> PracticeProblem {
        let n = Int.random(in: 23...987, using: &rng)
        let digits = String(n).compactMap(\.wholeNumberValue)
        var sums: [Int] = [digits[0]]
        for i in 0..<(digits.count - 1) { sums.append(digits[i] + digits[i + 1]) }
        sums.append(digits[digits.count - 1])
        var carried = sums
        for i in stride(from: carried.count - 1, through: 1, by: -1) where carried[i] >= 10 {
            carried[i] -= 10
            carried[i - 1] += 1
        }
        let raw = sums.map(String.init).joined(separator: " \\mid ")
        let final = carried.map(String.init).joined()
        return PracticeProblem(
            prompt: "\(n) \\times 11",
            answer: "\(n * 11)",
            steps: [
                "Write the digits and put neighbour sums between them: \(raw).",
                "Carry from the right whenever a sum is 10 or more: \(final).",
                "So \(n) \\times 11 = \(n * 11).",
            ],
            hint: "Keep the outer digits, add neighbours in the middle."
        )
    }

    private static func multiply5(_ rng: inout SplitMix64) -> PracticeProblem {
        let n = Int.random(in: 24...998, using: &rng)
        let answer = n * 5
        var steps: [String]
        if n.isMultiple(of: 2) {
            steps = [
                "Halve it: \(n) / 2 = \(n / 2).",
                "Times ten: \(n / 2) \\times 10 = \(answer).",
            ]
        } else {
            steps = [
                "Halve the even part: \((n - 1) / 2) \\times 10 = \((n - 1) * 5).",
                "Add the leftover 5: \((n - 1) * 5) + 5 = \(answer).",
            ]
        }
        return PracticeProblem(prompt: "\(n) \\times 5", answer: "\(answer)", steps: steps,
                               hint: "Multiply by ten, then halve.")
    }

    private static func multiply9(_ rng: inout SplitMix64) -> PracticeProblem {
        let n = Int.random(in: 12...999, using: &rng)
        let answer = n * 9
        return PracticeProblem(
            prompt: "\(n) \\times 9",
            answer: "\(answer)",
            steps: [
                "Times ten: \(n) \\times 10 = \(n * 10).",
                "Subtract once: \(n * 10) - \(n) = \(answer).",
            ],
            hint: "Times ten, minus the number."
        )
    }

    private static func multiply25(_ rng: inout SplitMix64) -> PracticeProblem {
        let n = Int.random(in: 12...396, using: &rng) * 4
        let answer = n * 25
        return PracticeProblem(
            prompt: "\(n) \\times 25",
            answer: "\(answer)",
            steps: [
                "Quarter it: \(n) / 4 = \(n / 4).",
                "Times one hundred: \(n / 4) \\times 100 = \(answer).",
            ],
            hint: "25 = 100 / 4."
        )
    }

    private static func squareEnding5(_ rng: inout SplitMix64) -> PracticeProblem {
        let k = Int.random(in: 1...99, using: &rng)
        let n = k * 10 + 5
        let answer = n * n
        return PracticeProblem(
            prompt: "\(n)^2",
            answer: "\(answer)",
            steps: [
                "Strip the 5: the prefix is \(k).",
                "Multiply the prefix by the next integer: \(k) \\times \(k + 1) = \(k * (k + 1)).",
                "Append 25: \(k * (k + 1))25 = \(answer).",
            ],
            hint: "Take the prefix, multiply by the next number, append 25."
        )
    }

    private static func differenceOfSquares(_ rng: inout SplitMix64) -> PracticeProblem {
        let a = Int.random(in: 20...99, using: &rng)
        let b = Int.random(in: 2...(a - 1), using: &rng)
        let answer = a * a - b * b
        return PracticeProblem(
            prompt: "\(a)^2 - \(b)^2",
            answer: "\(answer)",
            steps: [
                "Factor: \((a) - (b)) \\times \((a) + (b)) = \(a - b) \\times \(a + b).",
                "Multiply: \(a - b) \\times \(a + b) = \(answer).",
            ],
            hint: "a² − b² = (a − b)(a + b)."
        )
    }

    private static func percent(_ rng: inout SplitMix64) -> PracticeProblem {
        let p = [5, 10, 15, 20, 25, 40, 50].randomElement(using: &rng)!
        let n = Int.random(in: 2...48, using: &rng) * 20
        let answer = n * p / 100
        var steps: [String] = ["Ten percent of \(n) is \(n / 10)."]
        switch p {
        case 5: steps.append("Five percent is half of that: \(n / 10) / 2 = \(answer).")
        case 10: steps.append("So \(p)\\% of \(n) = \(answer).")
        case 15: steps.append("Add ten and five percent: \(n / 10) + \(n / 20) = \(answer).")
        case 20: steps.append("Double ten percent: 2 \\times \(n / 10) = \(answer).")
        case 25: steps.append("A quarter: \(n) / 4 = \(answer).")
        case 40: steps.append("Four times ten percent: 4 \\times \(n / 10) = \(answer).")
        case 50: steps.append("Half: \(n) / 2 = \(answer).")
        default: steps.append("So \(p)\\% of \(n) = \(answer).")
        }
        return PracticeProblem(prompt: "\(p)\\% \\text{ of } \(n)", answer: "\(answer)", steps: steps,
                               hint: "Build from ten percent.")
    }

    private static func divisibility3(_ rng: inout SplitMix64) -> PracticeProblem {
        let n = Int.random(in: 1000...999_999, using: &rng)
        let digitSum = String(n).compactMap(\.wholeNumberValue).reduce(0, +)
        let divisible = n.isMultiple(of: 3)
        return PracticeProblem(
            prompt: "\\text{Is } \(n) \\text{ divisible by } 3?",
            answer: divisible ? "Yes" : "No",
            steps: [
                "Add the digits: \(String(n).map(String.init).joined(separator: " + ")) = \(digitSum).",
                "\(digitSum) \\bmod 3 = \(digitSum % 3).",
                divisible ? "The remainder is 0, so yes." : "The remainder is not 0, so no.",
            ],
            hint: "A number and its digit sum have the same remainder mod 3."
        )
    }

    private static func sumConsecutive(_ rng: inout SplitMix64) -> PracticeProblem {
        let n = Int.random(in: 10...200, using: &rng)
        let answer = n * (n + 1) / 2
        return PracticeProblem(
            prompt: "1 + 2 + \\cdots + \(n)",
            answer: "\(answer)",
            steps: [
                "Pair the ends: \(n + 1) per pair, and there are \(n) / 2 pairs.",
                "\\frac{\(n) \\times \(n + 1)}{2} = \(answer).",
            ],
            hint: "n(n + 1)/2."
        )
    }

    private static func squareNear100(_ rng: inout SplitMix64) -> PracticeProblem {
        let d = Int.random(in: 1...20, using: &rng)
        let n = 100 - d
        let answer = n * n
        return PracticeProblem(
            prompt: "\(n)^2",
            answer: "\(answer)",
            steps: [
                "Distance from 100: \(d).",
                "Hundreds part: \(100 - 2 * d) \\rightarrow \(100 - 2 * d)00.",
                "Add \(d)^2 = \(d * d): \(100 - 2 * d)00 + \(d * d) = \(answer).",
            ],
            hint: "(100 − d)² = (100 − 2d)·100 + d²."
        )
    }

    private static func castOutNines(_ rng: inout SplitMix64) -> PracticeProblem {
        let n = Int.random(in: 1234...999_999, using: &rng)
        let digits = String(n).compactMap(\.wholeNumberValue)
        let sum = digits.reduce(0, +)
        let answer = n % 9
        return PracticeProblem(
            prompt: "\(n) \\bmod 9",
            answer: "\(answer)",
            steps: [
                "Sum the digits: \(digits.map(String.init).joined(separator: " + ")) = \(sum).",
                "Repeat if needed: \(sum) \\bmod 9 = \(sum % 9).",
                "So \(n) \\bmod 9 = \(answer).",
            ],
            hint: "A number is congruent to its digit sum mod 9."
        )
    }

    private static func multiplyNear100(_ rng: inout SplitMix64) -> PracticeProblem {
        let x = Int.random(in: 1...15, using: &rng)
        let y = Int.random(in: 1...15, using: &rng)
        let a = 100 - x
        let b = 100 - y
        let answer = a * b
        return PracticeProblem(
            prompt: "\(a) \\times \(b)",
            answer: "\(answer)",
            steps: [
                "Deficits from 100: \(x) and \(y).",
                "Left part: \(100 - x - y) = \(100 - x - y) \\rightarrow \((100 - x - y))00.",
                "Right part: \(x) \\times \(y) = \(x * y).",
                "Total: \((100 - x - y) * 100) + \(x * y) = \(answer).",
            ],
            hint: "Both near 100: subtract deficits, then add their product."
        )
    }
}
