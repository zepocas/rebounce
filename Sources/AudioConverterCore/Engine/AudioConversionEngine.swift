import Foundation

public protocol AudioConversionEngine: Sendable {
    var name: String { get }
    func canConvert(input: URL, to format: TargetFormat) -> Bool
    func command(for request: ConversionRequest) -> ToolCommand
}

extension AudioConversionEngine {
    public func convert(_ request: ConversionRequest) async throws {
        try await ProcessRunner.run(command(for: request))
    }
}
