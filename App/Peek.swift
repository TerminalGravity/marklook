import AppKit
import MarkLookCore
import OSLog
import UniformTypeIdentifiers
import WebKit

/// The "Preview in MarkLook" service (Shift-Command-E in Finder). It opens a floating panel for each selected file,
/// so types that macOS keeps for its own Quick Look (csv, xlsx, txt, ts) still get a Space-style preview.
final class PeekService: NSObject {
    private static let log = Logger(subsystem: "local.marklook", category: "peek")
    private var panels: [PeekPanel] = []

    @objc func previewFiles(_ pboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        let urls = (pboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        guard !urls.isEmpty else {
            error.pointee = "MarkLook got no files." as NSString
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        for (i, url) in urls.prefix(8).enumerated() {
            show(url, offset: i)
        }
    }

    func show(_ url: URL, offset: Int = 0) {
        let (data, size) = (try? MarkLook.read(url)) ?? (Data(), 0)
        let doc = MarkLook.renderFile(url: url, data: data, fileSize: size, embedImage: PeekService.dataURI)
        Self.log.notice("peek \(doc.kind, privacy: .public) ext=\(url.pathExtension.lowercased(), privacy: .public)")
        let panel = PeekPanel(title: url.lastPathComponent, html: doc.html, wide: ["table", "spreadsheet"].contains(doc.kind))
        panel.onClose = { [weak self, weak panel] in self?.panels.removeAll { $0 === panel } }
        panels.append(panel)
        panel.center()
        if offset > 0 {
            panel.setFrameOrigin(NSPoint(x: panel.frame.minX + CGFloat(offset * 28), y: panel.frame.minY - CGFloat(offset * 28)))
        }
        panel.makeKeyAndOrderFront(nil)
    }

    static func dataURI(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url), data.count <= 20 * 1024 * 1024 else { return nil }
        let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "image/png"
        return "data:\(mime);base64,\(data.base64EncodedString())"
    }
}

final class PeekPanel: NSPanel, NSWindowDelegate {
    var onClose: () -> Void = {}

    init(title: String, html: String, wide: Bool) {
        let screen = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1440, height: 900)
        let size = NSSize(width: min(wide ? 1200 : 980, screen.width * 0.85), height: min(820, screen.height * 0.85))
        super.init(contentRect: NSRect(origin: .zero, size: size),
                   styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .utilityWindow],
                   backing: .buffered, defer: false)
        self.title = title
        isFloatingPanel = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        delegate = self
        let web = PeekWebView(frame: NSRect(origin: .zero, size: size))
        web.setValue(false, forKey: "drawsBackground")
        web.loadHTMLString(html, baseURL: nil)
        contentView = web
    }

    override var canBecomeKey: Bool { true }

    func windowWillClose(_ notification: Notification) { onClose() }
}

/// Space or Esc closes the panel, the same as Quick Look.
final class PeekWebView: WKWebView {
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 49 || event.keyCode == 53 {
            window?.close()
        } else {
            super.keyDown(with: event)
        }
    }
}
