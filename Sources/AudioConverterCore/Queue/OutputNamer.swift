import Foundation

/// Actor because parallel jobs (a.mp3 and a.flac -> a.wav) must not claim the same name.
public actor OutputNamer {
    private var reserved: Set<String> = []
    private let exists: @Sendable (String) -> Bool

    public init(exists: @escaping @Sendable (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }) {
        self.exists = exists
    }

    public func reserve(input: URL, format: TargetFormat, outputDirectory: URL?) -> URL {
        let dir = outputDirectory ?? input.deletingLastPathComponent()
        let stem = input.deletingPathExtension().lastPathComponent
        let ext = format.fileExtension

        var n = 0
        while true {
            let suffix = n == 0 ? "" : (n == 1 ? "_converted" : "_converted\(n)")
            // Never overwrite: the first attempt is the plain name, collisions get _converted.
            let candidate = dir.appendingPathComponent("\(stem)\(suffix).\(ext)")
            if !reserved.contains(candidate.path), !exists(candidate.path) {
                reserved.insert(candidate.path)
                return candidate
            }
            n += 1
        }
    }
}
