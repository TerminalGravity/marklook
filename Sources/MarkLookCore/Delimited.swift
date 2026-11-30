import Foundation

enum Delimited {
    /// TSV has no quoting (IANA text/tab-separated-values). CSV follows RFC 4180 quoting.
    static func parse(_ text: String, delimiter: Character, quoted: Bool, limit: Int) -> (rows: [[String]], total: Int) {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var atFieldStart = true
        var total = 0
        var chars = text.makeIterator()
        var pending: Character? = nil

        func endRow() {
            row.append(field)
            field = ""
            if !(row.count == 1 && row[0].isEmpty) {
                total += 1
                if rows.count < limit { rows.append(row) }
            }
            row = []
        }

        while let ch = pending ?? chars.next() {
            pending = nil
            if inQuotes {
                if ch == "\"" {
                    if let next = chars.next() {
                        if next == "\"" { field.append("\"") } else { inQuotes = false; pending = next }
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(ch)
                }
                continue
            }
            switch ch {
            case "\"" where quoted && atFieldStart:
                inQuotes = true
                atFieldStart = false
            case delimiter:
                row.append(field)
                field = ""
                atFieldStart = true
            case "\n", "\r\n":
                endRow()
                atFieldStart = true
            case "\r":
                endRow()
                atFieldStart = true
            default:
                field.append(ch)
                atFieldStart = false
            }
        }
        if !field.isEmpty || !row.isEmpty { endRow() }
        return (rows, total)
    }

    static func sniffDelimiter(_ text: String) -> Character {
        let firstLine = text.prefix(4096).split(separator: "\n", maxSplits: 1).first ?? ""
        let counts: [(Character, Int)] = [",", ";", "\t", "|"].map { d in (d, firstLine.filter { $0 == d }.count) }
        return counts.max { $0.1 < $1.1 }.flatMap { $0.1 > 0 ? $0.0 : nil } ?? ","
    }

    private static let valueLike = try! NSRegularExpression(
        pattern: #"^\s*([-+$€£]?\d[\d,]*(\.\d+)?%?|\d{4}-\d{2}-\d{2}([T ][\d:.]+Z?)?|\d{1,2}/\d{1,2}/\d{2,4}|true|false|null)\s*$"#,
        options: [.caseInsensitive])

    static func looksLikeValue(_ s: String) -> Bool {
        valueLike.firstMatch(in: s, range: NSRange(location: 0, length: (s as NSString).length)) != nil
    }

    /// A first row is a header when every cell is a short label, none looks like a value, and the labels are unique.
    static func hasHeader(_ rows: [[String]]) -> Bool {
        guard rows.count >= 2, let first = rows.first else { return false }
        let labels = first.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !labels.isEmpty, labels.count * 2 >= first.count else { return false }
        guard labels.allSatisfy({ $0.count <= 64 && !looksLikeValue($0) }) else { return false }
        return Set(labels).count == labels.count
    }
}
