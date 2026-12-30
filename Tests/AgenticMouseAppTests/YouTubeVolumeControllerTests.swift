@testable import AgenticMouseApp
import ScimitarKit
import XCTest

/// Exercises the real volume caller with inert transport, clock and input
/// ownership. No test changes a player's volume. — GPT-6.1 Sol
@MainActor
final class YouTubeVolumeControllerTests: XCTestCase {
    func testWandVolumeUsesThePlayerAndOnlyConfirmsItsReply() {
        for level in [0,100] {
            let f = Fixture()
            XCTAssertFalse(f.controller.submitWand(f.step(.corsair),inputTime:10))
            XCTAssertFalse(f.controller.submitWand(.init(source:.wand,control:.youtubeScrub,direction:.up),inputTime:10))
            XCTAssertTrue(f.controller.submitWand(f.step(.wand,level == 0 ? .up : .down),inputTime:10))
            f.drain()
            XCTAssertEqual(f.requests.map { $0.action.percentagePoints }, [level == 0 ? -5 : 5])
            XCTAssertTrue(f.outcomes.isEmpty)
            f.reply(state:"confirmed") { $0["volumePercent"] = level; $0["muted"] = level == 0 }
            XCTAssertEqual(f.outcomes,[.confirmed(.init(volumePercent:Double(level),muted:level == 0,paused:true))])
            XCTAssertEqual(f.outcomes.first?.wandFeedback.message, level == 0 ? "YouTube Volume 0% · Muted" : "YouTube Volume 100%")
        }
    }

    func testWandVolumeLossAndExpiredInputNeverReplayOrConfirm() {
        let f = Fixture()
        XCTAssertFalse(f.controller.submitWand(f.step(.wand),inputTime:0))
        XCTAssertTrue(f.controller.submitWand(f.step(.wand),inputTime:10))
        f.controller.cancel(source:.wand)
        f.drain()
        XCTAssertTrue(f.requests.isEmpty)
        XCTAssertTrue(f.controller.submitWand(f.step(.wand),inputTime:10))
        f.drain()
        f.reply(state:"unavailable")
        XCTAssertEqual(f.outcomes.first?.wandFeedback.tone,.notConfirmed)
        XCTAssertTrue(f.controller.submitWand(f.step(.wand),inputTime:10))
        f.drain()
        f.clock.advance(by:3)
        f.scheduler.fire()
        XCTAssertEqual(f.outcomes.count,2)
        XCTAssertEqual(f.outcomes.last?.wandFeedback.tone,.notConfirmed)
        XCTAssertEqual(f.requests.count,2)
    }

    func testAcceptedStepSurvivesActualMonitorReleaseOnBothMiceAndDirections() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [WheelChordDirection.up, .down] {
                let f = Fixture()
                let monitor = ScrollWheelChordMonitor(inputAllowed: { true },
                    log: Log(category: "volume-release-test", sink: RecordingLogSink()))
                monitor.onControlChange = { source, control, _ in
                    if control == .youtubeScrub { f.controller.begin(source: source) }
                }
                monitor.onClear = { source, _ in f.controller.cancel(source: source) }
                monitor.setActive(.youtubeScrub, for: source)
                let step = f.step(source, direction)
                XCTAssertTrue(f.controller.submit(step.control.youtubeVolumeAction(for: direction)!, step: step, inputTime: f.clock.now))
                monitor.setActive(nil, for: source)
                f.drain()
                XCTAssertEqual(f.requests.count, 1, "Normal release cannot drop the accepted last step")
                XCTAssertEqual(f.requests[0].action.percentagePoints, direction == .down ? 5 : -5)
                XCTAssertTrue(f.outcomes.isEmpty, "Local posting isn't player confirmation")
            }
        }
    }

    func testCancellationNewHoldLockFocusLifetimeAndNewInputPreventQueuedDispatch() {
        for source in [MouseSource.corsair, .razer] {
            for change in 0..<7 {
                let f = Fixture()
                f.controller.begin(source: source)
                XCTAssertTrue(f.submit(source))
                switch change {
                case 0: f.controller.cancel(source: source)
                case 1: f.controller.begin(source: source)
                case 2: f.allowed = false
                case 3: f.context = .init(processIdentifier: 2, launchedAt: Date(timeIntervalSince1970: 4), inputCounters: [1, 2, 3, 4])
                case 4: f.context = .init(processIdentifier: 1, launchedAt: Date(timeIntervalSince1970: 5), inputCounters: [1, 2, 3, 4])
                case 5: f.context = .init(processIdentifier: 1, launchedAt: Date(timeIntervalSince1970: 4), inputCounters: [1, 2, 3, 5])
                default: f.context = nil
                }
                f.drain()
                XCTAssertTrue(f.requests.isEmpty)
            }
        }
    }

    func testActualMonitorTeardownCancelsInsteadOfLookingLikeOrdinaryRelease() {
        for source in [MouseSource.corsair, .razer] {
            let f = Fixture()
            let monitor = ScrollWheelChordMonitor(inputAllowed: { true },
                log: Log(category: "volume-cancel-test", sink: RecordingLogSink()))
            monitor.onClear = { source, _ in f.controller.cancel(source: source) }
            monitor.setActive(.youtubeScrub, for: source)
            f.controller.begin(source: source)
            XCTAssertTrue(f.submit(source))
            monitor.clearAll()
            f.drain()
            XCTAssertTrue(f.requests.isEmpty)
            XCTAssertFalse(f.scheduler.isRunning)
        }
    }

    func testUnrelatedTypingDuringOriginalVolumeHoldKeepsTheAcceptedStep() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [WheelChordDirection.up, .down] {
                let f = Fixture()
                f.holdIsActive = true
                f.controller.begin(source: source)
                XCTAssertTrue(f.submit(source, direction: direction))
                f.context = .init(processIdentifier: 1, launchedAt: Date(timeIntervalSince1970: 4), inputCounters: [2, 2, 3, 4])
                f.drain()
                XCTAssertEqual(f.requests.count, 1, "Unrelated typing must not interrupt the same held control")
                XCTAssertEqual(f.requests.first?.action.percentagePoints, direction == .down ? 5 : -5)
            }
        }
    }

    func testReleasedStepStillRefusesNewTypingAndAnActiveHoldCannotBypassHardGuards() {
        for source in [MouseSource.corsair, .razer] {
            for invalidation in 0..<5 {
                let f = Fixture()
                f.holdIsActive = true
                f.controller.begin(source: source)
                XCTAssertTrue(f.submit(source))
                switch invalidation {
                case 0:
                    f.holdIsActive = false
                    f.context = .init(processIdentifier: 1, launchedAt: Date(timeIntervalSince1970: 4), inputCounters: [2, 2, 3, 4])
                case 1: f.allowed = false
                case 2: f.controller.cancel(source: source)
                case 3: f.controller.begin(source: source)
                default: f.clock.advance(by: 2)
                }
                f.drain()
                XCTAssertTrue(f.requests.isEmpty, "Hold state cannot bypass release/new input, session/mode, cancelled/new generation or original expiry")
            }
        }
    }

    func testOriginalAgeIsPreservedAndStaleFutureOrNonfiniteInputIsRejected() {
        let f = Fixture()
        f.controller.begin(source: .corsair)
        XCTAssertTrue(f.submit(.corsair, inputTime: 9.5))
        f.drain()
        XCTAssertEqual(f.requests[0].issuedAt, 999_500)
        XCTAssertEqual(Set(f.requests[0].userInfo.keys), ["protocolVersion", "requestId", "issuedAt"])
        for time in [8, 10.001, Double.nan, .infinity, -.infinity] {
            XCTAssertFalse(f.submit(.corsair, inputTime: time))
        }
        XCTAssertEqual(f.requests.count, 1)
    }

    func testQueueExpiryDoesNotSendAndReceiptTimeoutNeverRetries() {
        let stale = Fixture()
        stale.controller.begin(source: .corsair)
        XCTAssertTrue(stale.submit(.corsair))
        stale.clock.advance(by: 2)
        stale.drain()
        XCTAssertTrue(stale.requests.isEmpty)
        XCTAssertEqual(stale.outcomes, [.notSent("stale-request")])
        XCTAssertFalse(stale.scheduler.isRunning)

        let sent = Fixture()
        sent.controller.begin(source: .razer)
        XCTAssertTrue(sent.submit(.razer))
        sent.drain()
        sent.reply(state: "accepted")
        XCTAssertTrue(sent.outcomes.isEmpty)
        sent.clock.advance(by: 2)
        sent.scheduler.fire(times: 4)
        XCTAssertEqual(sent.outcomes, [.unconfirmed("receipt-timeout")])
        sent.reply(state: "confirmed")
        sent.drain()
        XCTAssertEqual(sent.requests.count, 1)
        XCTAssertEqual(sent.outcomes.count, 1)
    }

    func testConfirmedRequiresBothCapabilitiesAndActualPlayerFields() {
        let f = Fixture()
        f.controller.begin(source: .razer)
        XCTAssertTrue(f.submit(.razer))
        f.drain()
        for field in ["volumePercent", "muted", "paused"] {
            f.reply(state: "confirmed") { $0[field] = nil }
        }
        f.reply(state: "confirmed") { $0["capabilities"] = [YouTubeVolumeController.receiptCapability] }
        f.reply(state: "confirmed") { $0["volumePercent"] = true }
        f.reply(state: "confirmed") { $0["volumePercent"] = 101 }
        f.reply(state: "confirmed") { $0["volumePercent"] = Double.nan }
        f.reply(state: "confirmed") { $0["muted"] = 1 }
        f.reply(state: "confirmed") { $0["paused"] = "true" }
        XCTAssertTrue(f.outcomes.isEmpty)
        f.reply(state: "confirmed")
        XCTAssertEqual(f.outcomes, [.confirmed(.init(volumePercent: 0, muted: true, paused: true))])
        f.reply(state: "confirmed")
        XCTAssertEqual(f.outcomes.count, 1)
        XCTAssertFalse(f.scheduler.isRunning)
    }

    func testMalformedMismatchedAndUnknownReceiptsCannotConfirm() {
        let f = Fixture()
        f.controller.begin(source: .corsair)
        XCTAssertTrue(f.submit(.corsair))
        f.drain()
        let edits: [(inout [String: Any]) -> Void] = [
            { $0["protocolVersion"] = true }, { $0["protocolVersion"] = 2 },
            { $0["requestId"] = UUID().uuidString }, { $0["issuedAt"] = 999_999 },
            { $0["issuedAt"] = true }, { $0["volumeDeltaPercent"] = -5 },
            { $0["volumeDeltaPercent"] = 10 }, { $0["state"] = "success" },
            { $0["reason"] = String(repeating: "x", count: 161) },
            { $0["capabilities"] = [] }, { $0["extra"] = "unexpected" },
        ]
        for edit in edits { f.reply(state: "confirmed", edit: edit) }
        XCTAssertTrue(f.outcomes.isEmpty)
        f.reply(state: "confirmed")
        XCTAssertEqual(f.outcomes.count, 1)
    }

    func testRejectedUnavailableAndUncertainResultsAreTerminalWithoutReplay() {
        for state in ["rejected", "unavailable", "unconfirmed"] {
            let f = Fixture()
            f.controller.begin(source: .corsair)
            XCTAssertTrue(f.submit(.corsair))
            f.drain()
            f.reply(state: state)
            XCTAssertEqual(f.outcomes, [state == "unconfirmed" ? .unconfirmed("fixture") : .notSent("fixture")])
            f.reply(state: "confirmed")
            f.clock.advance(by: 3)
            f.scheduler.fire()
            XCTAssertEqual(f.requests.count, 1)
            XCTAssertEqual(f.outcomes.count, 1)
        }
    }

    func testFailedPostCannotLookLikeConfirmationAndIndependentSourcesDoNotCancelEachOther() {
        let f = Fixture()
        f.postSucceeds = false
        f.controller.begin(source: .corsair)
        XCTAssertTrue(f.submit(.corsair))
        f.controller.begin(source: .razer)
        f.drain()
        XCTAssertEqual(f.requests.count, 1)
        XCTAssertEqual(f.outcomes, [.notSent("notification-failed")])
        XCTAssertFalse(f.scheduler.isRunning)
    }

    func testRepeatedQueueCallbackAndRetiredReceiptNeverApplyTwice() {
        let f = Fixture()
        f.controller.begin(source: .corsair)
        XCTAssertTrue(f.submit(.corsair))
        let queued = f.queued[0]
        queued()
        queued()
        XCTAssertEqual(f.requests.count, 1)
        f.reply(state: "accepted")
        XCTAssertTrue(f.outcomes.isEmpty)
        f.controller.cancel(source: .corsair)
        f.reply(state: "confirmed")
        queued()
        XCTAssertTrue(f.outcomes.isEmpty)
        XCTAssertEqual(f.requests.count, 1)
    }

    func testBoundedQueuePreservesEveryAcceptedAlternatingStepWithoutMultiplying() {
        let f = Fixture()
        f.controller.begin(source: .corsair)
        for index in 0..<64 {
            XCTAssertTrue(f.submit(.corsair, direction: index.isMultiple(of: 2) ? .down : .up))
        }
        XCTAssertFalse(f.submit(.corsair))
        f.drain()
        XCTAssertEqual(f.requests.count, 64)
        XCTAssertEqual(Set(f.requests.map(\.requestId)).count, 64)
        XCTAssertEqual(f.requests.map { $0.action.percentagePoints }, (0..<64).map { $0.isMultiple(of: 2) ? 5 : -5 })
        f.controller.cancelAll()
        f.clock.advance(by: 5)
        f.scheduler.fire()
        XCTAssertTrue(f.outcomes.isEmpty)
    }

    @MainActor private final class Fixture {
        let clock = ManualClock(now: 10)
        let scheduler = ManualTickScheduler()
        var allowed = true
        var holdIsActive = false
        var postSucceeds = true
        var context: YouTubeVolumeController.InputContext? = .init(processIdentifier: 1,
            launchedAt: Date(timeIntervalSince1970: 4), inputCounters: [1, 2, 3, 4])
        var queued: [() -> Void] = []
        var requests: [YouTubeVolumeController.Request] = []
        var outcomes: [YouTubeVolumeController.Outcome] = []
        lazy var controller: YouTubeVolumeController = {
            let controller = YouTubeVolumeController(scheduler: scheduler, clock: clock, wallTime: { 1_000 },
                inputAllowed: { [unowned self] _ in allowed }, hasActiveVolumeHold: { [unowned self] _ in holdIsActive },
                inputContext: { [unowned self] in context },
                enqueue: { [unowned self] in queued.append($0) },
                post: { [unowned self] request in requests.append(request); return postSucceeds }, notificationCenter: nil)
            controller.onCompletion = { [unowned self] _, _, outcome in outcomes.append(outcome) }
            return controller
        }()

        func step(_ source: MouseSource, _ direction: WheelChordDirection = .down) -> WheelChordStateMachine.Step {
            .init(source: source, control: .youtubeVolume, direction: direction, detentCount: 1)
        }

        func submit(_ source: MouseSource, direction: WheelChordDirection = .down, inputTime: TimeInterval? = nil) -> Bool {
            let step = step(source, direction)
            return controller.submit(step.control.youtubeVolumeAction(for: direction)!, step: step, inputTime: inputTime ?? clock.now)
        }

        func drain() { let actions = queued; queued.removeAll(); actions.forEach { $0() } }

        func reply(state: String, edit: (inout [String: Any]) -> Void = { _ in }) {
            guard let request = requests.first else { return XCTFail("No request") }
            var info: [String: Any] = ["protocolVersion": 1, "requestId": request.requestId.uuidString,
                "issuedAt": request.issuedAt, "volumeDeltaPercent": request.action.percentagePoints,
                "state": state, "reason": "fixture", "capabilities": [YouTubeVolumeController.receiptCapability, YouTubeVolumeController.playerCapability],
                "volumePercent": 0.0, "muted": true, "paused": true]
            edit(&info)
            controller.receive(info)
        }
    }
}
