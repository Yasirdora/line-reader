import Foundation

/// A titled group of voices in the sidebar.
nonisolated struct VoiceSection: Identifiable, Equatable, Sendable {
    let title: String
    let voices: [Voice]
    var id: String { title }
}

/// Sorts the Mac's voices into the sidebar's groups. No voice is ever left out.
nonisolated enum VoiceLibrary {
    static let english = "en"
    /// The language pop-up's choice for every language.
    static let allLanguages = "all"
    private static let accentOrder = ["American", "British", "Indian", "Irish", "South African", "Australian"]

    static func languages(in voices: [Voice]) -> [(code: String, name: String)] {
        Dictionary(voices.map { ($0.languageCode, $0.languageName) }, uniquingKeysWith: { first, _ in first })
            .map { (code: $0.key, name: $0.value) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Siri has a group of its own at the top, so it is not repeated here.
    static func sections(of voices: [Voice], language: String) -> [VoiceSection] {
        let shown = voices.filter { $0.kind != .siri && (language == allLanguages || $0.languageCode == language) }
        return Dictionary(grouping: shown, by: \.accent)
            .map { VoiceSection(title: $0.key, voices: $0.value.sorted(by: before)) }
            .sorted { rank($0.title) == rank($1.title) ? $0.title.localizedStandardCompare($1.title) == .orderedAscending : rank($0.title) < rank($1.title) }
    }

    /// Searches every language, whatever the pop-up says.
    static func matches(_ query: String, in voices: [Voice]) -> [Voice] {
        let words = query.split(whereSeparator: \.isWhitespace)
        return voices.filter { voice in
            let text = [voice.displayName, voice.languageName, voice.accent, voice.kind.label, voice.language].joined(separator: " ")
            return words.allSatisfy { text.localizedStandardContains($0) }
        }.sorted(by: before)
    }

    /// The first favourites: one clear voice for each English accent, as far as this Mac has them.
    static func firstFavourites(in voices: [Voice]) -> [Voice.ID] {
        ["Samantha", "Daniel", "Karen", "Moira", "Tessa", "Rishi"].compactMap { name in
            voices.filter { $0.name.hasPrefix(name) && $0.languageCode == english && $0.kind != .siri }.min(by: before)?.id
        }
    }

    private static func rank(_ title: String) -> Int { accentOrder.firstIndex(of: title) ?? accentOrder.count }

    private static func before(_ left: Voice, _ right: Voice) -> Bool {
        left.kind == right.kind ? left.name.localizedStandardCompare(right.name) == .orderedAscending : left.kind < right.kind
    }
}
