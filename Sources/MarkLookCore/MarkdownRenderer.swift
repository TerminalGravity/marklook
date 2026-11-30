import Foundation
import cmark_gfm
import cmark_gfm_extensions

public enum MarkdownRenderer {
    public static func render(_ text: String) -> String {
        let (frontmatter, body) = splitFrontmatter(text)
        var html = ""
        if let frontmatter {
            html += "<pre class=\"frontmatter\">\(highlightYAML(frontmatter))</pre>\n"
        }
        html += renderBody(body)
        return html
    }

    private static func renderBody(_ text: String) -> String {
        cmark_gfm_core_extensions_ensure_registered()
        let options = CMARK_OPT_UNSAFE | CMARK_OPT_FOOTNOTES | CMARK_OPT_GITHUB_PRE_LANG | CMARK_OPT_STRIKETHROUGH_DOUBLE_TILDE
        guard let parser = cmark_parser_new(options) else { return "<pre>\(HTML.escape(text))</pre>" }
        defer { cmark_parser_free(parser) }
        for name in ["table", "strikethrough", "autolink", "tagfilter", "tasklist"] {
            if let ext = cmark_find_syntax_extension(name) {
                cmark_parser_attach_syntax_extension(parser, ext)
            }
        }
        var bytes = Array(text.utf8)
        bytes.withUnsafeMutableBufferPointer { buf in
            buf.baseAddress!.withMemoryRebound(to: CChar.self, capacity: buf.count) { ptr in
                cmark_parser_feed(parser, ptr, buf.count)
            }
        }
        guard let doc = cmark_parser_finish(parser) else { return "<pre>\(HTML.escape(text))</pre>" }
        defer { cmark_node_free(doc) }
        guard let out = cmark_render_html(doc, options, cmark_parser_get_syntax_extensions(parser)) else {
            return "<pre>\(HTML.escape(text))</pre>"
        }
        defer { free(out) }
        return String(cString: out)
    }

    private static func highlightYAML(_ text: String) -> String {
        text.components(separatedBy: "\n").map { line -> String in
            guard let colon = line.firstIndex(of: ":"),
                  line[..<colon].allSatisfy({ $0.isLetter || $0.isNumber || "_- ".contains($0) }),
                  !line[..<colon].trimmingCharacters(in: .whitespaces).isEmpty
            else { return HTML.escape(line) }
            let key = line[...colon]
            let value = line[line.index(after: colon)...]
            return "<span class=\"k\">\(HTML.escape(key))</span><span class=\"v\">\(HTML.escape(value))</span>"
        }.joined(separator: "\n")
    }

    private static func splitFrontmatter(_ text: String) -> (String?, String) {
        guard text.hasPrefix("---\n") || text.hasPrefix("---\r\n") else { return (nil, text) }
        let lines = text.components(separatedBy: "\n")
        for k in 1..<min(lines.count, 200) where lines[k].trimmingCharacters(in: .whitespaces) == "---" {
            let fm = lines[1..<k].joined(separator: "\n")
            let rest = lines[(k + 1)...].joined(separator: "\n")
            return (fm, rest)
        }
        return (nil, text)
    }
}
