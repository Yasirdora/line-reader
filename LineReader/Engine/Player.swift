import AVFoundation

/// Plays one file at a time and returns when it has ended. Whoever cancels the task also calls `stop()`.
final class Player: NSObject {
    private var player: AVAudioPlayer?
    private var waiting: CheckedContinuation<Void, Never>?

    func play(_ file: URL) async throws {
        stop()
        let player = try AVAudioPlayer(contentsOf: file)
        player.delegate = self
        self.player = player
        await withCheckedContinuation { continuation in
            guard !Task.isCancelled, player.play() else { continuation.resume(); return }
            waiting = continuation
        }
        try Task.checkCancellation()
    }

    func stop() {
        player?.stop()
        finish()
    }

    private func finish() {
        player = nil
        waiting?.resume()
        waiting = nil
    }
}

extension Player: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ ended: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(ended)
        Task { @MainActor in
            if let player, ObjectIdentifier(player) == id { finish() }
        }
    }
}
