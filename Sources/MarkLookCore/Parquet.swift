import CDuckDB
import Foundation

enum Parquet {
    private enum Failure: Error { case unreadable }
    private static let registered =
        duckdb_register_static_extension(duckdb_extension_core_functions_describe) == 0 &&
        duckdb_register_static_extension(duckdb_extension_parquet_describe) == 0 &&
        duckdb_register_static_extension(duckdb_extension_icu_describe) == 0

    static func preview(_ url: URL) -> String {
        do {
            return try render(url)
        } catch {
            return "<div class=\"meta\">MarkLook could not read this Parquet file. It may be incomplete, encrypted, or too large to preview.</div>"
        }
    }

    private static func render(_ url: URL) throws -> String {
        guard registered, url.isFileURL else { throw Failure.unreadable }
        let path = url.resolvingSymlinksInPath().path
        var config: duckdb_config?
        defer { duckdb_destroy_config(&config) }
        guard duckdb_create_config(&config) == DuckDBSuccess else { throw Failure.unreadable }
        for (key, value) in [
            ("threads", "1"), ("memory_limit", "96MB"), ("temp_directory", ""),
            ("autoinstall_known_extensions", "false"), ("autoload_known_extensions", "false")
        ] {
            guard duckdb_set_config(config, key, value) == DuckDBSuccess else { throw Failure.unreadable }
        }
        var db: duckdb_database?
        guard duckdb_open_ext(nil, &db, config, nil) == DuckDBSuccess else { throw Failure.unreadable }
        defer { duckdb_close(&db) }
        var connection: duckdb_connection?
        guard duckdb_connect(db, &connection) == DuckDBSuccess else { throw Failure.unreadable }
        defer { duckdb_disconnect(&connection) }

        func query<T>(_ sql: String, _ body: (inout duckdb_result) throws -> T) throws -> T {
            var statement: duckdb_prepared_statement?
            var result = duckdb_result()
            defer {
                duckdb_destroy_result(&result)
                duckdb_destroy_prepare(&statement)
            }
            guard duckdb_prepare(connection, sql, &statement) == DuckDBSuccess,
                  duckdb_bind_varchar(statement, 1, path) == DuckDBSuccess,
                  duckdb_execute_prepared(statement, &result) == DuckDBSuccess else { throw Failure.unreadable }
            return try body(&result)
        }

        try query("SET allowed_paths = [?]") { _ in }
        guard duckdb_query(connection, "SET enable_external_access=false; SET disable_parquet_prefetching=true; SET TimeZone='UTC'", nil) == DuckDBSuccess
        else { throw Failure.unreadable }

        // Partition folders like date=... must not add columns that aren't in the file.
        let source = "read_parquet(?, hive_partitioning=false)"
        let total = try query("SELECT count(*) FROM \(source)") { result in
            Int(duckdb_value_int64(&result, 0, 0))
        }
        let (width, names, zoned) = try query("SELECT * FROM \(source) LIMIT 0") { result in
            let count = Int(duckdb_column_count(&result))
            let names = (0..<min(count, 64)).map { String(cString: duckdb_column_name(&result, idx_t($0))) }
            let zoned = names.indices.contains {
                let type = duckdb_column_type(&result, idx_t($0))
                return type == DUCKDB_TYPE_TIMESTAMP_TZ || type == DUCKDB_TYPE_TIMESTAMP_TZ_NS
            }
            return (count, names, zoned)
        }
        guard !names.isEmpty else { throw Failure.unreadable }
        let limit = min(1_000, 20_000 / names.count)
        // Positional references keep arbitrary column names out of the SQL.
        let columns = (1...names.count).map { "left(#\($0)::VARCHAR, 513)" }.joined(separator: ", ")
        var rows = [(number: 0, cells: names)]
        var clipped = false
        var remaining = MarkLook.charLimit
        try query("SELECT \(columns) FROM \(source) LIMIT \(limit)") { result in
            for row in 0..<duckdb_row_count(&result) {
                var cells = [String]()
                for col in 0..<duckdb_column_count(&result) {
                    if duckdb_value_is_null(&result, col, row) {
                        cells.append("NULL")
                        continue
                    }
                    let value = duckdb_value_string(&result, col, row)
                    guard let data = value.data else { throw Failure.unreadable }
                    defer { duckdb_free(data) }
                    var text = String(decoding: UnsafeRawBufferPointer(start: data, count: Int(value.size)), as: UTF8.self)
                    if text.unicodeScalars.count > 512 {
                        text = String(text.unicodeScalars.prefix(512)) + "…"
                        clipped = true
                    }
                    remaining -= text.utf8.count
                    cells.append(text)
                }
                if remaining < 0 { break }
                rows.append((Int(row) + 1, cells))
            }
        }
        var notes = [String]()
        if zoned { notes.append("zoned timestamps in UTC") }
        if rows.count - 1 < total { notes.append("first \((rows.count - 1).formatted()) rows") }
        if names.count < width { notes.append("first \(names.count) columns") }
        if clipped { notes.append("long values shortened") }
        let grid = GridSheet(name: nil, rows: rows, totalRows: rows.count, header: true)
        return Grid.meta("Parquet", rows: total, columns: width, extra: notes.isEmpty ? nil : notes.joined(separator: " · ")) + Grid.html(grid)
    }
}
