import Foundation
import XCTest
@testable import AgenticMouseApp

@MainActor
final class WandVSCodeHistoryTests: XCTestCase {
    private let now: Int64 = 1_798_741_664_031

    private func data(_ changes: [String: Any] = [:]) throws -> Data {
        var item: [String: Any] = [
            "command": "agentic_mouse_wand_history", "version": 1,
            "id": UUID().uuidString, "direction": "back", "sentAt": now,
            "viewportWidth": 969, "lineHeight": 27, "pid": 1234, "windowNumber": 987
        ]
        item.merge(changes, uniquingKeysWith: { _, v in v })
        return try JSONSerialization.data(withJSONObject: item, options: .sortedKeys)
    }

    func testExactWandPacketOnly() throws {
        let packet = try data()
        XCTAssertNotNil(WandVSCodeHistoryRequest.decode(packet))
        XCTAssertNil(WandVSCodeHistoryRequest.decode(packet + Data(repeating: 32, count: 257)))
        for change: [String: Any] in [
            ["command": "agentic_mouse_vscode_navigation"], ["source": "razer"],
            ["version": 2], ["version": true], ["direction": "next"],
            ["id": "bad"], ["id": "00000000-0000-0000-0000-000000000000"],
            ["pid": -1], ["windowNumber": 0], ["sentAt": 0],
            ["viewportWidth": 0], ["lineHeight": 161], ["windowNumber": false],
            ["direction": "terminal/toggle"], ["extra": true]
        ] {
            XCTAssertNil(WandVSCodeHistoryRequest.decode(try data(change)))
        }
    }

    func testOneURLPerQualifiedDragAndNoReplay() throws {
        var urls: [URL] = []
        var allowed = true, active = true, consumesTime = false, locked = false
        var pid: Int32 = 1234
        var window: UInt32? = 987
        var ms = now, uptime = 10.0
        let history = WandVSCodeHistory(wallTime: { ms }, uptime: { uptime }, frontWindow: {
            XCTAssertEqual($0, 1234)
            if consumesTime { ms += 251 }
            return window
        })
        let bridge = VSCodeCommandBridge(targetResolver: {
            .init(processIdentifier: pid, applicationURL: URL(fileURLWithPath: "/synthetic"), isActive: active)
        }, openURL: { url, _, _ in urls.append(url) }, inputAllowed: { !locked })
        func send(_ data: Data, received: TimeInterval = 9.999) throws {
            history.handle(try XCTUnwrap(WandVSCodeHistoryRequest.decode(data)), received: received,
                           allowed: { allowed }, bridge: bridge, completion: { _ in })
        }
        let back = try data(), forward = try data(["direction": "forward"])
        try send(back)
        try send(back)
        try send(forward)
        XCTAssertEqual(urls.map(\.path), ["/wand/cursor-history/back", "/wand/cursor-history/forward"])
        XCTAssertTrue(urls.allSatisfy { $0.host == VSCodeCommandBridge.extensionIdentifier &&
            $0.query?.hasSuffix("sentAt=1798741664031&viewportWidth=969&lineHeight=27") == true })
        try send(data(["sentAt": now - 251]))
        try send(data(["sentAt": now + 1]))
        try send(data(), received: 9.749)
        try send(data(), received: 11)
        allowed = false
        let blocked = try data()
        try send(blocked)
        allowed = true
        try send(blocked)
        locked = true; try send(data()); locked = false
        active = false; try send(data()); active = true
        pid += 1; try send(data()); pid -= 1
        window = nil; try send(data())
        window = 988; try send(data())
        window = 987; consumesTime = true; try send(data()); consumesTime = false
        ms = now + 251
        history.contextDidChange()
        uptime += 0.001
        try send(data(["sentAt": ms]), received: 10)
        XCTAssertEqual(urls.count, 2)
        try send(data(["sentAt": ms - 250]), received: uptime)
        XCTAssertEqual(urls.count, 3)
        bridge.perform(.cursorHistoryForward) { _ in }
        XCTAssertEqual(urls.last?.path, "/cursor-history/forward")
        XCTAssertNil(urls.last?.query)
    }
}
