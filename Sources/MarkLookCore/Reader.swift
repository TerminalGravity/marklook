import Foundation

extension MarkLook {
    static let markdownExtensions: Set<String> = ["md", "markdown", "mdown", "mkd", "mkdn", "mdwn", "mdtxt", "rmd", "qmd", "mdx"]
    static let lineLimit = 20_000
    static let charLimit = 2_000_000
    static let rowLimit = 5_000
    /// Text views read at most this many bytes, so a very large log cannot exhaust the preview's memory.
    public static let readLimit = 4 * 1024 * 1024
    static let workbookLimit = 100 * 1024 * 1024
    /// Suffixes that describe a file's role, not its language (QLOmni's list): `compose.yml.example` is YAML.
    static let roleSuffixes: Set<String> = ["example", "sample", "local", "development", "dev", "production", "prod", "staging", "test", "dist", "template", "tmpl"]

    /// Reads workbooks in full, Parquet by URL, and at most `readLimit` bytes of text.
    public static func read(_ url: URL) throws -> (data: Data, size: Int) {
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        let ext = url.pathExtension.lowercased()
        // DuckDB seeks to the Parquet footer and reads selected column chunks directly.
        if ext == "parquet" { return (Data(), size) }
        if ext == "xlsx" || ext == "xlsm" {
            guard size <= workbookLimit else { return (Data(), size) }
            return (try Data(contentsOf: url), size)
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        return (try handle.read(upToCount: readLimit) ?? Data(), size)
    }

    /// The extension that picks the view: role suffixes are skipped, and well-known file names map to a language.
    static func effectiveExtension(for url: URL, text: String?) -> String {
        let name = url.lastPathComponent.lowercased()
        var parts = name.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        if name.hasPrefix(".env") { return "env" }
        if let base = parts.first, parts.dropFirst().allSatisfy({ roleSuffixes.contains($0) }) {
            if ["dockerfile", "containerfile"].contains(base) { return "dockerfile" }
            if ["makefile", "gnumakefile", "justfile"].contains(base) { return "make" }
        }
        while parts.count > 2, let last = parts.last, roleSuffixes.contains(last) { parts.removeLast() }
        if parts.count >= 2, let last = parts.last, !last.isEmpty, !(parts.count == 2 && parts[0].isEmpty) {
            if roleSuffixes.contains(last) && parts.count == 2 { return "txt" }
            return last
        }
        let bare = parts.joined(separator: ".")
        switch bare {
        case "makefile", "gnumakefile", "justfile": return "make"
        case "dockerfile", "containerfile": return "dockerfile"
        case ".gitignore", ".dockerignore", ".npmignore", ".prettierignore", ".eslintignore", ".gitattributes", ".gitmodules",
             ".gitconfig", ".npmrc", ".yarnrc", ".bashrc", ".zshrc", ".profile", ".bash_profile", ".zprofile", ".inputrc",
             ".editorconfig", ".nvmrc", ".tool-versions":
            return [".bashrc", ".zshrc", ".profile", ".bash_profile", ".zprofile", ".inputrc"].contains(bare) ? "sh" : "conf"
        default: break
        }
        if bare.hasPrefix("dockerfile") { return "dockerfile" }
        if let first = text?.prefix(200).split(separator: "\n", maxSplits: 1).first, first.hasPrefix("#!") {
            if first.contains("python") { return "py" }
            if first.contains("node") || first.contains("deno") || first.contains("bun") { return "js" }
            if first.contains("ruby") { return "rb" }
            if first.contains("php") { return "php" }
            return "sh"
        }
        return ""
    }

    /// Renders any supported file: Markdown or Jira wiki, delimited tables, Parquet, XLSX, JSON, code, diffs and logs.
    public static func renderFile(
        url: URL,
        data: Data,
        footer: String? = nil,
        fileSize: Int = 0,
        config: Config = Config.load(),
        embedImage: @escaping (URL) -> String? = { $0.absoluteString }
    ) -> RenderedDocument {
        let fileSize = max(fileSize, data.count)
        let rawExt = url.pathExtension.lowercased()
        if rawExt == "parquet" {
            return page(Parquet.preview(url), kind: "table", footer: footer)
        }
        if rawExt == "xlsx" || rawExt == "xlsm" {
            if data.isEmpty && fileSize > workbookLimit {
                return page("<div class=\"meta\">This workbook is \(bytes(fileSize)). MarkLook previews workbooks up to \(bytes(workbookLimit)).</div>", kind: "spreadsheet", footer: footer)
            }
            return page(spreadsheet(data), kind: "spreadsheet", footer: footer)
        }
        guard let text = decode(data) else {
            return page("<div class=\"meta\">Binary file · \(bytes(max(fileSize, data.count))). MarkLook shows text files only.</div>", kind: "binary", footer: footer)
        }
        let ext = effectiveExtension(for: url, text: text)
        let truncatedNote = fileSize > data.count ? "<div class=\"meta notice\">Showing the first \(bytes(data.count)) of \(bytes(fileSize)).</div>\n" : ""
        let result = renderText(text, ext: ext, url: url, footer: footer, config: config, embedImage: embedImage)
        guard !truncatedNote.isEmpty else { return result }
        return RenderedDocument(html: result.html.replacingOccurrences(of: "<article class=\"doc\">\n", with: "<article class=\"doc\">\n" + truncatedNote), kind: result.kind)
    }

    static func bytes(_ n: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file)
    }

    private static func renderText(
        _ text: String, ext: String, url: URL, footer: String?, config: Config, embedImage: @escaping (URL) -> String?
    ) -> RenderedDocument {

        if markdownExtensions.contains(ext) {
            return render(text: text, fileURL: url, footer: footer, config: config, embedImage: embedImage)
        }
        switch ext {
        case "wiki", "jira":
            return render(text: text, fileURL: url, format: .jira, footer: footer, config: config, embedImage: embedImage)
        case "http", "rest":
            let clipped = clip(text)
            return page(codeView(Highlighter.log(clipped.text), label: "HTTP", note: clipped.note), kind: "log", footer: footer)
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

    /// True when the first 8 KiB holds a NUL byte or more than 30% unexpected control bytes (QLOmni's screen).
    static func looksBinary(_ data: Data) -> Bool {
        let sample = data.prefix(8192)
        guard !sample.isEmpty else { return false }
        if sample.contains(0) { return true }
        let allowed: Set<UInt8> = [0x09, 0x0A, 0x0C, 0x0D, 0x1B]
        let control = sample.filter { ($0 < 0x20 && !allowed.contains($0)) || $0 == 0x7F }.count
        return Double(control) / Double(sample.count) > 0.3
    }

    /// Decodes text: byte order marks first (UTF-16 and UTF-32 text holds NUL bytes), then strict UTF-8,
    /// then Foundation's detector, then Windows-1252. Returns nil for binary data.
    static func decode(_ data: Data) -> String? {
        let boms: [([UInt8], String.Encoding)] = [
            ([0x00, 0x00, 0xFE, 0xFF], .utf32BigEndian), ([0xFF, 0xFE, 0x00, 0x00], .utf32LittleEndian),
            ([0xEF, 0xBB, 0xBF], .utf8), ([0xFE, 0xFF], .utf16BigEndian), ([0xFF, 0xFE], .utf16LittleEndian),
        ]
        for (bom, encoding) in boms where data.starts(with: bom) {
            return String(data: data.dropFirst(bom.count), encoding: encoding) ?? String(decoding: data.dropFirst(bom.count), as: UTF8.self)
        }
        if looksBinary(data) { return nil }
        if let s = String(data: data, encoding: .utf8) { return s }
        // A read limit can cut a multibyte UTF-8 character; drop up to 3 trailing bytes and retry.
        for cut in 1...3 where data.count > cut {
            if let s = String(data: data.dropLast(cut), encoding: .utf8) { return s }
        }
        var converted: NSString?
        var lossy: ObjCBool = false
        let detected = NSString.stringEncoding(for: data, encodingOptions: [
            .suggestedEncodingsKey: [String.Encoding.shiftJIS.rawValue, String.Encoding.japaneseEUC.rawValue,
                                     CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)),
                                     CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.EUC_KR.rawValue)),
                                     String.Encoding.windowsCP1252.rawValue],
            .allowLossyKey: false,
        ], convertedString: &converted, usedLossyConversion: &lossy)
        if detected != 0, let converted { return converted as String }
        return String(data: data, encoding: .windowsCP1252) ?? String(decoding: data, as: UTF8.self)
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
