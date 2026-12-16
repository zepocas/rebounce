// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AudioConverter",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "AudioConverterCore", path: "Sources/AudioConverterCore"),
        .executableTarget(
            name: "AudioConverter",
            dependencies: ["AudioConverterCore"],
            path: "Sources/AudioConverter"
        ),
        .executableTarget(
            name: "core-checks",
            dependencies: ["AudioConverterCore"],
            path: "Sources/CoreChecks"
        ),
    ]
)
