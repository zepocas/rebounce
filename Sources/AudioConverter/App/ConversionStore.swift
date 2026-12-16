import AppKit
import AudioConverterCore
import Observation

@MainActor @Observable
final class ConversionStore {
    static let shared = ConversionStore()

    struct Job: Identifiable {
        let id = UUID()
        let input: URL
        var info: AudioInfo?
        var status: JobStatus = .queued
    }

    var jobs: [Job] = []
    var settings = ConversionSettings()
    var isDropTargeted = false
    var showCommandPreview = false

    var autoClearCompleted = UserDefaults.standard.bool(forKey: "autoClearCompleted") {
        didSet { UserDefaults.standard.set(autoClearCompleted, forKey: "autoClearCompleted") }
    }
    var playCompletionSound = UserDefaults.standard.object(forKey: "playCompletionSound") as? Bool ?? true {
        didSet { UserDefaults.standard.set(playCompletionSound, forKey: "playCompletionSound") }
    }
    private(set) var isRunning = false
    let router = EngineRouter()
    private var runTask: Task<Void, Never>?

    var pendingCount: Int {
        jobs.filter { if case .done = $0.status { false } else { true } }.count
    }

    /// Shown in the footer; uses the first queued file so routing matches what will actually run.
    var commandPreview: String {
        let input = jobs.first?.input ?? URL(fileURLWithPath: "/path/to/input.mp3")
        guard let engine = router.engine(for: input, settings: settings) else {
            return "ffmpeg is required for this conversion but was not found"
        }
        let output = input.deletingPathExtension().appendingPathExtension(settings.format.fileExtension)
        return engine.command(for: ConversionRequest(input: input, output: output, settings: settings)).displayString
    }

    func add(_ urls: [URL]) {
        let known = Set(jobs.map(\.input))
        Task {
            // Folder walks can be large; keep them off the main actor.
            let files = await Task.detached { FileScanner.audioFiles(in: urls) }.value
            let fresh = files.filter { !known.contains($0) }
            let added = fresh.map { Job(input: $0) }
            jobs += added

            let ffprobe = router.ffprobe
            for job in added {
                Task {
                    let info = await AudioProbe.probe(job.input, ffprobe: ffprobe)
                    if let i = jobs.firstIndex(where: { $0.id == job.id }) { jobs[i].info = info }
                }
            }
        }
    }

    func convert() {
        guard !isRunning else { return }
        let todo = jobs.filter { if case .done = $0.status { false } else { true } }
        guard !todo.isEmpty else { return }

        for job in todo { setStatus(job.id, .queued) }
        isRunning = true

        let runner = BatchRunner(router: router)
        let settings = settings
        let items = todo.map { WorkItem(id: $0.id, input: $0.input) }
        runTask = Task {
            await runner.run(items, settings: settings) { id, status in
                await self.setStatus(id, status)
            }
            let wasStopped = Task.isCancelled
            isRunning = false
            runTask = nil
            finishBatch(stopped: wasStopped)
        }
    }

    private func finishBatch(stopped: Bool) {
        let anyDone = jobs.contains { if case .done = $0.status { true } else { false } }
        if playCompletionSound, !stopped, anyDone { NSSound(named: "Glass")?.play() }
        // Failures stay in the list so their errors remain readable.
        if autoClearCompleted { jobs.removeAll { if case .done = $0.status { true } else { false } } }
    }

    func stop() { runTask?.cancel() }

    func clear() {
        guard !isRunning else { return }
        jobs.removeAll()
    }

    func chooseOutputFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Choose"
        if panel.runModal() == .OK { settings.outputDirectory = panel.url }
    }

    func presentAddPanel() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK { add(panel.urls) }
    }

    func reveal(_ job: Job) {
        let target: URL = if case .done(let out) = job.status { out } else { job.input }
        NSWorkspace.shared.activateFileViewerSelecting([target])
    }

    private func setStatus(_ id: UUID, _ status: JobStatus) {
        if let i = jobs.firstIndex(where: { $0.id == id }) { jobs[i].status = status }
    }
}
