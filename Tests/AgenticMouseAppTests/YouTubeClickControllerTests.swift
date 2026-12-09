// Covers instant rewind, long-then-short forward, volume and held-wheel playback without live media. — GPT-6.1 Sol
@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class YouTubeClickControllerTests: XCTestCase {
    func testEveryRapidOrdinaryReleaseRewindsImmediatelyOnBothMice() {
        for source in [MouseSource.corsair, .razer] {
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController { actions.append($0); return true }
            for index in 0..<8 {
                let time = 1 + Double(index) * 0.08
                XCTAssertEqual(c.press(source: source, time: time), false)
                c.release(source: source, time: time + 0.04, isShortClick: true, didObserveWheelInput: false)
                XCTAssertEqual(actions, Array(repeating: .rewind, count: index + 1))
            }
        }
    }

    func testLongThenShortGoesForwardExactlyOnceOnBothMice() {
        for source in [MouseSource.corsair, .razer] {
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController { actions.append($0); return true }
            XCTAssertEqual(c.press(source: source, time: 1), false)
            c.release(source: source, time: 1.4, isShortClick: false, didObserveWheelInput: false)
            XCTAssertTrue(actions.isEmpty)
            XCTAssertEqual(c.press(source: source, time: 1.5), true)
            XCTAssertNil(c.press(source: source, time: 1.51))
            c.release(source: source, time: 1.55, isShortClick: true, didObserveWheelInput: false)
            c.release(source: source, time: 1.56, isShortClick: true, didObserveWheelInput: false)
            XCTAssertEqual(actions, [.forward])
            XCTAssertEqual(c.press(source: source, time: 1.6), false)
            c.release(source: source, time: 1.65, isShortClick: true, didObserveWheelInput: false)
            XCTAssertEqual(actions, [.forward, .rewind])
        }
    }

    func testSecondHeldPressRoutesBothWheelDirectionsToVolumeWithoutAnySeekOrPlayback() {
        for source in [MouseSource.corsair, .razer] {
            let clock = ManualClock()
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController { actions.append($0); return true }
            let wheel = WheelChordStateMachine(clock: clock)
            c.press(source: source, time: 1)
            c.release(source: source, time: 1.4, isShortClick: false, didObserveWheelInput: false)
            wheel.setActive(.youtubeScrub, for: source)
            XCTAssertEqual(c.press(source: source, time: 1.5), true)
            wheel.setYouTubeFollowupVolumeActive(true, for: source)
            c.inhibitLongPressSequence(source: source)
            for delta: Int64 in [-1, 1] {
                guard case .consume(let step) = wheel.route(verticalDelta: delta, isContinuous: false)
                else { return XCTFail("missing volume ratchet") }
                XCTAssertEqual(step.control, .youtubeVolume)
                XCTAssertNotNil(step.control.youtubeVolumeAction(for: step.direction))
                clock.advance(by: 0.1)
            }
            _ = wheel.release(.youtubeScrub, for: source)
            c.release(source: source, time: 2, isShortClick: false, didObserveWheelInput: true)
            XCTAssertFalse(wheel.isYouTubeVolumeModifierActive(for: source))
            guard case .passThrough = wheel.route(verticalDelta: 1, isContinuous: false) else { return XCTFail("release retained volume") }
            XCTAssertTrue(actions.isEmpty)
            XCTAssertEqual(c.press(source: source, time: 2.1), false)
        }
    }

    func testFollowupUsesOnlySameMouseAndOriginalWindow() {
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController { actions.append($0); return true }
        c.press(source: .corsair, time: 1)
        c.release(source: .corsair, time: 1.4, isShortClick: false, didObserveWheelInput: false)
        XCTAssertEqual(c.press(source: .razer, time: 1.5), false)
        XCTAssertEqual(c.press(source: .corsair, time: 1.7), true)
        c.release(source: .corsair, time: 2.1, isShortClick: false, didObserveWheelInput: false)
        XCTAssertEqual(c.press(source: .corsair, time: 2.15), false, "A second long press must not chain another volume/forward gesture")
        XCTAssertTrue(actions.isEmpty)
    }

    func testExpiredOrOutOfOrderFollowupBecomesOrdinaryInstantRewind() {
        for nextPress in [1.399, 1.701] {
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController { actions.append($0); return true }
            c.press(source: .corsair, time: 1)
            c.release(source: .corsair, time: 1.4, isShortClick: false, didObserveWheelInput: false)
            XCTAssertEqual(c.press(source: .corsair, time: nextPress), false)
            c.release(source: .corsair, time: nextPress + 0.05, isShortClick: true, didObserveWheelInput: false)
            XCTAssertEqual(actions, [.rewind])
        }
    }

    func testWheelVolumeAndCanceledFirstHoldsCannotArmFollowup() {
        for source in [MouseSource.corsair, .razer] {
            for kind in 0..<5 {
                var actions: [YouTubeClickController.Action] = []
                let c = YouTubeClickController { actions.append($0); return true }
                c.press(source: source, time: 1, canArmLongPress: kind != 0)
                if kind == 1 { c.inhibitLongPressSequence(source: source) }
                if kind == 2 { _ = c.wheelClick(source: source) }
                if kind == 3 { c.cancel(source: source) }
                c.release(source: source, time: 1.4, isShortClick: false, didObserveWheelInput: kind == 4)
                XCTAssertEqual(c.press(source: source, time: 1.5), false)
                c.release(source: source, time: 1.55, isShortClick: true, didObserveWheelInput: false)
                XCTAssertEqual(actions.last, .rewind)
                XCTAssertFalse(actions.contains(.forward))
            }
        }
    }

    func testSecurityTeardownCancelsArmedSequenceAndWandStaysIndependent() {
        var allowed = true
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController(inputAllowed: { _ in allowed }) { actions.append($0); return true }
        c.press(source: .corsair, time: 1)
        c.release(source: .corsair, time: 1.4, isShortClick: false, didObserveWheelInput: false)
        c.cancelAll()
        XCTAssertEqual(c.press(source: .corsair, time: 1.5), false)
        allowed = false
        c.release(source: .corsair, time: 1.55, isShortClick: true, didObserveWheelInput: false)
        XCTAssertTrue(actions.isEmpty)
        allowed = true
        c.press(source: .wand, time: 2)
        c.release(source: .wand, time: 2.4, isShortClick: false, didObserveWheelInput: false)
        XCTAssertEqual(c.press(source: .wand, time: 2.5), false)
        c.release(source: .wand, time: 2.55, isShortClick: true, didObserveWheelInput: false)
        XCTAssertEqual(actions, [.rewind])
    }

    func testWheelClickTogglesImmediatelyAndReleaseNeverAddsSeekForBothMice() {
        for source in [MouseSource.corsair, .razer] {
            for followsLong in [false, true] {
                var actions: [YouTubeClickController.Action] = []
                let c = YouTubeClickController { actions.append($0); return true }
                if followsLong {
                    c.press(source: source, time: 1)
                    c.release(source: source, time: 1.4, isShortClick: false, didObserveWheelInput: false)
                }
                c.press(source: source, time: 1.5)
                XCTAssertTrue(c.wheelClick(source: source))
                XCTAssertTrue(c.wheelClick(source: source))
                c.release(source: source, time: 1.55, isShortClick: true, didObserveWheelInput: false)
                XCTAssertEqual(actions, [.togglePlayback, .togglePlayback])
            }
        }
    }

    func testOtherMouseMalformedAndRejectedOutputHaveNoFallback() {
        var attempts: [YouTubeClickController.Action] = []
        let c = YouTubeClickController { attempts.append($0); return false }
        XCTAssertNil(c.press(source: .corsair, time: .nan))
        c.press(source: .corsair, time: 1)
        XCTAssertFalse(c.wheelClick(source: .razer))
        XCTAssertFalse(c.wheelClick(source: .wand))
        XCTAssertFalse(c.wheelClick(source: .corsair))
        c.release(source: .corsair, time: 1.1, isShortClick: true, didObserveWheelInput: false)
        c.press(source: .corsair, time: 2)
        c.release(source: .corsair, time: 1.9, isShortClick: true, didObserveWheelInput: false)
        XCTAssertEqual(attempts, [.togglePlayback])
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
