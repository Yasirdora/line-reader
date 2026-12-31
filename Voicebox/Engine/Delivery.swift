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

    var sampleLine: String {
        switch self {
        case .neutral: "The last evening of the year is a quiet one. Outside, the street lights come on, one by one. Somewhere, a door opens, and a warm voice says: come in, you're just in time."
        case .warm: "Oh, there you are. Come in, come in, you must be freezing. I kept your dinner warm. And I saved you the last piece of cake."
        case .excited: "Wait, wait, wait. It worked? It actually worked! Oh my goodness, we did it! After all those nights, we really did it!"
        case .sad: "I still set two cups on the table. Every morning. I know you're not coming back. I just... haven't told the kitchen yet."
        case .suspense: "Shh. Don't move. Did you hear that? There's someone on the stairs... and we're the only ones home."
        }
    }
}
