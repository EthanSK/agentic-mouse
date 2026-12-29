import XCTest
@testable import ScimitarUI

final class WandHUDTimingTests: XCTestCase {
    func testOnlyAggregatesDelaysAndKeepsEarliestOutstandingChange() throws {
        var lines = [String]()
        var now = 5.0
        let monitor = WandHUDTiming(clock: { now }, write: { lines.append($0) })
        monitor.panelCount(2)
        monitor.command(received: now - 0.078)
        let start = monitor.startWheel()
        monitor.changed()
        now += 0.008
        monitor.wheel(since: start, ivy: true, smooth: false)
        now += 0.021
        monitor.changed()
        now += 0.008
        monitor.outlined()
        monitor.outlined() // The second display cannot count a second stall.
        XCTAssertTrue(lines.isEmpty)
        monitor.hide()
        let summary = try XCTUnwrap(lines.first)
        XCTAssertTrue(summary.contains("panels=2 ivy=true smooth=false"))
        XCTAssertTrue(summary.contains("queueAndDecodeMaxMs=78 queuedOver25=1"))
        XCTAssertTrue(summary.contains("changes=2 outlines=2 focusWaitMaxMs=37 focusOver25=1"))
        XCTAssertTrue(summary.contains("wheels=1 wheelPrepMaxMs=8"))
        monitor.hide()
        XCTAssertEqual(lines.count, 1)
        now += 10
        monitor.command(received: now)
        monitor.hide()
        XCTAssertEqual(lines.count, 2)
        XCTAssertTrue(lines[1].contains("panels=0 ivy=false smooth=false"))
        XCTAssertTrue(lines[1].contains("changes=0 outlines=0 focusWaitMaxMs=0"))
    }
}
