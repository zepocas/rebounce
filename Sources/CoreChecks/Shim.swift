import Foundation

// Stand-in for XCTest, which needs Xcode. Keeps the assertions portable to a real test target.
nonisolated(unsafe) var failureCount = 0

@MainActor open class XCTestCase {
    public required init() {}
}

func XCTFail(_ message: String, file: StaticString = #filePath, line: UInt = #line) {
    failureCount += 1
    print("    FAIL \((String(describing: file) as NSString).lastPathComponent):\(line) \(message)")
}

func XCTAssertTrue(_ e: @autoclosure () throws -> Bool, file: StaticString = #filePath, line: UInt = #line) {
    do { if try !e() { XCTFail("expected true", file: file, line: line) } }
    catch { XCTFail("threw \(error)", file: file, line: line) }
}

func XCTAssertFalse(_ e: @autoclosure () throws -> Bool, file: StaticString = #filePath, line: UInt = #line) {
    do { if try e() { XCTFail("expected false", file: file, line: line) } }
    catch { XCTFail("threw \(error)", file: file, line: line) }
}

func XCTAssertEqual<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, file: StaticString = #filePath, line: UInt = #line) {
    do {
        let (x, y) = try (a(), b())
        if x != y { XCTFail("\(x) != \(y)", file: file, line: line) }
    } catch { XCTFail("threw \(error)", file: file, line: line) }
}

@MainActor func run<T: XCTestCase>(_ type: T.Type, _ name: String, _ body: (T) async throws -> Void) async {
    let before = failureCount
    do { try await body(T()) } catch { XCTFail("\(name) threw \(error)") }
    print("\(failureCount == before ? "ok  " : "FAIL") \(type).\(name)")
}
