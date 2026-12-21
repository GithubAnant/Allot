import Foundation
import Observation

@MainActor @Observable
final class T3Store {
    var accounts: [T3Account] = []
    var limitAccounts: [String: T3LimitAccount] = [:]
    var pools: [T3Pool] = []
    var errors: [String: String] = [:]
    var summary: T3Summary?
    var summaryError: String?
    var historyDate: Date?
    var refreshing = false
    var historyLoading = false
    var days = 30
    var metric = T3Metric.limits
    var selectedProvider: T3Provider?
    var notices: [String] = []
    static let ranges = [1, 7, 30, 90, 0]
    private struct Snapshot: Codable {
        let summary: T3Summary
        let date: Date?
        let notices: [String]
    }
    private struct RangeKey: Hashable {
        let days: Int
        let provider: T3Provider?
    }
    @ObservationIgnored private var recentRanges: [RangeKey: Snapshot] = [:]
    private let poolEngine = T3PoolEngine()
    private var poolRevision = 0
    private let defaults: UserDefaults
    private let source: T3Source
    private let history: T3History
    private var timer: Task<Void, Never>?
    private var lastRefresh = Date.distantPast
    init(source: T3Source = T3Source(), defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.source = source; history = T3History(source: source)
        accounts = source.accounts()
        for range in Self.ranges {
            if let data = defaults.data(forKey: "allot-range-\(range)"),
               let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) {
                recentRanges[RangeKey(days: range, provider: nil)] = snapshot
            }
        }
        displayRange()
        if summary == nil, let data = defaults.data(forKey: "t3-port-summary") {
            summary = try? JSONDecoder().decode(T3Summary.self, from: data)
        }
        if let data = defaults.data(forKey: "t3-port-limits"), let cached = try? JSONDecoder().decode([String: T3LimitAccount].self, from: data) { limitAccounts = cached.filter { id, snapshot in snapshot.driver != "antigravity" && accounts.contains { $0.id == id } }; rebuildPools() }
    }
    func start() {
        timer?.cancel()
        timer = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(300)) } catch { return }
                await self?.refresh()
            }
        }
        Task { await refresh() }
    }
    var canRefresh: Bool { !refreshing && Date().timeIntervalSince(lastRefresh) > 5 }
    private struct FetchOutcome: Sendable {
        let account: T3Account
        let snapshot: T3LimitAccount?
        let errorMessage: String?
    }

    func refresh() async {
        guard canRefresh else { return }
        refreshing = true; lastRefresh = Date(); accounts = source.accounts()
        let activeIDs = Set(accounts.map(\.id))
        limitAccounts = limitAccounts.filter { activeIDs.contains($0.key) }; errors = errors.filter { activeIDs.contains($0.key) }
        let currentAccounts = accounts
        let reader = T3LimitReader(source: source)
        async let historyRefresh: () = refreshHistory(scan: true)
        await withTaskGroup(of: FetchOutcome.self) { group in
            for account in currentAccounts {
                group.addTask {
                    do {
                        let snapshot = try await reader.fetch(account)
                        return FetchOutcome(account: account, snapshot: snapshot, errorMessage: nil)
                    } catch {
                        return FetchOutcome(account: account, snapshot: nil, errorMessage: UsageFailure.limitMessage(error))
                    }
                }
            }
            for await outcome in group {
                applyFetchOutcome(outcome)
            }
        }
        await historyRefresh
        await rebuildPoolsNow()
        if let data = try? JSONEncoder().encode(limitAccounts) { defaults.set(data, forKey: "t3-port-limits") }
        refreshing = false
    }

    private func applyFetchOutcome(_ outcome: FetchOutcome) {
        let id = outcome.account.id
        guard accounts.contains(where: { $0.id == id }) else { return }
        if let snapshot = outcome.snapshot {
            limitAccounts[id] = snapshot
            errors[id] = nil
        } else {
            if outcome.account.provider == .antigravity || outcome.account.provider == .opencode { limitAccounts[id] = nil }
            errors[id] = outcome.errorMessage ?? "Could not read limits. Try refreshing."
        }
        rebuildPools()
    }
    private var currentRange: RangeKey { RangeKey(days: days, provider: selectedProvider) }

    private func displayRange() {
        let cached = recentRanges[currentRange]
        summary = cached?.summary
        historyDate = cached?.date
        notices = cached?.notices ?? []
        summaryError = nil
    }

    // Scan once per sync. Prioritize the visible range, then prepare the rest
    // without evicting the previous snapshots while a refresh is running.
    private func refreshHistory(scan: Bool = false) async {
        historyLoading = true
        defer { historyLoading = false }
        var completed = Set<RangeKey>()
        var rescan = scan
        while true {
            let pending = ([days] + Self.ranges).map { RangeKey(days: $0, provider: selectedProvider) }
            guard let key = pending.first(where: { !completed.contains($0) }) else { return }
            completed.insert(key)
            do {
                let result = try await history.summary(days: key.days, provider: key.provider?.rawValue,
                                                       scan: rescan, includeAllHistory: rescan)
                rescan = false
                let snapshot = Snapshot(summary: result.0, date: result.1, notices: result.2)
                recentRanges[key] = snapshot
                if key == currentRange { displayRange() }
                if key.provider == nil, let data = try? JSONEncoder().encode(snapshot) {
                    defaults.set(data, forKey: "allot-range-\(key.days)")
                }
            } catch {
                if key == currentRange || rescan {
                    summaryError = (error as? UsageFailure)?.message ?? "Could not read usage history."
                }
                if rescan { return }
            }
        }
    }

    private func switchRange() {
        displayRange()
        guard summary == nil, !historyLoading else { return }
        Task { if !historyLoading { await refreshHistory() } }
    }

    func selectDays(_ value: Int) {
        guard value != days || summaryError != nil else { return }
        days = value
        switchRange()
    }
    func selectProvider(_ provider: T3Provider?) {
        selectedProvider = provider
        rebuildPools()
        switchRange()
    }
    func hiddenAccounts() -> [T3Account] { source.accounts(hidden: true) }

    func reconnect(_ account: T3Account) async throws {
        try source.localAccounts.restore(account.id)
        accounts = source.accounts()
        try await updateAccount(account)
    }

    func updateAccount(_ account: T3Account, allowCursorInteraction: Bool = false) async throws {
        do {
            let result = try await T3LimitReader(source: source).fetch(account, allowCursorInteraction: allowCursorInteraction)
            guard accounts.contains(where: { $0.id == account.id }) else { return }
            limitAccounts[account.id] = result
            errors[account.id] = nil
            rebuildPools()
        } catch {
            errors[account.id] = UsageFailure.limitMessage(error)
            throw error
        }
    }

    func connect(_ provider: T3Provider, name: String, path: String) async throws {
        guard !name.isEmpty, name.count <= 80 else { throw UsageFailure(L.text("Enter an account name.")) }
        let local = source.localAccounts
        let draft: LocalAccount
        if [.claude, .codex].contains(provider) {
            draft = try local.prepare(provider: provider, name: name)
            try await LocalAccounts.signIn(local.account(draft))
        } else {
            let root = URL(fileURLWithPath: (path as NSString).expandingTildeInPath).resolvingSymlinksInPath()
            let file = provider == .opencode ? root : root.appendingPathComponent("User/globalStorage/state.vscdb")
            let defaults = [source.cursorDatabase, source.homeDirectory.appendingPathComponent(".local/share/opencode")] + Antigravity.databases(in: source.homeDirectory)
            guard !defaults.contains(where: { $0.resolvingSymlinksInPath().path == file.path }) else {
                throw UsageFailure("Default profile. Use the account list to reconnect it.")
            }
            guard !path.isEmpty, FileManager.default.fileExists(atPath: file.path) else {
                throw UsageFailure("Choose a signed-in profile folder.")
            }
            draft = LocalAccount(id: UUID(), provider: provider, name: name, profile: file.path)
            let candidate = local.account(draft)
            let snapshot = try await T3LimitReader(source: source).fetch(candidate, allowCursorInteraction: provider == .cursor)
            _ = try local.commit(draft)
            accounts = source.accounts()
            limitAccounts[candidate.id] = snapshot
            rebuildPools()
            return
        }
        let account = try local.commit(draft)
        accounts = source.accounts()
        try await updateAccount(account)
    }
    func removeAccount(_ account: T3Account) throws {
        try source.localAccounts.remove(account)
        accounts = source.accounts(); limitAccounts[account.id] = nil; errors[account.id] = nil
        rebuildPools()
        if let data = try? JSONEncoder().encode(limitAccounts) { defaults.set(data, forKey: "t3-port-limits") }
    }
    func restoreAccounts() throws { try source.localAccounts.restoreDiscovered(); accounts = source.accounts() }
    private func rebuildPools() {
        Task { await rebuildPoolsNow() }
    }
    private func rebuildPoolsNow() async {
        poolRevision += 1
        let revision = poolRevision
        let selected = Array(limitAccounts.values.filter { selectedProvider == nil || T3Provider.from(driver: $0.driver) == selectedProvider })
        guard !selected.isEmpty else { pools = []; return }
        do {
            let result = try await poolEngine.pools(selected)
            guard revision == poolRevision else { return }
            pools = result
        } catch {
            if revision == poolRevision { summaryError = "Could not combine account limits." }
        }
    }
}
