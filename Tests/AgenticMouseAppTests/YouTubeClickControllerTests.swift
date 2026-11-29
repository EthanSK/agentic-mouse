// Exercises exact-double playback and ordinary multi-click seeks without live input or media. — GPT-6.1 Sol
@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class YouTubeClickControllerTests: XCTestCase {
    @MainActor private final class Harness {
        let clock = ManualClock()
        let scheduler = ManualTickScheduler()
        var allowed = true
        var accepted = true
        var actions: [YouTubeClickController.Action] = []
        lazy var controller = YouTubeClickController(interval: 0.3, clock: clock, scheduler: scheduler,
            inputAllowed: { [unowned self] _ in allowed },
            notify: { [unowned self] in actions.append($0); return accepted })

        func press(_ source: MouseSource, at time: Double, group: Bool = true) {
            clock.set(time)
            controller.press(source: source, time: time, canGroupClicks: group)
        }
        func release(_ source: MouseSource, at time: Double, short: Bool = true, wheel: Bool = false) {
            clock.set(time)
            controller.release(source: source, time: time, isShortClick: short, didObserveWheelInput: wheel)
        }
        func click(_ source: MouseSource, at time: Double) {
            press(source, at: time)
            release(source, at: time + 0.04)
        }
        func tick(at time: Double) {
            clock.set(time)
            scheduler.fire()
        }
    }

    func testSingleRewindsOnlyAfterQuickClickWindowForBothMice() {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.click(source, at: 1)
            h.tick(at: 1.339)
            XCTAssertTrue(h.actions.isEmpty)
            h.tick(at: 1.341)
            XCTAssertEqual(h.actions, [.rewind])
            XCTAssertFalse(h.scheduler.isRunning)
        }
    }

    func testExactlyTwoClicksToggleOnceWithoutAnySeekForBothMice() {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.click(source, at: 1)
            h.click(source, at: 1.15)
            h.tick(at: 1.489)
            XCTAssertTrue(h.actions.isEmpty, "A third click must still be able to prevent the toggle")
            h.tick(at: 1.491)
            h.tick(at: 2)
            XCTAssertEqual(h.actions, [.togglePlayback])
            XCTAssertFalse(h.scheduler.isRunning)
        }
    }

    func testTripleQuadAndLongerRunsSeekOncePerClickAndNeverToggle() {
        for source in [MouseSource.corsair, .razer] {
            for count in [3, 4, 9] {
                let h = Harness()
                for index in 0..<count { h.click(source, at: 1 + Double(index) * 0.1) }
                XCTAssertEqual(h.actions, Array(repeating: .rewind, count: count))
                h.tick(at: 3)
                XCTAssertEqual(h.actions, Array(repeating: .rewind, count: count))
                XCTAssertFalse(h.scheduler.isRunning)
            }
        }
    }

    func testSeparateDoublesEachToggleAndDoNotBecomeAQuad() {
        let h = Harness()
        for start in [1.0, 2.0] {
            h.click(.corsair, at: start)
            h.click(.corsair, at: start + 0.1)
            h.tick(at: start + 0.45)
        }
        XCTAssertEqual(h.actions, [.togglePlayback, .togglePlayback])
    }

    func testSlowClicksRemainSinglesEvenWhenTimerHasNotRun() {
        let h = Harness()
        h.click(.corsair, at: 1)
        h.click(.corsair, at: 1.341)
        XCTAssertEqual(h.actions, [.rewind])
        h.tick(at: 1.7)
        XCTAssertEqual(h.actions, [.rewind, .rewind])
    }

    func testSecondOrThirdPressProtectsSequenceWhileReleaseIsPending() {
        for pendingCount in [1, 2] {
            let h = Harness()
            for index in 0..<pendingCount { h.click(.corsair, at: 1 + Double(index) * 0.1) }
            h.press(.corsair, at: 1.3)
            h.tick(at: 1.5)
            XCTAssertTrue(h.actions.isEmpty)
            h.release(.corsair, at: 1.55)
            h.tick(at: 1.86)
            XCTAssertEqual(h.actions, pendingCount == 1 ? [.togglePlayback] : [.rewind, .rewind, .rewind])
        }
    }

    func testLongHoldCancelsPendingClicksAndDoesNotArmOldLongShortToggle() {
        let h = Harness()
        h.click(.corsair, at: 1)
        h.press(.corsair, at: 1.1)
        h.release(.corsair, at: 1.5, short: false)
        h.click(.corsair, at: 1.6)
        h.tick(at: 2)
        XCTAssertEqual(h.actions, [.rewind])
    }

    func testWheelFilteredClickAndCancellationDiscardPendingSingleOrDouble() {
        for count in [1, 2] {
            for boundary in 0..<5 {
                let h = Harness()
                for index in 0..<count { h.click(.corsair, at: 1 + Double(index) * 0.1) }
                switch boundary {
                case 0: h.controller.cancel(source: .corsair)
                case 1: h.controller.cancelAll()
                case 2: h.allowed = false
                case 3:
                    h.press(.corsair, at: 1.2)
                    h.release(.corsair, at: 1.25, wheel: true)
                default:
                    h.press(.corsair, at: 1.2)
                    h.release(.corsair, at: 1.25, short: false)
                }
                h.tick(at: 2)
                XCTAssertTrue(h.actions.isEmpty)
                XCTAssertFalse(h.scheduler.isRunning)
            }
        }
    }

    func testEachMouseOwnsIndependentSequenceAndCancellation() {
        let h = Harness()
        h.click(.corsair, at: 1)
        h.click(.razer, at: 1.1)
        h.click(.razer, at: 1.2)
        h.controller.cancel(source: .corsair)
        h.tick(at: 2)
        XCTAssertEqual(h.actions, [.togglePlayback])
    }

    func testUnusedVolumeModifierPreservesSingleRewindButCannotCompleteDouble() {
        for modifierAtPress in [false, true] {
            let h = Harness()
            h.click(.corsair, at: 1)
            h.press(.corsair, at: 1.1, group: !modifierAtPress)
            if !modifierAtPress { h.controller.inhibitClickSequence(source: .corsair) }
            h.release(.corsair, at: 1.15)
            h.tick(at: 2)
            XCTAssertEqual(h.actions, [.rewind])
        }
    }

    func testDuplicatePressInvalidTimeAndRejectedDispatchDoNotRepeat() {
        let h = Harness()
        h.press(.corsair, at: 1)
        h.press(.corsair, at: 1.2)
        h.release(.corsair, at: 1.4, short: false)
        h.press(.corsair, at: 2)
        h.release(.corsair, at: 1.9)
        h.press(.corsair, at: 3)
        h.release(.corsair, at: .infinity)
        h.tick(at: 4)
        XCTAssertTrue(h.actions.isEmpty)
        h.accepted = false
        h.click(.corsair, at: 5)
        h.click(.corsair, at: 5.1)
        h.tick(at: 6)
        h.tick(at: 7)
        XCTAssertEqual(h.actions, [.togglePlayback], "Never retry an uncertain toggle")
    }
}
