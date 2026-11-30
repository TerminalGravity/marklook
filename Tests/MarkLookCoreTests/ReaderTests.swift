import UniformTypeIdentifiers
import XCTest
@testable import MarkLookCore

final class DelimitedTests: XCTestCase {
    func testCSVQuotesCommasAndCRLF() {
        let csv = "id,note\r\n1,\"a, b\"\r\n2,\"say \"\"hi\"\"\"\r\n"
        let parsed = Delimited.parse(csv, delimiter: ",", quoted: true, limit: 100)
        XCTAssertEqual(parsed.rows, [["id", "note"], ["1", "a, b"], ["2", "say \"hi\""]])
    }

    func testTSVKeepsQuotesLiteralAndSkipsBlankLines() {
        let tsv = "2026-11-30T15:05:56Z\tstarting \"build\"\n\n2026-11-30T15:06:00Z\tFETCH"
        let parsed = Delimited.parse(tsv, delimiter: "\t", quoted: false, limit: 100)
        XCTAssertEqual(parsed.rows, [["2026-11-30T15:05:56Z", "starting \"build\""], ["2026-11-30T15:06:00Z", "FETCH"]])
        XCTAssertFalse(Delimited.hasHeader(parsed.rows))
    }

    func testHeaderDetection() {
        XCTAssertTrue(Delimited.hasHeader([["order_id", "total"], ["10421", "128.40"]]))
        XCTAssertFalse(Delimited.hasHeader([["10421", "128.40"], ["10422", "19.99"]]))
        XCTAssertFalse(Delimited.hasHeader([["name", "name"], ["a", "b"]]))
    }

    func testDelimiterSniffing() {
        XCTAssertEqual(Delimited.sniffDelimiter("a;b;c\n1;2;3"), ";")
        XCTAssertEqual(Delimited.sniffDelimiter("a,b\n1,2"), ",")
    }

    func testRowLimitKeepsTotal() {
        let parsed = Delimited.parse((1...10).map(String.init).joined(separator: "\n"), delimiter: ",", quoted: true, limit: 3)
        XCTAssertEqual(parsed.rows.count, 3)
        XCTAssertEqual(parsed.total, 10)
    }

    func testColumnNames() {
        XCTAssertEqual([0, 25, 26, 27, 701].map(Grid.columnName), ["A", "Z", "AA", "AB", "ZZ"])
    }
}

final class XLSXTests: XCTestCase {
    private func fixture() throws -> Data {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "Fixtures/budget", withExtension: "xlsx"))
        return try Data(contentsOf: url)
    }

    func testReadsSheetsAndFormatsCells() throws {
        let sheets = try XLSX.read(fixture(), rowLimit: 100)
        XCTAssertEqual(sheets.map(\.name), ["Q4 budget", "Vendors"])
        let q4 = sheets[0]
        XCTAssertEqual(q4.rows[0].cells, ["Team", "Owner", "Budget", "Spent", "Used", "Review date", "Last update", "Approved"])
        XCTAssertEqual(q4.rows[1].number, 2)
        XCTAssertEqual(q4.rows[1].cells, ["Platform", "Ada Lovelace", "120,000", "84,250.50", "70.2%", "2026-12-04", "2026-11-30 09:15", "TRUE"])
        XCTAssertEqual(q4.totalRows, 6)
        XCTAssertEqual(sheets[1].rows[1].cells, ["Northwind", "Hosting", "2027-03-01", "Three-year term, renews with a 5% cap"])
    }

    func testCustomFormats() {
        XCTAssertEqual(XLSX.cellFormat(numFmtId: 164, code: "\"$\"#,##0.00"), XLSX.CellFormat(decimals: 2, grouping: true, prefix: "$"))
        XCTAssertEqual(XLSX.cellFormat(numFmtId: 165, code: "[$€-407] #,##0"), XLSX.CellFormat(decimals: 0, grouping: true, prefix: "€"))
        XCTAssertEqual(XLSX.cellFormat(numFmtId: 166, code: "0.0%")?.percent, true)
        XCTAssertEqual(XLSX.cellFormat(numFmtId: 167, code: "d mmm yyyy")?.date, .date)
        XCTAssertEqual(XLSX.cellFormat(numFmtId: 168, code: "[h]:mm:ss")?.date, .time)
        XCTAssertNil(XLSX.cellFormat(numFmtId: 169, code: "General"))
        XCTAssertEqual(XLSX.formatNumber("-1234.5", format: XLSX.CellFormat(decimals: 2, grouping: true, prefix: "$")), "-$1,234.50")
        XCTAssertEqual(XLSX.formatNumber("0.1", format: nil), "0.1")
    }

    func testDateSerials() {
        XCTAssertEqual(XLSX.formatSerial(46_360, kind: .date, date1904: false), "2026-12-04")
        XCTAssertEqual(XLSX.formatSerial(0.75, kind: .time, date1904: false), "18:00:00")
        XCTAssertEqual(XLSX.columnIndex("AB12"), 27)
    }

    func testNotAZipFails() {
        XCTAssertThrowsError(try XLSX.read(Data("hello".utf8), rowLimit: 10))
    }
}

final class HighlighterTests: XCTestCase {
    private func html(_ tokens: [Token]) -> String { Highlighter.lines(tokens, limit: 1000).html }

    func testPrettyJSONKeepsKeyOrder() {
        let out = Highlighter.json(#"{"b":[1,{"a":null}],"c":{}}"#, pretty: true).map(\.text).joined()
        XCTAssertEqual(out, "{\n  \"b\": [\n    1,\n    {\n      \"a\": null\n    }\n  ],\n  \"c\": {}\n}")
        let h = html(Highlighter.json(#"{"k":"v","n":2}"#, pretty: true))
        XCTAssertTrue(h.contains("<span class=\"tk-key\">&quot;k&quot;</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-string\">&quot;v&quot;</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-number\">2</span>"), h)
    }

    func testYAMLKeysCommentsAndApostrophes() {
        let lang = Language.forExtension("yml")!
        let h = html(Highlighter.tokens("# deploy\nname: it's fine\n  - run: echo", lang))
        XCTAssertTrue(h.contains("<span class=\"tk-comment\"># deploy</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-key\">name</span>: it's fine"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-key\">run</span>"), h)
    }

    func testShellHashAndVariables() {
        let h = html(Highlighter.tokens("echo $# ${HOME} # note", Language.forExtension("sh")!))
        XCTAssertTrue(h.contains("<span class=\"tk-var\">${HOME}</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-comment\"># note</span>"), h)
        XCTAssertFalse(h.contains("<span class=\"tk-comment\"># ${HOME}"), h)
    }

    func testSQLKeywordsAnyCaseAndBlockComments() {
        let h = html(Highlighter.tokens("/* a\nb */ select x FROM t -- c", Language.forExtension("sql")!))
        XCTAssertTrue(h.contains("<span class=\"l\"><span class=\"tk-comment\">/* a</span></span><span class=\"l\"><span class=\"tk-comment\">b */</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-keyword\">select</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-keyword\">FROM</span>"), h)
    }

    func testPythonTripleQuotes() {
        let h = html(Highlighter.tokens("\"\"\"Doc\nmore\"\"\"\ndef f(): pass", Language.forExtension("py")!))
        XCTAssertTrue(h.contains("<span class=\"tk-string\">more&quot;&quot;&quot;</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-keyword\">def</span>"), h)
    }

    func testLogLevelsAndTimestamps() {
        let h = html(Highlighter.log("2026-11-30 08:11:09.804 ERROR upstream timeout https://x.test/a"))
        XCTAssertTrue(h.contains("<span class=\"tk-ts\">2026-11-30 08:11:09.804</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-err\">ERROR</span>"), h)
        XCTAssertTrue(h.contains("<span class=\"tk-url\">https://x.test/a</span>"), h)
    }

    func testDiffLineClasses() {
        XCTAssertEqual(["+++ b/x", "@@ -1 +1 @@", "+a", "-b", " c"].map(Highlighter.diffLineClass), ["d-meta", "d-hunk", "d-add", "d-del", nil])
    }
}

final class DispatchTests: XCTestCase {
    private func kind(_ name: String, _ text: String) -> String {
        MarkLook.renderFile(url: URL(fileURLWithPath: "/tmp/\(name)"), data: Data(text.utf8), config: Config()).kind
    }

    func testKindsByExtension() {
        XCTAssertEqual(kind("a.md", "# T"), "markdown")
        XCTAssertEqual(kind("TICKET.md", "h2. T\n\n{{x}}"), "jira")
        XCTAssertEqual(kind("a.wiki", "plain"), "jira")
        XCTAssertEqual(kind("a.tsv", "a\tb"), "table")
        XCTAssertEqual(kind("a.csv", "a,b"), "table")
        XCTAssertEqual(kind("a.json", "{}"), "json")
        XCTAssertEqual(kind("a.ndjson", "{}"), "jsonl")
        XCTAssertEqual(kind("a.patch", "+a"), "diff")
        XCTAssertEqual(kind("a.tsx", "const a = 1"), "code")
        XCTAssertEqual(kind("a.ts", "const a = 1"), "code")
        XCTAssertEqual(kind(".env", "A=1"), "code")
        XCTAssertEqual(kind("a.log", "x"), "log")
        XCTAssertEqual(kind("a.stderr", "x"), "log")
        XCTAssertEqual(kind("a.xlsx", "not a zip"), "spreadsheet")
    }

    func testBinaryFileIsNotRenderedAsText() {
        let doc = MarkLook.renderFile(url: URL(fileURLWithPath: "/tmp/video.ts"), data: Data([0x47, 0x00, 0x11, 0x10]), config: Config())
        XCTAssertEqual(doc.kind, "binary")
        XCTAssertTrue(doc.html.contains("Binary file"))
    }

    func testTableMetaCountsDataRows() {
        let doc = MarkLook.renderFile(url: URL(fileURLWithPath: "/tmp/o.csv"), data: Data("id,total\n1,2\n3,4".utf8), config: Config())
        XCTAssertTrue(doc.html.contains("CSV · 2 rows · 2 columns · first row is the header"), doc.html)
        XCTAssertTrue(doc.html.contains("<th title=\"A\">id</th>"), doc.html)
    }
}

final class ReviewFixTests: XCTestCase {
    func testTrailingNewlineAddsNoEmptyLine() {
        let r = Highlighter.lines([Token(cls: nil, text: "a\nb\n")], limit: 100)
        XCTAssertEqual(r.count, 2)
    }

    func testTableCellsShowLogLevels() {
        let doc = MarkLook.renderFile(url: URL(fileURLWithPath: "/tmp/b.tsv"), data: Data("2026-11-30T15:14:42Z\tStep #3: ERROR deploy timed out".utf8), config: Config())
        XCTAssertTrue(doc.html.contains("<span class=\"tk-err\">ERROR</span>"), doc.html)
    }
}

final class SupportedTests: XCTestCase {
    func testEveryExtensionHasAContentType() {
        let missing = Supported.extensions.filter { UTType(filenameExtension: $0) == nil }
        XCTAssertEqual(missing, [])
    }

    func testSystemOwnedTypesAreOpenableInTheApp() {
        let ids = Set(Supported.contentTypes.map(\.identifier))
        for id in ["org.openxmlformats.spreadsheetml.sheet", "public.comma-separated-values-text", "public.plain-text", "public.mpeg-2-transport-stream"] {
            XCTAssertTrue(ids.contains(id), id)
        }
        XCTAssertFalse(ids.contains("public.avchd-mpeg-2-transport-stream"))
    }
}

final class FileNameAndEncodingTests: XCTestCase {
    private func ext(_ name: String, _ text: String? = nil) -> String {
        MarkLook.effectiveExtension(for: URL(fileURLWithPath: "/tmp/\(name)"), text: text)
    }

    func testRoleSuffixesAndWellKnownNames() {
        XCTAssertEqual(ext("docker-compose.yml.example"), "yml")
        XCTAssertEqual(ext("settings.json.local"), "json")
        XCTAssertEqual(ext("config.example"), "txt")
        XCTAssertEqual(ext(".env.production"), "env")
        XCTAssertEqual(ext("Makefile"), "make")
        XCTAssertEqual(ext("Dockerfile.dev"), "dockerfile")
        XCTAssertEqual(ext(".gitignore"), "conf")
        XCTAssertEqual(ext(".zshrc"), "sh")
        XCTAssertEqual(ext("app.test.ts"), "ts")
        XCTAssertEqual(ext("deploy", "#!/usr/bin/env bash\necho hi"), "sh")
        XCTAssertEqual(ext("tool", "#!/usr/bin/env python3\nprint(1)"), "py")
        XCTAssertEqual(ext("LICENSE", "MIT License"), "")
    }

    func testByteOrderMarksComeBeforeTheBinaryCheck() {
        var utf16 = Data([0xFF, 0xFE])
        utf16.append("hello\n".data(using: .utf16LittleEndian)!)
        XCTAssertEqual(MarkLook.decode(utf16), "hello\n")
        var utf32 = Data([0xFF, 0xFE, 0x00, 0x00])
        utf32.append("ok".data(using: .utf32LittleEndian)!)
        XCTAssertEqual(MarkLook.decode(utf32), "ok")
    }

    func testBinaryScreen() {
        XCTAssertNil(MarkLook.decode(Data([0xCF, 0xFA, 0xED, 0xFE, 0x07, 0x00])))
        XCTAssertNil(MarkLook.decode(Data(repeating: 0x01, count: 100)))
        XCTAssertNotNil(MarkLook.decode(Data("a\tb\u{1B}[31mred\u{1B}[0m\n".utf8)))
    }

    func testLegacyEncodingsAndCutUTF8() {
        let japanese = "日本語のテキストです。ログの一行目。"
        XCTAssertEqual(MarkLook.decode(japanese.data(using: .shiftJIS)!), japanese)
        let cut = Data("caf\u{e9}".utf8).dropLast()
        XCTAssertEqual(MarkLook.decode(cut), "caf")
    }

    func testDispatchForNamesAndTruncation() {
        func render(_ name: String, _ text: String, size: Int = 0) -> RenderedDocument {
            MarkLook.renderFile(url: URL(fileURLWithPath: "/tmp/\(name)"), data: Data(text.utf8), fileSize: size, config: Config())
        }
        XCTAssertEqual(render("Makefile", "all:\n\techo $(CC)").kind, "code")
        XCTAssertEqual(render("deploy", "#!/bin/sh\nexit 0").kind, "code")
        let compose = render("compose.yml.example", "services:\n  web:\n    image: nginx")
        XCTAssertTrue(compose.html.contains("<span class=\"tk-key\">services</span>"), compose.html)
        XCTAssertEqual(render("main.tf", "resource \"x\" \"y\" {}").kind, "code")
        XCTAssertEqual(render("LICENSE", "MIT License").kind, "log")
        let big = render("huge.log", "line\n", size: 50_000_000)
        XCTAssertTrue(big.html.contains("Showing the first 5 bytes of 50 MB."), big.html)
        XCTAssertEqual(MarkLook.renderFile(url: URL(fileURLWithPath: "/tmp/ls"), data: Data([0xCF, 0xFA, 0, 0]), config: Config()).kind, "binary")
    }
}
