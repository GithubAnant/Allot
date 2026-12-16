import Foundation
import SQLite3

enum OpenCodeHistory {
    // Project usage metadata only. Never load messages, parts, or credentials into the history engine.
    static func rows(_ url: URL) throws -> Data {
        let failure = UsageFailure("Could not read OpenCode history.")
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { throw failure }
        let sql = """
        SELECT json_group_array(json_array(time_created, session_id, data->>'$.modelID',
            data->>'$.tokens.input', data->>'$.tokens.cache.read', data->>'$.tokens.cache.write',
            data->>'$.tokens.output', data->>'$.tokens.reasoning', data->>'$.tokens.total', data->>'$.cost'))
        FROM message WHERE data->>'$.role'='assistant' AND json_type(data,'$.tokens')='object'
        """
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_ROW, let bytes = sqlite3_column_text(statement, 0) else { throw failure }
        return Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, 0)))
    }
}
