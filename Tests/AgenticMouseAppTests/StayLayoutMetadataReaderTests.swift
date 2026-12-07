// Anonymous SQLite fixtures exercise bounded metadata reads, never the user's Stay data. — GPT-6.1 Sol
import Foundation
import SQLite3
import XCTest
@testable import AgenticMouseApp

final class StayLayoutMetadataReaderTests: XCTestCase {
    private func withDatabase(_ body: (URL, OpaquePointer) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("stay-fixture-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Stay.sqlite")
        var pointer: OpaquePointer?
        XCTAssertEqual(sqlite3_open(url.path, &pointer), SQLITE_OK)
        let database = try XCTUnwrap(pointer)
        defer { sqlite3_close(database) }
        let sql = """
        CREATE TABLE ZWORKSPACE(Z_PK INTEGER PRIMARY KEY, ZNAME TEXT);
        CREATE TABLE ZDISPLAY(Z_PK INTEGER PRIMARY KEY,ZWORKSPACE INTEGER,ZVENDORNUMBER TEXT,ZMODELNUMBER TEXT,ZSERIALNUMBER TEXT,ZDISPLAYBOUNDS TEXT,ZPRODUCTNAME TEXT);
        INSERT INTO ZWORKSPACE VALUES(1,'Fixture layout');
        INSERT INTO ZDISPLAY VALUES(1,1,'1552','1001','0','{{0, 0}, {1440, 900}}','Built-in Retina Display');
        """
        XCTAssertEqual(sqlite3_exec(database, sql, nil, nil, nil), SQLITE_OK)
        try body(url, database)
    }

    func testReadsOneCoherentNamedLayoutWithoutChangingTheDatabase() throws {
        try withDatabase { url, _ in
            let bytes = try Data(contentsOf: url)
            let profile = try StayLayoutMetadataReader(url: url).read(name: "Fixture layout")
            XCTAssertEqual(profile.row, 1)
            XCTAssertEqual(profile.displays.count, 1)
            XCTAssertEqual(profile.displays[0].bounds, CGRect(x: 0, y: 0, width: 1440, height: 900))
            XCTAssertEqual(try Data(contentsOf: url), bytes)
            XCTAssertThrowsError(try StayLayoutMetadataReader(url: url).read(name: "x' OR 1=1 --"))
        }
    }

    func testDuplicateNamesUnknownSchemaMalformedMetadataAndOversizedSetsRefuse() throws {
        for sql in [
            "INSERT INTO ZWORKSPACE VALUES(2,'Fixture layout')",
            "ALTER TABLE ZDISPLAY RENAME COLUMN ZMODELNUMBER TO UnknownField",
            "UPDATE ZDISPLAY SET ZDISPLAYBOUNDS='not a rectangle'",
            "UPDATE ZDISPLAY SET ZVENDORNUMBER='unknown'",
            (2...9).map { "INSERT INTO ZDISPLAY VALUES(\($0),1,'100','200','\($0)','{{0, 0}, {1440, 900}}','Fixture external')" }.joined(separator: ";")
        ] {
            try withDatabase { url, database in
                XCTAssertEqual(sqlite3_exec(database, sql, nil, nil, nil), SQLITE_OK)
                XCTAssertThrowsError(try StayLayoutMetadataReader(url: url).read(name: "Fixture layout"))
            }
        }
    }

    func testSymlinkedMetadataCannotSelectAnUnrelatedFile() throws {
        try withDatabase { url, _ in
            let link = url.deletingLastPathComponent().appendingPathComponent("link.sqlite")
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: url)
            XCTAssertThrowsError(try StayLayoutMetadataReader(url: link).read(name: "Fixture layout"))
        }
    }
}
