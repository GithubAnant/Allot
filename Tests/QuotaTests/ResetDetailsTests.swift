import XCTest
@testable import Quota

final class ResetDetailsTests: XCTestCase {
    func testBankedCountAndExpiry() throws {
        let report: [String: Any] = ["availableCount": 2, "credits": [
            ["status": "spent", "expiresAt": 1700000000],
            ["status": "available", "expiresAt": 1900000000],
            ["status": "available", "expiresAt": 1800000000]
        ]]
        let result: [String: Any] = ["rateLimits": [:], "rateLimitResetCredits": report,
                                    "rateLimitsByLimitId": ["codex": ["secondary": ["usedPercent": 25]]]]
        let limits = try T3LimitReader.codex(JSONSerialization.data(withJSONObject: ["result": result]))
        XCTAssertEqual(limits.windows.first?.usedPercent, 25)
        XCTAssertEqual(limits.resetCredits?.availableCount, 2)
        XCTAssertEqual(T3Date.parse(limits.resetCredits?.nextExpiresAt)?.timeIntervalSince1970, 1800000000)
        let missing = try T3LimitReader.codex(JSONSerialization.data(withJSONObject: ["result": ["rateLimits": [:]]]))
        XCTAssertNil(missing.resetCredits)
    }
    @MainActor func testSeparateAccountSchedules() throws {
        func segment(_ key: String, _ seconds: Double) -> T3Segment {
            T3Segment(key: key, name: key, remaining: 50, used: 50,
                      reset: T3Date.iso(Date(timeIntervalSince1970: seconds)), refill: 50, credits: 0)
        }
        let pool = T3Pool(driver: "codex", windows: [
            T3PoolWindow(id: "weekly", label: "Weekly", remaining: 50, segments: [segment("a", 300),segment("b", 200)]),
            T3PoolWindow(id: "session", label: "Session", remaining: 50, segments: [segment("a", 100),nil])
        ])
        XCTAssertEqual(ResetDetails.schedule(pool, account: "a").map { $0.1.timeIntervalSince1970 }, [100,300])
        XCTAssertEqual(ResetDetails.schedule(pool, account: "b").map { $0.1.timeIntervalSince1970 }, [200])
    }
}
