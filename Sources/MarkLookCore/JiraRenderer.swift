import Foundation

public struct JiraRenderer {
    public var people: [String: String]
    public var jiraBaseURL: String?
    public var resolveImage: (String) -> String?

    public init(
        config: Config = Config(),
        resolveImage: @escaping (String) -> String? = { _ in nil }
    ) {
        self.people = config.people
        self.jiraBaseURL = config.jiraBaseURL.map { $0.hasSuffix("/") ? String($0.dropLast()) : $0 }
        self.resolveImage = resolveImage
    }

    public func render(_ text: String) -> String {
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        return renderBlocks(normalized.components(separatedBy: "\n"), allowTitle: true)
    }

    func renderBlocks(_ lines: [String], allowTitle: Bool = false) -> String {
        var parser = JiraBlockParser(lines: lines, renderer: self)
        parser.allowTitle = allowTitle
        return parser.parse()
    }

    func inline(_ s: String) -> String {
        var scanner = JiraInline(c: Array(s), renderer: self)
        return scanner.render()
    }
}

private let blockMacroRegex = try! NSRegularExpression(pattern: #"\{(noformat|code|quote|panel)(?::([^}]*))?\}"#)
private let headingRegex = try! NSRegularExpression(pattern: #"^h([1-6])\.\s*(.*)$"#)
private let markdownHeadingRegex = try! NSRegularExpression(pattern: #"^(#{2,6})\s+(.*)$"#)
private let listRegex = try! NSRegularExpression(pattern: #"^([*#]+|-)\s+(.*)$"#)
private let verbatimTagRegex = try! NSRegularExpression(pattern: #"\{(noformat|code)(?::[^}]*)?\}"#)

private func firstMatch(_ regex: NSRegularExpression, _ s: String) -> (NSTextCheckingResult, NSString)? {
    let ns = s as NSString
    guard let m = regex.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
    return (m, ns)
}

private func group(_ m: NSTextCheckingResult, _ ns: NSString, _ n: Int) -> String? {
    let r = m.range(at: n)
    return r.location == NSNotFound ? nil : ns.substring(with: r)
}

private func parseParams(_ raw: String?) -> (positional: [String], named: [String: String]) {
    guard let raw, !raw.isEmpty else { return ([], [:]) }
    var positional: [String] = []
    var named: [String: String] = [:]
    for part in raw.split(separator: "|") {
        if let eq = part.firstIndex(of: "=") {
            let key = part[..<eq].trimmingCharacters(in: .whitespaces).lowercased()
            named[key] = part[part.index(after: eq)...].trimmingCharacters(in: .whitespaces)
        } else {
            positional.append(part.trimmingCharacters(in: .whitespaces))
        }
    }
    return (positional, named)
}

private func hasOpenVerbatim(_ s: String) -> Bool {
    let ns = s as NSString
    var noformat = 0
    var code = 0
    for m in verbatimTagRegex.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
        if ns.substring(with: m.range(at: 1)) == "noformat" { noformat += 1 } else { code += 1 }
    }
    return noformat % 2 == 1 || code % 2 == 1
}

private let panelClasses: [String: String] = [
    "#fffae6": "panel-warning",
    "#ffebe6": "panel-error",
    "#deebff": "panel-info",
    "#e3fcef": "panel-success",
    "#eae6ff": "panel-note",
]

struct JiraBlockParser {
    var lines: [String]
    let renderer: JiraRenderer
    var i = 0
    var out = ""
    var paragraph: [String] = []
    var lists: [(tag: String, itemOpen: Bool)] = []
    var allowTitle = false

    init(lines: [String], renderer: JiraRenderer) {
        self.lines = lines
        self.renderer = renderer
    }

    mutating func parse() -> String {
        while i < lines.count {
            let line = lines[i].trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                endBlocks()
                i += 1
                continue
            }

            if !line.hasPrefix("# ") { allowTitle = false }

            if let (m, ns) = firstMatch(blockMacroRegex, line) {
                let name = ns.substring(with: m.range(at: 1))
                let rest = ns.substring(from: m.range.location + m.range.length)
                let closesHere = rest.contains("{\(name)}")
                if m.range.location == 0 {
                    endBlocks()
                    consumeMacro(name: name, params: group(m, ns, 2), afterTag: rest)
                    continue
                }
                if m.range.location > 0 && !closesHere {
                    addText(ns.substring(to: m.range.location))
                    lines[i] = ns.substring(from: m.range.location)
                    continue
                }
            }

            if let (m, ns) = firstMatch(headingRegex, line) {
                endBlocks()
                let level = ns.substring(with: m.range(at: 1))
                let text = ns.substring(with: m.range(at: 2))
                let id = HTML.slug(text)
                out += "<h\(level) id=\"\(id)\">\(renderer.inline(text))</h\(level)>\n"
                i += 1
                continue
            }

            if line.hasPrefix("bq. ") {
                endBlocks()
                out += "<blockquote><p>\(renderer.inline(String(line.dropFirst(4))))</p></blockquote>\n"
                i += 1
                continue
            }

            if line.hasPrefix(">") {
                endBlocks()
                var quoted: [String] = []
                while i < lines.count {
                    let q = lines[i].trimmingCharacters(in: .whitespaces)
                    guard q.hasPrefix(">") else { break }
                    quoted.append(String(q.dropFirst()).trimmingCharacters(in: .whitespaces))
                    i += 1
                }
                out += "<blockquote>\(renderer.renderBlocks(quoted))</blockquote>\n"
                continue
            }

            if lists.isEmpty, let (m, ns) = firstMatch(markdownHeadingRegex, line),
               i == 0 || lines[i - 1].trimmingCharacters(in: .whitespaces).isEmpty {
                endBlocks()
                let level = ns.substring(with: m.range(at: 1)).count
                let text = ns.substring(with: m.range(at: 2))
                out += "<h\(level) id=\"\(HTML.slug(text))\">\(renderer.inline(text))</h\(level)>\n"
                i += 1
                continue
            }

            if line.count >= 3 && line.allSatisfy({ $0 == "-" }) {
                endBlocks()
                out += "<hr>\n"
                i += 1
                continue
            }

            if line.hasPrefix("|") {
                endBlocks()
                parseTable()
                continue
            }

            if allowTitle {
                allowTitle = false
                let next = i + 1 < lines.count ? lines[i + 1].trimmingCharacters(in: .whitespaces) : ""
                if line.hasPrefix("# ") && !next.hasPrefix("#") {
                    let text = String(line.dropFirst(2))
                    out += "<h1 id=\"\(HTML.slug(text))\">\(renderer.inline(text))</h1>\n"
                    i += 1
                    continue
                }
            }

            if let (m, ns) = firstMatch(listRegex, line) {
                flushParagraph()
                openItem(markers: ns.substring(with: m.range(at: 1)))
                out += renderer.inline(ns.substring(with: m.range(at: 2)))
                i += 1
                continue
            }

            addText(line)
            i += 1
        }
        endBlocks()
        return out
    }

    private mutating func addText(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        if !lists.isEmpty {
            out += "<br>" + renderer.inline(t)
        } else {
            paragraph.append(t)
        }
    }

    private mutating func endBlocks() {
        flushParagraph()
        closeLists(to: 0)
    }

    private mutating func flushParagraph() {
        guard !paragraph.isEmpty else { return }
        out += "<p>" + paragraph.map { renderer.inline($0) }.joined(separator: "<br>\n") + "</p>\n"
        paragraph.removeAll()
    }

    private mutating func closeLists(to depth: Int) {
        while lists.count > depth {
            let level = lists.removeLast()
            if level.itemOpen { out += "</li>" }
            out += "</\(level.tag)>\n"
        }
    }

    private mutating func openItem(markers: String) {
        let tags = markers.map { $0 == "#" ? "ol" : "ul" }
        var common = 0
        while common < lists.count && common < tags.count && lists[common].tag == tags[common] {
            common += 1
        }
        closeLists(to: min(common, tags.count))
        if lists.count == tags.count {
            if lists[lists.count - 1].itemOpen { out += "</li>" }
        } else {
            while lists.count < tags.count {
                if let last = lists.indices.last, !lists[last].itemOpen {
                    out += "<li class=\"bare\">"
                    lists[last].itemOpen = true
                }
                out += "<\(tags[lists.count])>"
                lists.append((tags[lists.count], false))
            }
        }
        out += "<li>"
        lists[lists.count - 1].itemOpen = true
    }

    private mutating func consumeMacro(name: String, params: String?, afterTag: String) {
        let close = "{\(name)}"
        var collected: [String] = []
        var current = afterTag
        var j = i
        var remainder: String?
        while true {
            if let r = current.range(of: close) {
                collected.append(String(current[..<r.lowerBound]))
                let after = String(current[r.upperBound...])
                if !after.trimmingCharacters(in: .whitespaces).isEmpty { remainder = after }
                break
            }
            collected.append(current)
            j += 1
            if j >= lines.count { break }
            current = lines[j]
        }
        if collected.count > 1, collected.first!.trimmingCharacters(in: .whitespaces).isEmpty {
            collected.removeFirst()
        }
        if collected.count > 1, collected.last!.trimmingCharacters(in: .whitespaces).isEmpty {
            collected.removeLast()
        }
        out += renderMacro(name: name, params: params, body: collected)
        if let remainder, j < lines.count {
            lines[j] = remainder
            i = j
        } else {
            i = j + 1
        }
    }

    private func renderMacro(name: String, params: String?, body: [String]) -> String {
        let p = parseParams(params)
        switch name {
        case "noformat":
            return "<pre class=\"noformat\">\(HTML.escape(body.joined(separator: "\n")))</pre>\n"
        case "code":
            let lang = p.named["language"] ?? p.positional.first
            var html = ""
            if let title = p.named["title"] {
                html += "<div class=\"code-title\">\(HTML.escape(title))</div>"
            }
            let cls = lang.map { " class=\"language-\(HTML.escape($0))\"" } ?? ""
            html += "<pre class=\"code\"><code\(cls)>\(HTML.escape(body.joined(separator: "\n")))</code></pre>\n"
            return html
        case "quote":
            return "<blockquote>\(renderer.renderBlocks(body))</blockquote>\n"
        default:
            var cls = "panel"
            var style = ""
            if let bg = p.named["bgcolor"]?.lowercased() {
                if let known = panelClasses[bg] {
                    cls += " \(known)"
                } else if bg.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "#" }) {
                    style = " style=\"background:\(bg)\""
                }
            }
            var html = "<div class=\"\(cls)\"\(style)>"
            if let title = p.named["title"] {
                html += "<div class=\"panel-title\">\(renderer.inline(title))</div>"
            }
            html += "<div class=\"panel-body\">\(renderer.renderBlocks(body))</div></div>\n"
            return html
        }
    }

    private mutating func parseTable() {
        var rows: [String] = []
        while i < lines.count {
            let t = lines[i].trimmingCharacters(in: .whitespaces)
            guard t.hasPrefix("|") else { break }
            var raw = t
            i += 1
            while i < lines.count {
                let next = lines[i]
                if hasOpenVerbatim(raw) {
                    raw += "\n" + next
                    i += 1
                    continue
                }
                let nt = next.trimmingCharacters(in: .whitespaces)
                if nt.isEmpty || nt.hasPrefix("|") { break }
                if raw.hasSuffix("|") && !raw.hasSuffix("\\|") { break }
                raw += "\n" + nt
                i += 1
            }
            rows.append(raw)
        }

        out += "<div class=\"table-wrap\"><table>\n"
        for row in rows {
            out += "<tr>"
            for cell in splitRow(row) {
                let tag = cell.header ? "th" : "td"
                let content = cell.content.trimmingCharacters(in: .whitespacesAndNewlines)
                let html = content.contains("\n")
                    ? renderer.renderBlocks(content.components(separatedBy: "\n"))
                    : renderer.inline(content)
                out += "<\(tag)>\(html)</\(tag)>"
            }
            out += "</tr>\n"
        }
        out += "</table></div>\n"
    }

    func splitRow(_ raw: String) -> [(header: Bool, content: String)] {
        let c = Array(raw)
        var cells: [(header: Bool, content: String)] = []
        var cur = ""
        var curHeader = false
        var started = false
        var k = 0
        while k < c.count {
            let ch = c[k]
            if ch == "\\" && k + 1 < c.count {
                cur.append(ch)
                cur.append(c[k + 1])
                k += 2
                continue
            }
            if ch == "{", let end = verbatimEnd(c, k) {
                cur += String(c[k..<end])
                k = end
                continue
            }
            if ch == "[", let end = closingBracket(c, k) {
                cur += String(c[k...end])
                k = end + 1
                continue
            }
            if ch == "|" {
                let isHeader = k + 1 < c.count && c[k + 1] == "|"
                if started { cells.append((curHeader, cur)) }
                started = true
                cur = ""
                curHeader = isHeader
                k += isHeader ? 2 : 1
                continue
            }
            cur.append(ch)
            k += 1
        }
        if started && !cur.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            cells.append((curHeader, cur))
        }
        return cells
    }

    private func closingBracket(_ c: [Character], _ start: Int) -> Int? {
        var k = start + 1
        while k < c.count {
            if c[k] == "\n" { return nil }
            if c[k] == "\\" { k += 2; continue }
            if c[k] == "]" { return k }
            k += 1
        }
        return nil
    }

    private func verbatimEnd(_ c: [Character], _ start: Int) -> Int? {
        if start + 1 < c.count && c[start + 1] == "{" {
            return findDoubleBrace(c, from: start + 2).map { $0 + 2 }
        }
        let tail = String(c[start..<min(c.count, start + 64)])
        guard let (m, ns) = firstMatch(verbatimTagRegex, tail), m.range.location == 0 else { return nil }
        let name = ns.substring(with: m.range(at: 1))
        let close = Array("{\(name)}")
        var k = start + m.range.length
        while k + close.count <= c.count {
            if Array(c[k..<k + close.count]) == close { return k + close.count }
            k += 1
        }
        return c.count
    }
}

func findDoubleBrace(_ c: [Character], from start: Int) -> Int? {
    var k = start
    while k + 1 < c.count {
        if c[k] == "\\" { k += 2; continue }
        if c[k] == "}" && c[k + 1] == "}" { return k > start ? k : nil }
        k += 1
    }
    return nil
}

private let imageExtension = try! NSRegularExpression(pattern: #"(?i)\.(png|jpe?g|gif|svg|webp|bmp|tiff?|heic)$"#)
private let colorValue = try! NSRegularExpression(pattern: #"^#?[0-9A-Za-z]{1,20}$"#)
private let issueKey = try! NSRegularExpression(pattern: #"^[A-Z][A-Z0-9]+-\d+$"#)

private let formats: [Character: (String, String)] = [
    "*": ("<strong>", "</strong>"),
    "_": ("<em>", "</em>"),
    "-": ("<del>", "</del>"),
    "+": ("<u>", "</u>"),
    "^": ("<sup>", "</sup>"),
    "~": ("<sub>", "</sub>"),
]

private let emoticons: [(String, String)] = [
    ("(/)", "✅"), ("(x)", "❌"), ("(!)", "⚠️"), ("(i)", "ℹ️"), ("(?)", "❓"),
    ("(y)", "👍"), ("(n)", "👎"), ("(on)", "💡"), ("(off)", "💡"), ("(*)", "⭐"),
    ("(+)", "➕"), ("(-)", "➖"),
]

private func matches(_ regex: NSRegularExpression, _ s: String) -> Bool {
    regex.firstMatch(in: s, range: NSRange(location: 0, length: (s as NSString).length)) != nil
}

private func isWord(_ ch: Character) -> Bool { ch.isLetter || ch.isNumber }

struct JiraInline {
    let c: [Character]
    let renderer: JiraRenderer
    var out = ""

    mutating func render() -> String {
        var i = 0
        while i < c.count {
            if let (html, next) = token(at: i) {
                out += html
                i = next
            } else {
                HTML.append(c[i], to: &out)
                i += 1
            }
        }
        return out
    }

    private func has(_ s: String, at i: Int) -> Bool {
        let a = Array(s)
        guard i + a.count <= c.count else { return false }
        return Array(c[i..<i + a.count]) == a
    }

    private func text(_ a: Int, _ b: Int) -> String { String(c[a..<b]) }

    private func token(at i: Int) -> (String, Int)? {
        switch c[i] {
        case "\\":
            guard i + 1 < c.count else { return nil }
            if c[i + 1] == "\\" { return ("<br>", i + 2) }
            return (HTML.escape(String(c[i + 1])), i + 2)
        case "{":
            return brace(at: i)
        case "[":
            return link(at: i)
        case "!":
            return image(at: i)
        case "(":
            for (code, emoji) in emoticons where has(code, at: i) {
                return ("<span class=\"emoticon\">\(emoji)</span>", i + code.count)
            }
            return nil
        case "h":
            return autolink(at: i)
        case "`":
            guard let end = c[(i + 1)...].firstIndex(of: "`"), end > i + 1 else { return nil }
            return ("<code>\(HTML.escape(text(i + 1, end)))</code>", end + 1)
        case "?":
            guard has("??", at: i), i + 2 < c.count, !c[i + 2].isWhitespace else { return nil }
            var k = i + 2
            while k + 1 < c.count {
                if c[k] == "?" && c[k + 1] == "?" { return ("<cite>\(renderer.inline(text(i + 2, k)))</cite>", k + 2) }
                k += 1
            }
            return nil
        case "-":
            if let f = format(at: i) { return f }
            return dash(at: i)
        default:
            if formats[c[i]] != nil { return format(at: i) }
            return nil
        }
    }

    private func brace(at i: Int) -> (String, Int)? {
        if has("{{", at: i), let end = findDoubleBrace(c, from: i + 2) {
            var code = ""
            var k = i + 2
            while k < end {
                if c[k] == "\\" && k + 1 < end { code.append(c[k + 1]); k += 2; continue }
                code.append(c[k])
                k += 1
            }
            return ("<code>\(HTML.escape(code))</code>", end + 2)
        }
        guard let close = c[i...].firstIndex(of: "}") else { return nil }
        let tag = text(i + 1, close)
        let parts = tag.split(separator: ":", maxSplits: 1).map(String.init)
        let name = parts.first ?? ""
        switch name {
        case "color":
            guard parts.count == 2, matches(colorValue, parts[1]), let end = find("{color}", from: close + 1) else { return nil }
            return ("<span style=\"color:\(parts[1])\">\(renderer.inline(text(close + 1, end)))</span>", end + 7)
        case "noformat", "code":
            let closeTag = "{\(name)}"
            guard let end = find(closeTag, from: close + 1) else { return nil }
            return ("<code>\(HTML.escape(text(close + 1, end)))</code>", end + closeTag.count)
        case "quote":
            guard let end = find("{quote}", from: close + 1) else { return nil }
            return ("<q>\(renderer.inline(text(close + 1, end)))</q>", end + 7)
        case "anchor":
            guard parts.count == 2 else { return nil }
            return ("<a id=\"\(HTML.escape(parts[1]))\"></a>", close + 1)
        case "toc":
            return ("", close + 1)
        default:
            return nil
        }
    }

    private func find(_ s: String, from start: Int) -> Int? {
        var k = start
        while k < c.count {
            if has(s, at: k) { return k }
            k += 1
        }
        return nil
    }

    private func link(at i: Int) -> (String, Int)? {
        var k = i + 1
        while k < c.count && c[k] != "]" {
            if c[k] == "\\" { k += 1 }
            k += 1
        }
        guard k < c.count, k > i + 1 else { return nil }
        let inner = text(i + 1, k)
        let next = k + 1

        if next < c.count && c[next] == "(", let close = c[next...].firstIndex(of: ")") {
            let target = text(next + 1, close).trimmingCharacters(in: .whitespaces)
            if !target.isEmpty && !target.contains(" ") {
                return ("<a href=\"\(HTML.escape(href(target)))\">\(renderer.inline(inner))</a>", close + 1)
            }
        }

        if inner.hasPrefix("~") {
            let id = String(inner.dropFirst())
            let key = id.hasPrefix("accountid:") ? String(id.dropFirst("accountid:".count)) : id
            let name = renderer.people[key] ?? (id.hasPrefix("accountid:") ? "user" : key)
            return ("<span class=\"mention\" title=\"\(HTML.escape(id))\">@\(HTML.escape(name))</span>", next)
        }
        if inner.hasPrefix("^") {
            return ("<span class=\"attachment\">📎 \(HTML.escape(inner.dropFirst()))</span>", next)
        }

        let parts = inner.split(separator: "|", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
        if parts.count >= 2 {
            let target = parts[1].trimmingCharacters(in: .whitespaces)
            return ("<a href=\"\(HTML.escape(href(target)))\">\(renderer.inline(parts[0]))</a>", next)
        }
        let target = inner.trimmingCharacters(in: .whitespaces)
        if target.hasPrefix("http://") || target.hasPrefix("https://") || target.hasPrefix("mailto:") || target.hasPrefix("file:") {
            let label = target.hasPrefix("mailto:") ? String(target.dropFirst(7)) : target
            return ("<a href=\"\(HTML.escape(target))\">\(HTML.escape(label))</a>", next)
        }
        if target.hasPrefix("#") {
            return ("<a href=\"\(HTML.escape(target))\">\(HTML.escape(target.dropFirst()))</a>", next)
        }
        if matches(issueKey, target) && renderer.jiraBaseURL != nil {
            return ("<a href=\"\(HTML.escape(href(target)))\">\(HTML.escape(target))</a>", next)
        }
        return nil
    }

    private func href(_ target: String) -> String {
        if matches(issueKey, target), let base = renderer.jiraBaseURL {
            return "\(base)/browse/\(target)"
        }
        return target
    }

    private func image(at i: Int) -> (String, Int)? {
        guard i + 1 < c.count, !c[i + 1].isWhitespace, let end = c[(i + 1)...].firstIndex(of: "!") else { return nil }
        let inner = text(i + 1, end)
        let pieces = inner.split(separator: "|", maxSplits: 1).map(String.init)
        let name = pieces[0].trimmingCharacters(in: .whitespaces)
        let isURL = name.hasPrefix("http://") || name.hasPrefix("https://")
        guard isURL || matches(imageExtension, name) else { return nil }
        let opts = pieces.count > 1 ? pieces[1] : ""
        let thumb = opts.contains("thumbnail")
        if let src = isURL ? name : renderer.resolveImage(name) {
            let cls = thumb ? "jira-image thumb" : "jira-image"
            return ("<img class=\"\(cls)\" src=\"\(HTML.escape(src))\" alt=\"\(HTML.escape(name))\" title=\"\(HTML.escape(name))\">", end + 1)
        }
        return ("<span class=\"attachment\">🖼 \(HTML.escape(name))</span>", end + 1)
    }

    private func autolink(at i: Int) -> (String, Int)? {
        guard has("http://", at: i) || has("https://", at: i) else { return nil }
        if i > 0 && (isWord(c[i - 1]) || "/=\"'".contains(c[i - 1])) { return nil }
        var k = i
        while k < c.count && !c[k].isWhitespace && !"|[]<>\"{}".contains(c[k]) { k += 1 }
        while k > i && ".,;:!?)'".contains(c[k - 1]) {
            if c[k - 1] == ")" && text(i, k).contains("(") { break }
            k -= 1
        }
        let url = text(i, k)
        guard url.count > 8 else { return nil }
        return ("<a href=\"\(HTML.escape(url))\">\(HTML.escape(url))</a>", k)
    }

    private func dash(at i: Int) -> (String, Int)? {
        let before = i == 0 || c[i - 1].isWhitespace
        guard before else { return nil }
        for (s, entity) in [("---", "&mdash;"), ("--", "&ndash;")] where has(s, at: i) {
            let after = i + s.count
            if after == c.count || c[after].isWhitespace { return (entity, after) }
        }
        return nil
    }

    private func format(at i: Int) -> (String, Int)? {
        let d = c[i]
        guard let (open, close) = formats[d] else { return nil }
        if i > 0 && (isWord(c[i - 1]) || c[i - 1] == d) { return nil }
        if d == "*" && has("**", at: i) && i + 2 < c.count && !c[i + 2].isWhitespace {
            var k = i + 2
            while k + 1 < c.count {
                if c[k] == "*" && c[k + 1] == "*" && !c[k - 1].isWhitespace && k > i + 2 {
                    return ("<strong>\(renderer.inline(text(i + 2, k)))</strong>", k + 2)
                }
                k += 1
            }
        }
        guard i + 1 < c.count, !c[i + 1].isWhitespace, c[i + 1] != d else { return nil }
        var k = i + 1
        while k < c.count {
            if c[k] == "\\" { k += 2; continue }
            if c[k] == "{" && k + 1 < c.count && c[k + 1] == "{", let e = findDoubleBrace(c, from: k + 2) {
                k = e + 2
                continue
            }
            if c[k] == d && k > i + 1 && !c[k - 1].isWhitespace && (k + 1 == c.count || !isWord(c[k + 1])) {
                return (open + renderer.inline(text(i + 1, k)) + close, k + 1)
            }
            k += 1
        }
        return nil
    }
}
