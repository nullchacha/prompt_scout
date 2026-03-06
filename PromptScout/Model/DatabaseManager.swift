import Foundation
import SQLite3

/// Thread-safe (main-thread-only for this app) SQLite wrapper.
/// Manages the full lifecycle: open, schema creation, CRUD, and search.
final class DatabaseManager {

    static let shared = DatabaseManager()

    private var db: OpaquePointer?

    // SQLite requires SQLITE_TRANSIENT so it copies bound strings immediately.
    private let SQLITE_TRANSIENT = unsafeBitCast(
        OpaquePointer(bitPattern: -1), to: sqlite3_destructor_type.self
    )

    // MARK: - Init

    private init() {
        openDatabase()
        createTable()
    }

    deinit {
        sqlite3_close(db)
    }

    // MARK: - Setup

    private func openDatabase() {
        guard let appSupport = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            print("[DB] Cannot resolve Application Support directory.")
            return
        }

        let dir = appSupport.appendingPathComponent(Constants.Database.directory)
        let dbURL = dir.appendingPathComponent(Constants.Database.fileName)

        do {
            try FileManager.default.createDirectory(
                at: dir, withIntermediateDirectories: true)
        } catch {
            print("[DB] Cannot create directory: \(error)")
            return
        }

        if sqlite3_open(dbURL.path, &db) != SQLITE_OK {
            print("[DB] Open failed: \(errorMessage)")
        }
    }

    private func createTable() {
        let sql = """
        CREATE TABLE IF NOT EXISTS \(Constants.Database.tableName) (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            title       TEXT,
            content     TEXT NOT NULL,
            hashtags    TEXT,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            created_at  TEXT NOT NULL,
            updated_at  TEXT NOT NULL
        );
        """
        if sqlite3_exec(db, sql, nil, nil, nil) != SQLITE_OK {
            print("[DB] Create table failed: \(errorMessage)")
        }
    }

    // MARK: - CRUD

    @discardableResult
    func insert(_ prompt: Prompt) -> Prompt? {
        let sql = """
        INSERT INTO \(Constants.Database.tableName)
            (title, content, hashtags, is_favorite, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            print("[DB] Insert prepare failed: \(errorMessage)")
            return nil
        }

        let now = DateFormatterHelper.dbString(from: Date())
        bindText(stmt, 1, prompt.title)
        bindText(stmt, 2, prompt.content)
        bindText(stmt, 3, prompt.hashtags)
        sqlite3_bind_int(stmt, 4, prompt.isFavorite ? 1 : 0)
        bindText(stmt, 5, now)
        bindText(stmt, 6, now)

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            print("[DB] Insert step failed: \(errorMessage)")
            return nil
        }

        let rowid = sqlite3_last_insert_rowid(db)
        let insertedDate = DateFormatterHelper.date(from: now) ?? Date()
        return Prompt(
            id: rowid,
            title: prompt.title,
            content: prompt.content,
            hashtags: prompt.hashtags,
            isFavorite: prompt.isFavorite,
            createdAt: insertedDate,
            updatedAt: insertedDate
        )
    }

    @discardableResult
    func update(_ prompt: Prompt) -> Bool {
        let sql = """
        UPDATE \(Constants.Database.tableName)
        SET title = ?, content = ?, hashtags = ?, is_favorite = ?, updated_at = ?
        WHERE id = ?;
        """
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            print("[DB] Update prepare failed: \(errorMessage)")
            return false
        }

        let now = DateFormatterHelper.dbString(from: Date())
        bindText(stmt, 1, prompt.title)
        bindText(stmt, 2, prompt.content)
        bindText(stmt, 3, prompt.hashtags)
        sqlite3_bind_int(stmt, 4, prompt.isFavorite ? 1 : 0)
        bindText(stmt, 5, now)
        sqlite3_bind_int64(stmt, 6, prompt.id)

        let ok = sqlite3_step(stmt) == SQLITE_DONE
        if !ok { print("[DB] Update step failed: \(errorMessage)") }
        return ok
    }

    @discardableResult
    func delete(id: Int64) -> Bool {
        let sql = "DELETE FROM \(Constants.Database.tableName) WHERE id = ?;"
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            print("[DB] Delete prepare failed: \(errorMessage)")
            return false
        }

        sqlite3_bind_int64(stmt, 1, id)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        if !ok { print("[DB] Delete step failed: \(errorMessage)") }
        return ok
    }

    // MARK: - Queries

    func fetchAll() -> [Prompt] {
        let sql = """
        SELECT id, title, content, hashtags, is_favorite, created_at, updated_at
        FROM \(Constants.Database.tableName)
        ORDER BY updated_at DESC;
        """
        return runQuery(sql)
    }

    func search(query: String, favoritesOnly: Bool) -> [Prompt] {
        var clauses: [String] = []
        if favoritesOnly { clauses.append("is_favorite = 1") }

        let hasQuery = !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if hasQuery {
            clauses.append("""
            (LOWER(title)    LIKE LOWER('%' || ? || '%')
             OR LOWER(content)  LIKE LOWER('%' || ? || '%')
             OR LOWER(hashtags) LIKE LOWER('%' || ? || '%'))
            """)
        }

        let whereClause = clauses.isEmpty ? "" : "WHERE \(clauses.joined(separator: " AND "))"
        let sql = """
        SELECT id, title, content, hashtags, is_favorite, created_at, updated_at
        FROM \(Constants.Database.tableName)
        \(whereClause)
        ORDER BY updated_at DESC;
        """

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }

        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            print("[DB] Search prepare failed: \(errorMessage)")
            return []
        }

        if hasQuery {
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            bindText(stmt, 1, trimmed)
            bindText(stmt, 2, trimmed)
            bindText(stmt, 3, trimmed)
        }

        return extractRows(from: stmt)
    }

    // MARK: - Helpers

    private func runQuery(_ sql: String) -> [Prompt] {
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
        return extractRows(from: stmt)
    }

    private func extractRows(from stmt: OpaquePointer?) -> [Prompt] {
        var results: [Prompt] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let p = rowToPrompt(stmt) { results.append(p) }
        }
        return results
    }

    private func rowToPrompt(_ stmt: OpaquePointer?) -> Prompt? {
        let id       = sqlite3_column_int64(stmt, 0)
        let title    = textColumn(stmt, 1) ?? ""
        guard let content = textColumn(stmt, 2) else { return nil }
        let hashtags = textColumn(stmt, 3) ?? ""
        let isFav    = sqlite3_column_int(stmt, 4) == 1
        let createdStr = textColumn(stmt, 5) ?? ""
        let updatedStr = textColumn(stmt, 6) ?? ""

        return Prompt(
            id: id,
            title: title,
            content: content,
            hashtags: hashtags,
            isFavorite: isFav,
            createdAt: DateFormatterHelper.date(from: createdStr) ?? Date(),
            updatedAt: DateFormatterHelper.date(from: updatedStr) ?? Date()
        )
    }

    private func textColumn(_ stmt: OpaquePointer?, _ index: Int32) -> String? {
        sqlite3_column_text(stmt, index).map { String(cString: $0) }
    }

    /// Binds a Swift String using SQLITE_TRANSIENT so SQLite makes its own copy.
    private func bindText(_ stmt: OpaquePointer?, _ index: Int32, _ value: String) {
        sqlite3_bind_text(stmt, index, (value as NSString).utf8String, -1, SQLITE_TRANSIENT)
    }

    private var errorMessage: String {
        db.map { String(cString: sqlite3_errmsg($0)) } ?? "no db handle"
    }
}
