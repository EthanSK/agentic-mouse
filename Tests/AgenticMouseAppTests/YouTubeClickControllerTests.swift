// Verifies the restored click window, second-held volume and wheel-click playback without live media. — GPT-6.1 Sol
@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class YouTubeClickControllerTests: XCTestCase {
    func testSingleClickUsesThePreviouslyAcceptedWindowOnBothMice() {
        for source in [MouseSource.corsair, .razer] {
            let clock = ManualClock(); let scheduler = ManualTickScheduler()
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController(clock: clock, scheduler: scheduler) { actions.append($0); return true }
            c.press(source: source, time: 1)
            c.release(source: source, time: 1.04, isShortClick: true, didObserveWheelInput: false)
            clock.advance(by: 0.299); scheduler.fire(); XCTAssertTrue(actions.isEmpty)
            clock.advance(by: 0.002); scheduler.fire(); XCTAssertEqual(actions, [.rewind])
            scheduler.fire(); XCTAssertEqual(actions, [.rewind])
        }
    }

    func testSecondHeldClickRoutesBothWheelDirectionsToVolumeWithoutSeekOrPlayback() {
        for source in [MouseSource.corsair, .razer] {
            let clock = ManualClock(); let scheduler = ManualTickScheduler()
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController(clock: clock, scheduler: scheduler) { actions.append($0); return true }
            let wheel = WheelChordStateMachine(clock: clock)
            c.press(source: source, time: 1)
            c.release(source: source, time: 1.04, isShortClick: true, didObserveWheelInput: false)
            wheel.setActive(.youtubeScrub, for: source)
            XCTAssertEqual(c.press(source: source, time: 1.15), true)
            wheel.setYouTubeDoubleClickVolumeActive(true, for: source)
            for delta: Int64 in [-1, 1] {
                guard case .consume(let step) = wheel.route(verticalDelta: delta, isContinuous: false)
                else { return XCTFail("missing volume ratchet") }
                XCTAssertEqual(step.control, .youtubeVolume)
                XCTAssertNotNil(step.control.youtubeVolumeAction(for: step.direction))
                clock.advance(by: 0.1)
            }
            clock.advance(by: 1); scheduler.fire(); XCTAssertTrue(actions.isEmpty)
            _ = wheel.release(.youtubeScrub, for: source)
            c.release(source: source, time: 2, isShortClick: false, didObserveWheelInput: true)
            XCTAssertFalse(wheel.isYouTubeVolumeModifierActive(for: source))
            guard case .passThrough = wheel.route(verticalDelta: 1, isContinuous: false) else { return XCTFail("release retained volume") }
            scheduler.fire(); XCTAssertTrue(actions.isEmpty)
        }
    }

    func testDoubleClickVolumeDoesNotBorrowAnotherMouseOrDuplicatePress() {
        let clock = ManualClock(); let scheduler = ManualTickScheduler()
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController(clock: clock, scheduler: scheduler) { actions.append($0); return true }
        c.press(source: .corsair, time: 1)
        c.release(source: .corsair, time: 1.04, isShortClick: true, didObserveWheelInput: false)
        XCTAssertEqual(c.press(source: .razer, time: 1.1), false)
        XCTAssertEqual(c.press(source: .corsair, time: 1.15), true)
        XCTAssertNil(c.press(source: .corsair, time: 1.2))
        c.release(source: .corsair, time: 1.23, isShortClick: true, didObserveWheelInput: false)
        clock.advance(by: 1); scheduler.fire(); XCTAssertTrue(actions.isEmpty)
    }

    func testCanceledOrDeniedPendingClickCannotFireLaterAndWandStaysImmediate() {
        let clock = ManualClock(); let scheduler = ManualTickScheduler(); var allowed = true
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController(clock: clock, scheduler: scheduler, inputAllowed: { _ in allowed }) { actions.append($0); return true }
        for cancel in [false, true] {
            allowed = true; c.press(source: .corsair, time: 1)
            c.release(source: .corsair, time: 1.04, isShortClick: true, didObserveWheelInput: false)
            if cancel { c.cancelAll() } else { allowed = false }
            clock.advance(by: 1); scheduler.fire(); XCTAssertTrue(actions.isEmpty)
        }
        allowed = true; c.press(source: .wand, time: 3)
        c.release(source: .wand, time: 3.04, isShortClick: true, didObserveWheelInput: false)
        XCTAssertEqual(actions, [.rewind])
    }

    func testWheelClickTogglesImmediatelyAndReleaseNeverAddsRewindForBothMice() {
        for source in [MouseSource.corsair, .razer] {
            for duration in [0.1, 0.5] {
                var actions: [YouTubeClickController.Action] = []
                let c = YouTubeClickController { actions.append($0); return true }
                c.press(source: source, time: 1)
                XCTAssertTrue(c.wheelClick(source: source))
                XCTAssertEqual(actions, [.togglePlayback])
                c.release(source: source, time: 1 + duration, isShortClick: duration < 0.35, didObserveWheelInput: false)
                XCTAssertEqual(actions, [.togglePlayback])
            }
        }
    }

    func testEachWheelClickWhileHeldTogglesAndOtherMouseCannotUseTheHold() {
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController { actions.append($0); return true }
        XCTAssertFalse(c.wheelClick(source: .corsair))
        c.press(source: .corsair, time: 1)
        XCTAssertFalse(c.wheelClick(source: .razer))
        XCTAssertTrue(c.wheelClick(source: .corsair))
        XCTAssertTrue(c.wheelClick(source: .corsair))
        c.release(source: .corsair, time: 1.2, isShortClick: true, didObserveWheelInput: false)
        XCTAssertFalse(c.wheelClick(source: .corsair))
        XCTAssertEqual(actions, [.togglePlayback, .togglePlayback])
    }

    func testWheelLongHoldAndCanceledGesturesDoNotRewindOrArmLaterToggle() {
        for source in [MouseSource.corsair, .razer] {
            let clock = ManualClock(); let scheduler = ManualTickScheduler()
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController(clock: clock, scheduler: scheduler) { actions.append($0); return true }
            c.press(source: source, time: 1)
            c.release(source: source, time: 1.1, isShortClick: true, didObserveWheelInput: true)
            c.press(source: source, time: 2)
            c.release(source: source, time: 2.5, isShortClick: false, didObserveWheelInput: false)
            c.press(source: source, time: 3)
            c.cancel(source: source)
            XCTAssertFalse(c.wheelClick(source: source))
            c.release(source: source, time: 3.1, isShortClick: true, didObserveWheelInput: false)
            c.press(source: source, time: 4)
            c.cancelAll()
            XCTAssertFalse(c.wheelClick(source: source))
            c.press(source: source, time: 5)
            c.release(source: source, time: 5.1, isShortClick: true, didObserveWheelInput: false)
            clock.advance(by: 0.31); scheduler.fire()
            XCTAssertEqual(actions, [.rewind])
        }
    }

    func testSecurityGateAndRejectedToggleFailClosedWithoutRewindFallback() {
        var allowed = true
        var attempts: [YouTubeClickController.Action] = []
        let c = YouTubeClickController(inputAllowed: { _ in allowed }, notify: { attempts.append($0); return false })
        c.press(source: .corsair, time: 1)
        allowed = false
        XCTAssertFalse(c.wheelClick(source: .corsair))
        c.release(source: .corsair, time: 1.1, isShortClick: true, didObserveWheelInput: false)
        XCTAssertTrue(attempts.isEmpty)
        allowed = true
        c.press(source: .corsair, time: 2)
        XCTAssertFalse(c.wheelClick(source: .corsair))
        c.release(source: .corsair, time: 2.1, isShortClick: true, didObserveWheelInput: false)
        XCTAssertEqual(attempts, [.togglePlayback])
    }

    func testMalformedDuplicateAndWandPressesCannotToggleOrChangeHoldThreshold() {
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController { actions.append($0); return true }
        c.press(source: .corsair, time: 1)
        c.press(source: .corsair, time: 1.2)
        c.release(source: .corsair, time: 1.4, isShortClick: true, didObserveWheelInput: false)
        c.press(source: .corsair, time: 2)
        c.release(source: .corsair, time: 1.9, isShortClick: true, didObserveWheelInput: false)
        c.press(source: .wand, time: 3)
        XCTAssertFalse(c.wheelClick(source: .wand))
        XCTAssertTrue(actions.isEmpty)
    }

    func testWheelCommandDecoderRestrictsNamespaceSourceAndCell() throws {
        for source in [MouseSource.corsair, .razer] {
            let command = YouTubePlaybackToggleCommand(source: source)
            XCTAssertEqual(try YouTubePlaybackToggleCommand.decode(JSONEncoder().encode(command)), command)
        }
        for payload in [
            #"{"command":"agentic_mouse_youtube_playback_toggle","source":"wand","physical_cell":6}"#,
            #"{"command":"agentic_mouse_youtube_playback_toggle","source":"corsair","physical_cell":5}"#,
            #"{"command":"other","source":"corsair","physical_cell":6}"#,
            #"{"command":"agentic_mouse_youtube_playback_toggle","source":"corsair"}"#
        ] { XCTAssertThrowsError(try YouTubePlaybackToggleCommand.decode(Data(payload.utf8))) }
    }
}
