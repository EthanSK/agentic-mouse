// Verifies immediate clicks and the wheel-button YouTube chord without live media input. — GPT-6.1 Sol
@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class YouTubeClickControllerTests: XCTestCase {
    func testEveryOrdinaryClickRewindsImmediatelyIncludingDoubleTripleAndQuad() {
        for source in [MouseSource.corsair, .razer] {
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController { actions.append($0); return true }
            for i in 0..<4 {
                let time = 1 + Double(i) * 0.1
                c.press(source: source, time: time)
                c.release(source: source, time: time + 0.04, isShortClick: true, didObserveWheelInput: false)
                XCTAssertEqual(actions, Array(repeating: .rewind, count: i + 1))
            }
        }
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
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController { actions.append($0); return true }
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
