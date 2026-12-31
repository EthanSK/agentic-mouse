import XCTest
@testable import AgenticMouseApp

final class WandGestureDispatchTests: XCTestCase {
    @MainActor
    func testWandGestureOneForwardCycleOnlyOnActiveTarget() {
        var active = true, trusted = true, allowed = true, calls = 0
        let executor = CodexModeActionExecutor(targetProcessResolver: { 7 },
            targetProcessIsActive: { _ in active }, accessibilityTrusted: { trusted }, inputAllowed: { allowed },
            requestNativeCommand: { command in
                XCTAssertEqual(command, .cycleSpeed)
                calls += 1
                return calls == 1
            })
        XCTAssertFalse(executor.sendGestureCycle(8))
        XCTAssertTrue(executor.sendGestureCycle(7))
        XCTAssertFalse(executor.sendGestureCycle(7))
        active = false
        XCTAssertFalse(executor.sendGestureCycle(7))
        active = true; trusted = false
        XCTAssertFalse(executor.sendGestureCycle(7))
        trusted = true; allowed = false
        XCTAssertFalse(executor.sendGestureCycle(7))
        XCTAssertEqual(calls, 2)
    }
}
