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
    private struct RangeKey: Hashable {
        let days: Int
        let provider: T3Provider?
    }
    @ObservationIgnored private var recentRanges: [RangeKey: (T3Summary, Date?, [String])] = [:]
    private let poolEngine = T3PoolEngine()
    private var poolRevision = 0
    private let source: T3Source
    private let history: T3History
    private var timer: Task<Void, Never>?
    private var lastRefresh = Date.distantPast
    init(source: T3Source = T3Source()) {
        self.source = source; history = T3History(source: source)
        accounts = source.accounts()
        if let data = UserDefaults.standard.data(forKey: "t3-port-summary"), let cached = try? JSONDecoder().decode(T3Summary.self, from: data) { summary = cached }
        if let data = UserDefaults.standard.data(forKey: "t3-port-limits"), let cached = try? JSONDecoder().decode([String: T3LimitAccount].self, from: data) { limitAccounts = cached.filter { id, snapshot in snapshot.driver != "antigravity" && accounts.contains { $0.id == id } }; rebuildPools() }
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
    func refresh() async {
        guard !refreshing, Date().timeIntervalSince(lastRefresh) > 5 else { return }
        refreshing = true; lastRefresh = Date(); accounts = source.accounts()
        let activeIDs = Set(accounts.map(\.id))
        limitAccounts = limitAccounts.filter { activeIDs.contains($0.key) }; errors = errors.filter { activeIDs.contains($0.key) }
        let reader = T3LimitReader(source: source)
        async let historyRefresh: () = refreshHistory(scan: true)
        await withTaskGroup(of: (String, Result<T3LimitAccount, Error>).self) { group in
            for account in accounts {
                group.addTask {
                    do { return (account.id, .success(try await reader.fetch(account))) }
                    catch { return (account.id, .failure(error)) }
                }
            }
            for await (id, result) in group {
                guard let account = accounts.first(where: { $0.id == id }) else { continue }
                switch result {
                case .success(let snapshot): limitAccounts[id] = snapshot; errors[id] = nil
                case .failure(let error):
                    if account.provider == .antigravity || account.provider == .opencode { limitAccounts[id] = nil }
                    errors[id] = (error as? UsageFailure)?.message ?? "Could not read limits."
                }
                rebuildPools()
            }
        }
        await historyRefresh
        if let data = try? JSONEncoder().encode(limitAccounts) { UserDefaults.standard.set(data, forKey: "t3-port-limits") }
        refreshing = false
    }
    func refreshHistory(scan: Bool = false) async {
        guard !historyLoading else { return }
        historyLoading = true
        defer { historyLoading = false }
        var rescan = scan
        if scan { recentRanges.removeAll(keepingCapacity: true) }
        while true {
            let key = RangeKey(days: days, provider: selectedProvider)
            do {
                let result = try await history.summary(days: key.days, provider: key.provider?.rawValue, scan: rescan)
                recentRanges[key] = result
                rescan = false
                // A newer click supersedes this result, even during a background scan.
                guard key.days == days, key.provider == selectedProvider else { continue }
                (summary, historyDate, notices) = result
                summaryError = nil
                if key.days == 30, key.provider == nil, let data = try? JSONEncoder().encode(result.0) {
                    UserDefaults.standard.set(data, forKey: "t3-port-summary")
                }
            } catch {
                rescan = false
                guard key.days == days, key.provider == selectedProvider else { continue }
                summaryError = (error as? UsageFailure)?.message ?? "Could not read usage history."
            }
            return
        }
    }
    func selectDays(_ value: Int) {
        guard value != days || summaryError != nil else { return }
        days = value
        if let cached = recentRanges[RangeKey(days: value, provider: selectedProvider)] {
            (summary, historyDate, notices) = cached
            summaryError = nil
        }
        Task { await refreshHistory() }
    }
    func selectProvider(_ provider: T3Provider?) { selectedProvider = provider; rebuildPools(); Task { await refreshHistory() } }
    func addAccount(provider: T3Provider, name: String) throws -> T3Account {
        let account = try source.localAccounts.add(provider: provider, name: name)
        accounts = source.accounts()
        return account
    }
    func removeAccount(_ account: T3Account) throws {
        try source.localAccounts.remove(account)
        accounts = source.accounts(); limitAccounts[account.id] = nil; errors[account.id] = nil
        rebuildPools()
        if let data = try? JSONEncoder().encode(limitAccounts) { UserDefaults.standard.set(data, forKey: "t3-port-limits") }
    }
    func restoreAccounts() throws { try source.localAccounts.restoreDiscovered(); accounts = source.accounts() }
    private func rebuildPools() {
        poolRevision += 1
        let revision = poolRevision
        let selected = Array(limitAccounts.values.filter { selectedProvider == nil || T3Provider.from(driver: $0.driver) == selectedProvider })
        guard !selected.isEmpty else { pools = []; return }
        Task {
            do {
                let result = try await poolEngine.pools(selected)
                guard revision == poolRevision else { return }
                pools = result
            } catch {
                if revision == poolRevision { summaryError = "Could not combine account limits." }
            }
        }
    }
}
