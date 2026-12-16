import Foundation

public struct AfconvertEngine: AudioConversionEngine {
    public static let executable = URL(fileURLWithPath: "/usr/bin/afconvert")
    public static let inputExtensions: Set<String> = [
        "mp3", "aac", "m4a", "mp4", "flac", "wav", "wave", "aif", "aiff", "aifc", "caf", "alac",
    ]

    public let name = "afconvert"

    public init() {}

    public func canConvert(input: URL, to format: TargetFormat) -> Bool {
        !format.requiresFfmpeg && Self.inputExtensions.contains(input.pathExtension.lowercased())
    }

    public func command(for request: ConversionRequest) -> ToolCommand {
        let s = request.settings
        let (fileType, dataFormat): (String, String) = switch s.format {
        case .wav16: ("WAVE", "LEI16")
        case .wav24: ("WAVE", "LEI24")
        case .aiff16: ("AIFF", "BEI16")
        case .aiff24: ("AIFF", "BEI24")
        case .m4aAAC256: ("m4af", "aac")
        case .mp3_320: ("MPG3", "mp3") // unreachable via canConvert; kept total
        }

        // The rate has to ride on -d; afconvert's -r flag does not resample.
        var args = ["-f", fileType, "-d", dataFormat + (s.sampleRate.hz.map { "@\($0)" } ?? "")]
        if let ch = s.channels.count { args += ["-c", String(ch)] }
        if s.format == .m4aAAC256 { args += ["-b", "256000"] }
        args += [request.input.path, request.output.path]
        return ToolCommand(executable: Self.executable, arguments: args)
    }
}
