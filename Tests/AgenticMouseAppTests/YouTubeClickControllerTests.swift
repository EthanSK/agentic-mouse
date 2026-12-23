// Covers instant release rewind, long-release-hold volume and held-wheel playback without live media. — GPT-6.1 Sol
@testable import AgenticMouseApp
import ScimitarKit
import CoreGraphics
import XCTest

@MainActor
final class YouTubeClickControllerTests: XCTestCase {
    // Ethan's fast 2× → 1× → 2× sequence must not become Volume before scrolling. — GPT-6.1 Sol
    func testRapidUnusedHoldsRepeatSpeedWithoutActivatingVolumeOnBothMice() {
        for source in [MouseSource.corsair, .razer] {
            let clock = ManualClock()
            let scheduler = ManualTickScheduler()
            var speedEvents: [String] = []
            var actions: [YouTubeClickController.Action] = []
            let click = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { actions.append($0); return true }
            let wheel = WheelChordStateMachine(clock: clock)
            let speed = YouTubeScrubHoldController(clock: clock, scheduler: scheduler, inputAllowed: { true },
                beginSpeed: { _ in speedEvents.append("begin"); return true }, endSpeed: { _ in speedEvents.append("end") })
            for index in 0..<6 {
                let start = 1 + Double(index) * 0.5
                wheel.setActive(.youtubeScrub, for: source)
                let follows = click.press(source: source, time: start) == true
                XCTAssertEqual(follows, index > 0, "Each unused hold can arm its own quick follow-up")
                wheel.setYouTubeFollowupVolumeArmed(follows, for: source)
                XCTAssertFalse(wheel.isYouTubeVolumeModifierActive(for: source), "Second down is not a volume gesture")
                XCTAssertEqual(wheel.soleActiveChord?.control, .youtubeScrub)
                speed.press(source: source, volumeModifierActive: wheel.isYouTubeVolumeModifierActive(for: source), inputTime: start)
                clock.advance(by: 0.4); scheduler.fire()
                let release = speed.release(source: source, inputTime: start + 0.4)
                _ = wheel.release(.youtubeScrub, for: source)
                click.release(source: source, time: start + 0.4, isShortClick: release, didObserveWheelInput: false)
            }
            XCTAssertEqual(speedEvents, Array(repeating: ["begin", "end"], count: 6).flatMap { $0 })
            XCTAssertTrue(actions.isEmpty)
        }
    }

    func testSecondHoldEntersVolumeOnScrollBeforeOrAfterSpeedWithoutAnExtraSeek() throws {
        for source in [MouseSource.corsair, .razer] {
            for scrollAfterSpeed in [false, true] {
                for delta: Int32 in [-1, 1] {
                    let clock = ManualClock()
                    let scheduler = ManualTickScheduler()
                    var speedEvents: [String] = []
                    var actions: [YouTubeClickController.Action] = []
                    var steps: [WheelChordStateMachine.Step] = []
                    var volumeStates: [Bool] = []
                    let click = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { actions.append($0); return true }
                    let speed = YouTubeScrubHoldController(clock: clock, scheduler: scheduler, inputAllowed: { true },
                        beginSpeed: { _ in speedEvents.append("begin"); return true }, endSpeed: { _ in speedEvents.append("end") })
                    let monitor = ScrollWheelChordMonitor(inputAllowed: { true }, log: Log(category: "youtube-scroll-entry", sink: RecordingLogSink()))
                    monitor.onControlChange = { source, control, time in
                        guard control == .youtubeScrub else { return }
                        let follows = click.press(source: source, time: time) == true
                        monitor.setYouTubeFollowupVolumeArmed(follows, for: source)
                        speed.press(source: source, volumeModifierActive: monitor.isYouTubeVolumeModifierActive(for: source), inputTime: time)
                    }
                    monitor.onYouTubeVolumeModifierChange = { source in
                        let active = monitor.isYouTubeVolumeModifierActive(for: source)
                        volumeStates.append(active)
                        if active { speed.inhibitSpeed(source: source); click.inhibitLongPressSequence(source: source) }
                    }
                    monitor.onYouTubeScrubWheelInput = { source, isSeek in
                        speed.inhibitSpeed(source: source, resumingAfterSeek: isSeek)
                        click.inhibitLongPressSequence(source: source)
                    }
                    monitor.onRelease = { release, time in
                        click.release(source: release.source, time: time,
                            isShortClick: speed.release(source: release.source, inputTime: time), didObserveWheelInput: release.didObserveWheelInput)
                    }
                    monitor.onStep = { step, _ in
                        XCTAssertEqual(volumeStates.last, true, "Show active volume only after scroll, before dispatch")
                        steps.append(step); return true
                    }
                    monitor.handle(.init(control: .youtubeScrub, source: source, phase: .press), inputTime: 1)
                    clock.advance(by: 0.4); scheduler.fire()
                    monitor.handle(.init(control: .youtubeScrub, source: source, phase: .release), inputTime: 1.4)
                    monitor.handle(.init(control: .youtubeScrub, source: source, phase: .press), inputTime: 1.5)
                    XCTAssertFalse(monitor.isYouTubeVolumeModifierActive(for: source))
                    XCTAssertEqual(volumeStates.last, false)
                    if scrollAfterSpeed { clock.advance(by: 0.4); scheduler.fire() }
                    let event = try XCTUnwrap(CGEvent(scrollWheelEvent2Source: nil, units: .line,
                        wheelCount: 1, wheel1: delta, wheel2: 0, wheel3: 0))
                    _ = monitor.handle(type: .scrollWheel, event: event)
                    XCTAssertTrue(monitor.isYouTubeVolumeModifierActive(for: source))
                    XCTAssertEqual(steps.map(\.control), [.youtubeVolume])
                    clock.advance(by: 1); scheduler.fire()
                    XCTAssertEqual(speedEvents, scrollAfterSpeed ? ["begin", "end", "begin", "end"] : ["begin", "end"])
                    monitor.handle(.init(control: .youtubeScrub, source: source, phase: .release), inputTime: 3)
                    XCTAssertFalse(monitor.isYouTubeVolumeModifierActive(for: source))
                    XCTAssertEqual(volumeStates.last, false)
                    XCTAssertTrue(actions.isEmpty)
                    monitor.onControlChange = nil; monitor.onYouTubeVolumeModifierChange = nil
                }
            }
        }
    }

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

    func testShortFollowupStillRewindsImmediatelyAndNeverGoesForwardOnBothMice() {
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
            XCTAssertEqual(actions, [.rewind])
            XCTAssertEqual(c.press(source: source, time: 1.6), false)
            c.release(source: source, time: 1.65, isShortClick: true, didObserveWheelInput: false)
            XCTAssertEqual(actions, [.rewind, .rewind])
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
            wheel.setYouTubeFollowupVolumeArmed(true, for: source)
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

    func testFollowupUsesOnlySameMouseAndEveryUnusedHoldCanArmTheNext() {
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { actions.append($0); return true }
        c.press(source: .corsair, time: 1)
        c.release(source: .corsair, time: 1.4, isShortClick: false, didObserveWheelInput: false)
        XCTAssertEqual(c.press(source: .razer, time: 1.5), false)
        XCTAssertEqual(c.press(source: .corsair, time: 1.6), true)
        c.release(source: .corsair, time: 2.4, isShortClick: false, didObserveWheelInput: false)
        XCTAssertEqual(c.press(source: .corsair, time: 2.45), true, "An unused second hold is still an ordinary speed hold")
        XCTAssertTrue(actions.isEmpty)
    }

    func testVolumeFollowupRequiresReleaseToPressWithinDoubleClickIntervalOnBothMice() {
        for source in [MouseSource.corsair, .razer] {
            for gap in [0.0, 0.1, 0.499, 0.5, 0.501, 1.0, 4.0] {
                var actions: [YouTubeClickController.Action] = []
                let c = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { actions.append($0); return true }
                c.press(source: source, time: 1)
                c.release(source: source, time: 1.5, isShortClick: false, didObserveWheelInput: false)
                XCTAssertEqual(c.press(source: source, time: 1.5 + gap), gap <= 0.5)
                c.release(source: source, time: 2.5 + gap, isShortClick: false, didObserveWheelInput: true)
                XCTAssertTrue(actions.isEmpty)
                XCTAssertEqual(c.press(source: source, time: 2.6 + gap), false)
            }
        }
    }

    func testSeparatedHoldsRepeatTwoTimesAndExpiredPressCanStartAFreshVolumeSequence() {
        for source in [MouseSource.corsair, .razer] {
            let clock = ManualClock()
            let scheduler = ManualTickScheduler()
            var speedEvents: [String] = []
            var actions: [YouTubeClickController.Action] = []
            let click = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { actions.append($0); return true }
            let speed = YouTubeScrubHoldController(clock: clock, scheduler: scheduler, inputAllowed: { true },
                beginSpeed: { _ in speedEvents.append("begin"); return true }, endSpeed: { _ in speedEvents.append("end") })
            for start in [1.0, 2.5, 4.0] {
                let volume = click.press(source: source, time: start) == true
                XCTAssertFalse(volume)
                speed.press(source: source, volumeModifierActive: volume, inputTime: start)
                clock.advance(by: 0.4); scheduler.fire()
                click.release(source: source, time: start + 0.4,
                    isShortClick: speed.release(source: source, inputTime: start + 0.4), didObserveWheelInput: false)
            }
            XCTAssertEqual(speedEvents, ["begin", "end", "begin", "end", "begin", "end"])
            XCTAssertTrue(actions.isEmpty)
            XCTAssertEqual(click.press(source: source, time: 4.5), true,
                "A fresh unused long hold can still arm its own quick follow-up")
        }
    }

    func testFollowupReadsCurrentNativeIntervalAndInvalidIntervalsCannotArmVolume() {
        for source in [MouseSource.corsair, .razer] {
            for interval in [0.0, -1.0, .nan, .infinity] {
                let c = YouTubeClickController(volumeFollowupInterval: { interval }, notify: { _ in true })
                c.press(source: source, time: 1)
                c.release(source: source, time: 1.5, isShortClick: false, didObserveWheelInput: false)
                XCTAssertEqual(c.press(source: source, time: 1.6), false)
            }
            var interval = 0.1
            let c = YouTubeClickController(volumeFollowupInterval: { interval }, notify: { _ in true })
            c.press(source: source, time: 1)
            c.release(source: source, time: 1.5, isShortClick: false, didObserveWheelInput: false)
            interval = 0.5
            XCTAssertEqual(c.press(source: source, time: 1.9), true)
        }
    }

    func testActualMonitorLifecycleKeepsSecondHoldInVolumeAndClearsItsRelease() throws {
        for source in [MouseSource.corsair, .razer] {
            let clock = ManualClock()
            let scheduler = ManualTickScheduler()
            var speedEvents: [String] = []
            var actions: [YouTubeClickController.Action] = []
            var steps: [WheelChordStateMachine.Step] = []
            var volumeStates: [Bool] = []
            let click = YouTubeClickController(volumeFollowupInterval: { 0.5 }) { actions.append($0); return true }
            let speed = YouTubeScrubHoldController(clock: clock, scheduler: scheduler, inputAllowed: { true },
                beginSpeed: { _ in speedEvents.append("begin"); return true }, endSpeed: { _ in speedEvents.append("end") })
            let monitor = ScrollWheelChordMonitor(inputAllowed: { true },
                log: Log(category: "youtube-volume-lifecycle", sink: RecordingLogSink()))
            monitor.onControlChange = { source, control, time in
                guard control == .youtubeScrub else { return }
                let volume = click.press(source: source, time: time) == true
                monitor.setYouTubeFollowupVolumeArmed(volume, for: source)
                speed.press(source: source, volumeModifierActive: monitor.isYouTubeVolumeModifierActive(for: source), inputTime: time)
            }
            monitor.onYouTubeVolumeModifierChange = { source in
                let volume = monitor.isYouTubeVolumeModifierActive(for: source)
                volumeStates.append(volume)
                if volume { speed.inhibitSpeed(source: source); click.inhibitLongPressSequence(source: source) }
            }
            monitor.onRelease = { release, time in
                click.release(source: release.source, time: time,
                    isShortClick: speed.release(source: release.source, inputTime: time),
                    didObserveWheelInput: release.didObserveWheelInput)
            }
            monitor.onYouTubeScrubWheelInput = { source, isSeek in
                speed.inhibitSpeed(source: source, resumingAfterSeek: isSeek)
                click.inhibitLongPressSequence(source: source)
            }
            monitor.onStep = { step, _ in steps.append(step); return true }
            monitor.handle(.init(control: .youtubeScrub, source: source, phase: .press), inputTime: 1)
            clock.advance(by: 0.4); scheduler.fire()
            monitor.handle(.init(control: .youtubeScrub, source: source, phase: .release), inputTime: 1.4)
            XCTAssertEqual(speedEvents, ["begin", "end"])
            monitor.handle(.init(control: .youtubeScrub, source: source, phase: .press), inputTime: 1.6)
            clock.advance(by: 1); scheduler.fire()
            for delta: Int32 in [1, -1] {
                let event = try XCTUnwrap(CGEvent(scrollWheelEvent2Source: nil, units: .line,
                    wheelCount: 1, wheel1: delta, wheel2: 0, wheel3: 0))
                _ = monitor.handle(type: .scrollWheel, event: event)
            }
            XCTAssertEqual(steps.map(\.control), [.youtubeVolume, .youtubeVolume])
            XCTAssertEqual(speedEvents, ["begin", "end", "begin", "end"], "The second hold stays 2× until its first scroll")
            monitor.handle(.init(control: .youtubeScrub, source: source, phase: .release), inputTime: 2.6)
            XCTAssertEqual(volumeStates.last, false, "The HUD must receive the actual cleared volume state")
            XCTAssertTrue(actions.isEmpty)
            monitor.onControlChange = nil; monitor.onYouTubeVolumeModifierChange = nil
        }
    }

    func testOutOfOrderFollowupBecomesOrdinaryInstantRewind() {
        for nextPress in [1.399] {
            var actions: [YouTubeClickController.Action] = []
            let c = YouTubeClickController { actions.append($0); return true }
            c.press(source: .corsair, time: 1)
            c.release(source: .corsair, time: 1.4, isShortClick: false, didObserveWheelInput: false)
            XCTAssertEqual(c.press(source: .corsair, time: nextPress), false)
            c.release(source: .corsair, time: nextPress + 0.05, isShortClick: true, didObserveWheelInput: false)
            XCTAssertEqual(actions, [.rewind])
        }
    }

    private func pendingHold(_ source: MouseSource, at time: TimeInterval) -> YouTubeScrubHoldController {
        let speed = YouTubeScrubHoldController(clock: ManualClock(), scheduler: ManualTickScheduler(),
            inputAllowed: { true }, beginSpeed: { _ in XCTFail("Early chord started speed"); return false },
            endSpeed: { _ in XCTFail("Early chord ended speed") })
        speed.press(source: source, volumeModifierActive: false, inputTime: time)
        return speed
    }

    func testWheelVolumeAndCanceledFirstHoldsCannotArmFollowup() {
        for source in [MouseSource.corsair, .razer] {
            for kind in 0..<5 {
                var actions: [YouTubeClickController.Action] = []
                let c = YouTubeClickController { actions.append($0); return true }
                c.press(source: source, time: 1, canArmLongPress: kind != 0)
                if kind == 1 { c.inhibitLongPressSequence(source: source) }
                if kind == 2 {
                    _ = c.wheelClick(source: source, time: 1.1, speed: pendingHold(source, at: 1))
                }
                if kind == 3 { c.cancel(source: source) }
                c.release(source: source, time: 1.4, isShortClick: false, didObserveWheelInput: kind == 4)
                XCTAssertEqual(c.press(source: source, time: 1.5), false)
                c.release(source: source, time: 1.55, isShortClick: true, didObserveWheelInput: false)
                XCTAssertEqual(actions.last, .rewind)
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
                let speed = pendingHold(source, at: 1.5)
                XCTAssertTrue(c.wheelClick(source: source, time: 1.51, speed: speed))
                XCTAssertTrue(c.wheelClick(source: source, time: 1.52, speed: speed))
                c.release(source: source, time: 1.55, isShortClick: true, didObserveWheelInput: false)
                XCTAssertEqual(actions, [.togglePlayback, .togglePlayback])
            }
        }
    }

    // Ethan (2026-12-23): "I just want to be able to pause and play the video."
    func testTheWandCardPlaysAndPausesOnceWithoutAPressOrARewind() {
        var allowed = true
        var actions: [YouTubeClickController.Action] = []
        let c = YouTubeClickController(inputAllowed: { $0 == .wand && allowed }) { actions.append($0); return true }
        XCTAssertTrue(c.togglePlayback(source: .wand))
        XCTAssertEqual(actions, [.togglePlayback], "one request, never a rewind")
        c.release(source: .wand, time: 2, isShortClick: true, didObserveWheelInput: false)
        XCTAssertEqual(actions, [.togglePlayback], "it leaves no press behind")
        allowed = false
        XCTAssertFalse(c.togglePlayback(source: .wand))
        XCTAssertEqual(actions.count, 1, "nothing is sent while commands are blocked")
        let refused = YouTubeClickController { _ in false }
        XCTAssertFalse(refused.togglePlayback(source: .wand), "a refused request is reported, so the HUD can say so")
    }

    func testOtherMouseMalformedAndRejectedOutputHaveNoFallback() {
        var attempts: [YouTubeClickController.Action] = []
        let c = YouTubeClickController { attempts.append($0); return false }
        XCTAssertNil(c.press(source: .corsair, time: .nan))
        c.press(source: .corsair, time: 1)
        let speed = pendingHold(.corsair, at: 1)
        XCTAssertFalse(c.wheelClick(source: .razer, time: 1.01, speed: speed))
        XCTAssertFalse(c.wheelClick(source: .wand, time: 1.01, speed: speed))
        XCTAssertFalse(c.wheelClick(source: .corsair, time: 1.01, speed: speed))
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
