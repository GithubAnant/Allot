import XCTest
@testable import Quota

final class HistoryRangeTests: XCTestCase {
    func testCursorV2RecordsAreIncluded() throws {
        let now = Date().timeIntervalSince1970 * 1000
        let cache: [String: Any] = ["version": 2, "strings": ["model", "session"], "accounts": ["fixture": ["accountKey": "fixture", "sinceMs": 0, "untilMs": now, "fetchedAtMs": now, "records": [[now, 0, 1, 100, 200, 0, 50, NSNull(), "cursor-key"]]]]]
        let query: [String: Any] = ["rates": [:], "cursorCache": cache, "timeZone": "UTC", "sinceDay": "1970-01-01", "untilDay": "2099-01-01", "now": now]
        let data = try T3Engine().call("summaryJSON", object: query)
        XCTAssertEqual(try JSONDecoder().decode(T3Summary.self, from: data).totalTokens, 350)
    }
    func testReadOnlyCurrentCacheDiagnostic() throws {
        guard ProcessInfo.processInfo.environment["ALLOT_CACHE_DIAGNOSTIC"] == "1" else { throw XCTSkip("Opt-in read-only local-cache comparison") }
        let file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".t3/userdata/usage-scan-cache-v17.json")
        let engine = try T3Engine()
        _ = try engine.call("loadHistoryCacheJSON", json: Data(contentsOf: file))
        let calendar = Calendar.current, now = Date()
        let start = calendar.date(byAdding: .day, value: -89, to: calendar.startOfDay(for: now))!
        let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd"; formatter.locale = Locale(identifier: "en_US_POSIX")
        for (label, since) in [("90d", formatter.string(from: start)), ("All time", "1970-01-01")] {
            let data = try engine.call("summaryJSON", object: ["rates": [:], "timeZone": TimeZone.current.identifier, "sinceDay": since, "untilDay": formatter.string(from: now), "now": now.timeIntervalSince1970 * 1000])
            let summary = try JSONDecoder().decode(T3Summary.self, from: data)
            XCTAssertGreaterThan(summary.totalTokens, 0)
            print("Saved T3 cache, \(label): \(summary.totalTokens) tokens; \(summary.records) records")
        }
    }

    func testModernCacheRetainsThirtyBillionTokensWithoutOriginalTranscripts() async throws {
        for version in [16, 17, 18] {
            let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: root) }
            let now = Date().addingTimeInterval(-60 * 86400).timeIntervalSince1970 * 1000
            let row: [Any] = [now, 0, 0, 10_000_000_000, 19_000_000_000, 0, 1_000_000_000, 0, "request", NSNull(), 0]
            let cache: [String: Any] = ["version": version, "models": ["test"], "sessions": ["s"], "files": ["deleted-transcript": ["p": "claude", "s": 1, "m": now, "r": [row], "t": []]]]
            try JSONSerialization.data(withJSONObject: cache).write(to: root.appendingPathComponent("usage-scan-cache-v\(version).json"))
            let history = T3History(source: T3Source(directory: root, localAccounts: LocalAccounts(directory: root.appendingPathComponent("accounts")), cursorDatabase: root.appendingPathComponent("no-cursor"), homeDirectory: root))
            let recent = try await history.summary(days: 30)
            XCTAssertEqual(recent.0.totalTokens, 0)
            let wider = try await history.summary(days: 90)
            XCTAssertEqual(wider.0.totalTokens, 30_000_000_000)
            let all = try await history.summary(days: 0)
            XCTAssertEqual(all.0.totalTokens, 30_000_000_000)
        }
    }
    func testWideningDiscoversOlderTranscriptsAndAllTimeIncludesBeyondNinetyDays() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let projects = root.appendingPathComponent(".claude/projects")
        try FileManager.default.createDirectory(at: projects, withIntermediateDirectories: true)
        for age in [1, 60, 120] {
            let date = Date().addingTimeInterval(-Double(age) * 86400)
            let record: [String: Any] = ["type": "assistant", "timestamp": T3Date.iso(date), "sessionId": "s\(age)", "requestId": "r\(age)", "message": ["id": "m\(age)", "model": "test", "usage": ["input_tokens": 100, "output_tokens": 50]]]
            var data = try JSONSerialization.data(withJSONObject: record); data.append(10)
            let url = projects.appendingPathComponent("\(age).jsonl")
            try data.write(to: url)
            try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
        }
        let source = T3Source(directory: root.appendingPathComponent("no-t3"), localAccounts: LocalAccounts(directory: root.appendingPathComponent("accounts")), cursorDatabase: root.appendingPathComponent("no-cursor"), homeDirectory: root)
        let history = T3History(source: source)
        let recent = try await history.summary(days: 30)
        XCTAssertEqual(recent.0.totalTokens, 150)
        let ninety = try await history.summary(days: 90)
        XCTAssertEqual(ninety.0.totalTokens, 300)
        let all = try await history.summary(days: 0)
        XCTAssertEqual(all.0.totalTokens, 450)
        let narrow = try await history.summary(days: 7)
        XCTAssertEqual(narrow.0.totalTokens, 150)

        // The first sync must index older files even when 30 days is selected.
        let prepared = T3History(source: source)
        let initial = try await prepared.summary(days: 30, scan: true, includeAllHistory: true)
        XCTAssertEqual(initial.0.totalTokens, 150)
        try FileManager.default.removeItem(at: projects)
        for (days, expected) in [(7, 150), (90, 300), (0, 450)] {
            let result = try await prepared.summary(days: days)
            XCTAssertEqual(result.0.totalTokens, Double(expected))
        }
    }
}
