import XCTest
@testable import Quota

final class PerformanceTests: XCTestCase {
    func testPoolWorkerReusesEngineWithoutStaleQuota() async throws {
        let worker = T3PoolEngine()
        let window = T3Window(id: "weekly", kind: "weekly", label: "Weekly", usedPercent: 20)
        var account = T3LimitAccount(key: "sample", driver: "claudeAgent", displayName: "Sample", limits: T3Limits(checkedAt: T3Date.iso(), windows: [window]))
        let first = try await worker.pools([account])
        XCTAssertEqual(first.first?.windows.first?.remaining, 80)
        account.limits.windows[0].usedPercent = 60
        let next = try await worker.pools([account])
        XCTAssertEqual(next.first?.windows.first?.remaining, 40)
    }

    func testRepeatedRangeAndRefreshInvalidation() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let now = Date().addingTimeInterval(-3600).timeIntervalSince1970 * 1000
        let rows: [[Any]] = (0..<5000).map { [now, 0, 0, 100, 200, 0, 50, 0, "key-\($0)", NSNull(), 0] }
        let url = root.appendingPathComponent("usage-scan-cache-v17.json")
        func write(_ records: [[Any]]) throws {
            try JSONSerialization.data(withJSONObject: ["version": 17, "models": ["test"], "sessions": ["s"], "files": ["missing": ["p": "codex", "s": 1, "m": now, "r": records, "t": []]]]).write(to: url)
        }
        try write(rows)
        let history = T3History(source: T3Source(directory: root, localAccounts: LocalAccounts(directory: root.appendingPathComponent("accounts")), cursorDatabase: root.appendingPathComponent("no-cursor"), homeDirectory: root))
        let first = try await history.summary(days: 30)
        XCTAssertEqual(first.0.totalTokens, 1_750_000)
        var samples: [Double] = []
        for _ in 0..<5 {
            let start = Date()
            let next = try await history.summary(days: 30)
            samples.append(Date().timeIntervalSince(start) * 1000)
            XCTAssertEqual(next.0.totalTokens, first.0.totalTokens)
        }
        print("Repeated 30d, 5000 records, median ms: \(samples.sorted()[2])")
        try write([])
        let refreshed = try await history.summary(days: 30, scan: true)
        XCTAssertEqual(refreshed.0.totalTokens, 0)
    }
}
