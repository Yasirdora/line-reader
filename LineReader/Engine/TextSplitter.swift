import Foundation

/// Cuts a text into pieces short enough to be read whole. One long piece comes out cut short.
nonisolated enum TextSplitter {
    struct Piece: Equatable, Sendable {
        var text: String
        var endsSentence: Bool
    }

    /// A text of about 215 characters was cut off on this Mac (2026-12-31); this stays below it.
    static let longestPiece = 180

    static func pieces(of text: String, limit: Int = longestPiece) -> [Piece] {
        sentences(of: text).flatMap { sentence in
            let parts = shorten(sentence, limit: limit)
            return parts.enumerated().map { Piece(text: $1, endsSentence: $0 == parts.count - 1) }
        }
    }

    private static func sentences(of text: String) -> [String] {
        var found: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: [.bySentences, .localized]) { sentence, _, _, _ in
            guard let sentence = sentence?.trimmingCharacters(in: .whitespacesAndNewlines), isSpeakable(sentence) else { return }
            found.append(sentence)
        }
        return found
    }

    /// A piece of only dots and dashes makes no sound, and would look like a failure.
    private static func isSpeakable(_ text: String) -> Bool {
        text.unicodeScalars.contains { !CharacterSet.whitespacesAndNewlines.contains($0) && !CharacterSet.punctuationCharacters.contains($0) }
    }

    private static func shorten(_ sentence: String, limit: Int) -> [String] {
        var rest = Substring(sentence), parts: [String] = []
        while rest.count > limit {
            let window = rest.prefix(limit)
            let cut = window.lastIndex { ",;:،、，".contains($0) } ?? window.lastIndex(where: \.isWhitespace)
            let end = cut.map { rest.index(after: $0) } ?? window.endIndex
            let part = rest[..<end].trimmingCharacters(in: .whitespacesAndNewlines)
            if isSpeakable(part) { parts.append(part) }
            rest = rest[end...]
        }
        let last = rest.trimmingCharacters(in: .whitespacesAndNewlines)
        if isSpeakable(last) { parts.append(last) }
        return parts
    }
}
