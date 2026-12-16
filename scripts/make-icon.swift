#!/usr/bin/env swift
// Renders Resources/AppIcon.icns. Usage: swift scripts/make-icon.swift <output.icns>
import AppKit

func render(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let s = CGFloat(pixels) / 1024
    ctx.cgContext.scaleBy(x: s, y: s)

    // Standard macOS icon grid: 824pt body centred on a 1024pt canvas.
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.shadowBlurRadius = 24
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.set()
    NSColor.black.setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    NSGradient(
        starting: NSColor(red: 0.98, green: 0.97, blue: 0.94, alpha: 1),
        ending: NSColor(red: 0.90, green: 0.89, blue: 0.85, alpha: 1)
    )!.draw(in: body, angle: -90)

    // One sine wave converting from digital to analog: a coarse sample-and-hold staircase on the
    // left whose steps get finer in time (sample rate) and height (bit depth) until it is smooth.
    let ink = NSColor(red: 0.12, green: 0.14, blue: 0.19, alpha: 1)
    let left: CGFloat = 200, right: CGFloat = 824, midY = body.midY
    let amp: CGFloat = 250, cycles = 1.15, phase = 0.07
    func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
    func wave(_ x: CGFloat) -> CGFloat { sin(2 * .pi * (cycles * (x - left) / (right - left) - phase)) }

    let switchX = left + (right - left) * 0.55
    let path = NSBezierPath()
    path.lineWidth = 30
    path.lineCapStyle = .round
    path.lineJoinStyle = .miter
    path.miterLimit = 2

    var x = left
    var y = midY
    var started = false
    while x < switchX {
        let p = (x - left) / (switchX - left)
        let width = lerp(104, 24, p)
        let levels = lerp(3, 9, p)
        let held = (wave(x + width / 2) * levels).rounded() / levels
        y = midY + amp * held
        // Begin on the first step itself so there is no vertical stub at the left edge.
        if started { path.line(to: NSPoint(x: x, y: y)) } else { path.move(to: NSPoint(x: x, y: y)); started = true }
        path.line(to: NSPoint(x: x + width, y: y))
        x += width
    }
    while x <= right {
        path.line(to: NSPoint(x: x, y: midY + amp * wave(x)))
        x += 2
    }
    ink.setStroke()
    path.stroke()
    NSGraphicsContext.restoreGraphicsState()

    return rep.representation(using: .png, properties: [:])!
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: make-icon.swift <output.icns>\n".utf8))
    exit(2)
}
let out = URL(fileURLWithPath: CommandLine.arguments[1])
let set = FileManager.default.temporaryDirectory.appendingPathComponent("Rebounce-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: set) }

for base in [16, 32, 128, 256, 512] {
    try render(pixels: base).write(to: set.appendingPathComponent("icon_\(base)x\(base).png"))
    try render(pixels: base * 2).write(to: set.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}

let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", set.path, "-o", out.path]
try task.run()
task.waitUntilExit()
exit(task.terminationStatus)
