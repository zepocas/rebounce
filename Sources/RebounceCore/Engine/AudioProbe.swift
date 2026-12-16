import Foundation

public struct AudioInfo: Sendable, Equatable {
    public var codec: String
    public var sampleRate: Int
    public var channels: Int

    public init(codec: String, sampleRate: Int, channels: Int) {
        self.codec = codec
        self.sampleRate = sampleRate
        self.channels = channels
    }

    public var summary: String {
        let khz = Double(sampleRate) / 1000
        return "\(codec.uppercased()) · \(khz.formatted(.number.precision(.fractionLength(0...1)))) kHz · \(channels) ch"
    }
}

public enum AudioProbe {
    public static func probe(_ url: URL, ffprobe: URL?) async -> AudioInfo? {
        if let out = try? await ProcessRunner.run(
            ToolCommand(executable: URL(fileURLWithPath: "/usr/bin/afinfo"), arguments: [url.path])
        ), let info = parseAfinfo(out.stdout) {
            return info
        }
        guard let ffprobe,
              let out = try? await ProcessRunner.run(ToolCommand(executable: ffprobe, arguments: [
                  "-v", "error", "-select_streams", "a:0",
                  "-show_entries", "stream=codec_name,sample_rate,channels",
                  "-of", "csv=p=0", url.path,
              ]))
        else { return nil }
        return parseFfprobeCSV(out.stdout)
    }

    /// Matches e.g. `1 ch,  48000 Hz, .mp3 (0x...)` or `2 ch, 44100 Hz, Int16, interleaved`.
    public static func parseAfinfo(_ text: String) -> AudioInfo? {
        let pattern = /(\d+) ch,\s+(\d+) Hz,\s+(\S+)/
        guard let m = text.firstMatch(of: pattern),
              let ch = Int(m.1), let hz = Int(m.2) else { return nil }
        let codec = m.3.trimmingCharacters(in: CharacterSet(charactersIn: ".,"))
        return AudioInfo(codec: codec, sampleRate: hz, channels: ch)
    }

    /// ffprobe csv field order follows the stream's own order: codec_name,sample_rate,channels.
    public static func parseFfprobeCSV(_ text: String) -> AudioInfo? {
        let fields = text.split(whereSeparator: \.isNewline).first?.split(separator: ",").map(String.init) ?? []
        guard fields.count >= 3, let hz = Int(fields[1]), let ch = Int(fields[2]) else { return nil }
        return AudioInfo(codec: fields[0], sampleRate: hz, channels: ch)
    }
}
