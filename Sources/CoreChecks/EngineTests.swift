import Foundation
import Foundation
@testable import RebounceCore

private func request(_ format: TargetFormat, rate: SampleRate = .keep, ch: ChannelMode = .keep) -> ConversionRequest {
    ConversionRequest(
        input: URL(fileURLWithPath: "/in/a.mp3"),
        output: URL(fileURLWithPath: "/out/a.wav"),
        settings: ConversionSettings(format: format, sampleRate: rate, channels: ch)
    )
}

final class AfconvertArgsTests: XCTestCase {
    let engine = AfconvertEngine()

    func testWav24WithRateAndMono() {
        let args = engine.command(for: request(.wav24, rate: .hz44100, ch: .mono)).arguments
        XCTAssertEqual(args, ["-f", "WAVE", "-d", "LEI24@44100", "-c", "1", "/in/a.mp3", "/out/a.wav"])
    }

    func testHighSampleRates() {
        XCTAssertEqual(engine.command(for: request(.wav24, rate: .hz96000)).arguments.prefix(4).last, "LEI24@96000")
        XCTAssertEqual(engine.command(for: request(.wav24, rate: .hz88200)).arguments.prefix(4).last, "LEI24@88200")
    }

    func testAiff16KeepsOriginal() {
        let args = engine.command(for: request(.aiff16)).arguments
        XCTAssertEqual(args, ["-f", "AIFF", "-d", "BEI16", "/in/a.mp3", "/out/a.wav"])
    }

    func testAacSetsBitrate() {
        let args = engine.command(for: request(.m4aAAC256, rate: .hz48000)).arguments
        XCTAssertEqual(args, ["-f", "m4af", "-d", "aac@48000", "-b", "256000", "/in/a.mp3", "/out/a.wav"])
    }

    func testRejectsMp3OutputAndOgg() {
        XCTAssertFalse(engine.canConvert(input: URL(fileURLWithPath: "/a.flac"), to: .mp3_320))
        XCTAssertFalse(engine.canConvert(input: URL(fileURLWithPath: "/a.ogg"), to: .wav16))
        XCTAssertTrue(engine.canConvert(input: URL(fileURLWithPath: "/a.FLAC"), to: .wav16))
    }
}

final class FfmpegArgsTests: XCTestCase {
    let engine = FfmpegEngine(executable: URL(fileURLWithPath: "/opt/homebrew/bin/ffmpeg"))

    func testMp3Stereo() {
        let args = engine.command(for: request(.mp3_320, rate: .hz48000, ch: .stereo)).arguments
        XCTAssertTrue(args.contains("libmp3lame"))
        XCTAssertEqual(args.suffix(5), ["-ar", "48000", "-ac", "2", "/out/a.wav"])
    }

    func testDisplayStringQuotesSpaces() {
        let cmd = ToolCommand(executable: URL(fileURLWithPath: "/usr/bin/afconvert"), arguments: ["-f", "my file.wav"])
        XCTAssertEqual(cmd.displayString, "afconvert -f 'my file.wav'")
    }
}

final class RoutingTests: XCTestCase {
    let ffmpegURL = URL(fileURLWithPath: "/x/ffmpeg")

    func testAfconvertPreferredWhenSupported() {
        let r = EngineRouter(ffmpegURL: ffmpegURL, ffprobeURL: nil)
        let e = r.engine(for: URL(fileURLWithPath: "/a.flac"), settings: ConversionSettings(format: .wav16))
        XCTAssertEqual(e?.name, "afconvert")
    }

    func testOggAndMp3FallBackToFfmpeg() {
        let r = EngineRouter(ffmpegURL: ffmpegURL, ffprobeURL: nil)
        XCTAssertEqual(r.engine(for: URL(fileURLWithPath: "/a.ogg"), settings: ConversionSettings())?.name, "ffmpeg")
        XCTAssertEqual(r.engine(for: URL(fileURLWithPath: "/a.wav"), settings: ConversionSettings(format: .mp3_320))?.name, "ffmpeg")
    }

    func testMissingFfmpegYieldsNilAndHidesMp3() {
        let r = EngineRouter(ffmpegURL: nil, ffprobeURL: nil)
        XCTAssertTrue(r.engine(for: URL(fileURLWithPath: "/a.ogg"), settings: ConversionSettings()) == nil)
        XCTAssertFalse(r.availableFormats.contains(.mp3_320))
    }

    func testExplicitFfmpegPreference() {
        let r = EngineRouter(ffmpegURL: ffmpegURL, ffprobeURL: nil)
        let s = ConversionSettings(enginePreference: .ffmpeg)
        XCTAssertEqual(r.engine(for: URL(fileURLWithPath: "/a.flac"), settings: s)?.name, "ffmpeg")
    }

    func testDetectorChecksHomebrewBeforePath() {
        let found = EngineDetector.find("ffmpeg", pathEnvironment: "/usr/bin") { $0 == "/opt/homebrew/bin/ffmpeg" || $0 == "/usr/bin/ffmpeg" }
        XCTAssertEqual(found?.path, "/opt/homebrew/bin/ffmpeg")
        XCTAssertEqual(EngineDetector.find("ffmpeg", pathEnvironment: "", isExecutable: { _ in false }), nil)
    }
}

final class ProbeTests: XCTestCase {
    func testParsesAfinfo() {
        let text = "Data format:     1 ch,  48000 Hz, .mp3 (0x00000000) 0 bits/channel"
        XCTAssertEqual(AudioProbe.parseAfinfo(text), AudioInfo(codec: "mp3", sampleRate: 48000, channels: 1))
        let pcm = "Data format:     2 ch,  44100 Hz, Int16, interleaved"
        XCTAssertEqual(AudioProbe.parseAfinfo(pcm)?.codec, "Int16")
        XCTAssertEqual(AudioProbe.parseAfinfo("garbage"), nil)
    }

    func testParsesFfprobe() {
        XCTAssertEqual(AudioProbe.parseFfprobeCSV("vorbis,44100,2\n"), AudioInfo(codec: "vorbis", sampleRate: 44100, channels: 2))
        XCTAssertEqual(AudioProbe.parseFfprobeCSV(""), nil)
    }
}

final class NamingTests: XCTestCase {
    func testCollisionsAndParallelReservations() async {
        let namer = OutputNamer(exists: { $0 == "/d/a.wav" })
        let input = URL(fileURLWithPath: "/d/a.mp3")
        let first = await namer.reserve(input: input, format: .wav16, outputDirectory: nil)
        let second = await namer.reserve(input: input, format: .wav16, outputDirectory: nil)
        XCTAssertEqual(first.lastPathComponent, "a_converted.wav")
        XCTAssertEqual(second.lastPathComponent, "a_converted2.wav")
    }

    func testCustomDirectory() async {
        let namer = OutputNamer(exists: { _ in false })
        let out = await namer.reserve(input: URL(fileURLWithPath: "/d/a.mp3"), format: .aiff24, outputDirectory: URL(fileURLWithPath: "/o"))
        XCTAssertEqual(out.path, "/o/a.aif")
    }
}

final class ScannerTests: XCTestCase {
    func testRecursesSkipsHiddenAndNonAudio() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("scan-\(UUID().uuidString)")
        let sub = root.appendingPathComponent("a/b")
        try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        for name in ["x.MP3", "notes.txt", ".hidden.wav", "a/y.flac", "a/b/z.ogg"] {
            try Data().write(to: root.appendingPathComponent(name))
        }
        let names = FileScanner.audioFiles(in: [root]).map(\.lastPathComponent)
        XCTAssertEqual(names.sorted(), ["x.MP3", "y.flac", "z.ogg"])
    }

    func testDefaultsTo48kWav24() {
        XCTAssertEqual(ConversionSettings().sampleRate, .hz48000)
        XCTAssertEqual(ConversionSettings().format, .wav24)
    }
}
