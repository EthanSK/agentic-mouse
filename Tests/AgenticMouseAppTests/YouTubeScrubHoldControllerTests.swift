@testable import AgenticMouseApp
import ScimitarKit
import CoreGraphics
import XCTest

@MainActor
final class YouTubeScrubHoldControllerTests: XCTestCase {
    @MainActor private final class Harness {
        let clock = ManualClock()
        let scheduler = ManualTickScheduler()
        let renewal = ManualTickScheduler()
        var allowed = true
        var events: [Notification.Name] = []
        var overrides: [Double] = []
        lazy var speed = ChromeYouTubeSpeedHoldController(
            scheduler: renewal,
            clock: clock,
            notify: { [unowned self] name, _, rate in
                events.append(name)
                if let rate { overrides.append(rate) }
                return true
            },
            inputAllowed: { [unowned self] in allowed }
        )
        lazy var hold = YouTubeScrubHoldController(
            clock: clock,
            scheduler: scheduler,
            inputAllowed: { [unowned self] in allowed },
            beginSpeed: { [unowned self] in _ = speed.beginMomentaryHold(source: $0) },
            endSpeed: { [unowned self] in speed.cancel(source: $0) }
        )

        func press(_ source: MouseSource = .corsair, volume: Bool = false) {
            hold.press(source: source, volumeModifierActive: volume)
        }

        func advance(_ duration: Double) {
            clock.advance(by: duration)
            scheduler.fire()
        }

        lazy var wheel: ScrollWheelChordMonitor = {
            let monitor = ScrollWheelChordMonitor(
                inputAllowed: { [unowned self] in allowed },
                log: Log(category: "youtube-scroll-speed-test", sink: RecordingLogSink())
            )
            monitor.onYouTubeScrubWheelInput = { [unowned self] in hold.inhibitSpeed(source: $0) }
            monitor.onStep = { [unowned self] step, _ in
                steps.append(step)
                eventsAtSeek.append(events)
                return true
            }
            return monitor
        }()
        var steps: [WheelChordStateMachine.Step] = []
        var eventsAtSeek: [[Notification.Name]] = []

        func scroll(_ delta: Int64 = 1, phase: Int64 = 0) throws {
            let event = try XCTUnwrap(CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: Int32(delta), wheel2: 0, wheel3: 0))
            event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: delta)
            event.setIntegerValueField(.scrollWheelEventIsContinuous, value: phase == 0 ? 0 : 1)
            event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
            _ = wheel.handle(type: .scrollWheel, event: event)
        }
    }

    func testShortClickKeepsRewindWithoutAnySpeedCommand() {
        let h = Harness()
        h.press()
        h.advance(0.349)
        XCTAssertTrue(h.hold.release(source: .corsair))
        XCTAssertTrue(h.events.isEmpty)
        XCTAssertFalse(h.scheduler.isRunning)
    }

    func testLongHoldRenewsAndRestoresExactPriorRateWithoutClick() {
        let h = Harness()
        h.press()
        h.advance(0.35)
        h.renewal.fire()
        XCTAssertFalse(h.hold.release(source: .corsair))
        XCTAssertEqual(h.events, [
            ChromeYouTubeSpeedHoldController.beginNotification,
            ChromeYouTubeSpeedHoldController.renewNotification,
            ChromeYouTubeSpeedHoldController.endNotification,
        ])
        XCTAssertTrue(h.overrides.isEmpty)
        XCTAssertFalse(h.renewal.isRunning)
    }

    func testReleaseAfterThresholdSuppressesClickEvenBeforeDelayedTimerRuns() {
        let h = Harness()
        h.press()
        h.clock.advance(by: 0.5)
        XCTAssertFalse(h.hold.release(source: .corsair))
        h.scheduler.fire()
        XCTAssertTrue(h.events.isEmpty)
    }

    func testDuplicatePressDoesNotRestartThreshold() {
        let h = Harness()
        h.press()
        h.advance(0.3)
        h.press()
        h.advance(0.06)
        XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
        XCTAssertFalse(h.hold.release(source: .corsair))
    }

    func testScrollBeforeThresholdPreventsSpeedUntilFreshHoldOnBothMice() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
            h.advance(0.1)
            try h.scroll()
            h.advance(2)
            h.renewal.fire()
            XCTAssertTrue(h.events.isEmpty)
            XCTAssertEqual(h.steps.map(\.source), [source])
            XCTAssertTrue(h.wheel.didObserveWheelInput(.youtubeScrub, for: source))
            _ = h.hold.release(source: source)
            h.wheel.clear(source: source)
            h.press(source)
            h.advance(0.4)
            XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
            _ = h.hold.release(source: source)
        }
    }

    func testFirstScrollEndsBoostBeforeSeekingAndNeverRearmsOnBothMice() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
            h.advance(0.4)
            try h.scroll(-1)
            try h.scroll(1)
            let expected = [ChromeYouTubeSpeedHoldController.beginNotification,
                            ChromeYouTubeSpeedHoldController.endNotification]
            XCTAssertEqual(h.eventsAtSeek, [expected, expected])
            XCTAssertEqual(h.steps.map(\.direction), [.down, .up])
            h.advance(2)
            h.renewal.fire()
            XCTAssertEqual(h.events, expected)
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertEqual(h.events, expected)
            XCTAssertTrue(h.overrides.isEmpty, "Restore the exact original rate, not a forced 1×")
        }
    }

    func testPhasedAndAmbiguousScrollingAlsoInhibitSpeedWithoutSeeking() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
            try h.scroll(1, phase: 1)
            h.advance(1)
            XCTAssertTrue(h.events.isEmpty)
            XCTAssertTrue(h.steps.isEmpty)
        }
        let h = Harness()
        for source in [MouseSource.corsair, .razer] {
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
        }
        h.advance(0.4)
        try h.scroll()
        h.advance(1)
        h.renewal.fire()
        XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification,
                                  ChromeYouTubeSpeedHoldController.endNotification])
        XCTAssertTrue(h.steps.isEmpty)
    }

    func testDeniedAndZeroWheelEventsDoNotInhibitAHeldSpeedLease() throws {
        let h = Harness()
        h.wheel.setActive(.youtubeScrub, for: .corsair)
        h.press()
        h.advance(0.4)
        try h.scroll(0)
        h.allowed = false
        try h.scroll()
        h.allowed = true
        XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
        XCTAssertTrue(h.steps.isEmpty)
        _ = h.hold.release(source: .corsair)
    }

    func testWandKeepsItsIndependentHoldBehavior() throws {
        let h = Harness()
        h.wheel.setActive(.youtubeScrub, for: .wand)
        h.press(.wand)
        h.advance(0.4)
        try h.scroll()
        XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
        _ = h.hold.release(source: .wand)
    }

    func testVolumeModifierStillEndsSpeedAndDoesNotRearm() {
        let h = Harness()
        h.press()
        h.advance(0.4)
        h.hold.inhibitSpeed(source: .corsair)
        h.advance(2)
        XCTAssertFalse(h.hold.release(source: .corsair))
        XCTAssertEqual(h.events, [
            ChromeYouTubeSpeedHoldController.beginNotification,
            ChromeYouTubeSpeedHoldController.endNotification,
        ])
    }

    func testVolumeModifierBeforeScrubPreventsBoost() {
        let h = Harness()
        h.press(volume: true)
        h.advance(1)
        XCTAssertFalse(h.hold.release(source: .corsair))
        XCTAssertTrue(h.events.isEmpty)
    }

    func testTwoMiceShareLeaseAndLastReleaseRestores() {
        let h = Harness()
        h.press()
        h.press(.razer)
        h.advance(0.4)
        XCTAssertFalse(h.hold.release(source: .corsair))
        XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
        XCTAssertFalse(h.hold.release(source: .razer))
        XCTAssertEqual(h.events.last, ChromeYouTubeSpeedHoldController.endNotification)
    }

    func testRepeatedDefaultHoldsNeverBecomeSticky() {
        let h = Harness()
        for _ in 0..<3 {
            h.press()
            h.advance(0.4)
            XCTAssertFalse(h.hold.release(source: .corsair))
            h.advance(0.03)
        }
        XCTAssertEqual(h.events.count, 6)
        XCTAssertFalse(h.speed.isStickyLocked)
        XCTAssertTrue(h.overrides.isEmpty)
    }

    func testTeardownCancelsPendingAndActiveHoldsWithoutClick() {
        let h = Harness()
        h.press()
        h.hold.cancel(source: .corsair)
        h.advance(1)
        XCTAssertTrue(h.events.isEmpty)
        XCTAssertFalse(h.hold.release(source: .corsair))
        h.press()
        h.advance(0.4)
        h.hold.cancel(source: .corsair)
        XCTAssertFalse(h.hold.release(source: .corsair))
        XCTAssertEqual(h.events.last, ChromeYouTubeSpeedHoldController.endNotification)
    }

    func testLockBeforeThresholdDoesNotStartSpeed() {
        let h = Harness()
        h.press()
        h.allowed = false
        h.advance(1)
        XCTAssertTrue(h.events.isEmpty)
        XCTAssertFalse(h.hold.release(source: .corsair))
    }
    func testDelayedReleaseUsesIngressDurationForAShortClick() {
        let h = Harness()
        h.hold.press(source: .razer, volumeModifierActive: false, inputTime: 0)
        h.clock.advance(by: 2)
        XCTAssertTrue(h.hold.release(source: .razer, inputTime: 0.2))
        XCTAssertTrue(h.events.isEmpty)
    }

    func testBoostedHoldCannotRewindEvenIfInputTimesDisagree() {
        let h = Harness()
        h.hold.press(source: .corsair, volumeModifierActive: false, inputTime: 10)
        h.advance(0.4)
        XCTAssertFalse(h.hold.release(source: .corsair, inputTime: 10.1))
        XCTAssertEqual(h.events.last, ChromeYouTubeSpeedHoldController.endNotification)
    }

    func testInhibitedBoostCannotBecomeARewind() {
        let h = Harness()
        h.hold.press(source: .corsair, volumeModifierActive: false, inputTime: 10)
        h.advance(0.4)
        h.hold.inhibitSpeed(source: .corsair)
        XCTAssertFalse(h.hold.release(source: .corsair, inputTime: 10.1))
        XCTAssertEqual(h.events.count, 2)
    }

    func testDuplicatePressKeepsOriginalIngressTime() {
        let h = Harness()
        h.hold.press(source: .razer, volumeModifierActive: false, inputTime: 10)
        h.hold.press(source: .razer, volumeModifierActive: false, inputTime: 10.4)
        XCTAssertFalse(h.hold.release(source: .razer, inputTime: 10.5))
        XCTAssertTrue(h.events.isEmpty)
    }

}
