import Foundation
import Observation

/// One reading in a comparison: a voice with a delivery.
struct Take: Equatable {
    let voice: Voice
    let delivery: Delivery
    let feeling: Feeling?
    let label: String
}

/// The window's model: the voices, what is chosen, and what is being read.
@Observable
final class Studio {
    enum Activity: Equatable {
        case idle, preparing
        case playing(Take)
    }

    /// The line at the bottom of the window, with at most one button.
    struct Status: Equatable {
        enum Action: Equatable { case useSamantha, showInFinder(URL), dismissLicenceNote, loadVoices }
        var text: String
        var action: Action?
        static let ready = Status(text: "Ready")
        static let licence = Status(text: "These voices are for personal use. Please keep recordings out of published films.", action: .dismissLicenceNote)
    }

    private struct Finished { var reading: Reading; var take: Take; var text: String }

    private(set) var voices: [Voice] = []
    private(set) var favourites: [Voice.ID] = []
    /// Voices the Mac refused; the mark goes away once one works again.
    private(set) var refused: Set<Voice.ID> = []
    private(set) var activity = Activity.idle
    private(set) var status = Status.ready
    private var finished: Finished?

    var text = Feeling.neutral.sampleLine
    var selection: Voice.ID? = Voice.siriID
    var language: String { didSet { preferences.language = language } }
    var delivery: Delivery { didSet { preferences.delivery = delivery } }

    private let engine: SpeechEngine
    private let player = Player()
    private let preferences: Preferences
    private var work: Task<Void, Never>?
    private var preparations: [Task<Reading, any Error>] = []

    init(engine: SpeechEngine = .standard(), store: UserDefaults = .standard) {
        self.engine = engine
        preferences = Preferences(store: store)
        language = preferences.language
        delivery = preferences.delivery
        if !preferences.hasSeenLicenceNote { status = .licence }
    }

    // MARK: Voices

    var voice: Voice? { voices.first { $0.id == selection } }
    var siri: [Voice] { voices.filter { $0.kind == .siri } }
    var favouriteVoices: [Voice] { favourites.compactMap { id in voices.first { $0.id == id } } }

    func loadVoices() async {
        do {
            voices = try await engine.voices()
            favourites = preferences.favourites ?? VoiceLibrary.firstFavourites(in: voices)
            if voice == nil { selection = (siri.first ?? favouriteVoices.first ?? voices.first)?.id }
            if status.action == .loadVoices { status = .ready }
        } catch {
            status = Status(text: "The list of voices could not be read.", action: .loadVoices)
        }
    }

    func isFavourite(_ voice: Voice) -> Bool { favourites.contains(voice.id) }

    func toggleFavourite(_ voice: Voice) {
        if let index = favourites.firstIndex(of: voice.id) { favourites.remove(at: index) } else { favourites.append(voice.id) }
        preferences.favourites = favourites
    }

    // MARK: Feeling

    /// The feeling whose numbers the sliders show, or nil when they were moved by hand.
    var feeling: Feeling? {
        get { Feeling.allCases.first { $0.delivery == delivery } }
        set { if let newValue { delivery = newValue.delivery } }
    }

    func useSampleLine(_ feeling: Feeling) {
        text = feeling.sampleLine
        self.feeling = feeling
    }

    // MARK: Reading

    var isBusy: Bool { activity != .idle }
    var canSpeak: Bool { !isBusy && voice != nil }
    var canSave: Bool { !isBusy && finished != nil }
    var speaking: Take? { if case .playing(let take) = activity { take } else { nil } }

    func speak() {
        guard let voice else { return }
        start([Take(voice: voice, delivery: delivery, feeling: feeling, label: voice.displayName)])
    }

    /// The same text in Siri, then in each favourite.
    func compareFavourites() {
        let list = siri + favouriteVoices.filter { $0.kind != .siri }
        start(list.map { Take(voice: $0, delivery: delivery, feeling: feeling, label: "\($0.displayName) · \($0.accent)") })
    }

    /// The same text in the chosen voice with all five feelings.
    func compareFeelings() {
        guard let voice else { return }
        start(Feeling.allCases.map { Take(voice: voice, delivery: $0.delivery, feeling: $0, label: "\($0.name) · \(voice.displayName)") })
    }

    func stop() {
        guard isBusy else { return }
        cancelWork()
        activity = .idle
        status = .ready
    }

    /// Ends everything and removes the temporary audio. Called when the app quits.
    func close() {
        cancelWork()
        try? FileManager.default.removeItem(at: SpeechEngine.temporaryFolder)
    }

    private func cancelWork() {
        work?.cancel()
        work = nil
        preparations.forEach { $0.cancel() }
        preparations = []
        player.stop()
    }

    private func start(_ takes: [Take]) {
        guard !isBusy, !takes.isEmpty else { return }
        activity = .preparing
        status = Status(text: "Preparing…")
        engine.removeAudio(except: finished?.reading.file)
        let text = text
        work = Task { await run(takes, text: text) }
    }

    /// Plays the takes in order. The next one is made while this one plays, so the gaps stay short.
    private func run(_ takes: [Take], text: String) async {
        var problem: Status?
        var next: Task<Reading, any Error>? = prepare(takes[0], text: text)
        for (index, take) in takes.enumerated() {
            guard let current = next else { break }
            do {
                let reading = try await current.value
                try Task.checkCancellation()
                refused.remove(take.voice.id)
                next = index + 1 < takes.count ? prepare(takes[index + 1], text: text) : nil
                if index > 0 { try await Task.sleep(for: .seconds(0.6)) }
                show(take, number: index + 1, of: takes.count, seconds: reading.seconds)
                try await player.play(reading.file)
                keep(Finished(reading: reading, take: take, text: text))
            } catch {
                guard !Task.isCancelled, !(error is CancellationError) else { return }
                problem = report(error, take: take)
                if error as? SpeechError == .nothingToSay { break }
                next = index + 1 < takes.count ? prepare(takes[index + 1], text: text) : nil
            }
            if next != nil { activity = .preparing }
        }
        guard !Task.isCancelled else { return }
        preparations = []
        activity = .idle
        status = problem ?? .ready
    }

    private func prepare(_ take: Take, text: String) -> Task<Reading, any Error> {
        let engine = engine
        let task = Task { try await engine.read(text, voice: take.voice, delivery: take.delivery) }
        preparations.append(task)
        return task
    }

    private func show(_ take: Take, number: Int, of count: Int, seconds: Double) {
        activity = .playing(take)
        status = Status(text: count > 1 ? "\(number) of \(count) · \(take.label)"
                                        : "Playing, \(seconds.formatted(.number.precision(.fractionLength(1)))) s")
    }

    private func keep(_ new: Finished) {
        if let old = finished { try? FileManager.default.removeItem(at: old.reading.file) }
        finished = new
    }

    private func report(_ error: any Error, take: Take) -> Status {
        let error = error as? SpeechError ?? .helperFailed(error.localizedDescription)
        var action: Status.Action?
        if error == .voiceUnavailable || error == .wrongVoice {
            refused.insert(take.voice.id)
            if take.voice.kind == .siri { action = .useSamantha }
        }
        return Status(text: error.message(for: take.voice), action: action)
    }

    // MARK: Saving and the status line

    func save() async {
        guard let finished else { return }
        let name = Recordings.fileName(voice: finished.take.voice, feeling: finished.take.feeling, text: finished.text, date: .now)
        do {
            let file = try await Recordings.save(finished.reading, as: name)
            status = Status(text: "Saved", action: .showInFinder(file))
        } catch {
            status = Status(text: "The recording could not be saved (\(error.localizedDescription)).")
        }
    }

    func showLicenceNote() { if !isBusy { status = .licence } }

    func dismissLicenceNote() {
        preferences.hasSeenLicenceNote = true
        status = .ready
    }

    /// Only ever by a click: the app never changes the voice on its own.
    func useSamantha() {
        selection = voices.first { $0.id == Voice.samanthaID }?.id ?? favouriteVoices.first?.id
        status = .ready
    }
}
