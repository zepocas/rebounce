import Foundation

public enum FileScanner {
    public static let extensions: Set<String> =
        AfconvertEngine.inputExtensions.union(["ogg", "oga", "opus", "wma", "wv", "ape"])

    /// Files are kept if dropped directly; folders are walked recursively.
    public static func audioFiles(in urls: [URL]) -> [URL] {
        let fm = FileManager.default
        var found: [URL] = []

        for url in urls {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let walker = fm.enumerator(
                    at: url,
                    includingPropertiesForKeys: [.isRegularFileKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants]
                )
                let files = (walker?.compactMap { $0 as? URL } ?? [])
                    .filter { extensions.contains($0.pathExtension.lowercased()) }
                    .sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
                found += files
            } else if extensions.contains(url.pathExtension.lowercased()) {
                found.append(url)
            }
        }
        return found
    }
}
