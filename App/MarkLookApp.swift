import MarkLookCore
import OSLog
import SwiftUI
import UniformTypeIdentifiers
import WebKit

@main
struct MarkLookApp: App {
    var body: some Scene {
        DocumentGroup(viewing: PreviewDocument.self) { file in
            PreviewView(html: file.document.html(for: file.fileURL))
                .frame(minWidth: 640, minHeight: 480)
        }
    }
}

struct PreviewDocument: FileDocument {
    static var readableContentTypes: [UTType] { Supported.contentTypes }
    let data: Data

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        throw CocoaError(.featureUnsupported)
    }

    private static let log = Logger(subsystem: "local.marklook", category: "app")

    func html(for url: URL?) -> String {
        let fileURL = url ?? URL(fileURLWithPath: "/untitled.txt")
        let doc = MarkLook.renderFile(url: fileURL, data: data, embedImage: Self.dataURI)
        Self.log.notice("opened \(doc.kind, privacy: .public) ext=\(fileURL.pathExtension.lowercased(), privacy: .public)")
        return doc.html
    }

    private static func dataURI(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url), data.count <= 20 * 1024 * 1024 else { return nil }
        let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "image/png"
        return "data:\(mime);base64,\(data.base64EncodedString())"
    }
}

struct PreviewView: NSViewRepresentable {
    let html: String

    func makeNSView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.setValue(false, forKey: "drawsBackground")
        view.loadHTMLString(html, baseURL: nil)
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {}
}
