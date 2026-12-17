import UniformTypeIdentifiers
import XCTest
@testable import MarkLookCore

final class ParquetTests: XCTestCase {
    private func fixture(_ name: String) throws -> URL {
        try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "parquet", subdirectory: "Fixtures"))
    }

    func testPreviewReadsOnlyFileColumnsAndBoundsOutput() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let partition = root.appendingPathComponent("date=2024-06-01")
        try FileManager.default.createDirectory(at: partition, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = partition.appendingPathComponent("user's data.PARQUET")
        try FileManager.default.copyItem(at: fixture("sample"), to: url)
        let (data, size) = try MarkLook.read(url)
        XCTAssertTrue(data.isEmpty)
        XCTAssertGreaterThan(size, 0)
        let doc = MarkLook.renderFile(url: url, data: data, fileSize: size, config: Config())
        XCTAssertEqual(doc.kind, "table")
        XCTAssertTrue(doc.html.contains("Parquet · \(1002.formatted()) rows · 4 columns · zoned timestamps in UTC · first \(1000.formatted()) rows"))
        XCTAssertEqual(doc.html.components(separatedBy: "<tr><td").count - 1, 1000)
        XCTAssertTrue(doc.html.contains("long values shortened"))
        XCTAssertTrue(doc.html.contains(String(repeating: "x", count: 512) + "…"))
        XCTAssertTrue(doc.html.contains("note&lt;&gt;"))
        XCTAssertTrue(doc.html.contains("&lt;script&gt;&amp;"))
        XCTAssertTrue(doc.html.contains(">NULL</td>"))
        XCTAssertTrue(doc.html.contains("2024-06-01 14:11:12"))
        XCTAssertTrue(doc.html.contains(">9.25</td>"))
    }

    func testEmptyTableKeepsSchema() throws {
        let html = Parquet.preview(try fixture("empty"))
        XCTAssertTrue(html.contains("Parquet · 0 rows · 1 column"))
        XCTAssertTrue(html.contains(">id</th>"))
        XCTAssertFalse(html.contains("<td"))
    }

    func testCorruptFileShowsReadableError() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".parquet")
        try Data("PAR1".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertTrue(Parquet.preview(url).contains("could not read this Parquet file"))
    }

    func testRegisteredType() throws {
        let type = try XCTUnwrap(UTType(filenameExtension: "parquet"))
        XCTAssertTrue(Supported.contentTypes.contains(type))
    }
}
