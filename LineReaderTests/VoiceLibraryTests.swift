import Testing
@testable import LineReader

struct VoiceLibraryTests {
    private let voices = [
        Voice(id: "com.apple.voice.super-compact.en-US.Samantha", name: "Samantha", language: "en-US", quality: 1),
        Voice(id: Voice.samanthaID, name: "Samantha", language: "en-US", quality: 1),
        Voice(id: Voice.siriID, name: "Voice 6", language: "en-US", quality: 2),
        Voice(id: "com.apple.eloquence.en-GB.Flo", name: "Flo", language: "en-GB", quality: 1),
        Voice(id: "com.apple.voice.compact.en-GB.Daniel", name: "Daniel", language: "en-GB", quality: 1),
        Voice(id: "com.apple.speech.synthesis.voice.Bells", name: "Bells", language: "en-US", quality: 1),
        Voice(id: "com.apple.voice.super-compact.fr-CA.Amelie", name: "Amélie", language: "fr-CA", quality: 1),
        Voice(id: "org.unknown.voice", name: "Someone", language: "de-DE", quality: 1),
    ]

    @Test func tellsKindsFromTheId() {
        #expect(voices.map(\.kind) == [.small, .standard, .siri, .robotic, .standard, .novelty, .small, .other])
        #expect(Voice(id: "com.apple.voice.premium.en-US.Ava", name: "Ava", language: "en-US", quality: 3).kind == .premium)
        #expect(Voice(id: "com.apple.voice.Aman", name: "Aman", language: "en-IN", quality: 1).kind == .standard)
    }

    @Test func onlyTheMeasuredVoicesIgnorePitch() {
        #expect(voices.filter { $0.ignoresPitch }.map(\.name) == ["Voice 6", "Daniel"])
    }

    @Test func groupsByAccentAndLeavesNoVoiceOut() {
        let english = VoiceLibrary.sections(of: voices, language: "en")
        #expect(english.map(\.title) == ["American", "British"])
        #expect(english[0].voices.map(\.kind) == [.standard, .novelty, .small])
        let all = VoiceLibrary.sections(of: voices, language: VoiceLibrary.allLanguages).flatMap(\.voices)
        #expect(all.count + 1 == voices.count)
    }

    @Test func searchesEveryLanguage() {
        #expect(VoiceLibrary.matches("amelie", in: voices).map(\.name) == ["Amélie"])
        #expect(VoiceLibrary.matches("british standard", in: voices).map(\.name) == ["Daniel"])
        #expect(VoiceLibrary.matches("siri", in: voices).map(\.id) == [Voice.siriID])
        #expect(VoiceLibrary.matches("zzz", in: voices).isEmpty)
    }

    @Test func firstFavouritesAreTheClearVoices() {
        #expect(VoiceLibrary.firstFavourites(in: voices) == [Voice.samanthaID, "com.apple.voice.compact.en-GB.Daniel"])
    }
}
