import Foundation
import MarkLookCore

let usage = """
usage: marklook FILE [-o OUT.html] [--jira | --markdown] [--footer TEXT] [--config FILE | --no-config]
       marklook --detect FILE...
       marklook --check < list-of-paths
"""

var args = Array(CommandLine.arguments.dropFirst())
if args.isEmpty || args.contains("-h") || args.contains("--help") {
    print(usage)
    exit(args.isEmpty ? 2 : 0)
}

func read(_ path: String) -> String? {
    guard let data = FileManager.default.contents(atPath: path) else { return nil }
    return String(decoding: data, as: UTF8.self)
}

if args.first == "--check" {
    var kinds: [String: Int] = [:]
    var slow: [(Double, String)] = []
    var unreadable = 0
    let started = Date()
    while let path = readLine() {
        let url = URL(fileURLWithPath: path)
        guard let (data, size) = try? MarkLook.read(url) else { unreadable += 1; continue }
        let t0 = Date()
        let doc = MarkLook.renderFile(url: url, data: data, fileSize: size, config: Config())
        let dt = Date().timeIntervalSince(t0)
        kinds[doc.kind, default: 0] += 1
        slow.append((dt, path))
        slow.sort { $0.0 > $1.0 }
        if slow.count > 5 { slow.removeLast() }
    }
    print("rendered \(kinds.values.reduce(0, +)) files in \(String(format: "%.1f", Date().timeIntervalSince(started))) s, unreadable \(unreadable)")
    for (k, n) in kinds.sorted(by: { $0.value > $1.value }) { print("  \(k): \(n)") }
    print("slowest:")
    for (dt, path) in slow { print(String(format: "  %.3f s  ", dt) + path) }
    exit(0)
}

if args.first == "--detect" {
    for path in args.dropFirst() {
        guard let text = read(path) else { continue }
        print("\(FormatDetector.detect(text).rawValue)\t\(path)")
    }
    exit(0)
}

var output: String?
var forced: SourceFormat?
var footer: String?
var config = Config.load()
var input: String?
var k = 0
while k < args.count {
    switch args[k] {
    case "-o": k += 1; output = k < args.count ? args[k] : nil
    case "--jira": forced = .jira
    case "--markdown": forced = .markdown
    case "--footer": k += 1; footer = k < args.count ? args[k] : nil
    case "--no-config": config = Config()
    case "--config":
        k += 1
        if k < args.count, let data = FileManager.default.contents(atPath: args[k]) {
            config = (try? JSONDecoder().decode(Config.self, from: data)) ?? Config()
        }
    default: input = args[k]
    }
    k += 1
}

guard let input, let text = read(input) ?? (FileManager.default.fileExists(atPath: input) ? "" : nil) else {
    FileHandle.standardError.write("marklook: cannot read input\n".data(using: .utf8)!)
    exit(1)
}
let url = URL(fileURLWithPath: input).standardizedFileURL
let doc: RenderedDocument
if let forced {
    doc = MarkLook.render(text: text, fileURL: url, format: forced, footer: footer, config: config)
} else {
    let (data, size) = (try? MarkLook.read(url)) ?? (Data(), 0)
    doc = MarkLook.renderFile(url: url, data: data, footer: footer, fileSize: size, config: config)
}
if let output {
    try Data(doc.html.utf8).write(to: URL(fileURLWithPath: output))
    FileHandle.standardError.write("\(doc.kind) -> \(output)\n".data(using: .utf8)!)
} else {
    print(doc.html)
}
