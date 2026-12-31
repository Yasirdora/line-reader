import Foundation

/// One voice, as the Mac lists it.
nonisolated struct Voice: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
    /// A language tag such as "en-GB".
    let language: String
    let quality: Int

    static let siriID = "com.apple.siri.natural.en-US-G"
    static let samanthaID = "com.apple.voice.compact.en-US.Samantha"

    var kind: VoiceKind { VoiceKind(voiceID: id) }

    /// The Mac calls its Siri voice "Voice 6"; the window says plainly what it is.
    var displayName: String { kind == .siri ? "Siri (\(name))" : name }

    /// Measured on this Mac, 2026-12-31 (docs/PITCH.md): these read at the same pitch whatever is asked.
    var ignoresPitch: Bool { kind == .siri || id.hasSuffix(".Daniel") }

    var languageCode: String { language.split(separator: "-").first.map(String.init) ?? language }

    var languageName: String {
        Locale(identifier: "en").localizedString(forLanguageCode: languageCode) ?? languageCode
    }

    /// "American" for English voices, "French (Canada)" for the others.
    var accent: String {
        let region = language.split(separator: "-").dropFirst().last.map(String.init)
        if languageCode == "en", let region, let accent = Self.englishAccents[region.uppercased()] { return accent }
        guard let region, let place = Locale(identifier: "en").localizedString(forRegionCode: region) else { return languageName }
        return "\(languageName) (\(place))"
    }

    private static let englishAccents = [
        "US": "American", "GB": "British", "IN": "Indian", "IE": "Irish", "ZA": "South African", "AU": "Australian",
    ]
}

/// How a voice sounds, told from the start of its system id. The order is the order in the list.
nonisolated enum VoiceKind: Int, CaseIterable, Comparable, Sendable {
    case siri, premium, enhanced, standard, robotic, novelty, small, other

    init(voiceID id: String) {
        self = switch id {
        case _ where id.hasPrefix("com.apple.siri."): .siri
        case _ where id.hasPrefix("com.apple.voice.premium."): .premium
        case _ where id.hasPrefix("com.apple.voice.enhanced."): .enhanced
        case _ where id.hasPrefix("com.apple.voice.super-compact."): .small
        case _ where id.hasPrefix("com.apple.voice."): .standard
        case _ where id.hasPrefix("com.apple.eloquence."): .robotic
        case _ where id.hasPrefix("com.apple.speech.synthesis."): .novelty
        default: .other
        }
    }

    var label: String {
        switch self {
        case .siri: "Natural"
        case .premium: "Premium"
        case .enhanced: "Enhanced"
        case .standard: "Standard"
        case .robotic: "Robotic"
        case .novelty: "Novelty"
        case .small: "Small"
        case .other: "Other"
        }
    }

    static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
}
