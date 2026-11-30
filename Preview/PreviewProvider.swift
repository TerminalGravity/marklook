import Cocoa
import MarkLookCore
import OSLog
import Quartz
import UniformTypeIdentifiers

final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
    private static let log = Logger(subsystem: "local.marklook", category: "preview")
    static let footer: String = {
        let info = Bundle.main.infoDictionary ?? [:]
        let name = info["CFBundleDisplayName"] as? String ?? "MarkLook Preview"
        let version = info["CFBundleShortVersionString"] as? String ?? "?"
        let build = info["CFBundleVersion"] as? String ?? "?"
        return "\(name), version \(version) (\(build))"
    }()

    func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
        let url = request.fileURL
        let (data, size) = try MarkLook.read(url)
        let images = ImageAttachments()
        let config = Config.load()
        let doc = MarkLook.renderFile(url: url, data: data, footer: Self.footer, fileSize: size, config: config, embedImage: images.add)
        if doc.kind == "binary" {
            // Declining lets Quick Look show its standard preview (icon and file info) for binaries.
            Self.log.notice("declined binary ext=\(url.pathExtension.lowercased(), privacy: .public)")
            throw CocoaError(.fileReadCorruptFile)
        }
        let html = Data(doc.html.utf8)
        let attachments = images.items
        Self.log.notice("rendered \(doc.kind, privacy: .public) ext=\(url.pathExtension.lowercased(), privacy: .public) images=\(attachments.count, privacy: .public) people=\(config.people.count, privacy: .public) jira=\(config.jiraBaseURL != nil, privacy: .public)")
        return QLPreviewReply(dataOfContentType: .html, contentSize: CGSize(width: ["table", "spreadsheet"].contains(doc.kind) ? 1200 : 1000, height: 1100)) { reply in
            reply.stringEncoding = .utf8
            reply.attachments = attachments
            return html
        }
    }
}

final class ImageAttachments {
    private(set) var items: [String: QLPreviewReplyAttachment] = [:]
    private var keys: [URL: String] = [:]
    private var budget = 40 * 1024 * 1024

    func add(_ url: URL) -> String? {
        if let key = keys[url] { return "cid:\(key)" }
        guard let data = try? Data(contentsOf: url), data.count <= budget else { return nil }
        budget -= data.count
        let key = "img\(items.count)"
        items[key] = QLPreviewReplyAttachment(data: data, contentType: UTType(filenameExtension: url.pathExtension) ?? .image)
        keys[url] = key
        return "cid:\(key)"
    }
}
