import AVFoundation

/// A finished reading, checked and ready to play.
nonisolated struct Reading: Equatable, Sendable {
    let file: URL
    let seconds: Double
}

/// Makes readings with the helper and refuses any that is not the voice that was asked for.
nonisolated struct SpeechEngine: Sendable {
    let helper: Helper

    static func standard() -> SpeechEngine {
        guard let script = Bundle.main.url(forResource: "speak", withExtension: "js") else {
            fatalError("speak.js is missing from the app")
        }
        return SpeechEngine(helper: Helper(script: script, folder: temporaryFolder))
    }

    static let temporaryFolder = FileManager.default.temporaryDirectory
        .appending(path: "LineReader-\(ProcessInfo.processInfo.processIdentifier)", directoryHint: .isDirectory)

    func voices() async throws -> [Voice] {
        let answer = try await helper.run(.list, timeout: 30)
        guard answer.ok, let voices = answer.voices, !voices.isEmpty else {
            throw SpeechError.helperFailed(answer.error ?? "no voices")
        }
        return voices
    }

    func read(_ text: String, voice: Voice, delivery: Delivery) async throws -> Reading {
        let file = helper.folder.appending(path: "\(UUID().uuidString).caf")
        let job = try HelperJob.speak(text, voice: voice, delivery: delivery, output: file)
        do {
            let answer = try await helper.run(job, timeout: 10 + 30 * Double(job.pieces?.count ?? 1))
            return try Self.check(answer, job: job, voice: voice, file: file)
        } catch {
            try? FileManager.default.removeItem(at: file)
            throw error
        }
    }

    /// Clears what a stopped reading left behind.
    func removeAudio(except kept: URL?) {
        let files = (try? FileManager.default.contentsOfDirectory(at: helper.folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent != kept?.lastPathComponent { try? FileManager.default.removeItem(at: file) }
    }

    /// Opens the audio itself, because the Mac can swap voices without saying so.
    static func check(_ answer: HelperAnswer, job: HelperJob, voice: Voice, file: URL) throws -> Reading {
        guard answer.ok else {
            throw answer.error == "voice-unavailable" ? SpeechError.voiceUnavailable : .helperFailed(answer.error ?? "unknown")
        }
        guard answer.voice == voice.id else { throw SpeechError.wrongVoice }
        guard answer.finished == job.pieces?.count else { throw SpeechError.incomplete }
        guard let audio = try? AVAudioFile(forReading: file) else { throw SpeechError.helperFailed("no audio file") }
        let rate = audio.fileFormat.sampleRate
        // Siri speaks at 48 kHz; Samantha, the voice the Mac swaps in, at 22.05 kHz.
        if voice.kind == .siri, rate != 48_000 { throw SpeechError.wrongVoice }
        let seconds = Double(audio.length) / rate
        guard seconds > 0 else { throw SpeechError.incomplete }
        return Reading(file: file, seconds: seconds)
    }
}
