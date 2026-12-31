import Foundation

/// How a text is read: the four numbers the Mac's voices accept.
nonisolated struct Delivery: Hashable, Codable, Sendable {
    var speed = 1.0
    /// Up to 1. At 0 the Siri voice makes no speech at all, so the slider stops at `quietest`.
    var volume = 1.0
    /// Seconds of silence after each sentence.
    var pause = 0.35
    /// Siri and some other voices ignore it.
    var pitch = 1.0

    static let quietest = 0.1
}

/// A named delivery. The voices have no real emotion, so a feeling is speed, volume, pauses and pitch.
nonisolated enum Feeling: String, CaseIterable, Identifiable, Codable, Sendable {
    case neutral, warm, excited, sad, suspense

    var id: Self { self }
    var name: String { rawValue.capitalized }

    var delivery: Delivery {
        switch self {
        case .neutral: Delivery()
        case .warm: Delivery(speed: 0.92, volume: 0.9, pause: 0.45, pitch: 0.95)
        case .excited: Delivery(speed: 1.15, volume: 1, pause: 0.15, pitch: 1.15)
        case .sad: Delivery(speed: 0.82, volume: 0.7, pause: 0.8, pitch: 0.9)
        case .suspense: Delivery(speed: 0.78, volume: 0.55, pause: 1, pitch: 0.95)
        }
    }

    /// A quote to try the feeling with. All are in the public domain, checked against Project Gutenberg's texts.
    var sampleLine: String {
        switch self {
        case .neutral: "Read not to contradict and confute; nor to believe and take for granted; nor to find talk and discourse; but to weigh and consider. Some books are to be tasted, others to be swallowed, and some few to be chewed and digested."
        case .warm: "The only way to have a friend is to be one."
        case .excited: "If one advances confidently in the direction of his dreams, and endeavors to live the life which he has imagined, he will meet with a success unexpected in common hours."
        case .sad: "I hold it true, whate'er befall; I feel it, when I sorrow most; 'Tis better to have loved and lost than never to have loved at all."
        case .suspense: "There is a tide in the affairs of men, which, taken at the flood, leads on to fortune; omitted, all the voyage of their life is bound in shallows and in miseries."
        }
    }

    var sampleAuthor: String {
        switch self {
        case .neutral: "Francis Bacon"
        case .warm: "Ralph Waldo Emerson"
        case .excited: "Henry David Thoreau"
        case .sad: "Alfred Tennyson"
        case .suspense: "William Shakespeare"
        }
    }
}
