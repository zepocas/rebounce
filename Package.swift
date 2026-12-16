// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Rebounce",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "RebounceCore", path: "Sources/RebounceCore"),
        .executableTarget(
            name: "Rebounce",
            dependencies: ["RebounceCore"],
            path: "Sources/Rebounce"
        ),
        .executableTarget(
            name: "rebounce-checks",
            dependencies: ["RebounceCore"],
            path: "Sources/CoreChecks"
        ),
    ]
)
