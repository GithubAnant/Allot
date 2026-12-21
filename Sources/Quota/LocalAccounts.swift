import Foundation

struct LocalAccount: Codable, Identifiable, Sendable {
    var id: UUID
    var provider: T3Provider
    var name: String
    var profile: String?
}
struct AccountDocument: Codable {
    var accounts: [LocalAccount] = []
    var hidden: Set<String> = []
    var removed: [LocalAccount]?
}

/// Stores names and isolated CLI homes only. The official CLIs own their credentials.
struct LocalAccounts: Sendable {
    var directory = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Allot")
    private var file: URL { directory.appendingPathComponent("accounts.json") }
    func load() throws -> AccountDocument {
        guard FileManager.default.fileExists(atPath: file.path) else { return AccountDocument() }
        let document = try JSONDecoder().decode(AccountDocument.self, from: Data(contentsOf: file))
        guard Set(document.accounts.map(\.id)).count == document.accounts.count,
              (document.accounts + (document.removed ?? [])).allSatisfy({ ($0.profile == nil ? [.codex, .claude].contains($0.provider) : [.cursor, .antigravity, .opencode].contains($0.provider) && $0.profile?.hasPrefix("/") == true) && !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.name.count <= 80 }) else { throw UsageFailure("Account settings are invalid.") }
        return document
    }
    func save(_ document: AccountDocument) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try JSONEncoder().encode(document).write(to: file, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    }
    func account(_ local: LocalAccount) -> T3Account {
        if let profile = local.profile {
            let key = local.provider == .cursor ? "localDatabase" : "profilePath"
            return T3Account(id: "allot-" + local.id.uuidString, provider: local.provider, name: local.name, configuration: [key: profile])
        }
        let home = directory.appendingPathComponent("Accounts/\(local.id.uuidString)").path
        let variable = local.provider == .claude ? "CLAUDE_CONFIG_DIR" : "CODEX_HOME"
        return T3Account(id: "allot-" + local.id.uuidString, provider: local.provider, name: local.name, home: home,
            environment: [variable: home, "ANTHROPIC_API_KEY": "", "ANTHROPIC_AUTH_TOKEN": "", "CLAUDE_CODE_OAUTH_TOKEN": "", "OPENAI_API_KEY": "", "CODEX_API_KEY": ""])
    }
    func add(provider: T3Provider, name: String) throws -> T3Account {
        try commit(prepare(provider: provider, name: name))
    }
    func prepare(provider: T3Provider, name: String) throws -> LocalAccount {
        guard [.codex, .claude].contains(provider), !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, name.count <= 80 else { throw UsageFailure(L.text("Enter an account name.")) }
        let existing = try load()
        guard !(existing.accounts + (existing.removed ?? [])).contains(where: {
            $0.provider == provider && $0.name.caseInsensitiveCompare(name.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
        }) else { throw UsageFailure("This name is already in use. Choose another or reconnect the existing account.") }
        let local = LocalAccount(id: UUID(), provider: provider, name: name.trimmingCharacters(in: .whitespacesAndNewlines))
        let account = account(local)
        try FileManager.default.createDirectory(atPath: account.home!, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        if provider == .codex {
            let config = URL(fileURLWithPath: account.home!).appendingPathComponent("config.toml")
            try Data("cli_auth_credentials_store = \"keyring\"\n".utf8).write(to: config, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: config.path)
        }
        return local
    }
    func commit(_ local: LocalAccount) throws -> T3Account {
        var document = try load()
        guard !document.accounts.contains(where: { $0.provider == local.provider && ($0.name.caseInsensitiveCompare(local.name) == .orderedSame || (local.profile != nil && $0.profile == local.profile)) }) else {
            throw UsageFailure("This name or profile is already in use.")
        }
        document.accounts.append(local)
        try save(document)
        return account(local)
    }
    func remove(_ account: T3Account) throws {
        var document = try load()
        if let local = document.accounts.first(where: { "allot-" + $0.id.uuidString == account.id }) {
            document.removed = (document.removed ?? []) + [local]
        }
        document.accounts.removeAll { "allot-" + $0.id.uuidString == account.id }
        document.hidden.insert(account.id)
        try save(document)
    }
    func restore(_ id: String) throws {
        var document = try load()
        if let index = document.removed?.firstIndex(where: { "allot-" + $0.id.uuidString == id }),
           let local = document.removed?.remove(at: index) { document.accounts.append(local) }
        document.hidden.remove(id)
        try save(document)
    }
    func restoreDiscovered() throws {
        var document = try load(); document.accounts += document.removed ?? []; document.removed = nil; document.hidden = []; try save(document)
    }
    static func signIn(_ account: T3Account) async throws {
        if account.provider == .cursor, let database = account.configuration["localDatabase"] {
            _ = try await CursorCredentials.token(database: database, allowInteraction: true)
            return
        }
        guard [.claude, .codex].contains(account.provider), !account.environmentUnavailable else {
            throw UsageFailure("Sign in from the provider app for this profile.")
        }
        let command = account.provider == .claude ? "claude" : "codex"
        guard let executable = Command.executable(command) else { throw UsageFailure(L.text("Install the provider CLI first.")) }
        _ = try await Command.run(executable, account.provider == .claude ? ["auth", "login", "--claudeai"] : ["login"], environment: account.environment, timeout: 180)
    }
}
