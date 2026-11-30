import Foundation

public struct RenderedDocument {
    public let html: String
    /// The view used: markdown, jira, table, spreadsheet, json, jsonl, code, diff, log or binary.
    public let kind: String
}

public enum MarkLook {
    /// - Parameters:
    ///   - fileURL: the source file; relative image names resolve against its folder and up to four parent folders.
    ///   - footer: one plain-text line shown under the document, for example the extension name and version.
    ///   - embedImage: turns a local image file into an `src` value, or returns nil to show a placeholder.
    public static func render(
        text: String,
        fileURL: URL?,
        format: SourceFormat? = nil,
        footer: String? = nil,
        config: Config = Config.load(),
        embedImage: @escaping (URL) -> String? = { $0.absoluteString }
    ) -> RenderedDocument {
        let fmt = format ?? FormatDetector.detect(text)
        let resolve: (String) -> String? = { name in
            guard let url = locateImage(name, near: fileURL) else { return nil }
            return embedImage(url)
        }
        let body: String
        switch fmt {
        case .jira:
            body = JiraRenderer(config: config, resolveImage: resolve).render(text)
        case .markdown:
            body = rewriteImageSources(MarkdownRenderer.render(text), resolve: resolve)
        }
        return RenderedDocument(html: Page.wrap(body: body, kind: fmt.rawValue, footer: footer), kind: fmt.rawValue)
    }

    static func locateImage(_ name: String, near fileURL: URL?) -> URL? {
        let decoded = name.removingPercentEncoding ?? name
        if decoded.hasPrefix("/") {
            return FileManager.default.isReadableFile(atPath: decoded) ? URL(fileURLWithPath: decoded) : nil
        }
        guard var dir = fileURL?.deletingLastPathComponent() else { return nil }
        let home = Config.userHome.standardizedFileURL.path
        for _ in 0..<5 {
            for candidate in [dir.appendingPathComponent(decoded), dir.appendingPathComponent("evidence").appendingPathComponent(decoded)] {
                if FileManager.default.isReadableFile(atPath: candidate.path) { return candidate }
            }
            let parent = dir.deletingLastPathComponent()
            if parent.path == dir.path || dir.standardizedFileURL.path == home { break }
            dir = parent
        }
        return nil
    }

    private static let imgSrc = try! NSRegularExpression(pattern: #"<img src="([^"]+)""#)

    static func rewriteImageSources(_ html: String, resolve: (String) -> String?) -> String {
        let ns = html as NSString
        var out = ""
        var last = 0
        for m in imgSrc.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
            let src = ns.substring(with: m.range(at: 1))
            if src.contains("://") || src.hasPrefix("data:") { continue }
            guard let resolved = resolve(src.replacingOccurrences(of: "&amp;", with: "&")) else { continue }
            out += ns.substring(with: NSRange(location: last, length: m.range(at: 1).location - last))
            out += HTML.escape(resolved)
            last = m.range(at: 1).location + m.range(at: 1).length
        }
        out += ns.substring(from: last)
        return out
    }
}
