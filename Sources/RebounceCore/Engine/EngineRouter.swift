import Foundation

public enum EngineDetector {
    public static let homebrewPaths = ["/opt/homebrew/bin", "/usr/local/bin"]

    public static func find(
        _ tool: String,
        pathEnvironment: String? = ProcessInfo.processInfo.environment["PATH"],
        isExecutable: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> URL? {
        let pathDirs = (pathEnvironment ?? "").split(separator: ":").map(String.init)
        // Homebrew first: a GUI app launched from Finder has a minimal PATH.
        for dir in homebrewPaths + pathDirs {
            let candidate = (dir as NSString).appendingPathComponent(tool)
            if isExecutable(candidate) { return URL(fileURLWithPath: candidate) }
        }
        return nil
    }
}

public struct EngineRouter: Sendable {
    public let afconvert: AfconvertEngine
    public let ffmpeg: FfmpegEngine?
    public let ffprobe: URL?

    public init(
        ffmpegURL: URL? = EngineDetector.find("ffmpeg"),
        ffprobeURL: URL? = EngineDetector.find("ffprobe")
    ) {
        afconvert = AfconvertEngine()
        ffmpeg = ffmpegURL.map(FfmpegEngine.init)
        ffprobe = ffprobeURL
    }

    public var ffmpegAvailable: Bool { ffmpeg != nil }

    public var availableFormats: [TargetFormat] {
        TargetFormat.allCases.filter { !$0.requiresFfmpeg || ffmpegAvailable }
    }

    /// Per-file, so a mixed batch (e.g. FLAC + OGG) routes each file correctly.
    public func engine(for input: URL, settings: ConversionSettings) -> (any AudioConversionEngine)? {
        if settings.enginePreference == .auto, afconvert.canConvert(input: input, to: settings.format) {
            return afconvert
        }
        return ffmpeg
    }
}
