import Foundation

extension MarkLook {
    static let markdownExtensions: Set<String> = ["md", "markdown", "mdown", "mkd", "mkdn", "mdwn", "mdtxt", "rmd", "qmd", "mdx"]
    static let lineLimit = 20_000
    static let charLimit = 2_000_000
    static let rowLimit = 5_000

    /// Renders any supported file: Markdown or Jira wiki, delimited tables, XLSX, JSON, code, diffs and logs.
    public static func renderFile(
        url: URL,
        data: Data,
        footer: String? = nil,
        config: Config = Config.load(),
        embedImage: @escaping (URL) -> String? = { $0.absoluteString }
    ) -> RenderedDocument {
        let name = url.lastPathComponent.lowercased()
        var ext = url.pathExtension.lowercased()
        if ext.isEmpty && name.hasPrefix(".env") { ext = "env" }
        if name.hasPrefix(".env.") { ext = "env" }

        if ext == "xlsx" || ext == "xlsm" {
            return page(spreadsheet(data), kind: "spreadsheet", footer: footer)
        }
        if looksBinary(data) {
            let size = ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)
            return page("<div class=\"meta\">Binary file · \(size). MarkLook shows text files only.</div>", kind: "binary", footer: footer)
        }
        let text = decode(data)

        if markdownExtensions.contains(ext) {
            return render(text: text, fileURL: url, footer: footer, config: config, embedImage: embedImage)
        }
        switch ext {
        case "wiki", "jira":
            return render(text: text, fileURL: url, format: .jira, footer: footer, config: config, embedImage: embedImage)
        case "tsv", "tab":
            return page(table(text, label: "TSV", delimiter: "\t", quoted: false), kind: "table", footer: footer)
        case "csv":
            return page(table(text, label: "CSV", delimiter: Delimited.sniffDelimiter(text), quoted: true), kind: "table", footer: footer)
        case "json", "geojson", "har", "webmanifest", "jsonc", "babelrc", "eslintrc":
            let clipped = clip(text)
            let tokens = Highlighter.json(clipped.text, pretty: clipped.text.count <= 3_000_000)
            return page(codeView(tokens, label: "JSON", note: clipped.note), kind: "json", footer: footer)
        case "jsonl", "ndjson":
            let clipped = clip(text)
            return page(codeView(Highlighter.json(clipped.text, pretty: false), label: ext.uppercased(), note: clipped.note), kind: "jsonl", footer: footer)
        case "diff", "patch":
            let clipped = clip(text)
            let body = codeView([Token(cls: nil, text: clipped.text)], label: "Diff", note: clipped.note, lineClass: Highlighter.diffLineClass)
            return page(body, kind: "diff", footer: footer)
        default:
            let clipped = clip(text)
            if let lang = Language.forExtension(ext) {
                let body = codeView(Highlighter.tokens(clipped.text, lang), label: ext.uppercased(), note: clipped.note)
                return page(body, kind: "code", footer: footer)
            }
            let label = ext.isEmpty ? "Text" : ext.uppercased()
            return page(codeView(Highlighter.log(clipped.text), label: label, note: clipped.note), kind: "log", footer: footer)
        }
    }

    private static func page(_ body: String, kind: String, footer: String?) -> RenderedDocument {
        RenderedDocument(html: Page.wrap(body: body, kind: kind, footer: footer), kind: kind)
    }

    static func looksBinary(_ data: Data) -> Bool {
        data.prefix(8192).contains(0)
    }

    static func decode(_ data: Data) -> String {
        var d = data
        if d.starts(with: [0xEF, 0xBB, 0xBF]) { d = d.dropFirst(3) }
        if let s = String(data: d, encoding: .utf8) { return s }
        if d.starts(with: [0xFF, 0xFE]) || d.starts(with: [0xFE, 0xFF]), let s = String(data: d, encoding: .utf16) { return s }
        return String(data: d, encoding: .isoLatin1) ?? String(decoding: d, as: UTF8.self)
    }

    private static func clip(_ text: String) -> (text: String, note: String?) {
        guard text.count > charLimit else { return (text, nil) }
        return (String(text.prefix(charLimit)), "first \(charLimit.formatted()) characters")
    }

    private static func codeView(_ tokens: [Token], label: String, note: String?, lineClass: (String) -> String? = { _ in nil }) -> String {
        let rendered = Highlighter.lines(tokens, lineClass: lineClass, limit: lineLimit)
        var meta = "\(label) · \(rendered.count.formatted()) \(rendered.count == 1 ? "line" : "lines")"
        if rendered.count >= lineLimit { meta += " · showing the first \(lineLimit.formatted())" }
        if let note { meta += " · \(note)" }
        return "<div class=\"meta\">\(HTML.escape(meta))</div>\n" + rendered.html
    }

    private static func table(_ text: String, label: String, delimiter: Character, quoted: Bool) -> String {
        let parsed = Delimited.parse(text, delimiter: delimiter, quoted: quoted, limit: rowLimit)
        let numbered = parsed.rows.enumerated().map { (number: $0.offset + 1, cells: $0.element) }
        let header = Delimited.hasHeader(parsed.rows)
        let columns = parsed.rows.map(\.count).max() ?? 0
        let dataRows = parsed.total - (header ? 1 : 0)
        let sheet = GridSheet(name: nil, rows: numbered, totalRows: parsed.total, header: header)
        return Grid.meta(label, rows: dataRows, columns: columns, extra: header ? "first row is the header" : nil) + Grid.html(sheet)
    }

    private static func spreadsheet(_ data: Data) -> String {
        let sheets: [XLSX.Sheet]
        do {
            sheets = try XLSX.read(data, rowLimit: rowLimit)
        } catch {
            return "<div class=\"meta\">MarkLook could not read this workbook (\(HTML.escape(String(describing: error)))).</div>"
        }
        guard !sheets.isEmpty else { return "<div class=\"meta\">The workbook has no sheets.</div>" }
        var html = "<div class=\"meta\">XLSX · \(sheets.count) \(sheets.count == 1 ? "sheet" : "sheets")</div>\n"
        if sheets.count > 1 {
            html += "<nav class=\"sheets\">" + sheets.enumerated().map { i, s in
                "<a href=\"#sheet-\(i + 1)\">\(HTML.escape(s.name))\(s.hidden ? " (hidden)" : "")</a>"
            }.joined() + "</nav>\n"
        }
        for (i, s) in sheets.enumerated() {
            let rows = s.rows.map { (number: $0.number, cells: $0.cells) }
            let header = Delimited.hasHeader(rows.map(\.cells))
            html += "<section class=\"sheet\" id=\"sheet-\(i + 1)\"><h2>\(HTML.escape(s.name))\(s.hidden ? " <span class=\"meta\">(hidden)</span>" : "")</h2>\n"
            if s.rows.isEmpty {
                html += "<p class=\"meta\">Empty sheet.</p></section>\n"
                continue
            }
            html += Grid.meta(s.name, rows: s.totalRows - (header ? 1 : 0), columns: s.columns)
            html += Grid.html(GridSheet(name: s.name, rows: rows, totalRows: s.totalRows, header: header)) + "</section>\n"
        }
        return html
    }
}
