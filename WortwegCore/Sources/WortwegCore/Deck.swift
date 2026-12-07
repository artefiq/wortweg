import Foundation

/// The bundled starter deck (docs/decisions/0009-bundled-a1-starter-deck.md).
public enum Deck {
    /// All A1 cards in learning order: themes interleaved one card at a time, so each sprint
    /// mixes topics while every theme's own list stays in frequency order.
    public static let a1: [StudyCard] = {
        do {
            return interleave(try loadThemes(folder: "a1").map(\.cards))
        } catch {
            preconditionFailure("Bundled A1 deck is unreadable: \(error)")
        }
    }()

    /// Card ids per theme file, keyed by the file name without extension ("01-grundlagen").
    /// Theme units (0033) join these to their dialogue and grammar.
    public static let a1Themes: [String: [String]] = {
        let themes = (try? loadThemes(folder: "a1")) ?? []
        return Dictionary(uniqueKeysWithValues: themes.map { ($0.name, $0.cards.map(\.id)) })
    }()

    static func loadThemes(folder: String) throws -> [(name: String, cards: [StudyCard])] {
        guard let url = Bundle.module.url(forResource: folder, withExtension: nil) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let files = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        let decoder = JSONDecoder()
        return try files.map {
            (
                $0.deletingPathExtension().lastPathComponent,
                try decoder.decode([StudyCard].self, from: Data(contentsOf: $0))
            )
        }
    }

    static func interleave(_ themes: [[StudyCard]]) -> [StudyCard] {
        let longest = themes.map(\.count).max() ?? 0
        return (0..<longest).flatMap { row in themes.compactMap { $0.indices.contains(row) ? $0[row] : nil } }
    }
}
