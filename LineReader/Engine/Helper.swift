import Foundation
import Synchronization

/// Runs the helper script in Apple's script runner, the only route on this Mac that gets the Siri voice.
nonisolated struct Helper: Sendable {
    let script: URL
    let folder: URL

    /// Writes the job file, runs the script and reads its answer. Cancelling the task ends the script.
    @concurrent
    func run(_ job: HelperJob, timeout: Double) async throws -> HelperAnswer {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let jobFile = folder.appending(path: "\(UUID().uuidString).json")
        try JSONEncoder().encode(job).write(to: jobFile)
        defer { try? FileManager.default.removeItem(at: jobFile) }

        let run = ScriptRun(arguments: ["-l", "JavaScript", script.path(percentEncoded: false), jobFile.path(percentEncoded: false)])
        let output = try await withTaskCancellationHandler {
            try await run.output(timeout: timeout)
        } onCancel: {
            run.stop()
        }
        try Task.checkCancellation()
        guard let answer = try? JSONDecoder().decode(HelperAnswer.self, from: output) else {
            throw SpeechError.helperFailed("no answer")
        }
        return answer
    }
}

/// One run of the script runner that can be stopped at any moment, also before it has started.
private nonisolated final class ScriptRun: Sendable {
    private struct State {
        var process: Process?
        var stopped = false
    }

    private let arguments: [String]
    private let state = Mutex(State())

    init(arguments: [String]) { self.arguments = arguments }

    func output(timeout: Double) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async { [self] in
                continuation.resume(with: Result { try launchAndRead(timeout: timeout) })
            }
        }
    }

    private func launchAndRead(timeout: Double) throws -> Data {
        let answer = Pipe()
        try state.withLock { state in
            guard !state.stopped else { throw CancellationError() }
            let process = Process()
            process.executableURL = URL(filePath: "/usr/bin/osascript")
            process.arguments = arguments
            process.standardInput = FileHandle.nullDevice
            process.standardOutput = answer
            process.standardError = FileHandle.nullDevice
            try process.run()
            state.process = process
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { [weak self] in self?.stop() }
        let data = answer.fileHandleForReading.readDataToEndOfFile()
        state.withLock { state in
            state.process?.waitUntilExit()
            state.process = nil
        }
        return data
    }

    func stop() {
        state.withLock { state in
            state.stopped = true
            if let process = state.process, process.isRunning { process.terminate() }
        }
    }
}
