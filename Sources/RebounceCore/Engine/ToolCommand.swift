import Foundation

public struct ToolCommand: Sendable, Equatable {
    public var executable: URL
    public var arguments: [String]

    public init(executable: URL, arguments: [String]) {
        self.executable = executable
        self.arguments = arguments
    }

    /// Shell-pasteable form for the command preview footer.
    public var displayString: String {
        ([executable.lastPathComponent] + arguments).map(Self.quote).joined(separator: " ")
    }

    private static func quote(_ s: String) -> String {
        let safe = s.allSatisfy { $0.isLetter || $0.isNumber || "-_./@:=".contains($0) }
        return safe && !s.isEmpty ? s : "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
