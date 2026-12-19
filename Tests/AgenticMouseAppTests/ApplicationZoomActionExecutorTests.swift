import CoreGraphics
@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class ApplicationZoomActionExecutorTests: XCTestCase {
    func testPullingZoomWheelInOnBothMiceMagnifiesUntilUtilityElevenIsReleased() throws {
        for source in [MouseSource.corsair, .razer] {
            let cell = try XCTUnwrap(PhysicalCell.fromPrintedSide(11, source: source))
            let zoom = try XCTUnwrap(WheelChordControl.utilityControl(for: cell, source: source))
            XCTAssertEqual(zoom, .zoom)
            let state = WheelChordStateMachine()
            state.setActive(zoom, for: source)
            var keys: [CGKeyCode] = []
            let executor = ApplicationZoomActionExecutor { code, _, isDown in
                if isDown { keys.append(code) }
                return true
            }
            // Exercise the signed wheel events and the actual shortcut resolver, including a quick reversal.
            for delta: Int64 in [1, -1, 1] {
                guard case .consume(let step) = state.route(verticalDelta: delta, isContinuous: false) else {
                    return XCTFail("Each held turn should act on \(source)")
                }
                XCTAssertEqual(step.source, source)
                let action = try XCTUnwrap(step.control.utilityAction(for: step.direction))
                try executor.perform(action).get()
            }
            XCTAssertEqual(keys, [24, 27, 24], "Command-plus, Command-minus, Command-plus on \(source)")
            _ = state.release(zoom, for: source)
            for delta: Int64 in [-1, 1] {
                XCTAssertEqual(state.route(verticalDelta: delta, isContinuous: false), .passThrough)
            }
        }
    }

    func testZoomInPostsOneCommandShiftEqualsDownUpCycle() {
        var events: [(CGKeyCode, CGEventFlags, Bool)] = []
        let executor = ApplicationZoomActionExecutor { keyCode, flags, isDown in
            events.append((keyCode, flags, isDown))
            return true
        }

        guard case .success = executor.perform(.zoomIn) else {
            return XCTFail("zoom-in dispatch should succeed")
        }
        XCTAssertEqual(events.map(\.0), [24, 24])
        XCTAssertEqual(events.map(\.1), [[.maskCommand, .maskShift], [.maskCommand, .maskShift]])
        XCTAssertEqual(events.map(\.2), [true, false])
    }

    func testZoomOutPostsOneCommandMinusDownUpCycle() {
        var events: [(CGKeyCode, CGEventFlags, Bool)] = []
        let executor = ApplicationZoomActionExecutor { keyCode, flags, isDown in
            events.append((keyCode, flags, isDown))
            return true
        }

        guard case .success = executor.perform(.zoomOut) else {
            return XCTFail("zoom-out dispatch should succeed")
        }
        XCTAssertEqual(events.map(\.0), [27, 27])
        XCTAssertEqual(events.map(\.1), [[.maskCommand], [.maskCommand]])
        XCTAssertEqual(events.map(\.2), [true, false])
    }

    func testFailureIsReportedWithoutPretendingZoomChanged() {
        let executor = ApplicationZoomActionExecutor { _, _, _ in false }

        guard case .failure(.eventCreationFailed) = executor.perform(.zoomIn) else {
            return XCTFail("failed event creation should be reported")
        }
    }

    func testMissingAccessibilityFailsBeforePosting() {
        var posted = false
        let executor = ApplicationZoomActionExecutor(
            postEvent: { _, _, _ in posted = true; return true },
            accessibilityTrusted: { false }
        )
        guard case .failure(.accessibilityPermissionMissing) = executor.perform(.zoomIn) else {
            return XCTFail("missing Accessibility must fail closed")
        }
        XCTAssertFalse(posted)
    }
}
