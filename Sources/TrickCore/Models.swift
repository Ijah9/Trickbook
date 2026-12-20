import Foundation

// MARK: - Trick

/// A single math trick: statement, worked examples, and a tutorial.
public struct Trick: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var title: String
    public var category: String
    public var difficulty: Int
    public var tags: [String]
    public var statement: String
    public var examples: [TrickExample]
    public var tutorial: [TutorialStep]
    public var pitfalls: [String]
    public var related: [String]
    public var source: String?
    public var practice: PracticeSpec?
    public var isFavorite: Bool
    public var createdAt: Date?
    public var updatedAt: Date?

    public init(
        id: String,
        title: String,
        category: String,
        difficulty: Int = 1,
        tags: [String] = [],
        statement: String,
        examples: [TrickExample] = [],
        tutorial: [TutorialStep] = [],
        pitfalls: [String] = [],
        related: [String] = [],
        source: String? = nil,
        practice: PracticeSpec? = nil,
        isFavorite: Bool = false,
        createdAt: Date? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.difficulty = difficulty
        self.tags = tags
        self.statement = statement
        self.examples = examples
        self.tutorial = tutorial
        self.pitfalls = pitfalls
        self.related = related
        self.source = source
        self.practice = practice
        self.isFavorite = isFavorite
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, category, difficulty, tags, statement, examples, tutorial
        case pitfalls, related, source, practice, isFavorite, createdAt, updatedAt
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "recreational"
        difficulty = try c.decodeIfPresent(Int.self, forKey: .difficulty) ?? 1
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        statement = try c.decodeIfPresent(String.self, forKey: .statement) ?? ""
        examples = try c.decodeIfPresent([TrickExample].self, forKey: .examples) ?? []
        tutorial = try c.decodeIfPresent([TutorialStep].self, forKey: .tutorial) ?? []
        pitfalls = try c.decodeIfPresent([String].self, forKey: .pitfalls) ?? []
        related = try c.decodeIfPresent([String].self, forKey: .related) ?? []
        source = try c.decodeIfPresent(String.self, forKey: .source)
        practice = try c.decodeIfPresent(PracticeSpec.self, forKey: .practice)
        isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt)
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt)
    }
}

// MARK: - Example

public struct TrickExample: Codable, Hashable, Sendable, Identifiable {
    public var id: String { prompt + "|" + answer }
    public var prompt: String
    public var work: String
    public var answer: String

    public init(prompt: String, work: String = "", answer: String) {
        self.prompt = prompt
        self.work = work
        self.answer = answer
    }

    private enum CodingKeys: String, CodingKey { case prompt, work, answer }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        prompt = try c.decode(String.self, forKey: .prompt)
        work = try c.decodeIfPresent(String.self, forKey: .work) ?? ""
        answer = try c.decode(String.self, forKey: .answer)
    }
}

// MARK: - Tutorial step

public struct TutorialStep: Codable, Hashable, Sendable, Identifiable {
    public var id: String { title + "|" + body }
    public var title: String
    public var body: String

    public init(title: String, body: String) {
        self.title = title
        self.body = body
    }
}

// MARK: - Practice spec

public struct PracticeSpec: Codable, Hashable, Sendable {
    public var generator: String
    public var min: Int?
    public var max: Int?

    public init(generator: String, min: Int? = nil, max: Int? = nil) {
        self.generator = generator
        self.min = min
        self.max = max
    }
}

// MARK: - Content pack

/// File format for import/export: either a bare array of tricks or a wrapped pack.
public struct TrickPack: Codable, Sendable {
    public var name: String?
    public var version: Int?
    public var tricks: [Trick]

    public init(name: String? = nil, version: Int? = 1, tricks: [Trick]) {
        self.name = name
        self.version = version
        self.tricks = tricks
    }
}
