import ApplicationServices
@testable import AgenticMouseApp
import XCTest

final class CodexPinNavigationTests: XCTestCase {
    typealias Row = CodexPinNavigation.Row
    private let current = Row(button: AXUIElementCreateApplication(101), title: "Current", selected: true)
    private let below = Row(button: AXUIElementCreateApplication(102), title: "Below", selected: false)
    private let other = Row(button: AXUIElementCreateApplication(103), title: "Other", selected: false)

    func testBothDirectionsKeepTheOriginalNeighbourAfterReordering() throws {
        let (source, destination) = try XCTUnwrap(CodexPinNavigation.pair(in: [other, current, below]))
        for wasPinned in [true, false] {
            let nav = CodexPinNavigation(window: AXUIElementCreateSystemWide(), source: source,
                                         destination: destination, wasPinned: wasPinned)
            XCTAssertEqual(destination.button, below.button)
            let moved = Row(button: AXUIElementCreateApplication(104), title: current.title, selected: true)
            let reordered = wasPinned ? [other, below, moved] : [moved, other, below]
            XCTAssertTrue(nav.matches(reordered, pinned: !wasPinned))
            XCTAssertFalse(nav.matches(reordered, pinned: wasPinned))
            XCTAssertFalse(nav.matches([moved, other], pinned: !wasPinned))
            let replacement = Row(button: other.button, title: below.title, selected: false)
            XCTAssertFalse(nav.matches([moved, replacement], pinned: !wasPinned))
            let switched = Row(button: other.button, title: other.title, selected: true)
            XCTAssertFalse(nav.matches([switched, below], pinned: !wasPinned))
            XCTAssertFalse(nav.matches([moved, switched, below], pinned: !wasPinned))
        }
    }

    func testNoWrapOrGuessWhenThereIsNoUniqueSelection() {
        XCTAssertNil(CodexPinNavigation.pair(in: []))
        XCTAssertNil(CodexPinNavigation.pair(in: [below, current]))
        XCTAssertNil(CodexPinNavigation.pair(in: [other, below]))
        XCTAssertNil(CodexPinNavigation.pair(in: [current, current, below]))
        let duplicate = Row(button: other.button, title: current.title, selected: false)
        XCTAssertNil(CodexPinNavigation.pair(in: [current, below, duplicate]))
    }
}
