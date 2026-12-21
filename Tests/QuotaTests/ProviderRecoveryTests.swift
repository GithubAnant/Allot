import XCTest
@testable import Quota

final class ProviderRecoveryTests: XCTestCase {
    func testDefaultSettingsDoNotRequireMissingApps() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let settings = ["providerInstances": Dictionary(uniqueKeysWithValues:
            ["claudeAgent", "codex", "antigravity", "cursor"].map {
                ($0, ["driver": $0, "config": ["binaryPath": root.appendingPathComponent("absent").path]] as [String: Any])
            })]
        try JSONSerialization.data(withJSONObject: settings).write(to: root.appendingPathComponent("settings.json"))
        let db = root.appendingPathComponent("state.vscdb")
        let source = T3Source(directory: root, localAccounts: LocalAccounts(directory: root), cursorDatabase: db, homeDirectory: root)
        XCTAssertFalse(source.accounts().contains { [.codex, .claude, .antigravity, .cursor].contains($0.provider) })
        try Data().write(to: db)
        let cursor = try XCTUnwrap(source.accounts().first { $0.provider == .cursor })
        XCTAssertEqual(cursor.id, "cursor-local")
        XCTAssertEqual(cursor.configuration["localDatabase"], db.path)
    }

    @MainActor func testOnlyConnectedAccountsCanWarnInLimits() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = T3Store(source: T3Source(directory: root, localAccounts: LocalAccounts(directory: root), cursorDatabase: root, homeDirectory: root))
        store.accounts = [T3Provider.claude, .cursor, .antigravity, .codex].map {
            T3Account(id: $0.driver, provider: $0, name: $0.label)
        }
        store.limitAccounts = [:]
        store.errors = Dictionary(uniqueKeysWithValues: store.accounts.map { ($0.id, "Unavailable") })
        XCTAssertTrue(store.panelWarnings.isEmpty)
        XCTAssertEqual(store.errors.count, 4)
        store.accounts[0].addedInAllot = true
        store.limitAccounts["cursor"] = T3LimitAccount(key: "cursor", driver: "cursor", limits:
            try T3LimitReader.cursor(["planUsage": ["totalPercentUsed": 0]]))
        XCTAssertEqual(store.panelWarnings.map { $0.account.provider }, [.claude, .cursor])
    }

    func testUnavailableIsDifferentFromZero() throws {
        XCTAssertThrowsError(try T3LimitReader.claude(Data(#"{"rate_limits_available":true,"rate_limits":{}}"#.utf8)))
        XCTAssertThrowsError(try T3LimitReader.cursor(["planUsage": [:]]))
        XCTAssertThrowsError(try T3LimitReader.cursor(["planUsage": ["autoPercentUsed": false]]))
        XCTAssertEqual(try T3LimitReader.cursor(["planUsage": ["totalPercentUsed": "0"]]).windows.first?.usedPercent, 0)
        XCTAssertTrue(UsageFailure.limitMessage(URLError(.notConnectedToInternet)).contains("Offline"))
    }
}
