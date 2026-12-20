import Foundation

/// Loads the bundled seed corpus. Works in three contexts:
///  1. the assembled `.app` (Seed copied into Contents/Resources),
///  2. `swift run` / `swift test` (SwiftPM resource bundle),
///  3. a raw checkout (source-relative fallback).
public enum SeedContent {
    public static func load() throws -> [Trick] {
        let urls = seedFileURLs()
        guard !urls.isEmpty else {
            throw ContentError.seedNotFound
        }
        let decoder = JSONDecoder()
        var tricks: [Trick] = []
        for url in urls {
            let data = try Data(contentsOf: url)
            tricks.append(contentsOf: try decoder.decode([Trick].self, from: data))
        }
        return tricks.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    public static func seedFileURLs() -> [URL] {
        let fm = FileManager.default
        for dir in candidateDirectories() {
            guard let files = try? fm.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: nil
            ) else { continue }
            let json = files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
            if !json.isEmpty { return json }
        }
        return []
    }

    private static func candidateDirectories() -> [URL] {
        var dirs: [URL] = []
        if let resources = Bundle.main.resourceURL {
            dirs.append(resources.appendingPathComponent("Seed", isDirectory: true))
        }
        if let bundled = Bundle.module.url(forResource: "Seed", withExtension: nil) {
            dirs.append(bundled)
        }
        // Source-relative fallback for tools that run outside SwiftPM.
        let sourceDir = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Seed", isDirectory: true)
        dirs.append(sourceDir)
        return dirs
    }
}

public enum ContentError: Error, LocalizedError {
    case seedNotFound

    public var errorDescription: String? {
        switch self {
        case .seedNotFound:
            return "The bundled seed content could not be found."
        }
    }
}
