import Foundation

public struct ProcessFailure: Error, Sendable, CustomStringConvertible {
    public var exitCode: Int32
    public var stderrTail: String

    public var description: String {
        stderrTail.isEmpty ? "exited with status \(exitCode)" : stderrTail
    }
}

public struct ProcessOutput: Sendable {
    public var stdout: String
    public var stderr: String
}

private final class Capture: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()
    private let limit: Int

    init(limit: Int) { self.limit = limit }

    func append(_ chunk: Data) {
        lock.lock(); defer { lock.unlock() }
        data.append(chunk)
        if data.count > limit { data = data.suffix(limit) }
    }

    var string: String {
        lock.lock(); defer { lock.unlock() }
        return String(decoding: data, as: UTF8.self)
    }
}

private final class ProcessBox: @unchecked Sendable {
    let process = Process()
    private let lock = NSLock()
    private var cancelled = false

    func cancel() {
        lock.lock(); defer { lock.unlock() }
        cancelled = true
        if process.isRunning { process.terminate() }
    }

    /// Returns false if cancel() already ran, so we never launch after cancellation.
    func launch() throws -> Bool {
        lock.lock(); defer { lock.unlock() }
        if cancelled { return false }
        try process.run()
        return true
    }
}

public enum ProcessRunner {
    @discardableResult
    public static func run(_ command: ToolCommand) async throws -> ProcessOutput {
        let box = ProcessBox()
        let out = Capture(limit: 256 * 1024)
        let err = Capture(limit: 4 * 1024)
        let outPipe = Pipe(), errPipe = Pipe()

        box.process.executableURL = command.executable
        box.process.arguments = command.arguments
        box.process.standardInput = FileHandle.nullDevice
        box.process.standardOutput = outPipe
        box.process.standardError = errPipe
        outPipe.fileHandleForReading.readabilityHandler = { out.append($0.availableData) }
        errPipe.fileHandleForReading.readabilityHandler = { err.append($0.availableData) }

        let status: Int32 = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { cont in
                box.process.terminationHandler = { p in cont.resume(returning: p.terminationStatus) }
                do {
                    if try !box.launch() { cont.resume(throwing: CancellationError()) }
                } catch {
                    cont.resume(throwing: error)
                }
            }
        } onCancel: {
            box.cancel()
        }

        outPipe.fileHandleForReading.readabilityHandler = nil
        errPipe.fileHandleForReading.readabilityHandler = nil
        if let rest = try? outPipe.fileHandleForReading.readToEnd() { out.append(rest) }
        if let rest = try? errPipe.fileHandleForReading.readToEnd() { err.append(rest) }

        try Task.checkCancellation()
        let result = ProcessOutput(stdout: out.string, stderr: err.string)
        guard status == 0 else {
            throw ProcessFailure(
                exitCode: status,
                stderrTail: result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return result
    }
}
