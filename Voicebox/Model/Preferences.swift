import Foundation

/// What the app remembers between launches.
struct Preferences {
    private let store: UserDefaults

    init(store: UserDefaults) { self.store = store }

    /// Nil until the first launch has filled it.
    var favourites: [Voice.ID]? {
        get { store.stringArray(forKey: "favourites") }
        nonmutating set { store.set(newValue, forKey: "favourites") }
    }

    var language: String {
        get { store.string(forKey: "language") ?? VoiceLibrary.english }
        nonmutating set { store.set(newValue, forKey: "language") }
    }

    var delivery: Delivery {
        get { store.data(forKey: "delivery").flatMap { try? JSONDecoder().decode(Delivery.self, from: $0) } ?? Delivery() }
        nonmutating set { store.set(try? JSONEncoder().encode(newValue), forKey: "delivery") }
    }

    var hasSeenLicenceNote: Bool {
        get { store.bool(forKey: "hasSeenLicenceNote") }
        nonmutating set { store.set(newValue, forKey: "hasSeenLicenceNote") }
    }
}
