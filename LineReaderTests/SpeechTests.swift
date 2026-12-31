import AVFoundation
import Testing
@testable import LineReader

struct SpeechRulesTests {
    private let siri = Voice(id: Voice.siriID, name: "Voice 6", language: "en-US", quality: 2)

    @Test func eachFeelingIsRecognisedByItsNumbers() {
        #expect(Set(Feeling.allCases.map(\.delivery)).count == Feeling.allCases.count)
    }

    @Test func theAppNeverOpensSilent() throws {
        let suite = "LineReaderTests-\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let preferences = Preferences(store: store)
        preferences.delivery = Delivery(volume: 0)
        #expect(preferences.delivery.volume == Delivery.quietest)
    }

    @Test func thePauseComesBetweenSentencesOnly() throws {
        let job = try HelperJob.speak("One. Two. Three.", voice: siri, delivery: Feeling.sad.delivery, output: URL(filePath: "/tmp/a.caf"))
        #expect(job.pieces?.map(\.pause) == [0.8, 0.8, 0])
    }

    @Test func anEmptyTextIsRefused() {
        #expect(throws: SpeechError.nothingToSay) {
            try HelperJob.speak(" … ", voice: siri, delivery: Delivery(), output: URL(filePath: "/tmp/a.caf"))
        }
    }

    @Test func aSwappedVoiceIsRefused() throws {
        // The answer claims Siri, but the audio has Samantha's rate.
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).caf")
        defer { try? FileManager.default.removeItem(at: file) }
        try writeSilence(to: file, rate: 22_050)
        let job = try HelperJob.speak("One.", voice: siri, delivery: Delivery(), output: file)
        let answer = HelperAnswer(ok: true, voice: siri.id, finished: 1)
        #expect(throws: SpeechError.wrongVoice) { try SpeechEngine.check(answer, job: job, voice: siri, file: file) }
        try writeSilence(to: file, rate: 48_000)
        #expect(try SpeechEngine.check(answer, job: job, voice: siri, file: file).seconds == 1)
    }

    @Test func anUnfinishedReadingIsRefused() throws {
        let job = try HelperJob.speak("One. Two.", voice: siri, delivery: Delivery(), output: URL(filePath: "/tmp/a.caf"))
        let answer = HelperAnswer(ok: true, voice: siri.id, finished: 1)
        #expect(throws: SpeechError.incomplete) { try SpeechEngine.check(answer, job: job, voice: siri, file: URL(filePath: "/tmp/a.caf")) }
    }

    @Test func fileNamesHaveNoSlashes() {
        let name = Recordings.fileName(voice: siri, feeling: .warm, text: "and/or: who knows, really?", date: .now)
        #expect(name.hasSuffix(" Siri Warm - and-or- who knows, really?.wav"))
        #expect(Recordings.fileName(voice: siri, feeling: nil, text: "Oh, there you are.", date: .now).hasSuffix(" Siri Custom - Oh, there you are.wav"))
    }

    private func writeSilence(to file: URL, rate: Double) throws {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1))
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate)))
        buffer.frameLength = buffer.frameCapacity
        try AVAudioFile(forWriting: file, settings: format.settings).write(from: buffer)
    }
}

/// These run the real helper on this Mac. They make files and play nothing.
@Suite(.serialized) struct RealHelperTests {
    private let engine: SpeechEngine
    private let folder: URL

    init() throws {
        let script = try #require(Bundle.main.url(forResource: "speak", withExtension: "js"))
        folder = FileManager.default.temporaryDirectory.appending(path: "LineReaderTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        engine = SpeechEngine(helper: Helper(script: script, folder: folder))
    }

    @Test func listsEveryVoiceWithSiri() async throws {
        let voices = try await engine.voices()
        #expect(voices.contains { $0.id == Voice.siriID })
        #expect(Set(voices.map(\.id)).count == voices.count)
        let shown = VoiceLibrary.sections(of: voices, language: VoiceLibrary.allLanguages).flatMap(\.voices).count
        #expect(shown + voices.filter { $0.kind == .siri }.count == voices.count)
        clean()
    }

    @Test func siriReadsALongTextWhole() async throws {
        let siri = try #require(try await engine.voices().first { $0.id == Voice.siriID })
        let one = try await engine.read(Feeling.neutral.sampleLine, voice: siri, delivery: Delivery(pause: 0))
        let four = try await engine.read(Array(repeating: Feeling.neutral.sampleLine, count: 4).joined(separator: " "), voice: siri, delivery: Delivery(pause: 0))
        #expect(abs(four.seconds - 4 * one.seconds) < 1)
        let saved = try await Recordings.save(four, as: "test.wav", in: folder)
        let wave = try AVAudioFile(forReading: saved)
        #expect(abs(Double(wave.length) / wave.fileFormat.sampleRate - four.seconds) < 0.01)
        clean()
    }

    @Test func readsAPieceOfTheLongestLengthWhole() async throws {
        let siri = Voice(id: Voice.siriID, name: "Voice 6", language: "en-US", quality: 2)
        let half = String(repeating: "we walked on and on ", count: 4) + "home"
        let short = try await engine.read(half, voice: siri, delivery: Delivery(pause: 0))
        let long = try await engine.read(half + " " + half, voice: siri, delivery: Delivery(pause: 0))
        #expect(long.seconds > 1.7 * short.seconds)
        clean()
    }

    @Test func oddCharactersAreReadAsText() async throws {
        let voice = Voice(id: Voice.samanthaID, name: "Samantha", language: "en-US", quality: 1)
        let reading = try await engine.read("She said \"yes\" | then 'no' & $HOME `ls` 🎂 done.", voice: voice, delivery: Delivery())
        #expect(reading.seconds > 2)
        clean()
    }

    @Test func aMissingVoiceIsAnErrorAndLeavesNoFile() async throws {
        let missing = Voice(id: "com.apple.siri.natural.xx-NONE", name: "None", language: "en-US", quality: 2)
        await #expect(throws: SpeechError.voiceUnavailable) { try await engine.read("Hello.", voice: missing, delivery: Delivery()) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)).isEmpty)
        clean()
    }

    @Test func stoppingEndsTheHelperAndLeavesNoFile() async throws {
        let siri = Voice(id: Voice.siriID, name: "Voice 6", language: "en-US", quality: 2)
        let text = Array(repeating: Feeling.neutral.sampleLine, count: 6).joined(separator: " ")
        let start = ContinuousClock.now
        let task = Task { try await engine.read(text, voice: siri, delivery: Delivery()) }
        try await Task.sleep(for: .seconds(1.5))
        task.cancel()
        await #expect(throws: (any Error).self) { try await task.value }
        #expect(ContinuousClock.now - start < .seconds(4))
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)).isEmpty)
        clean()
    }

    private func clean() { try? FileManager.default.removeItem(at: folder) }
}
