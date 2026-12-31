import Foundation

/// What the app writes for the helper script. Text travels only here, as data.
nonisolated struct HelperJob: Codable, Equatable, Sendable {
    struct Piece: Codable, Equatable, Sendable {
        var text: String
        var speed: Double
        var pitch: Double
        var volume: Double
        var pause: Double
    }

    var action: String
    var voice: String?
    var output: String?
    var pieces: [Piece]?

    static let list = HelperJob(action: "list")

    static func speak(_ text: String, voice: Voice, delivery: Delivery, output: URL) throws(SpeechError) -> HelperJob {
        let split = TextSplitter.pieces(of: text)
        guard !split.isEmpty else { throw .nothingToSay }
        let pieces = split.enumerated().map { index, piece in
            let pauses = piece.endsSentence && index < split.count - 1
            return Piece(text: piece.text, speed: delivery.speed, pitch: delivery.pitch, volume: delivery.volume,
                         pause: pauses ? delivery.pause : 0)
        }
        return HelperJob(action: "speak", voice: voice.id, output: output.path(percentEncoded: false), pieces: pieces)
    }
}

/// The one line of JSON the helper script answers with.
nonisolated struct HelperAnswer: Codable, Equatable, Sendable {
    var ok: Bool
    var error: String?
    var voices: [Voice]?
    var voice: String?
    var finished: Int?
    var seconds: Double?
    var sampleRate: Double?
}

nonisolated enum SpeechError: Error, Equatable {
    case nothingToSay
    case voiceUnavailable
    /// The Mac answered with another voice than the one asked for.
    case wrongVoice
    case incomplete
    case helperFailed(String)

    func message(for voice: Voice?) -> String {
        let name = voice.map { $0.kind == .siri ? "The Siri voice" : $0.displayName } ?? "That voice"
        return switch self {
        case .nothingToSay: "Type something to read first."
        case .voiceUnavailable, .wrongVoice: "\(name) was not available. Nothing was played in another voice."
        case .incomplete: "The reading stopped too early, so it was not played. Try again."
        case .helperFailed(let reason): "The Mac could not make the audio (\(reason))."
        }
    }
}
