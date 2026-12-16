import Foundation

public struct FfmpegEngine: AudioConversionEngine {
    public let executable: URL
    public let name = "ffmpeg"

    public init(executable: URL) { self.executable = executable }

    public func canConvert(input: URL, to format: TargetFormat) -> Bool { true }

    public func command(for request: ConversionRequest) -> ToolCommand {
        let s = request.settings
        var args = ["-nostdin", "-hide_banner", "-loglevel", "error", "-y", "-i", request.input.path, "-vn"]
        let codec: [String] = switch s.format {
        case .wav16: ["-c:a", "pcm_s16le"]
        case .wav24: ["-c:a", "pcm_s24le"]
        case .aiff16: ["-c:a", "pcm_s16be"]
        case .aiff24: ["-c:a", "pcm_s24be"]
        case .m4aAAC256: ["-c:a", "aac", "-b:a", "256k"]
        case .mp3_320: ["-c:a", "libmp3lame", "-b:a", "320k"]
        }
        args += codec
        if let hz = s.sampleRate.hz { args += ["-ar", String(hz)] }
        if let ch = s.channels.count { args += ["-ac", String(ch)] }
        args.append(request.output.path)
        return ToolCommand(executable: executable, arguments: args)
    }
}
