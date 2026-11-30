import Foundation

struct Token {
    var cls: String?
    var text: String
}

struct Language {
    var lineComments: [String] = []
    var blockComment: (String, String)? = nil
    var quotes: Set<Character> = ["\"", "'"]
    var multilineQuotes: Set<Character> = []
    var hashNeedsSpace = false
    var keywords: Set<String> = []
    var caseInsensitive = false
    var dollarVariables = false
    var keyBeforeColon = false
    var keyBeforeEquals = false

    static let cFamilyKeywords: Set<String> = [
        "if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "return", "function",
        "const", "let", "var", "class", "extends", "implements", "interface", "type", "enum", "import", "export",
        "from", "as", "new", "this", "super", "try", "catch", "finally", "throw", "async", "await", "yield", "static",
        "public", "private", "protected", "readonly", "true", "false", "null", "undefined", "void", "typeof",
        "instanceof", "in", "of", "struct", "func", "guard", "self", "nil", "package", "go", "defer", "fn", "impl",
        "mut", "pub", "use", "mod", "match", "where", "int", "string", "bool", "float", "double", "number", "boolean",
        "any", "unknown", "never", "keyof", "declare", "abstract", "override", "satisfies",
    ]

    static func forExtension(_ ext: String) -> Language? {
        switch ext {
        case "js", "mjs", "cjs", "jsx", "ts", "tsx", "mts", "cts", "swift", "go", "rs", "java", "kt", "c", "h", "cc",
             "cpp", "hpp", "m", "cs", "scala", "dart", "gradle", "groovy":
            return Language(lineComments: ["//"], blockComment: ("/*", "*/"), quotes: ["\"", "'", "`"],
                            multilineQuotes: ["`"], keywords: cFamilyKeywords)
        case "php":
            return Language(lineComments: ["//", "#"], blockComment: ("/*", "*/"), keywords: cFamilyKeywords.union(["echo", "foreach", "elseif", "array", "namespace", "require", "require_once", "include"]),
                            dollarVariables: true)
        case "py", "pyi":
            return Language(lineComments: ["#"], multilineQuotes: [],
                            keywords: ["def", "class", "return", "if", "elif", "else", "for", "while", "in", "not", "and", "or",
                                       "import", "from", "as", "with", "try", "except", "finally", "raise", "lambda", "yield",
                                       "async", "await", "pass", "break", "continue", "None", "True", "False", "is", "global"])
        case "rb":
            return Language(lineComments: ["#"], keywords: ["def", "end", "class", "module", "if", "elsif", "else", "unless", "do",
                                                            "return", "nil", "true", "false", "require", "self", "yield"])
        case "sh", "bash", "zsh", "command":
            return Language(lineComments: ["#"], hashNeedsSpace: true,
                            keywords: ["if", "then", "else", "elif", "fi", "for", "while", "do", "done", "case", "esac", "in",
                                       "function", "return", "local", "export", "set", "echo", "exit", "readonly"],
                            dollarVariables: true)
        case "sql":
            return Language(lineComments: ["--"], blockComment: ("/*", "*/"), quotes: ["'", "\""],
                            keywords: ["select", "from", "where", "and", "or", "not", "insert", "into", "values", "update", "set",
                                       "delete", "create", "table", "index", "alter", "drop", "join", "left", "right", "inner",
                                       "outer", "on", "group", "by", "order", "having", "limit", "offset", "as", "distinct",
                                       "null", "is", "in", "exists", "case", "when", "then", "else", "end", "union", "all",
                                       "primary", "key", "foreign", "references", "default", "returning", "with", "begin", "commit"],
                            caseInsensitive: true)
        case "css", "scss", "less":
            return Language(lineComments: ext == "css" ? [] : ["//"], blockComment: ("/*", "*/"))
        case "yml", "yaml":
            return Language(lineComments: ["#"], hashNeedsSpace: true, keywords: ["true", "false", "null", "yes", "no"],
                            keyBeforeColon: true)
        case "make", "mk":
            return Language(lineComments: ["#"], hashNeedsSpace: false, keywords: ["ifeq", "ifneq", "ifdef", "ifndef", "else", "endif", "include", "define", "endef", "export", "override", ".PHONY"],
                            dollarVariables: true)
        case "dockerfile":
            return Language(lineComments: ["#"], keywords: ["FROM", "RUN", "CMD", "COPY", "ADD", "ENV", "ARG", "WORKDIR", "EXPOSE", "ENTRYPOINT", "USER", "VOLUME", "LABEL", "HEALTHCHECK", "SHELL", "ONBUILD", "STOPSIGNAL", "AS"],
                            dollarVariables: true)
        case "tf", "tfvars", "hcl":
            return Language(lineComments: ["#", "//"], blockComment: ("/*", "*/"), keywords: ["resource", "data", "variable", "output", "module", "provider", "terraform", "locals", "true", "false", "null", "for", "in", "if"],
                            keyBeforeEquals: true)
        case "toml", "ini", "cfg", "conf", "env", "properties", "editorconfig":
            return Language(lineComments: ["#", ";"], hashNeedsSpace: true, keywords: ["true", "false"], keyBeforeEquals: true)
        default:
            return nil
        }
    }
}

enum Highlighter {
    private static func isIdent(_ c: Character) -> Bool { c.isLetter || c.isNumber || c == "_" }

    private static func has(_ c: [Character], _ i: Int, _ s: String) -> Bool {
        let a = Array(s)
        return i + a.count <= c.count && Array(c[i..<(i + a.count)]) == a
    }

    static func tokens(_ text: String, _ lang: Language) -> [Token] {
        let c = Array(text)
        var out: [Token] = []
        var plain = ""
        var i = 0
        var lineStart = true

        func flush() {
            if !plain.isEmpty { out.append(Token(cls: nil, text: plain)); plain = "" }
        }
        func emit(_ cls: String, _ a: Int, _ b: Int) {
            flush()
            out.append(Token(cls: cls, text: String(c[a..<b])))
        }

        while i < c.count {
            let ch = c[i]
            if let (open, close) = lang.blockComment, has(c, i, open) {
                var j = i + open.count
                while j < c.count && !has(c, j, close) { j += 1 }
                j = min(c.count, j + close.count)
                emit("tk-comment", i, j); i = j; continue
            }
            if let lc = lang.lineComments.first(where: { has(c, i, $0) }),
               !(lc == "#" && lang.hashNeedsSpace && i > 0 && !c[i - 1].isWhitespace) {
                var j = i
                while j < c.count && c[j] != "\n" { j += 1 }
                emit("tk-comment", i, j); i = j; continue
            }
            if lang.quotes.contains(ch) && (has(c, i, String(repeating: ch, count: 3))) && ch != "`" {
                let fence = String(repeating: ch, count: 3)
                var j = i + 3
                while j < c.count && !has(c, j, fence) { j += 1 }
                j = min(c.count, j + 3)
                emit("tk-string", i, j); i = j; continue
            }
            if lang.quotes.contains(ch) && !(ch == "'" && i > 0 && c[i - 1].isLetter) {
                let multiline = lang.multilineQuotes.contains(ch)
                var j = i + 1
                while j < c.count && c[j] != ch {
                    if c[j] == "\\" { j += 2; continue }
                    if c[j] == "\n" && !multiline { break }
                    j += 1
                }
                if j < c.count && c[j] == ch { j += 1 }
                j = min(c.count, j)
                emit(lang.keyBeforeColon && followedByColon(c, j) ? "tk-key" : "tk-string", i, j)
                lineStart = false
                i = j; continue
            }
            if ch == "$" && lang.dollarVariables && i + 1 < c.count && (isIdent(c[i + 1]) || c[i + 1] == "{") {
                var j = i + 1
                if c[j] == "{" {
                    while j < c.count && c[j] != "}" && c[j] != "\n" { j += 1 }
                    j = min(c.count, j + 1)
                } else {
                    while j < c.count && isIdent(c[j]) { j += 1 }
                }
                emit("tk-var", i, j); i = j; continue
            }
            if ch.isNumber && (i == 0 || !isIdent(c[i - 1])) {
                var j = i
                while j < c.count && (isIdent(c[j]) || c[j] == ".") { j += 1 }
                emit("tk-number", i, j); i = j; continue
            }
            if ch.isLetter || ch == "_" {
                var j = i
                while j < c.count && (isIdent(c[j]) || (lang.keyBeforeColon && c[j] == "-")) { j += 1 }
                let word = String(c[i..<j])
                if (lang.keyBeforeColon && lineStart && followedByColon(c, j)) || (lang.keyBeforeEquals && lineStart && followedBy(c, j, "=")) {
                    emit("tk-key", i, j)
                } else if lang.keywords.contains(lang.caseInsensitive ? word.lowercased() : word) {
                    emit("tk-keyword", i, j)
                } else {
                    plain += word
                }
                lineStart = false
                i = j; continue
            }
            if ch == "[" && lang.keyBeforeEquals && lineStart {
                var j = i
                while j < c.count && c[j] != "]" && c[j] != "\n" { j += 1 }
                j = min(c.count, j + 1)
                emit("tk-key", i, j); i = j; continue
            }
            if ch == "\n" { lineStart = true } else if !ch.isWhitespace && ch != "-" { lineStart = false }
            plain.append(ch)
            i += 1
        }
        flush()
        return out
    }

    private static func followedByColon(_ c: [Character], _ j: Int) -> Bool {
        var k = j
        while k < c.count && (c[k] == " " || c[k] == "\t") { k += 1 }
        return k < c.count && c[k] == ":" && (k + 1 == c.count || c[k + 1].isWhitespace)
    }

    private static func followedBy(_ c: [Character], _ j: Int, _ s: Character) -> Bool {
        var k = j
        while k < c.count && (c[k] == " " || c[k] == "\t" || c[k] == "." || isIdent(c[k])) { k += 1 }
        return k < c.count && c[k] == s
    }

    // MARK: JSON

    static func json(_ text: String, pretty: Bool) -> [Token] {
        let c = Array(text)
        var out: [Token] = []
        var depth = 0
        var i = 0
        let indent = "  "
        func newline() { out.append(Token(cls: nil, text: "\n" + String(repeating: indent, count: max(0, depth)))) }

        while i < c.count {
            let ch = c[i]
            switch ch {
            case "\"":
                var j = i + 1
                while j < c.count && c[j] != "\"" {
                    if c[j] == "\\" { j += 1 }
                    j += 1
                }
                j = min(c.count, j + 1)
                var k = j
                while k < c.count && c[k].isWhitespace { k += 1 }
                out.append(Token(cls: k < c.count && c[k] == ":" ? "tk-key" : "tk-string", text: String(c[i..<j])))
                i = j
            case "{", "[":
                out.append(Token(cls: "tk-punct", text: String(ch)))
                var k = i + 1
                while k < c.count && c[k].isWhitespace { k += 1 }
                if pretty && k < c.count && (c[k] == "}" || c[k] == "]") {
                    out.append(Token(cls: "tk-punct", text: String(c[k])))
                    i = k + 1
                } else {
                    depth += 1
                    if pretty { newline() }
                    i += 1
                }
            case "}", "]":
                depth -= 1
                if pretty { newline() }
                out.append(Token(cls: "tk-punct", text: String(ch)))
                i += 1
            case ",":
                out.append(Token(cls: "tk-punct", text: ","))
                if pretty { newline() }
                i += 1
            case ":":
                out.append(Token(cls: "tk-punct", text: pretty ? ": " : ":"))
                i += 1
            case _ where ch.isWhitespace:
                if !pretty { out.append(Token(cls: nil, text: String(ch))) }
                i += 1
            default:
                var j = i
                while j < c.count && !",:{}[]\"".contains(c[j]) && !c[j].isWhitespace { j += 1 }
                if j == i { j += 1 }
                let word = String(c[i..<j])
                let cls = ["true", "false", "null"].contains(word) ? "tk-keyword" : (Double(word) != nil ? "tk-number" : nil)
                out.append(Token(cls: cls, text: word))
                i = j
            }
        }
        return out
    }

    // MARK: Logs and diffs

    private static let logPatterns: [(NSRegularExpression, String)] = [
        (try! NSRegularExpression(pattern: #"\b\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:?\d{2})?"#), "tk-ts"),
        (try! NSRegularExpression(pattern: #"\b(ERROR|ERR|FATAL|FAIL|FAILED|FAILURE|PANIC|CRITICAL|Error|Exception)\b"#), "tk-err"),
        (try! NSRegularExpression(pattern: #"\b(WARN|WARNING|Warning|DEPRECATED)\b"#), "tk-warn"),
        (try! NSRegularExpression(pattern: #"\b(INFO|DEBUG|TRACE|NOTICE)\b"#), "tk-comment"),
        (try! NSRegularExpression(pattern: #"https?://[^\s"'<>\])]+"#), "tk-url"),
    ]

    static func log(_ text: String) -> [Token] {
        var out: [Token] = []
        for (n, line) in text.components(separatedBy: "\n").enumerated() {
            if n > 0 { out.append(Token(cls: nil, text: "\n")) }
            let ns = line as NSString
            var marks: [(NSRange, String)] = []
            for (re, cls) in logPatterns {
                for m in re.matches(in: line, range: NSRange(location: 0, length: ns.length)) {
                    if !marks.contains(where: { NSIntersectionRange($0.0, m.range).length > 0 }) { marks.append((m.range, cls)) }
                }
            }
            marks.sort { $0.0.location < $1.0.location }
            var pos = 0
            for (r, cls) in marks {
                if r.location > pos { out.append(Token(cls: nil, text: ns.substring(with: NSRange(location: pos, length: r.location - pos)))) }
                out.append(Token(cls: cls, text: ns.substring(with: r)))
                pos = r.location + r.length
            }
            if pos < ns.length { out.append(Token(cls: nil, text: ns.substring(from: pos))) }
        }
        return out
    }

    static func diffLineClass(_ line: String) -> String? {
        if line.hasPrefix("+++") || line.hasPrefix("---") || line.hasPrefix("diff ") || line.hasPrefix("index ") { return "d-meta" }
        if line.hasPrefix("@@") { return "d-hunk" }
        if line.hasPrefix("+") { return "d-add" }
        if line.hasPrefix("-") { return "d-del" }
        return nil
    }

    /// Splits tokens into numbered lines; a token that spans lines is closed and reopened on each line.
    static func lines(_ tokens: [Token], lineClass: (String) -> String? = { _ in nil }, limit: Int) -> (html: String, count: Int) {
        var lines: [String] = [""]
        var raw: [String] = [""]
        for t in tokens {
            let parts = t.text.components(separatedBy: "\n")
            for (k, part) in parts.enumerated() {
                if k > 0 {
                    if lines.count >= limit { break }
                    lines.append("")
                    raw.append("")
                }
                if part.isEmpty { continue }
                let escaped = HTML.escape(part)
                lines[lines.count - 1] += t.cls.map { "<span class=\"\($0)\">\(escaped)</span>" } ?? escaped
                raw[raw.count - 1] += part
            }
        }
        if lines.count > 1 && raw.last == "" {
            lines.removeLast()
            raw.removeLast()
        }
        var html = "<pre class=\"code-view\">"
        for (k, line) in lines.enumerated() {
            let cls = lineClass(raw[k]).map { "l \($0)" } ?? "l"
            html += "<span class=\"\(cls)\">\(line)</span>"
        }
        html += "</pre>\n"
        return (html, lines.count)
    }
}
