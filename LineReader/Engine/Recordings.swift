import AVFoundation

/// Saves readings as WAV files.
nonisolated enum Recordings {
    /// Music/Line Reader, or the folder set with `defaults write local.linereader.app recordingsFolder <path>`.
    static var folder: URL {
        if let path = UserDefaults.standard.string(forKey: "recordingsFolder"), !path.isEmpty {
            return URL(filePath: path, directoryHint: .isDirectory)
        }
        return URL.musicDirectory.appending(path: "Line Reader", directoryHint: .isDirectory)
    }

    static func fileName(voice: Voice, feeling: Feeling?, text: String, date: Date) -> String {
        let day = date.formatted(.verbatim("\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased))\(minute: .twoDigits)\(second: .twoDigits)",
                                           locale: Locale(identifier: "en_US_POSIX"), timeZone: .current, calendar: Calendar(identifier: .gregorian)))
        let name = voice.kind == .siri ? "Siri" : voice.name
        let start = text.split(whereSeparator: \.isWhitespace).prefix(4).joined(separator: " ")
        let raw = "\(day) \(name) \(feeling?.name ?? "Custom") - \(start)"
        let safe = String(raw.map { "/:\\".contains($0) ? "-" : $0 }.prefix(100))
        return safe.trimmingCharacters(in: CharacterSet(charactersIn: " .,;-")) + ".wav"
    }

    @concurrent
    static func save(_ reading: Reading, as name: String, in folder: URL = Self.folder) async throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appending(path: name)
        let source = try AVAudioFile(forReading: reading.file)
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: source.fileFormat.sampleRate,
            AVNumberOfChannelsKey: source.fileFormat.channelCount, AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
        ]
        let copy = try AVAudioFile(forWriting: target, settings: settings, commonFormat: source.processingFormat.commonFormat,
                                   interleaved: source.processingFormat.isInterleaved)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: source.processingFormat, frameCapacity: 65_536) else {
            throw SpeechError.helperFailed("no memory for the audio")
        }
        while source.framePosition < source.length {
            try source.read(into: buffer)
            try copy.write(from: buffer)
        }
        return target
    }
}
