import Compression
import Foundation

struct ZipReader {
    struct Entry {
        let method: UInt16
        let compressedSize: Int
        let size: Int
        let localOffset: Int
    }

    private let bytes: [UInt8]
    private(set) var entries: [String: Entry] = [:]

    init?(_ data: Data) {
        bytes = [UInt8](data)
        guard bytes.count >= 22 else { return nil }
        var eocd = -1
        var i = bytes.count - 22
        let lower = max(0, bytes.count - 65_557)
        while i >= lower {
            if u32(i) == 0x0605_4b50 { eocd = i; break }
            i -= 1
        }
        guard eocd >= 0 else { return nil }
        let count = Int(u16(eocd + 10))
        var p = Int(u32(eocd + 16))
        for _ in 0..<count {
            guard p + 46 <= bytes.count, u32(p) == 0x0201_4b50 else { return nil }
            let n = Int(u16(p + 28)), e = Int(u16(p + 30)), c = Int(u16(p + 32))
            guard p + 46 + n <= bytes.count else { return nil }
            let name = String(decoding: bytes[(p + 46)..<(p + 46 + n)], as: UTF8.self)
            entries[name] = Entry(
                method: u16(p + 10),
                compressedSize: Int(u32(p + 20)),
                size: Int(u32(p + 24)),
                localOffset: Int(u32(p + 42))
            )
            p += 46 + n + e + c
        }
    }

    private func u16(_ o: Int) -> UInt16 { UInt16(bytes[o]) | UInt16(bytes[o + 1]) << 8 }
    private func u32(_ o: Int) -> UInt32 { UInt32(u16(o)) | UInt32(u16(o + 2)) << 16 }

    func read(_ name: String) -> Data? {
        guard let e = entries[name], e.localOffset + 30 <= bytes.count, u32(e.localOffset) == 0x0403_4b50 else { return nil }
        let start = e.localOffset + 30 + Int(u16(e.localOffset + 26)) + Int(u16(e.localOffset + 28))
        guard start + e.compressedSize <= bytes.count else { return nil }
        let src = Array(bytes[start..<(start + e.compressedSize)])
        switch e.method {
        case 0:
            return Data(src)
        case 8:
            guard e.size > 0 else { return Data() }
            var dst = [UInt8](repeating: 0, count: e.size)
            let written = compression_decode_buffer(&dst, e.size, src, src.count, nil, COMPRESSION_ZLIB)
            return written == e.size ? Data(dst) : nil
        default:
            return nil
        }
    }
}

/// Collects element events with namespace prefixes removed (`x:c` becomes `c`).
private final class XMLEvents: NSObject, XMLParserDelegate {
    var onStart: (String, [String: String]) -> Void = { _, _ in }
    var onEnd: (String) -> Void = { _ in }
    var onText: (String) -> Void = { _ in }

    static func run(_ data: Data, configure: (XMLEvents) -> Void) {
        let events = XMLEvents()
        configure(events)
        let parser = XMLParser(data: data)
        parser.delegate = events
        parser.parse()
    }

    private func local(_ name: String) -> String {
        name.split(separator: ":").last.map(String.init) ?? name
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        onStart(local(elementName), attributeDict)
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        onEnd(local(elementName))
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { onText(string) }
}

enum XLSX {
    struct Sheet {
        let name: String
        let hidden: Bool
        let rows: [(number: Int, cells: [String])]
        let totalRows: Int
        let columns: Int
    }

    enum Failure: Error { case notZip, missingWorkbook }

    static func read(_ data: Data, rowLimit: Int) throws -> [Sheet] {
        guard let zip = ZipReader(data) else { throw Failure.notZip }
        guard let workbook = zip.read("xl/workbook.xml") else { throw Failure.missingWorkbook }

        var sheetRefs: [(name: String, rid: String, hidden: Bool)] = []
        var date1904 = false
        XMLEvents.run(workbook) { e in
            e.onStart = { name, attrs in
                if name == "sheet" {
                    let rid = attrs["r:id"] ?? attrs.first { $0.key.hasSuffix(":id") }?.value ?? ""
                    let state = attrs["state"] ?? "visible"
                    sheetRefs.append((attrs["name"] ?? "Sheet", rid, state != "visible"))
                } else if name == "workbookPr" {
                    date1904 = ["1", "true"].contains(attrs["date1904"] ?? "")
                }
            }
        }

        var targets: [String: String] = [:]
        if let rels = zip.read("xl/_rels/workbook.xml.rels") {
            XMLEvents.run(rels) { e in
                e.onStart = { name, attrs in
                    guard name == "Relationship", let id = attrs["Id"], let target = attrs["Target"] else { return }
                    targets[id] = target.hasPrefix("/") ? String(target.dropFirst()) : "xl/" + target
                }
            }
        }

        let shared = zip.read("xl/sharedStrings.xml").map(sharedStrings) ?? []
        let styles = zip.read("xl/styles.xml").map(styleFormats) ?? [:]

        return sheetRefs.enumerated().compactMap { index, ref in
            let path = targets[ref.rid] ?? "xl/worksheets/sheet\(index + 1).xml"
            guard let xml = zip.read(path) else { return nil }
            return sheet(xml, name: ref.name, hidden: ref.hidden, shared: shared, styles: styles, date1904: date1904, rowLimit: rowLimit)
        }
    }

    private static func sharedStrings(_ data: Data) -> [String] {
        var out: [String] = []
        var current = ""
        var inT = false
        var skip = 0
        XMLEvents.run(data) { e in
            e.onStart = { name, _ in
                switch name {
                case "si": current = ""
                case "t": inT = true
                case "rPh": skip += 1
                default: break
                }
            }
            e.onEnd = { name in
                switch name {
                case "si": out.append(current)
                case "t": inT = false
                case "rPh": skip -= 1
                default: break
                }
            }
            e.onText = { s in if inT && skip == 0 { current += s } }
        }
        return out
    }

    enum NumberKind { case date, time, dateTime }

    struct CellFormat: Equatable {
        var date: NumberKind?
        var percent = false
        var decimals: Int?
        var grouping = false
        var prefix = ""
    }

    private static func styleFormats(_ data: Data) -> [Int: CellFormat] {
        var custom: [Int: String] = [:]
        var xfFormats: [Int] = []
        var inCellXfs = false
        XMLEvents.run(data) { e in
            e.onStart = { name, attrs in
                if name == "numFmt", let id = Int(attrs["numFmtId"] ?? "") {
                    custom[id] = attrs["formatCode"] ?? ""
                } else if name == "cellXfs" {
                    inCellXfs = true
                } else if name == "xf" && inCellXfs {
                    xfFormats.append(Int(attrs["numFmtId"] ?? "0") ?? 0)
                }
            }
            e.onEnd = { name in if name == "cellXfs" { inCellXfs = false } }
        }
        var formats: [Int: CellFormat] = [:]
        for (style, fmt) in xfFormats.enumerated() {
            if let f = cellFormat(numFmtId: fmt, code: custom[fmt]) { formats[style] = f }
        }
        return formats
    }

    static func cellFormat(numFmtId: Int, code: String?) -> CellFormat? {
        switch numFmtId {
        case 1: return CellFormat(decimals: 0)
        case 2: return CellFormat(decimals: 2)
        case 3, 37, 38: return CellFormat(decimals: 0, grouping: true)
        case 4, 39, 40: return CellFormat(decimals: 2, grouping: true)
        case 9: return CellFormat(percent: true, decimals: 0)
        case 10: return CellFormat(percent: true, decimals: 2)
        case 14...17: return CellFormat(date: .date)
        case 18...21, 45...47: return CellFormat(date: .time)
        case 22: return CellFormat(date: .dateTime)
        default: break
        }
        guard let code else { return nil }
        let section = String(code.split(separator: ";", omittingEmptySubsequences: false).first ?? "")
        var stripped = ""
        var literal = ""
        var inQuote = false
        var inBracket = false
        var bracket = ""
        var elapsed = false
        for ch in section {
            if ch == "\"" { inQuote.toggle(); continue }
            if inQuote { literal.append(ch); continue }
            if ch == "[" { inBracket = true; bracket = ""; continue }
            if inBracket {
                if ch == "]" {
                    inBracket = false
                    if bracket.hasPrefix("$") { literal += bracket.dropFirst().prefix { $0 != "-" } }
                    if ["h", "hh", "m", "mm", "s", "ss"].contains(bracket.lowercased()) { elapsed = true }
                } else {
                    bracket.append(ch)
                }
                continue
            }
            if ch == "\\" || ch == "_" || ch == "*" { continue }
            stripped.append(ch)
        }
        let lower = stripped.lowercased()
        if lower == "general" || lower.isEmpty { return nil }
        let hasTime = elapsed || lower.contains("h") || lower.contains("s")
        let hasDate = lower.contains("y") || lower.contains("d") || (lower.contains("m") && !hasTime && !lower.contains("0"))
        if hasDate && hasTime { return CellFormat(date: .dateTime) }
        if hasDate { return CellFormat(date: .date) }
        if hasTime { return CellFormat(date: .time) }
        var f = CellFormat()
        f.percent = stripped.contains("%")
        if let dot = stripped.firstIndex(of: ".") {
            f.decimals = stripped[stripped.index(after: dot)...].prefix { $0 == "0" || $0 == "#" }.count
            f.grouping = stripped[..<dot].contains(",")
        } else {
            f.decimals = stripped.contains("0") || stripped.contains("#") ? 0 : nil
            f.grouping = stripped.contains(",")
        }
        f.prefix = String((literal + stripped).first { "$€£¥".contains($0) }.map { String($0) } ?? "")
        return f
    }

    private static let utc: TimeZone = TimeZone(identifier: "UTC")!

    static func formatSerial(_ value: Double, kind: NumberKind, date1904: Bool) -> String {
        let epoch = date1904 ? -2_082_844_800.0 : -2_209_161_600.0
        let date = Date(timeIntervalSince1970: epoch + value * 86_400)
        let f = DateFormatter()
        f.timeZone = utc
        f.locale = Locale(identifier: "en_US_POSIX")
        switch kind {
        case .time: f.dateFormat = "HH:mm:ss"
        case .dateTime: f.dateFormat = value.truncatingRemainder(dividingBy: 1) == 0 ? "yyyy-MM-dd" : "yyyy-MM-dd HH:mm"
        default: f.dateFormat = "yyyy-MM-dd"
        }
        return f.string(from: date)
    }

    static func formatNumber(_ raw: String, format: CellFormat?) -> String {
        guard let d = Double(raw) else { return raw }
        guard let format else { return formatPlain(d) }
        let value = format.percent ? d * 100 : d
        let nf = NumberFormatter()
        nf.locale = Locale(identifier: "en_US_POSIX")
        nf.numberStyle = .decimal
        nf.usesGroupingSeparator = format.grouping
        nf.groupingSeparator = ","
        nf.groupingSize = 3
        nf.decimalSeparator = "."
        nf.minimumFractionDigits = format.decimals ?? 0
        nf.maximumFractionDigits = format.decimals ?? 10
        let body = nf.string(from: NSNumber(value: abs(value))) ?? formatPlain(abs(value))
        return (value < 0 ? "-" : "") + format.prefix + body + (format.percent ? "%" : "")
    }

    private static func formatPlain(_ d: Double) -> String {
        if d == d.rounded() && abs(d) < 1e15 { return String(Int64(d)) }
        var s = String(format: "%.10g", d)
        if s.contains("e") { return s }
        if s.contains(".") {
            while s.hasSuffix("0") { s.removeLast() }
            if s.hasSuffix(".") { s.removeLast() }
        }
        return s
    }

    static func columnIndex(_ ref: String) -> Int? {
        var n = 0
        var any = false
        for ch in ref.uppercased() {
            guard let a = ch.asciiValue, a >= 65, a <= 90 else { break }
            n = n * 26 + Int(a - 64)
            any = true
        }
        return any ? n - 1 : nil
    }

    private static func sheet(_ data: Data, name: String, hidden: Bool, shared: [String], styles: [Int: CellFormat],
                              date1904: Bool, rowLimit: Int) -> Sheet {
        var rows: [(number: Int, cells: [String])] = []
        var total = 0
        var maxCol = 0
        var rowNumber = 0
        var cells: [Int: String] = [:]
        var col = -1, type = "n", style = -1
        var value = "", inline = ""
        var inV = false, inIs = false, inT = false

        XMLEvents.run(data) { e in
            e.onStart = { el, attrs in
                switch el {
                case "row":
                    rowNumber = Int(attrs["r"] ?? "") ?? rowNumber + 1
                    cells = [:]
                    col = -1
                case "c":
                    col = attrs["r"].flatMap(columnIndex) ?? col + 1
                    type = attrs["t"] ?? "n"
                    style = Int(attrs["s"] ?? "") ?? -1
                    value = ""
                    inline = ""
                case "v": inV = true
                case "is": inIs = true
                case "t": inT = inIs
                default: break
                }
            }
            e.onText = { s in
                if inV { value += s } else if inT { inline += s }
            }
            e.onEnd = { el in
                switch el {
                case "v": inV = false
                case "t": inT = false
                case "is": inIs = false
                case "c":
                    let display: String
                    switch type {
                    case "s": display = Int(value).flatMap { $0 < shared.count ? shared[$0] : nil } ?? ""
                    case "inlineStr": display = inline
                    case "b": display = value == "1" ? "TRUE" : "FALSE"
                    case "str", "e": display = value
                    default:
                        if value.isEmpty {
                            display = ""
                        } else if let k = styles[style]?.date, let d = Double(value) {
                            display = formatSerial(d, kind: k, date1904: date1904)
                        } else {
                            display = formatNumber(value, format: styles[style])
                        }
                    }
                    if !display.isEmpty {
                        cells[col] = display
                        maxCol = max(maxCol, col + 1)
                    }
                case "row":
                    guard !cells.isEmpty else { return }
                    total += 1
                    if rows.count < rowLimit {
                        let width = (cells.keys.max() ?? -1) + 1
                        rows.append((rowNumber, (0..<width).map { cells[$0] ?? "" }))
                    }
                default: break
                }
            }
        }
        return Sheet(name: name, hidden: hidden, rows: rows, totalRows: total, columns: maxCol)
    }
}
