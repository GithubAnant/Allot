import XCTest
@testable import Quota

final class AdditionalProviderTests: XCTestCase {
    func testGoMissingVersusZero() throws {
        let result = try T3LimitReader.goLimits(["usage": ["weekly": ["percent": 0.0], "monthly": [:]]])
        XCTAssertEqual(result.windows.map(\.usedPercent), [0])
        XCTAssertNil(result.windows.first?.resetsAt)
        XCTAssertThrowsError(try T3LimitReader.goLimits(["usage": [:]]))
    }
    func testAntigravityQuota() throws {
        func field(_ tag: [UInt8], _ value: Data) -> Data {
            Data(tag + [UInt8(value.count)]) + value
        }
        let quota = Data([13, 0, 0, 0, 63, 18, 2, 8, 90])
        let model = field([10], Data("Gemini".utf8)) + field([122], quota)
        let status = field([138, 2], field([10], model))
        let record = field([10], field([18], field([10], status.base64EncodedData())))
        let windows = try Antigravity.parse(record, now: Date(timeIntervalSince1970: 1))
        XCTAssertEqual(windows.first?.usedPercent, 50)
        XCTAssertTrue(try Antigravity.parse(record, now: Date(timeIntervalSince1970: 91)).isEmpty)
        XCTAssertThrowsError(try Antigravity.parse(record.dropLast(), now: Date()))
    }
    func testOpenCodeHistory() throws {
        let engine = try T3Engine()
        let rows: [[Any]] = [[1000,"a","test",100,50,5,20,4,175,0.25],[2000,"a","test",100,50,5,20,4,179,0.5]]
        _ = try engine.call("loadOpenCodeJSON", json: JSONSerialization.data(withJSONObject: rows))
        let summary = try summarize(engine)
        XCTAssertEqual(summary.totalTokens, 354)
        XCTAssertEqual(summary.costUsd, 0.75)
        XCTAssertEqual(summary.sessions, 1)
    }
    func testInstalledOpenCodeHistory() throws {
        guard ProcessInfo.processInfo.environment["ALLOT_LIVE_PROVIDER_TESTS"] == "1" else { throw XCTSkip() }
        let db = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".local/share/opencode/opencode.db")
        guard FileManager.default.fileExists(atPath: db.path) else { throw XCTSkip() }
        let engine = try T3Engine()
        _ = try engine.call("loadOpenCodeJSON", json: OpenCodeHistory.rows(db))
        let summary = try summarize(engine)
        XCTAssertGreaterThan(summary.totalTokens, 0)
        print("Local OpenCode tokens:", summary.totalTokens)
    }
    private func summarize(_ engine: T3Engine) throws -> T3Summary {
        let data = try engine.call("summaryJSON", object: ["rates": [:], "timeZone": "UTC", "sinceDay": "1970-01-01", "untilDay": "2030-01-01", "now": Date().timeIntervalSince1970 * 1000])
        return try JSONDecoder().decode(T3Summary.self, from: data)
    }
}
