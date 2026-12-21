import Foundation

/// Read live Antigravity quotas via the official `agy` CLI (no model turn),
/// falling back to the IDE's cached user-status record. No Google credentials or direct API calls.
enum Antigravity {
    static func executable(in home: URL, binaryPath: String? = nil, searchSystemPaths: Bool? = nil) -> String? {
        if let binary = binaryPath, !binary.isEmpty {
            return resolveBinary(binary)
        }
        return candidateExecutablePaths(in: home, searchSystemPaths: searchSystemPaths)
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    private static func resolveBinary(_ binary: String) -> String? {
        if let found = Command.executable(binary) { return found }
        return FileManager.default.isExecutableFile(atPath: binary) ? binary : nil
    }

    private static func candidateExecutablePaths(in home: URL, searchSystemPaths: Bool?) -> [String] {
        var paths = [
            home.appendingPathComponent(".gemini/bin/agy").path,
            home.appendingPathComponent(".local/bin/agy").path,
        ]
        let isCurrentHome = home.standardizedFileURL == FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL
        if searchSystemPaths ?? isCurrentHome {
            paths += ["/opt/homebrew/bin/agy", "/usr/local/bin/agy", "/usr/bin/agy"]
        }
        return paths
    }

    static func databases(in home: URL) -> [URL] {
        ["Antigravity IDE", "Antigravity"].map {
            home.appendingPathComponent("Library/Application Support/\($0)/User/globalStorage/state.vscdb")
        }.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    static func isAvailable(in home: URL, binaryPath: String? = nil) -> Bool {
        executable(in: home, binaryPath: binaryPath) != nil || !databases(in: home).isEmpty
    }

    static func read(in home: URL, binaryPath: String? = nil, environment: [String: String] = [:], now: Date = Date()) async throws -> T3Limits {
        var failure: UsageFailure?
        if let binary = executable(in: home, binaryPath: binaryPath) {
            do { return try await readCLI(executable: binary, environment: environment, now: now) }
            catch let error as UsageFailure { failure = error }
        }
        // Never substitute a different account's local IDE data for an isolated CLI environment.
        let files = environment.isEmpty ? databases(in: home) : []
        guard !files.isEmpty else { throw failure ?? UsageFailure("Antigravity CLI is not installed.") }
        do { return try await read(databases: files, now: now) }
        catch {
            if let failure { throw failure }
            throw error
        }
    }

    static func readCLI(executable: String, environment: [String: String] = [:], now: Date = Date()) async throws -> T3Limits {
        // Older releases lack this subcommand. Never pass "usage" as a prompt.
        guard let help = try? await Command.run(executable, ["--help"], environment: environment,
                                                includeStandardError: true, timeout: 5),
              String(decoding: help, as: UTF8.self).split(separator: "\n").contains(where: {
                  $0.split(whereSeparator: { $0.isWhitespace }).first == "usage"
              }) else {
            throw UsageFailure("Update agy to a version that supports usage --json.")
        }
        let data: Data
        do {
            data = try await Command.run(executable, ["usage", "--json"], environment: environment, timeout: 20)
        } catch {
            throw UsageFailure("Could not load Antigravity limits. Check your connection and agy sign-in.")
        }
        let windows = try parseCLI(data).filter { window in
            guard let reset = T3Date.parse(window.resetsAt) else { return true }
            return reset > now
        }
        guard !windows.isEmpty else {
            throw UsageFailure("Antigravity CLI reported no subscription limits.")
        }
        return T3Limits(checkedAt: T3Date.iso(now), windows: windows)
    }

    static func read(databases: [URL], now: Date = Date()) async throws -> T3Limits {
        var failure = "Open Antigravity IDE and sign in to load model limits."
        var expired = false
        for database in databases {
            switch await readDatabase(database, now: now) {
            case .loaded(let windows): return T3Limits(checkedAt: T3Date.iso(now), windows: windows)
            case .expired: expired = true
            case .empty: continue
            case .failed(let message): failure = message
            }
        }
        throw UsageFailure(expired ? "Cached limits expired. Open Antigravity IDE, then refresh Allot." : failure)
    }

    private enum DatabaseResult {
        case loaded([T3Window])
        case expired
        case empty
        case failed(String)
    }

    private static func readDatabase(_ database: URL, now: Date) async -> DatabaseResult {
        let query = "SELECT value FROM ItemTable WHERE key='antigravityUnifiedStateSync.userStatus' AND length(value)<1000000 LIMIT 1"
        guard let data = try? await Command.run("/usr/bin/sqlite3", ["-readonly", database.path, query]) else {
            return .failed("Could not read the IDE profile. Open the IDE and retry.")
        }
        guard !data.isEmpty else { return .empty }
        guard let record = Data(base64Encoded: data, options: .ignoreUnknownCharacters),
              let windows = try? parse(record, now: .distantPast), !windows.isEmpty else {
            return .failed("No readable model quotas in this IDE profile.")
        }
        let current = windows.filter { (T3Date.parse($0.resetsAt) ?? .distantPast) > now }
        return current.isEmpty ? .expired : .loaded(current)
    }

    static func parseCLI(_ data: Data) throws -> [T3Window] {
        let groups = try extractCLIGroups(data)
        var seen = Set<String>()
        return groups.flatMap { parseCLIGroup($0, seen: &seen) }
    }

    private static func extractCLIGroups(_ data: Data) throws -> [[String: Any]] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw UsageFailure("Invalid Antigravity CLI usage response.")
        }
        if let status = root["status"] as? String, status != "SUCCESS" {
            throw UsageFailure("Antigravity CLI could not read usage limits.")
        }
        let commandData = (root["command"] as? [String: Any])?["data"] as? [String: Any]
        guard let groups = (commandData?["groups"] ?? root["groups"]) as? [[String: Any]] else {
            throw UsageFailure("Antigravity CLI returned no quota groups.")
        }
        return groups
    }

    private static func parseCLIGroup(_ group: [String: Any], seen: inout Set<String>) -> [T3Window] {
        let groupName = shortGroupName(group["name"] as? String ?? "")
        let buckets = group["buckets"] as? [[String: Any]] ?? []
        return buckets.compactMap { parseCLIBucket($0, groupName: groupName, seen: &seen) }
    }

    private static func parseCLIBucket(_ bucket: [String: Any], groupName: String, seen: inout Set<String>) -> T3Window? {
        guard let id = bucket["id"] as? String, !id.isEmpty, id.count < 128 else { return nil }
        guard let remaining = numericFraction(bucket["remaining_fraction"]), seen.insert(id).inserted else { return nil }
        let fallbackName = nonEmptyString(bucket["name"]) ?? id
        let spec = windowSpec(for: bucket["window"] as? String ?? "", fallback: fallbackName)
        let label = groupName.isEmpty ? spec.label : "\(groupName) · \(spec.label)"
        let reset = (bucket["reset_time"] as? String).flatMap { T3Date.parse($0).map { T3Date.iso($0) } }
        return T3Window(
            id: id,
            kind: spec.kind,
            label: label,
            usedPercent: T3LimitReader.clamp(100 * (1 - remaining)),
            resetsAt: reset,
            windowDurationMins: spec.durationMins
        )
    }

    private static func nonEmptyString(_ value: Any?) -> String? {
        guard let text = value as? String, !text.isEmpty else { return nil }
        return text
    }

    private static func numericFraction(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
        let fraction = number.doubleValue
        return fraction.isFinite && (0...1).contains(fraction) ? fraction : nil
    }

    private static func windowSpec(for window: String, fallback: String) -> (kind: String, durationMins: Int?, label: String) {
        switch window.lowercased() {
        case "5h": ("session", 300, "Session")
        case "weekly": ("weekly", 10080, "Weekly")
        case "monthly": ("monthly", 43200, "Monthly")
        case "daily": ("other", 1440, "Daily")
        default: ("other", nil, fallback)
        }
    }

    private static func shortGroupName(_ name: String) -> String {
        var trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasSuffix(" models") {
            trimmed = String(trimmed.dropLast(" models".count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed.replacingOccurrences(of: " and ", with: " & ", options: .caseInsensitive)
    }

    static func parse(_ record: Data, now: Date) throws -> [T3Window] {
        // StateSync entry → value → base64 UserStatus → model config → models.
        guard let entry = try Proto(record).bytes[1]?.first,
              let value = try Proto(entry).bytes[2]?.first,
              let encoded = try Proto(value).bytes[1]?.first,
              let status = Data(base64Encoded: encoded),
              let config = try Proto(status).bytes[33]?.first,
              let models = try Proto(config).bytes[1] else { return [] }
        var seen = Set<String>()
        return models.compactMap { parseModelWindow($0, now: now, seen: &seen) }
    }

    private static func parseModelWindow(_ data: Data, now: Date, seen: inout Set<String>) -> T3Window? {
        guard let model = try? Proto(data),
              let name = parseModelName(model),
              let quota = parseProtoQuota(model, now: now),
              seen.insert(name).inserted else { return nil }
        return T3Window(id: name.lowercased().replacingOccurrences(of: " ", with: "-") + "-quota",
                        kind: "other", label: name, usedPercent: 100 * (1 - Double(quota.remaining)),
                        resetsAt: T3Date.iso(Date(timeIntervalSince1970: Double(quota.seconds))), windowDurationMins: nil)
    }

    private static func parseModelName(_ model: Proto) -> String? {
        guard let label = model.bytes[1]?.first,
              let name = String(data: label, encoding: .utf8),
              !name.isEmpty, name.count < 128 else { return nil }
        return name
    }

    private static func parseProtoQuota(_ model: Proto, now: Date) -> (remaining: Float, seconds: UInt64)? {
        guard let quotaData = model.bytes[15]?.first, let quota = try? Proto(quotaData),
              let timestamp = quota.bytes[2]?.first, let seconds = (try? Proto(timestamp))?.integers[1],
              Double(seconds) > now.timeIntervalSince1970, seconds < 253402300800 else { return nil }
        // In proto3, remaining_fraction == 0.0 (exhausted) is omitted on the wire while reset_time remains present.
        guard !quota.fixed64.contains(1), quota.integers[1] == nil, quota.bytes[1] == nil else { return nil }
        let remaining = quota.floats[1] ?? 0
        guard remaining.isFinite, (0...1).contains(remaining) else { return nil }
        return (remaining, seconds)
    }

    // Decode one protobuf level at a time, only descending known field paths.
    private struct Proto {
        var bytes: [Int: [Data]] = [:]
        var floats: [Int: Float] = [:]
        var fixed64 = Set<Int>()
        var integers: [Int: UInt64] = [:]

        init(_ data: Data) throws {
            var input = data[...]
            let invalid = UsageFailure("Invalid Antigravity status.")
            func varint() throws -> UInt64 {
                var value: UInt64 = 0
                for shift in stride(from: 0, through: 63, by: 7) {
                    guard let byte = input.popFirst(), shift < 63 || byte <= 1 else { throw invalid }
                    value |= UInt64(byte & 127) << shift
                    if byte < 128 { return value }
                }
                throw invalid
            }
            while !input.isEmpty {
                let tag = try varint()
                guard tag >= 8, tag <= UInt32.max else { throw invalid }
                let key = Int(tag >> 3)
                switch tag & 7 {
                case 0: integers[key] = try varint()
                case 1:
                    guard input.count >= 8 else { throw invalid }
                    fixed64.insert(key)
                    input = input.dropFirst(8)
                case 2:
                    guard let length = Int(exactly: try varint()), length <= input.count else { throw invalid }
                    bytes[key, default: []].append(input.prefix(length))
                    input = input.dropFirst(length)
                case 5:
                    guard input.count >= 4 else { throw invalid }
                    let bits = input.prefix(4).reversed().reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
                    floats[key] = Float(bitPattern: bits)
                    input = input.dropFirst(4)
                default: throw invalid
                }
            }
        }
    }
}
