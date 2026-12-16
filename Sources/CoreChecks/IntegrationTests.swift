import Foundation
import Foundation
@testable import AudioConverterCore

/// Runs the real /usr/bin/afconvert and afinfo end to end.
final class IntegrationTests: XCTestCase {
    func testBatchConvertsSineToMonoWav() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ac-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let seedWAV = dir.appendingPathComponent("seed.wav")
        try Data(wavSine()).write(to: seedWAV)
        let router = EngineRouter(ffmpegURL: nil, ffprobeURL: nil)

        let settings = ConversionSettings(format: .aiff24, sampleRate: .hz44100, channels: .mono)
        let items = [WorkItem(input: seedWAV)]
        let box = StatusBox()
        await BatchRunner(router: router).run(items, settings: settings) { _, status in await box.set(status) }

        guard case .done(let out) = await box.last else {
            XCTFail("expected done, got \(String(describing: await box.last))"); return
        }
        XCTAssertEqual(out.lastPathComponent, "seed.aif")
        let info = await AudioProbe.probe(out, ffprobe: nil)
        XCTAssertEqual(info?.sampleRate, 44100)
        XCTAssertEqual(info?.channels, 1)
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.contains("partial") }
        XCTAssertTrue(leftovers.isEmpty)
    }

    func testFailureSurfacesStderrAndLeavesNoPartial() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ac-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let bad = dir.appendingPathComponent("broken.mp3")
        try Data("not audio".utf8).write(to: bad)

        let box = StatusBox()
        await BatchRunner(router: EngineRouter(ffmpegURL: nil, ffprobeURL: nil))
            .run([WorkItem(input: bad)], settings: ConversionSettings()) { _, s in await box.set(s) }

        guard case .failed(let msg) = await box.last else { XCTFail("expected failure"); return }
        XCTAssertTrue(msg.hasPrefix("afconvert:"))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: dir.path), ["broken.mp3"])
    }
}

actor StatusBox {
    var last: JobStatus?
    func set(_ s: JobStatus) { last = s }
}

/// 0.1 s of 16-bit stereo 48 kHz 440 Hz tone, built by hand so tests need no external tool.
private func wavSine() -> [UInt8] {
    let rate = 48_000, frames = rate / 10, ch = 2
    var pcm = [UInt8]()
    for i in 0..<frames {
        let v = Int16(8000 * sin(2 * .pi * 440 * Double(i) / Double(rate)))
        for _ in 0..<ch { pcm += withUnsafeBytes(of: v.littleEndian, Array.init) }
    }
    func le32(_ x: Int) -> [UInt8] { withUnsafeBytes(of: UInt32(x).littleEndian, Array.init) }
    func le16(_ x: Int) -> [UInt8] { withUnsafeBytes(of: UInt16(x).littleEndian, Array.init) }
    return Array("RIFF".utf8) + le32(36 + pcm.count) + Array("WAVEfmt ".utf8) + le32(16) + le16(1) + le16(ch)
        + le32(rate) + le32(rate * ch * 2) + le16(ch * 2) + le16(16) + Array("data".utf8) + le32(pcm.count) + pcm
}
