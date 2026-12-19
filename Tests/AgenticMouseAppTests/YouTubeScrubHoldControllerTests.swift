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
        var acceptsSpeed = true
        var locks: [MouseSource] = []
        var events: [Notification.Name] = []
        var overrides: [Double] = []
        lazy var speed = ChromeYouTubeSpeedHoldController(
            scheduler: renewal,
            clock: clock,
            notify: { [unowned self] name, _, rate in
                events.append(name)
                if let rate { overrides.append(rate) }
                return acceptsSpeed
            },
            inputAllowed: { [unowned self] in allowed }
        )
        lazy var hold = YouTubeScrubHoldController(
            clock: clock,
            scheduler: scheduler,
            inputAllowed: { [unowned self] in allowed },
            beginSpeed: { [unowned self] in speed.beginMomentaryHold(source: $0) },
            endSpeed: { [unowned self] in speed.cancel(source: $0) },
            onLock: { [unowned self] in locks.append($0) }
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
            monitor.onYouTubeScrubWheelInput = { [unowned self] source, isSeek in
                hold.inhibitSpeed(source: source, resumingAfterSeek: isSeek)
            }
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

    func testEarlySeekRestartsTheHoldThresholdOnBothMice() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
            h.advance(0.1)
            try h.scroll()
            h.advance(0.34)
            XCTAssertTrue(h.events.isEmpty)
            XCTAssertEqual(h.steps.map(\.source), [source])
            XCTAssertTrue(h.wheel.didObserveWheelInput(.youtubeScrub, for: source))
            h.advance(0.02)
            XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertFalse(h.renewal.isRunning)
        }
    }

    func testSeekRestoresBeforeEachBurstAndResumesOnlyAfterTheLastTurnOnBothMice() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
            h.advance(0.4)
            try h.scroll(-1)
            h.advance(0.15)
            try h.scroll(1)
            let expected = [ChromeYouTubeSpeedHoldController.beginNotification,
                            ChromeYouTubeSpeedHoldController.endNotification]
            XCTAssertEqual(h.eventsAtSeek, [expected, expected])
            XCTAssertEqual(h.steps.map(\.direction), [.down, .up])
            h.advance(0.34)
            h.renewal.fire()
            XCTAssertEqual(h.events, expected)
            h.advance(0.02)
            XCTAssertEqual(h.events, expected + [ChromeYouTubeSpeedHoldController.beginNotification])
            XCTAssertFalse(h.scheduler.isRunning)
            XCTAssertTrue(h.renewal.isRunning)
            try h.scroll(-1)
            XCTAssertEqual(h.eventsAtSeek.last, expected + expected)
            h.advance(0.36)
            h.advance(2)
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertEqual(h.events, expected + expected + expected)
            XCTAssertFalse(h.renewal.isRunning)
            XCTAssertTrue(h.locks.isEmpty)
            XCTAssertTrue(h.overrides.isEmpty, "Restore the exact original rate, not a forced 1×")
        }
    }

    func testSameDirectionWheelBurstsRestartTheQuietInterval() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
            for _ in 0..<5 {
                try h.scroll()
                h.advance(0.30)
                XCTAssertTrue(h.events.isEmpty)
            }
            h.advance(0.06)
            XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertFalse(h.renewal.isRunning)
        }
    }

    func testSeekReleaseCancellationAndConflictingActionsCannotRestartSpeed() throws {
        for source in [MouseSource.corsair, .razer] {
            for interruption in 0..<6 {
                let h = Harness()
                h.wheel.setActive(.youtubeScrub, for: source)
                h.press(source)
                h.advance(0.4)
                try h.scroll()
                h.advance(0.25)
                switch interruption {
                case 0: XCTAssertFalse(h.hold.release(source: source))
                case 1: h.hold.cancel(source: source)
                case 2: h.allowed = false
                case 3:
                    h.hold.inhibitSpeed(source: source)
                    try h.scroll(-1)
                case 4: try h.scroll(1, phase: 1)
                default:
                    XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .togglePlayback)
                    try h.scroll(-1)
                }
                h.advance(1)
                XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification,
                                          ChromeYouTubeSpeedHoldController.endNotification])
                XCTAssertFalse(h.scheduler.isRunning)
                XCTAssertFalse(h.renewal.isRunning)
            }
        }
    }

    func testLockAfterResumingNeedsANewWheelClickAndZeroDeltaDoesNothing() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.wheel.setActive(.youtubeScrub, for: source)
            h.press(source)
            h.advance(0.4)
            XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
            try h.scroll()
            h.advance(0.2)
            try h.scroll(0)
            h.advance(0.16)
            XCTAssertTrue(h.renewal.isRunning)
            try h.scroll(0)
            XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertEqual(h.locks, [source])
            XCTAssertTrue(h.renewal.isRunning)
            h.hold.cancel(source: source)
            XCTAssertEqual(h.events.count, 4)
        }
    }

    func testFailedResumeDoesNotRetryOrCreateALock() throws {
        let h = Harness()
        h.wheel.setActive(.youtubeScrub, for: .razer)
        h.press(.razer)
        h.advance(0.4)
        try h.scroll()
        h.acceptsSpeed = false
        h.advance(0.36)
        h.acceptsSpeed = true
        try h.scroll(-1)
        h.advance(1)
        XCTAssertFalse(h.hold.release(source: .razer))
        XCTAssertEqual(h.events.count, 3)
        XCTAssertFalse(h.scheduler.isRunning)
        XCTAssertFalse(h.renewal.isRunning)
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

    func testQuickChordPlaysButClickAfterSpeedLocksEvenOnQuickFollowup() {
        for source in [MouseSource.corsair, .razer] {
            for boosted in [true, false] {
                let h = Harness()
                var actions: [YouTubeClickController.Action] = []
                let click = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { actions.append($0); return true }
                click.press(source: source, time: 0)
                h.press(source)
                h.advance(0.4)
                click.release(source: source, time: h.clock.now, isShortClick: h.hold.release(source: source),
                              didObserveWheelInput: false)
                XCTAssertEqual(click.press(source: source, time: h.clock.now), true)
                h.press(source)
                h.advance(boosted ? 0.45 : 0.02)
                XCTAssertTrue(click.wheelClick(source: source, time: h.clock.now, speed: h.hold))
                if boosted {
                    XCTAssertTrue(click.wheelClick(source: source, time: h.clock.now, speed: h.hold))
                }
                h.advance(10)
                click.release(source: source, time: h.clock.now, isShortClick: h.hold.release(source: source),
                              didObserveWheelInput: false)
                XCTAssertEqual(actions, boosted ? [] : [.togglePlayback])
                XCTAssertEqual(h.locks, boosted ? [source] : [])
                XCTAssertEqual(h.renewal.isRunning, boosted)
                XCTAssertEqual(click.press(source: source, time: h.clock.now), false, "A used chord cannot arm volume")
                XCTAssertEqual(h.events.count, boosted ? 3 : 2, "Locking must reuse the original request")
            }
        }
    }

    func testClickAfterDispatchWhileHUDIsBusyStillLocks() {
        let clock = ManualClock()
        let scheduler = ManualTickScheduler()
        var locked = false
        let speed = YouTubeScrubHoldController(clock: clock, scheduler: scheduler, inputAllowed: { true },
            beginSpeed: { _ in clock.advance(by: 0.2); return true }, endSpeed: { _ in },
            onLock: { _ in locked = true })
        speed.press(source: .razer, volumeModifierActive: false)
        clock.advance(by: 0.4)
        scheduler.fire()
        XCTAssertEqual(speed.wheelClick(source: .razer, inputTime: 0.5), .lock)
        XCTAssertFalse(speed.release(source: .razer))
        XCTAssertTrue(locked)
    }

    func testQueuedEarlyClickUsesArrivalTimeEvenWhenProcessedAfterBoost() {
        let h = Harness()
        h.press()
        h.advance(0.6)
        XCTAssertEqual(h.hold.wheelClick(source: .corsair, inputTime: 0.42), .togglePlayback)
        h.advance(3)
        XCTAssertFalse(h.hold.release(source: .corsair))
        XCTAssertTrue(h.locks.isEmpty)
        XCTAssertFalse(h.renewal.isRunning)
        XCTAssertEqual(h.events.count, 2)
    }

    func testUnstartedOrRejectedBoostCannotLockFromElapsedTimeAlone() {
        for rejected in [true, false] {
            let h = Harness()
            h.acceptsSpeed = false
            h.press()
            h.clock.advance(by: 5)
            if rejected { h.scheduler.fire() }
            XCTAssertEqual(h.hold.wheelClick(source: .corsair, inputTime: h.clock.now), .togglePlayback)
            h.advance(3)
            XCTAssertFalse(h.hold.release(source: .corsair))
            XCTAssertTrue(h.locks.isEmpty)
            XCTAssertFalse(h.renewal.isRunning)
        }
    }

    func testScrollModifierCancelAndSessionLossOverrideLockClickBeforeRelease() throws {
        for source in [MouseSource.corsair, .razer] {
            for interrupt in 0..<4 {
                let h = Harness()
                h.wheel.setActive(.youtubeScrub, for: source)
                h.press(source)
                h.advance(0.5)
                XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
                switch interrupt {
                case 0: try h.scroll()
                case 1: h.hold.inhibitSpeed(source: source)
                case 2: h.hold.cancel(source: source)
                default: h.allowed = false
                }
                XCTAssertFalse(h.hold.release(source: source))
                XCTAssertTrue(h.locks.isEmpty)
                XCTAssertFalse(h.renewal.isRunning)
                XCTAssertEqual(h.events.count, 2)
            }
        }
    }

    func testRepeatLockGestureKeepsCurrentRateUntilPlainHoldRelease() {
        let h = Harness()
        for source in [MouseSource.razer, .corsair] {
            h.press(source)
            h.advance(0.6)
            XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertTrue(h.renewal.isRunning)
        }
        XCTAssertEqual(h.events.count, 1)
        h.press()
        h.advance(0.4)
        _ = h.hold.release(source: .corsair)
        XCTAssertFalse(h.renewal.isRunning)
        XCTAssertEqual(h.events.count, 2)
    }

    func testHoldAloneNeverLocksEvenAfterTheOldDeadline() {
        for source in [MouseSource.corsair, .razer] {
            for duration in [0.35, 1.999, 2, 30] {
                let h = Harness()
                h.press(source)
                h.advance(duration)
                XCTAssertFalse(h.hold.release(source: source))
                XCTAssertTrue(h.locks.isEmpty)
                XCTAssertFalse(h.renewal.isRunning)
                XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification,
                                          ChromeYouTubeSpeedHoldController.endNotification])
                XCTAssertTrue(h.overrides.isEmpty)
            }
        }
    }

    func testRepeatedHoldsStayMomentary() {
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

    func testWheelClickLocksTheExistingSpeedUntilNextHoldReleaseOnEitherMouse() {
        for source in [MouseSource.corsair, .razer] {
            for next in [MouseSource.corsair, .razer] {
                for duration in [0.4, 2.0, 4.0] {
                    let h = Harness()
                    h.press(source)
                    h.advance(0.35)
                    XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
                    XCTAssertFalse(h.hold.release(source: source))
                    XCTAssertEqual(h.locks, [source])
                    XCTAssertTrue(h.renewal.isRunning)
                    XCTAssertFalse(h.scheduler.isRunning)
                    h.renewal.fire()
                    h.press(next)
                    h.advance(duration)
                    XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification,
                                              ChromeYouTubeSpeedHoldController.renewNotification])
                    XCTAssertFalse(h.hold.release(source: next))
                    XCTAssertEqual(h.events.last, ChromeYouTubeSpeedHoldController.endNotification)
                    XCTAssertEqual(h.events.count, 3)
                    XCTAssertEqual(h.locks, [source], "An unlock cannot immediately relock")
                    XCTAssertFalse(h.renewal.isRunning)
                    XCTAssertTrue(h.overrides.isEmpty, "Restore the player's exact prior rate")
                }
            }
        }
    }

    func testReleaseUsesPhysicalTimeForLockAndUnlockEvenUnderMainQueueDelay() {
        let h = Harness()
        h.hold.press(source: .razer, volumeModifierActive: false, inputTime: 1)
        h.advance(6)
        XCTAssertFalse(h.hold.release(source: .razer, inputTime: 2.999))
        XCTAssertFalse(h.renewal.isRunning)
        h.hold.press(source: .razer, volumeModifierActive: false, inputTime: 10)
        h.advance(0.4)
        XCTAssertEqual(h.hold.wheelClick(source: .razer, inputTime: 10.4), .lock)
        XCTAssertFalse(h.hold.release(source: .razer, inputTime: 12))
        XCTAssertTrue(h.renewal.isRunning)
        h.hold.press(source: .razer, volumeModifierActive: false, inputTime: 14)
        XCTAssertTrue(h.hold.release(source: .razer, inputTime: 14.1))
        XCTAssertTrue(h.renewal.isRunning, "A rewind tap leaves the lock alone")
        h.hold.press(source: .razer, volumeModifierActive: false, inputTime: 15)
        XCTAssertFalse(h.hold.release(source: .razer, inputTime: 15.5))
        XCTAssertFalse(h.renewal.isRunning)
        XCTAssertEqual(h.events.count, 4)
    }

    func testNoSpeedRequestMeansNoLockAndWandKeepsItsOwnBehavior() {
        let h = Harness()
        h.press()
        h.clock.advance(by: 4)
        XCTAssertFalse(h.hold.release(source: .corsair))
        h.scheduler.fire()
        XCTAssertTrue(h.events.isEmpty)
        h.press(.wand)
        h.advance(4)
        XCTAssertFalse(h.hold.release(source: .wand))
        XCTAssertFalse(h.renewal.isRunning)
        XCTAssertTrue(h.locks.isEmpty)
    }

    func testNoLatentLockAfterRejectionCancellationOrSessionLoss() {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            h.acceptsSpeed = false
            h.press(source)
            h.advance(4)
            h.advance(2)
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification])
            XCTAssertTrue(h.locks.isEmpty)
            h.acceptsSpeed = true
            h.press(source)
            h.advance(4)
            h.allowed = false
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertTrue(h.locks.isEmpty)
            XCTAssertFalse(h.renewal.isRunning)
            h.allowed = true
            h.press(source)
            h.advance(3)
            XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertEqual(h.locks, [source])
            h.hold.cancel(source: source == .corsair ? .razer : .corsair)
            XCTAssertTrue(h.renewal.isRunning)
            h.hold.cancel(source: source)
            h.hold.cancel(source: source)
            XCTAssertFalse(h.renewal.isRunning)
            h.press(source)
            h.advance(0.4)
            XCTAssertFalse(h.hold.release(source: source))
            XCTAssertEqual(h.events.count, 7)
            XCTAssertFalse(h.renewal.isRunning)
        }
    }

    func testASecondMouseAlreadyHeldCannotUnlockOrReplaceTheNewLock() {
        let h = Harness()
        h.press(.razer)
        h.advance(0.5)
        h.press(.corsair)
        h.advance(3)
        XCTAssertEqual(h.hold.wheelClick(source: .razer, inputTime: h.clock.now), .lock)
        XCTAssertFalse(h.hold.release(source: .razer))
        XCTAssertFalse(h.hold.release(source: .corsair))
        XCTAssertEqual(h.locks, [.razer])
        XCTAssertTrue(h.renewal.isRunning)
        h.hold.cancel(source: .razer)
        XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification,
                                  ChromeYouTubeSpeedHoldController.endNotification])
    }

    func testStaleReleaseCannotUnlockTheSameMouseAgain() {
        let h = Harness()
        h.press()
        h.advance(3)
        XCTAssertEqual(h.hold.wheelClick(source: .corsair, inputTime: h.clock.now), .lock)
        _ = h.hold.release(source: .corsair)
        h.press(.razer)
        h.press()
        h.advance(0.5)
        _ = h.hold.release(source: .corsair)
        h.press()
        h.advance(3)
        XCTAssertEqual(h.hold.wheelClick(source: .corsair, inputTime: h.clock.now), .lock)
        _ = h.hold.release(source: .corsair)
        _ = h.hold.release(source: .razer)
        XCTAssertTrue(h.renewal.isRunning)
        XCTAssertEqual(h.locks, [.corsair, .corsair])
        XCTAssertEqual(h.events.count, 3)
        h.hold.cancel(source: .corsair)
        XCTAssertFalse(h.renewal.isRunning)
    }

    func testWheelClickOrForwardCancelsLockedSpeedEvenBeforeThreshold() {
        for source in [MouseSource.corsair, .razer] {
            for modifier in [true, false] {
                let h = Harness()
                h.press(source)
                h.advance(3)
                XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
                _ = h.hold.release(source: source)
                h.press(source, volume: modifier)
                if !modifier {
                    XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .togglePlayback)
                }
                XCTAssertFalse(h.renewal.isRunning)
                h.advance(4)
                XCTAssertFalse(h.hold.release(source: source))
                XCTAssertEqual(h.locks, [source])
                XCTAssertEqual(h.events.count, 2)
            }
        }
    }

    func testLockedFollowupVolumeUsesFirstRatchetAndNeverSeeksOrRelocks() throws {
        for source in [MouseSource.corsair, .razer] {
            let h = Harness()
            let click = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { _ in
                XCTFail("A used hold must not emit a click")
                return false
            }
            let wheel = h.wheel
            wheel.onClear = { [unowned h] in h.hold.cancel(source: $0, preserveLock: $1 != nil) }
            wheel.onControlChange = { [unowned h, unowned wheel] source, _, time in
                let follows = click.press(source: source, time: time) == true
                wheel.setYouTubeFollowupVolumeArmed(follows, for: source)
                h.hold.press(source: source, volumeModifierActive: false, inputTime: time)
            }
            wheel.onRelease = { [unowned h] release, time in
                let short = h.hold.release(source: release.source, inputTime: time)
                click.release(source: release.source, time: time, isShortClick: short,
                              didObserveWheelInput: release.didObserveWheelInput)
            }
            // Arm a quick volume follow-up on this mouse while the other locks 2×.
            let other: MouseSource = source == .corsair ? .razer : .corsair
            wheel.setActive(.youtubeScrub, for: source, inputTime: 10)
            h.press(other)
            h.advance(2)
            XCTAssertEqual(h.hold.wheelClick(source: other, inputTime: h.clock.now), .lock)
            _ = h.hold.release(source: other)
            wheel.setActive(nil, for: source, inputTime: 12)
            wheel.setActive(.youtubeScrub, for: source, inputTime: 12.1)
            XCTAssertTrue(h.renewal.isRunning)
            XCTAssertFalse(wheel.isYouTubeVolumeModifierActive(for: source))
            try h.scroll()
            XCTAssertEqual(h.steps.map(\.control), [.youtubeVolume])
            XCTAssertEqual(h.eventsAtSeek.first?.last, ChromeYouTubeSpeedHoldController.endNotification)
            h.advance(5)
            wheel.setActive(nil, for: source, inputTime: 17.1)
            XCTAssertEqual(h.locks, [other])
            XCTAssertFalse(h.renewal.isRunning)
        }
    }

    func testScrollAfterLockRestoresBeforeSeekAndResumesMomentarily() throws {
        for source in [MouseSource.corsair, .razer] {
            for delay in [0.05, 0.4] {
                let h = Harness()
                h.press(source)
                h.advance(3)
                XCTAssertEqual(h.hold.wheelClick(source: source, inputTime: h.clock.now), .lock)
                XCTAssertFalse(h.hold.release(source: source))
                XCTAssertTrue(h.renewal.isRunning)
                h.wheel.setActive(.youtubeScrub, for: source)
                h.press(source)
                h.advance(delay)
                try h.scroll()
                h.advance(4)
                XCTAssertFalse(h.hold.release(source: source))
                XCTAssertEqual(h.eventsAtSeek, [[ChromeYouTubeSpeedHoldController.beginNotification,
                                                 ChromeYouTubeSpeedHoldController.endNotification]])
                XCTAssertFalse(h.renewal.isRunning)
                XCTAssertEqual(h.events, [ChromeYouTubeSpeedHoldController.beginNotification,
                                          ChromeYouTubeSpeedHoldController.endNotification,
                                          ChromeYouTubeSpeedHoldController.beginNotification,
                                          ChromeYouTubeSpeedHoldController.endNotification])
            }
        }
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
