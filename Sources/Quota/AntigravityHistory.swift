import Foundation

/// Reads local Antigravity transcript metadata (tokens, timestamps, models) without loading message text.
enum AntigravityHistory {
    struct TranscriptFile: Sendable {
        let url: URL
        let sessionID: String
    }

    private struct UsageRow {
        let timestampMs: Double
        let model: String
        let rateModel: String?
        let uncachedInput: Double
        let cachedInput: Double
        let output: Double
        let dedupeKey: String?
    }

    static func transcriptFiles(in home: URL) -> [TranscriptFile] {
        let roots = [".gemini/antigravity/brain", ".gemini/antigravity-ide/brain"]
            .map { home.appendingPathComponent($0) }
        return roots.flatMap { transcriptFiles(under: $0) }
    }

    private static func transcriptFiles(under root: URL) -> [TranscriptFile] {
        guard let sessions = try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return sessions.compactMap { directory -> TranscriptFile? in
            let url = directory.appendingPathComponent(".system_generated/logs/transcript.jsonl")
            guard FileManager.default.fileExists(atPath: url.path) else { return nil }
            return TranscriptFile(url: url, sessionID: directory.lastPathComponent)
        }
    }

    static func cacheDocument(path: String, sessionID: String, size: Int, mtimeMs: Double) throws -> Data? {
        let rows = try parseFile(path: path, sessionID: sessionID)
        guard !rows.isEmpty else { return nil }
        var models: [String] = []
        var modelIndex: [String: Int] = [:]
        func index(of name: String) -> Int {
            if let existing = modelIndex[name] { return existing }
            let next = models.count
            models.append(name)
            modelIndex[name] = next
            return next
        }
        let encodedRows: [[Any]] = rows.map { row in
            let mIdx = index(of: row.model)
            let rateIdx: Any = row.rateModel.map { index(of: $0) } ?? NSNull()
            return [
                row.timestampMs, mIdx, 0,
                row.uncachedInput, row.cachedInput, 0, row.output, 0,
                row.dedupeKey ?? NSNull(), NSNull(), 0, rateIdx
            ]
        }
        let payload: [String: Any] = [
            "version": 18,
            "models": models,
            "sessions": [sessionID],
            "files": [path: ["p": "antigravity", "s": size, "m": mtimeMs, "r": encodedRows, "t": []]]
        ]
        return try JSONSerialization.data(withJSONObject: payload)
    }

    static func normalizedRateModel(_ model: String) -> String? {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != "unknown" else { return nil }
        let pattern = #"-(?:tiered-)?(?:low|medium|high|xhigh|max)$"#
        let normalized = trimmed.replacingOccurrences(of: pattern, with: "", options: [.regularExpression, .caseInsensitive])
        return normalized.isEmpty || normalized == trimmed ? nil : normalized
    }

    private static func parseFile(path: String, sessionID: String) throws -> [UsageRow] {
        let handle = try FileHandle(forReadingFrom: URL(fileURLWithPath: path))
        defer { try? handle.close() }
        let markers = [Data("\"input_tokens\"".utf8), Data("\"output_tokens\"".utf8)]
        let newline = Data([10])
        var pending = Data()
        var rows: [UsageRow] = []
        while let chunk = try handle.read(upToCount: 1024 * 1024), !chunk.isEmpty {
            try autoreleasepool {
                pending.append(chunk)
                guard pending.count <= 32 * 1024 * 1024 else {
                    throw UsageFailure("A transcript record exceeded the reader's memory bound.")
                }
                var cursor = pending.startIndex
                while let separator = pending.range(of: newline, in: cursor..<pending.endIndex) {
                    let line = pending[cursor..<separator.lowerBound]
                    cursor = separator.upperBound
                    if markers.contains(where: { line.range(of: $0) != nil }),
                       let row = parseLine(line, sessionID: sessionID) {
                        rows.append(row)
                    }
                }
                pending.removeSubrange(..<cursor)
            }
        }
        // A final complete record can lack a newline. Retry a partial tail when the file grows.
        if !pending.isEmpty, let row = parseLine(pending, sessionID: sessionID) { rows.append(row) }
        return rows
    }

    private struct Metadata: Decodable {
        let source, created_at: String
        let model: String?
        let step_index: Int?
        let input_tokens, output_tokens: Int
        let cache_read_tokens: Int?
    }

    private static func parseLine(_ data: Data.SubSequence, sessionID: String) -> UsageRow? {
        guard let entry = try? JSONDecoder().decode(Metadata.self, from: data),
              entry.source == "MODEL", let date = T3Date.parse(entry.created_at) else { return nil }
        let input = entry.input_tokens, cached = entry.cache_read_tokens ?? 0, output = entry.output_tokens
        guard input >= 0, cached >= 0, output >= 0,
              input > 0 || cached > 0 || output > 0 else { return nil }
        let name = entry.model?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let model = name.isEmpty ? "unknown" : name
        return UsageRow(
            timestampMs: date.timeIntervalSince1970 * 1000,
            model: model,
            rateModel: normalizedRateModel(model),
            uncachedInput: Double(input),
            cachedInput: Double(cached),
            output: Double(output),
            dedupeKey: entry.step_index.map { "antigravity:\(sessionID):\($0)" }
        )
    }
}
