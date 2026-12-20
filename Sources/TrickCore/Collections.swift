import Foundation

/// A user-made notebook: a named, ordered set of trick ids.
public struct TrickCollection: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var trickIDs: [String]
    public var createdAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        trickIDs: [String] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.trickIDs = trickIDs
        self.createdAt = createdAt
    }
}
