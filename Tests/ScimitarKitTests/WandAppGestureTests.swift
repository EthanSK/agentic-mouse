import XCTest
@testable import ScimitarKit

final class WandAppGestureTests: XCTestCase {
    func testAlternatingStrokesAreIndependentOfRateAndDirection() {
        for axis in WandGestureAxis.allCases {
            for rate in [30, 60, 120, 240] {
                for sign in [-1.0, 1] {
                    var recognizer = WandAppGestureRecognizer()
                    let items = WandGestureAxis.allCases.map { WandGestureBinding(axis: $0) }
                    var hits = [WandGestureAxis]()
                    for sample in 0...rate * 2 {
                        let t = Double(sample) / Double(rate)
                        let distance = sign * 13.0 * abs(sin(t * .pi * 1.5))
                        let noise = sin(79 * t) * 0.6
                        let point = WandAngularOffset(x: distance * axis.vector.x + noise, y: distance * axis.vector.y - noise)
                        if let action = recognizer.move(to: point, at: t, bindings: items) { hits.append(action.axis) }
                    }
                    XCTAssertEqual(hits, Array(repeating: axis, count: 5), "\(axis) \(rate) \(sign)")
                }
            }
        }
    }

    func testSettingsResolveLiveActionsRejectConflictsAndRememberRemoval() throws {
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let initial = try XCTUnwrap(WandGestureLibrary.load(from: defaults))
        var binding = try XCTUnwrap(initial.enabled(in: .codex).first)
        XCTAssertTrue(binding.action?.cyclesSpeed == true)
        XCTAssertFalse(WandGestureLibrary(items: [binding, .init()]).save(to: defaults))
        binding.length = .long
        binding.enabled = false
        var other = WandGestureBinding(app: .chrome, actionID: "missing")
        XCTAssertFalse(WandGestureLibrary(items: [other]).save(to: defaults))
        for app in AppSpecificTarget.allCases {
            let choices = WandGestureAction.actions(for: app)
            XCTAssertFalse(choices.isEmpty, app.rawValue)
            XCTAssertEqual(Set(choices.map(\.id)).count, choices.count, app.rawValue)
            for action in choices {
                XCTAssertTrue(app.definition.legend.contains { $0.cell == action.cell }, action.id)
            }
        }
        other.actionID = try XCTUnwrap(WandGestureAction.actions(for: .chrome).first?.id)
        let saved = WandGestureLibrary(items: [binding, other])
        XCTAssertTrue(saved.save(to: defaults))
        XCTAssertEqual(WandGestureLibrary.load(from: defaults), saved)
        XCTAssertTrue(saved.enabled(in: .codex).isEmpty)
        XCTAssertTrue(WandGestureLibrary(items: []).save(to: defaults))
        XCTAssertTrue(WandGestureLibrary.load(from: defaults)?.items.isEmpty == true)
        defaults.set(Data("broken".utf8), forKey: "wand.currentApp.gestures.v1")
        XCTAssertNil(WandGestureLibrary.load(from: defaults))
    }

    func testOnlyPairedNavigationAndMotionCanCarryLiveEvidence() throws {
        func decode(_ phase: String, _ fields: String) throws -> WandPersistentCommand? {
            try WandPersistentCommand.decodeIfPresent(Data("""
            {"command":"agentic_mouse_wand_control","version":1,"phase":"\(phase)","id":"gesture-1234","seq":1\(fields)}
            """.utf8))
        }
        let good = #","gestureRun":9,"gestureSent":103.5"#
        for phase in ["motion", "navigate"] {
            XCTAssertEqual(try decode(phase, good)?.gesturePair, .init(run: 9, sent: 103.5))
            XCTAssertNil(try decode(phase, "")?.gesturePair)
            for bad in ["true","0","0.5","-1","2147483648"] {
                XCTAssertThrowsError(try decode(phase, good.replacingOccurrences(of: "9", with: bad)))
            }
            XCTAssertThrowsError(try decode(phase, #","gestureRun":1"#))
        }
        for phase in ["open","hover","appSpecific","choose","park","release","press"] {
            XCTAssertThrowsError(try decode(phase, good))
        }
    }

    func testNoGestureFromReachingPausingJitterOrUnassignedAxes() {
        for points: [Double] in [[0, 8, 10, 21, 20, 20, 19], [0, 1, -1, 2, -3, 1], [0, 38, 0], [0, 12, 10, 9]] {
            var recognizer = WandAppGestureRecognizer()
            for (i,x) in points.enumerated() {
                XCTAssertNil(recognizer.move(to: .init(x: x, y: 0), at: Double(i)*0.03, bindings: [.init()]))
            }
        }
        var recognizer = WandAppGestureRecognizer()
        for i in 0..<40 {
            XCTAssertNil(recognizer.move(to: .init(x: 2, y: Double(i % 2)*12), at: Double(i)*0.05, bindings: [.init()]))
        }
        recognizer.reset()
        for (i,x) in [0.0, 15, 0].enumerated() {
            XCTAssertNil(recognizer.move(to: .init(x: x, y: 0), at: Double(i)*0.7, bindings: [.init()]))
        }
    }

    func testCurrentAppDispatchReleaseAndSafety() {
        for scenario in ["on","drop","stale","lostPark","focus","oneUp","off","refused","regrip","jitter","wrongApp","duplicate","touchGap"] {
            let clock = ManualClock(now: 100)
            let target = ModePickerCoordinator(lease: WandModeLease(), hud: RecordingModeHUDPresenter(),
                scheduler: ManualTickScheduler(), log: Log(category: "test",sink: NullLogSink()))
            var app: AppSpecificTarget = .codex
            target.resolveFrontmostApp = { FrontmostAppModeContext(target: app, displayName: app.displayName, bundleIdentifier: app.bundleIdentifier) }
            let control = WandPersistentController(target: target, scheduler: ManualTickScheduler(), clock: clock)
            control.setHUDAimPercent(125)
            var calls = 0, choices = 0
            var messages = [ModeHUDFeedback]()
            control.onUse = { _,_ in choices += 1 }
            control.appGestures = { WandGestureLibrary().enabled(in: $0) }
            control.sendGesture = { target, action in
                XCTAssertEqual(target, .codex); XCTAssertTrue(action.cyclesSpeed)
                calls += 1
                return scenario != "refused"
            }
            control.gestureFeedback = { messages.append($0) }
            func pair(_ run: Int = 1) -> WandPersistentCommand.GesturePair? {
                scenario == "off" ? nil : .init(run: run, sent: clock.now - (scenario == "stale" ? 0.5 : 0))
            }
            control.handle(.init(.appSpecific, id: "open-gesture"))
            control.handle(.init(.navigate, id: "hold-001", gesturePair: pair()))
            XCTAssertEqual(target.wandGestureApp, .codex)
            control.handle(.init(.motion, id: "hold-001", sequence: 1, x: 13, gesturePair: pair()))
            XCTAssertEqual(calls, 0)
            if scenario == "focus" { control.cancelAppGestures() }
            if scenario == "wrongApp" { app = .chrome; control.cancelAppGestures() }
            if scenario == "touchGap" { clock.advance(by: 0.35) }
            let second = WandPersistentCommand(.motion, id: "hold-001", sequence: scenario == "drop" ? 3 : 2,
                x: scenario == "jitter" ? 11 : 0, gesturePair: scenario == "oneUp" ? nil : pair(scenario == "regrip" ? 2 : 1))
            control.handle(second)
            if scenario == "duplicate" { control.handle(second) }
            if scenario == "on" {
                control.handle(.init(.qualify, id: "hold-001", sequence: 3))
                control.handle(.init(.motion, id: "hold-001", sequence: 4, x: 12, gesturePair: pair()))
                control.handle(.init(.motion, id: "hold-001", sequence: 5, x: 0, gesturePair: nil))
            }
            XCTAssertTrue(control.isOpen, "Recognition, repeat and partial release keep the HUD open")
            if scenario != "lostPark" {
                control.handle(.init(.park, id: "hold-001", sequence: 6))
                XCTAssertEqual(control.isOpen, !["on", "duplicate"].contains(scenario), scenario)
            }
            control.handle(.init(.choose, id: "end-0001"))
            if ["on","duplicate","lostPark"].contains(scenario) {
                XCTAssertFalse(control.isOpen)
                XCTAssertFalse(target.isActive)
            }
            let expected = scenario == "on" ? 2 : ["lostPark","refused","duplicate"].contains(scenario) ? 1 : 0
            XCTAssertEqual(calls, expected, scenario)
            XCTAssertEqual(messages.count, expected, scenario)
            if expected > 0 { XCTAssertEqual(choices, 0, scenario) }
            if scenario == "refused" { XCTAssertEqual(messages.last?.tone, .notConfirmed) }
            if scenario == "on" { XCTAssertEqual(messages.last?.message, "Cycle speed sent ×2") }
        }
    }

    func testSuccessfulGestureOnlyDismissesItsOwnCurrentAppHold() {
        for scenario in ["single", "oneUp", "regrip", "retry", "cancel", "newPage", "blocked"] {
            let clock = ManualClock(now: 10)
            let target = ModePickerCoordinator(lease: WandModeLease(), hud: RecordingModeHUDPresenter(),
                scheduler: ManualTickScheduler(), log: Log(category: "test", sink: NullLogSink()))
            target.resolveFrontmostApp = { .init(target: .codex, displayName: "Codex", bundleIdentifier: AppSpecificTarget.codex.bundleIdentifier) }
            let control = WandPersistentController(target: target, scheduler: ManualTickScheduler(), clock: clock)
            var sent = 0, choices = 0, contexts = [Bool]()
            control.onContext = { contexts.append($0) }
            control.onUse = { _,_ in choices += 1 }
            control.appGestures = { WandGestureLibrary().enabled(in: $0) }
            control.sendGesture = { _,_ in
                sent += 1
                return scenario != "blocked" && sent == 1
            }
            let pair = WandPersistentCommand.GesturePair(run: 1, sent: clock.now)
            control.handle(.init(.appSpecific, id: "open-gesture"))
            control.handle(.init(.navigate, id: "hold-001", gesturePair: pair))
            control.handle(.init(.motion, id: "hold-001", sequence: 1, x: 14, gesturePair: pair))
            control.handle(.init(.motion, id: "hold-001", sequence: 2, x: 0, gesturePair: pair))
            XCTAssertEqual(sent, 1, scenario)
            // Either individual release removes the physical pair. The
            // Receiver sends a park for this ID only once both keys are up.
            if ["oneUp", "regrip"].contains(scenario) {
                control.handle(.init(.motion, id: "hold-001", sequence: 3, x: 15))
            }
            if scenario == "regrip" {
                control.handle(.init(.motion, id: "hold-001", sequence: 4, x: 15,
                    gesturePair: .init(run: 2, sent: clock.now)))
            }
            if scenario == "retry" {
                control.handle(.init(.motion, id: "hold-001", sequence: 3, x: 14, gesturePair: pair))
                XCTAssertEqual(sent, 2)
            }
            if scenario == "cancel" { control.cancelAppGestures() }
            if scenario == "newPage" { control.handle(.init(.appSpecific, id: "another-open")) }
            XCTAssertTrue(control.isOpen, scenario)
            control.handle(.init(.park, id: "hold-000", sequence: 5))
            XCTAssertTrue(control.isOpen, scenario)
            control.handle(.init(.park, id: "hold-001", sequence: 5))
            control.handle(.init(.park, id: "hold-001", sequence: 5))
            let stays = ["cancel", "newPage", "blocked"].contains(scenario)
            XCTAssertEqual(control.isOpen, stays, scenario)
            XCTAssertEqual(contexts.last, stays, scenario)
            XCTAssertEqual(choices, 0, scenario)
            XCTAssertEqual(sent, scenario == "retry" ? 2 : 1, scenario)
        }
    }

}
