import Foundation

public enum TargetFormat: String, CaseIterable, Sendable, Identifiable {
    case wav16, wav24, aiff16, aiff24, m4aAAC256, mp3_320

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .wav16: "WAV (16-bit PCM)"
        case .wav24: "WAV (24-bit PCM)"
        case .aiff16: "AIFF (16-bit)"
        case .aiff24: "AIFF (24-bit)"
        case .m4aAAC256: "M4A (AAC 256k)"
        case .mp3_320: "MP3 (320k)"
        }
    }

    public var fileExtension: String {
        switch self {
        case .wav16, .wav24: "wav"
        case .aiff16, .aiff24: "aif"
        case .m4aAAC256: "m4a"
        case .mp3_320: "mp3"
        }
    }

    /// afconvert cannot encode MP3.
    public var requiresFfmpeg: Bool { self == .mp3_320 }
}

public enum SampleRate: String, CaseIterable, Sendable, Identifiable {
    case keep, hz44100, hz48000, hz88200, hz96000

    public var id: String { rawValue }

    public var hz: Int? {
        switch self {
        case .keep: nil
        case .hz44100: 44_100
        case .hz48000: 48_000
        case .hz88200: 88_200
        case .hz96000: 96_000
        }
    }

    public var displayName: String {
        switch self {
        case .keep: "Keep original"
        case .hz44100: "44.1 kHz"
        case .hz48000: "48 kHz"
        case .hz88200: "88.2 kHz"
        case .hz96000: "96 kHz"
        }
    }
}

public enum ChannelMode: String, CaseIterable, Sendable, Identifiable {
    case keep, mono, stereo

    public var id: String { rawValue }

    public var count: Int? {
        switch self {
        case .keep: nil
        case .mono: 1
        case .stereo: 2
        }
    }

    public var displayName: String {
        switch self {
        case .keep: "Keep original"
        case .mono: "Mono"
        case .stereo: "Stereo"
        }
    }
}

public enum EnginePreference: String, CaseIterable, Sendable {
    case auto, ffmpeg
}

public struct ConversionSettings: Sendable, Equatable {
    public var format: TargetFormat
    public var sampleRate: SampleRate
    public var channels: ChannelMode
    /// nil means "same folder as source".
    public var outputDirectory: URL?
    public var enginePreference: EnginePreference

    public init(
        format: TargetFormat = .wav24,
        sampleRate: SampleRate = .hz48000,
        channels: ChannelMode = .keep,
        outputDirectory: URL? = nil,
        enginePreference: EnginePreference = .auto
    ) {
        self.format = format
        self.sampleRate = sampleRate
        self.channels = channels
        self.outputDirectory = outputDirectory
        self.enginePreference = enginePreference
    }
}

public struct ConversionRequest: Sendable, Equatable {
    public var input: URL
    public var output: URL
    public var settings: ConversionSettings

    public init(input: URL, output: URL, settings: ConversionSettings) {
        self.input = input
        self.output = output
        self.settings = settings
    }
}
