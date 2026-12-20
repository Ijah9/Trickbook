import Foundation
import SwiftUI
import TrickCore

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var tricks: [Trick] = []
    @Published private(set) var reviews: [String: ReviewState] = [:]
    @Published var selectedTrickID: Trick.ID?
    @Published var lastError: String?

    let home: URL

    private var libraryURL: URL { home.appendingPathComponent("library.json") }
    private var reviewsURL: URL { home.appendingPathComponent("reviews.json") }

    init(home: URL? = nil) {
        self.home = home ?? Self.defaultHome()
        try? FileManager.default.createDirectory(at: self.home, withIntermediateDirectories: true)
        load()
    }

    static func defaultHome() -> URL {
        if let override = ProcessInfo.processInfo.environment["TRICKBOOK_HOME"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("Trickbook", isDirectory: true)
    }

    // MARK: Loading & persistence

    func load() {
        if let data = try? Data(contentsOf: libraryURL) {
            if let decoded = try? Self.decoder.decode([Trick].self, from: data) {
                tricks = decoded
            } else {
                let backup = home.appendingPathComponent("library.corrupt-\(Int(Date().timeIntervalSince1970)).json")
                try? FileManager.default.moveItem(at: libraryURL, to: backup)
                lastError = "The library file was unreadable and has been backed up."
                seed()
            }
        } else {
            seed()
        }

        if let data = try? Data(contentsOf: reviewsURL),
           let decoded = try? Self.decoder.decode([String: ReviewState].self, from: data) {
            reviews = decoded
        }
        if selectedTrickID == nil { selectedTrickID = tricks.first?.id }
    }

    private func seed() {
        do {
            tricks = try SeedContent.load()
            persistLibrary()
        } catch {
            lastError = error.localizedDescription
            tricks = []
        }
    }

    private func persistLibrary() {
        do {
            let data = try Self.encoder.encode(tricks)
            try data.write(to: libraryURL, options: .atomic)
        } catch {
            lastError = "Could not save the library: \(error.localizedDescription)"
        }
    }

    private func persistReviews() {
        do {
            let data = try Self.encoder.encode(reviews)
            try data.write(to: reviewsURL, options: .atomic)
        } catch {
            lastError = "Could not save review history: \(error.localizedDescription)"
        }
    }

    // MARK: Queries

    func trick(id: Trick.ID) -> Trick? {
        tricks.first { $0.id == id }
    }

    var favorites: [Trick] {
        tricks.filter(\.isFavorite)
    }

    func reviewState(for id: Trick.ID) -> ReviewState {
        reviews[id] ?? ReviewState(due: .distantPast)
    }

    func dueTricks(now: Date = Date()) -> [Trick] {
        tricks
            .filter { SpacedRepetition.isDue(reviewState(for: $0.id), now: now) }
            .sorted { a, b in
                let da = reviewState(for: a.id).due
                let db = reviewState(for: b.id).due
                return da == db ? a.title.localizedStandardCompare(b.title) == .orderedAscending : da < db
            }
    }

    func dueCount(now: Date = Date()) -> Int {
        tricks.reduce(0) { $0 + (SpacedRepetition.isDue(reviewState(for: $1.id), now: now) ? 1 : 0) }
    }

    func categoryCounts() -> [String: Int] {
        Dictionary(grouping: tricks, by: \.category).mapValues(\.count)
    }

    func tricks(in category: String) -> [Trick] {
        tricks.filter { $0.category == category }
    }

    // MARK: Mutations

    func toggleFavorite(id: Trick.ID) {
        guard let index = tricks.firstIndex(where: { $0.id == id }) else { return }
        tricks[index].isFavorite.toggle()
        persistLibrary()
    }

    func upsert(_ trick: Trick) {
        var updated = trick
        updated.updatedAt = Date()
        if updated.createdAt == nil { updated.createdAt = Date() }
        if updated.id.trimmingCharacters(in: .whitespaces).isEmpty {
            updated.id = Self.slug(updated.title) + "-" + UUID().uuidString.prefix(4).lowercased()
        }
        if let index = tricks.firstIndex(where: { $0.id == updated.id }) {
            tricks[index] = updated
        } else {
            tricks.append(updated)
            tricks.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }
        selectedTrickID = updated.id
        persistLibrary()
    }

    func delete(id: Trick.ID) {
        tricks.removeAll { $0.id == id }
        reviews[id] = nil
        if selectedTrickID == id { selectedTrickID = tricks.first?.id }
        persistLibrary()
        persistReviews()
    }

    func review(id: Trick.ID, grade: ReviewGrade, now: Date = Date()) {
        reviews[id] = SpacedRepetition.review(reviewState(for: id), grade: grade, now: now)
        persistReviews()
    }

    @discardableResult
    func restoreSeedContent() -> Int {
        guard let seed = try? SeedContent.load() else { return 0 }
        let existing = Set(tricks.map(\.id))
        let missing = seed.filter { !existing.contains($0.id) }
        tricks.append(contentsOf: missing)
        tricks.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        persistLibrary()
        return missing.count
    }

    func resetReviews() {
        reviews = [:]
        persistReviews()
    }

    // MARK: Import / export

    @discardableResult
    func importPack(from url: URL) throws -> (added: Int, updated: Int) {
        let data = try Data(contentsOf: url)
        let imported: [Trick]
        if let pack = try? Self.decoder.decode(TrickPack.self, from: data) {
            imported = pack.tricks
        } else {
            imported = try Self.decoder.decode([Trick].self, from: data)
        }
        var added = 0
        var updated = 0
        for trick in imported {
            if let index = tricks.firstIndex(where: { $0.id == trick.id }) {
                tricks[index] = trick
                updated += 1
            } else {
                tricks.append(trick)
                added += 1
            }
        }
        tricks.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        persistLibrary()
        return (added, updated)
    }

    func exportAll(to url: URL) throws {
        let data = try Self.encoder.encode(tricks)
        try data.write(to: url, options: .atomic)
    }

    // MARK: Helpers

    static func slug(_ text: String) -> String {
        let allowed = CharacterSet.alphanumerics
        let words = text.lowercased().components(separatedBy: allowed.inverted).filter { !$0.isEmpty }
        return words.isEmpty ? "trick" : words.joined(separator: "-")
    }

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
