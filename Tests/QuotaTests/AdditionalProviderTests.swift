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

        // Proto3 omits float remaining_fraction when exhausted (0.0) while keeping reset_time.
        let exhaustedQuota = Data([18, 2, 8, 90])
        let exhaustedModel = field([10], Data("Exhausted".utf8)) + field([122], exhaustedQuota)
        let exhaustedStatus = field([138, 2], field([10], exhaustedModel))
        let exhaustedRecord = field([10], field([18], field([10], exhaustedStatus.base64EncodedData())))
        let exhaustedWindows = try Antigravity.parse(exhaustedRecord, now: Date(timeIntervalSince1970: 1))
        XCTAssertEqual(exhaustedWindows.first?.usedPercent, 100)
        XCTAssertEqual(exhaustedWindows.first?.label, "Exhausted")
    }
    func testAntigravityCLIUsageParsingAndPooling() throws {
        let payload: [String: Any] = [
            "status": "SUCCESS",
            "num_turns": 0,
            "command": [
                "name": "usage",
                "data": [
                    "groups": [
                        [
                            "name": "Gemini Models",
                            "buckets": [
                                ["id": "gemini-weekly", "name": "Weekly Limit Remaining", "window": "weekly", "remaining_fraction": 0.25, "reset_time": "2026-12-28T15:00:00Z"],
                                ["id": "gemini-5h", "name": "Five Hour Limit Remaining", "window": "5h", "remaining_fraction": 0.8, "reset_time": "2026-12-21T19:00:00Z"],
                                ["id": "gemini-5h", "name": "Duplicate", "window": "5h", "remaining_fraction": 0.1],
                            ]
                        ],
                        [
                            "name": "Claude and GPT models",
                            "buckets": [
                                ["id": "3p-weekly", "name": "Weekly Limit Remaining", "window": "weekly", "remaining_fraction": 1],
                                ["id": "3p-5h", "name": "Five Hour Limit Remaining", "window": "5h", "remaining_fraction": 0, "reset_time": "2026-12-21T19:00:00Z"],
                                ["id": "invalid-bool", "window": "5h", "remaining_fraction": false],
                                ["id": "invalid-missing", "window": "5h"],
                                ["id": "invalid-range", "window": "5h", "remaining_fraction": 1.5],
                            ]
                        ]
                    ]
                ]
            ]
        ]
        let data = try JSONSerialization.data(withJSONObject: payload)
        let windows = try Antigravity.parseCLI(data)
        XCTAssertEqual(windows.map(\.id), ["gemini-weekly", "gemini-5h", "3p-weekly", "3p-5h"])
        XCTAssertEqual(windows.map(\.label), ["Gemini · Weekly", "Gemini · Session", "Claude & GPT · Weekly", "Claude & GPT · Session"])
        XCTAssertEqual(windows.map { $0.usedPercent.rounded() }, [75, 20, 0, 100])
        XCTAssertEqual(windows[1].usedPercent, 20, accuracy: 1e-9)
        XCTAssertEqual(windows.map(\.windowDurationMins), [10080, 300, 10080, 300])
        XCTAssertNil(windows[2].resetsAt)
        XCTAssertNotNil(T3Date.parse(windows[0].resetsAt))

        let account = T3LimitAccount(key: "antigravity-local", driver: "antigravity", displayName: "Antigravity",
                                     limits: T3Limits(checkedAt: "2026-12-21T14:00:00Z", windows: windows))
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode([account]))
        let pooled = try T3Engine().call("poolJSON", object: ["accounts": encoded, "now": 1797861600000.0])
        let pools = try JSONDecoder().decode([T3Pool].self, from: pooled)
        XCTAssertEqual(pools.count, 1)
        XCTAssertEqual(pools[0].windows.map(\.id), ["gemini-5h", "gemini-weekly", "3p-5h", "3p-weekly"])
        XCTAssertEqual(pools[0].windows.map(\.remaining), [80, 25, 0, 100])

        XCTAssertThrowsError(try Antigravity.parseCLI(Data(#"{"status":"ERROR"}"#.utf8)))
        XCTAssertThrowsError(try Antigravity.parseCLI(Data("not json".utf8)))
    }
    func testAntigravityCLIDiscoveryAndFallback() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let binDir = root.appendingPathComponent(".gemini/bin")
        try FileManager.default.createDirectory(at: binDir, withIntermediateDirectories: true)
        let agy = binDir.appendingPathComponent("agy")
        let script = #"""
        #!/bin/sh
        if [ "$1" = "--help" ]; then echo "  usage    Show account quota usage" >&2; exit 0; fi
        if [ "$FAIL_AGY" = "1" ]; then exit 1; fi
        if [ "$1" = "usage" ] && [ "$2" = "--json" ]; then
          printf '{"status":"SUCCESS","num_turns":0,"command":{"name":"usage","data":{"groups":[{"name":"Gemini Models","buckets":[{"id":"gemini-5h","window":"5h","remaining_fraction":0.6,"reset_time":"2099-01-01T00:00:00Z"}]}]}}}\n'
          exit 0
        fi
        exit 2
        """#
        try script.write(to: agy, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: agy.path)

        let source = T3Source(directory: root.appendingPathComponent("no-t3"),
                              localAccounts: LocalAccounts(directory: root.appendingPathComponent("Allot")),
                              cursorDatabase: root.appendingPathComponent("no-cursor"),
                              homeDirectory: root)
        let account = try XCTUnwrap(source.accounts().first { $0.provider == .antigravity })
        XCTAssertEqual(account.id, "antigravity-local")
        let live = try await T3LimitReader(source: source).fetch(account)
        XCTAssertEqual(live.limits.windows.map(\.id), ["gemini-5h"])
        XCTAssertEqual(live.limits.windows.first?.usedPercent, 40)
        do {
            _ = try await Antigravity.readCLI(executable: agy.path, now: .distantFuture)
            XCTFail("Expired CLI windows must not be displayed")
        } catch { XCTAssertTrue(error is UsageFailure) }

        var failingAccount = account
        failingAccount.environment["FAIL_AGY"] = "1"
        do {
            _ = try await T3LimitReader(source: source).fetch(failingAccount)
            XCTFail("Expected signed-out agy without IDE database to fail")
        } catch {
            XCTAssertTrue(error is UsageFailure)
        }

        // With an unexpired IDE state.vscdb present, a failing CLI falls back to the IDE cache.
        func field(_ tag: [UInt8], _ value: Data) -> Data { Data(tag + [UInt8(value.count)]) + value }
        let futureTs: [UInt8] = [128, 128, 128, 128, 15] // > 2097
        let quota = Data([13, 0, 0, 0, 63, 18, UInt8(futureTs.count + 1), 8] + futureTs)
        let model = field([10], Data("Gemini Fallback".utf8)) + field([122], quota)
        let status = field([138, 2], field([10], model))
        let record = field([10], field([18], field([10], status.base64EncodedData())))
        let dbDir = root.appendingPathComponent("Library/Application Support/Antigravity IDE/User/globalStorage")
        try FileManager.default.createDirectory(at: dbDir, withIntermediateDirectories: true)
        let db = dbDir.appendingPathComponent("state.vscdb")
        let sql = "CREATE TABLE ItemTable (key TEXT UNIQUE, value BLOB); INSERT INTO ItemTable VALUES ('antigravityUnifiedStateSync.userStatus', '\(record.base64EncodedString())');"
        _ = try await Command.run("/usr/bin/sqlite3", [db.path, sql])

        let fallback = try await Antigravity.read(in: root, binaryPath: "/usr/bin/false")
        XCTAssertEqual(fallback.windows.first?.label, "Gemini Fallback")
        XCTAssertEqual(fallback.windows.first?.usedPercent, 50)

        do {
            _ = try await T3LimitReader(source: source).fetch(failingAccount)
            XCTFail("An isolated CLI account must not reuse the default IDE profile")
        } catch { XCTAssertTrue(error is UsageFailure) }
        let old = binDir.appendingPathComponent("old-agy")
        try "#!/bin/sh\n[ \"$1\" = --help ] && echo --json-schema && exit 0\ntouch \"$0.invoked\"\n".write(to: old, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: old.path)
        let oldFallback = try await Antigravity.read(in: root, binaryPath: old.path)
        XCTAssertEqual(oldFallback.windows.first?.label, "Gemini Fallback")
        XCTAssertFalse(FileManager.default.fileExists(atPath: old.path + ".invoked"))

        // An explicit profilePath reads only that database without invoking agy.
        var profileAccount = account
        profileAccount.configuration["profilePath"] = db.path
        let profileResult = try await T3LimitReader(source: source).fetch(profileAccount)
        XCTAssertEqual(profileResult.limits.windows.first?.label, "Gemini Fallback")

        XCTAssertEqual(source.accounts().map(\.provider), [.antigravity])
        // T3Store.refresh() awaits pool aggregation so pools are ready immediately on return.
        let suite = UUID().uuidString
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let store = await MainActor.run { T3Store(source: source, defaults: UserDefaults(suiteName: suite)!) }
        await store.refresh()
        let diag = await MainActor.run {
            "accounts=\(store.accounts.map(\.id)) limits=\(Array(store.limitAccounts.keys)) errors=\(store.errors) pools=\(store.pools.map(\.driver)) summaryError=\(String(describing: store.summaryError))"
        }
        let poolDrivers = await MainActor.run { store.pools.map(\.driver) }
        XCTAssertEqual(poolDrivers, ["antigravity"], diag)
    }
    func testAntigravityHistoryTranscriptScanAndPricing() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let logs = root.appendingPathComponent(".gemini/antigravity/brain/session-1/.system_generated/logs")
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        let now = T3Date.iso()
        let lines: [[String: Any]] = [
            ["step_index": 1, "type": "PLANNER_RESPONSE", "source": "MODEL", "created_at": now, "model": "gemini-4-carbon-medium", "input_tokens": 10000, "cache_read_tokens": 20000, "output_tokens": 1000, "content": "private text must never enter usage"],
            ["step_index": 1, "type": "PLANNER_RESPONSE", "source": "MODEL", "created_at": now, "model": "gemini-4-carbon-medium", "input_tokens": 10000, "cache_read_tokens": 20000, "output_tokens": 1000],
            ["step_index": 2, "type": "PLANNER_RESPONSE", "source": "MODEL", "created_at": now, "model": "gemini-4-neon-high", "input_tokens": 500, "cache_read_tokens": 1000, "output_tokens": 200],
            ["step_index": 3, "type": "CHECKPOINT", "source": "SYSTEM", "created_at": now, "input_tokens": 99999, "output_tokens": 9999],
            ["step_index": 4, "type": "GENERIC", "source": "MODEL", "created_at": now, "content": "mentions input_tokens in text"],
        ]
        var fileData = Data()
        for entry in lines {
            fileData.append(try JSONSerialization.data(withJSONObject: entry))
            fileData.append(10)
        }
        try fileData.write(to: logs.appendingPathComponent("transcript.jsonl"))

        let source = T3Source(directory: root.appendingPathComponent("no-t3"),
                              localAccounts: LocalAccounts(directory: root.appendingPathComponent("Allot")),
                              cursorDatabase: root.appendingPathComponent("no-cursor"),
                              homeDirectory: root)
        let (summary, _, notices) = try await T3History(source: source).summary(days: 30, scan: true)
        XCTAssertTrue(notices.isEmpty)
        XCTAssertEqual(summary.totalTokens, 32700)
        XCTAssertEqual(summary.sessions, 1)
        XCTAssertGreaterThan(summary.costUsd, 0)
        XCTAssertEqual(summary.providers.map(\.provider), ["antigravity"])
        let carbon = try XCTUnwrap(summary.models.first { $0.model == "gemini-4-carbon-medium" })
        XCTAssertEqual(carbon.totalTokens, 31000)
        XCTAssertEqual(carbon.unpricedRecords, 0)
        let neon = try XCTUnwrap(summary.models.first { $0.model == "gemini-4-neon-high" })
        XCTAssertEqual(neon.totalTokens, 1700)
        XCTAssertEqual(neon.unpricedRecords, 0)
        XCTAssertEqual(carbon.costUsd, 0.064, accuracy: 1e-9)
        XCTAssertEqual(neon.costUsd, 0.00465, accuracy: 1e-9)
    }

    func testLegacyAntigravityLogThenUsage() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let logs = root.appendingPathComponent(".gemini/antigravity-ide/brain/session/.system_generated/logs")
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        let url = logs.appendingPathComponent("transcript.jsonl")
        let source = T3Source(directory: root, localAccounts: LocalAccounts(directory: root),
                              cursorDatabase: root.appendingPathComponent("no-cursor"), homeDirectory: root)
        let history = T3History(source: source)
        let now = T3Date.iso()
        let legacy = #"{"source":"MODEL","created_at":"\#(now)","content":"private"}"#
        try legacy.write(to: url, atomically: true, encoding: .utf8)
        do {
            _ = try await history.summary(days: 1, scan: true)
            XCTFail("A legacy log should not report zero cost")
        } catch is UsageFailure {}
        let helium = #"{"source":"MODEL","created_at":"\#(now)","model":"gemini-helium-xhigh","input_tokens":1000,"cache_read_tokens":100,"output_tokens":200}"#
        let unknown = #"{"source":"MODEL","created_at":"\#(now)","model":"not-priced","input_tokens":1,"output_tokens":1}"#
        let invalid = #"{"source":"MODEL","created_at":"\#(now)","input_tokens":true,"output_tokens":100}"#
        let lines = [legacy, helium, invalid, unknown].joined(separator: "\n")
        try lines.write(to: url, atomically: true, encoding: .utf8)
        let (result, _, _) = try await history.summary(days: 1, scan: true)
        XCTAssertEqual(result.totalTokens, 1302)
        XCTAssertEqual(result.costUsd, 0.0030075, accuracy: 1e-9)
        XCTAssertEqual(result.models.first { $0.model == "not-priced" }?.unpricedRecords, 1)
        try (lines + "\n{").write(to: url, atomically: true, encoding: .utf8)
        let (partial, _, _) = try await history.summary(days: 1, scan: true)
        XCTAssertEqual(partial.totalTokens, result.totalTokens)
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
