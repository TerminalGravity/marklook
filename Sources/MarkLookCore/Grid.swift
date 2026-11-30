import Foundation

struct GridSheet {
    var name: String?
    /// Each row keeps its source row number (1-based).
    var rows: [(number: Int, cells: [String])]
    var totalRows: Int
    var header: Bool
}

enum Grid {
    static func columnName(_ index: Int) -> String {
        var n = index + 1
        var s = ""
        while n > 0 {
            let r = (n - 1) % 26
            s = String(UnicodeScalar(65 + r)!) + s
            n = (n - 1) / 26
        }
        return s
    }

    static func html(_ sheet: GridSheet, id: String? = nil) -> String {
        let width = sheet.rows.map { $0.cells.count }.max() ?? 0
        var out = "<table class=\"grid\"\(id.map { " id=\"\($0)\"" } ?? "")><thead><tr><th class=\"rn\"></th>"
        var body = sheet.rows[...]
        if sheet.header, let first = body.first {
            for c in 0..<width {
                let label = c < first.cells.count ? first.cells[c] : ""
                out += "<th title=\"\(columnName(c))\">\(HTML.escape(label))</th>"
            }
            body = body.dropFirst()
        } else {
            for c in 0..<width { out += "<th>\(columnName(c))</th>" }
        }
        out += "</tr></thead><tbody>\n"
        for row in body {
            out += "<tr><td class=\"rn\">\(row.number)</td>"
            for c in 0..<width {
                let v = c < row.cells.count ? row.cells[c] : ""
                if Delimited.looksLikeValue(v) {
                    out += "<td class=\"num\">\(HTML.escape(v))</td>"
                } else {
                    out += "<td>\(highlight(v))</td>"
                }
            }
            out += "</tr>\n"
        }
        out += "</tbody></table>\n"
        if sheet.totalRows > sheet.rows.count {
            out += "<p class=\"meta\">Showing the first \(sheet.rows.count.formatted()) of \(sheet.totalRows.formatted()) rows.</p>\n"
        }
        return out
    }

    /// Colors log levels, timestamps and URLs inside a cell, so a TSV build log reads like a log.
    static func highlight(_ cell: String) -> String {
        Highlighter.log(cell).map { t in
            let e = HTML.escape(t.text)
            return t.cls.map { "<span class=\"\($0)\">\(e)</span>" } ?? e
        }.joined()
    }

    static func meta(_ label: String, rows: Int, columns: Int, extra: String? = nil) -> String {
        var parts = [label, "\(rows.formatted()) \(rows == 1 ? "row" : "rows")", "\(columns.formatted()) \(columns == 1 ? "column" : "columns")"]
        if let extra { parts.append(extra) }
        return "<div class=\"meta\">\(HTML.escape(parts.joined(separator: " · ")))</div>\n"
    }
}
