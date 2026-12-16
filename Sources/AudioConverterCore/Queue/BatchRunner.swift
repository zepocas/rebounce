import Foundation

public enum JobStatus: Sendable, Equatable {
    case queued
    case converting
    case done(URL)
    case failed(String)
    case cancelled
}

public struct WorkItem: Sendable, Identifiable {
    public let id: UUID
    public let input: URL

    public init(id: UUID = UUID(), input: URL) {
        self.id = id
        self.input = input
    }
}

public struct BatchRunner: Sendable {
    public var maxConcurrent: Int
    public var router: EngineRouter
    public var namer: OutputNamer

    public init(
        router: EngineRouter,
        namer: OutputNamer = OutputNamer(),
        maxConcurrent: Int = ProcessInfo.processInfo.activeProcessorCount
    ) {
        self.router = router
        self.namer = namer
        self.maxConcurrent = max(1, maxConcurrent)
    }

    public func run(
        _ items: [WorkItem],
        settings: ConversionSettings,
        report: @escaping @Sendable (UUID, JobStatus) async -> Void
    ) async {
        await withTaskGroup(of: Void.self) { group in
            var iterator = items.makeIterator()

            func startNext() -> Bool {
                guard let item = iterator.next() else { return false }
                group.addTask { await convertOne(item, settings: settings, report: report) }
                return true
            }

            for _ in 0..<maxConcurrent where startNext() {}
            // Refill one slot per completion to keep the pool bounded.
            while await group.next() != nil { _ = startNext() }
        }
    }

    private func convertOne(
        _ item: WorkItem,
        settings: ConversionSettings,
        report: @Sendable (UUID, JobStatus) async -> Void
    ) async {
        if Task.isCancelled { await report(item.id, .cancelled); return }

        guard let engine = router.engine(for: item.input, settings: settings) else {
            await report(item.id, .failed("ffmpeg is required for this conversion but was not found"))
            return
        }

        await report(item.id, .converting)
        let output = await namer.reserve(
            input: item.input, format: settings.format, outputDirectory: settings.outputDirectory
        )
        // Same extension as the final name so ffmpeg can infer the muxer.
        let temp = output.deletingLastPathComponent()
            .appendingPathComponent(".\(output.deletingPathExtension().lastPathComponent).partial.\(output.pathExtension)")
        let fm = FileManager.default

        do {
            if let dir = settings.outputDirectory {
                try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            }
            try? fm.removeItem(at: temp)
            try await engine.convert(ConversionRequest(input: item.input, output: temp, settings: settings))
            try fm.moveItem(at: temp, to: output)
            await report(item.id, .done(output))
        } catch is CancellationError {
            try? fm.removeItem(at: temp)
            await report(item.id, .cancelled)
        } catch {
            try? fm.removeItem(at: temp)
            await report(item.id, .failed("\(engine.name): \(error)"))
        }
    }
}
