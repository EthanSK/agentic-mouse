// Verify physical hold ownership without input, a receiver, or a Git index. — GPT-6.1 Sol
import Foundation
import XCTest
@testable import ScimitarKit

final class VSCodePhysicalHoldTests: XCTestCase {
    func testImmediateEyesHasNoTimerAndQuickReleaseFinishesOnlyItsAtomicPreview() {
        for source in MouseSource.allCases.filter(\.isPhysicalAdapter) {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for scope in [VSCodeNavigationCommand.Scope.defaultLayer, .enteredVSCode] {
                    let clock = ManualClock(), scheduler = ManualTickScheduler()
                    let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: scheduler)
                    var commands: [VSCodeModeCommand] = []
                    var wheel: [Bool] = []
                    subject.onStageHoldReadyChange = { _ = subject.emitPhysicalCommand($0 ? .stageHoldReady : .stageHoldClear) }
                    subject.onStageRangeWheelReadyChange = { wheel.append($0) }
                    func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
                        .init(source: source, direction: direction, event: event, scope: scope, initialEyes: true)
                    }
                    XCTAssertTrue(subject.handlePhysicalNavigation(edge(.press), inputTime: clock.now,
                        hasTapNavigation: false, allowed: { true }) { commands.append($0); _ = $1 })
                    XCTAssertTrue(subject.isStageHoldReady)
                    XCTAssertFalse(scheduler.isRunning, "Default-off must never start a hold timer")
                    XCTAssertEqual(commands, [direction == .next ? .beginNextEyesHold : .beginPreviousEyesHold, .stageHoldReady])
                    clock.advance(by: 0.01)
                    XCTAssertTrue(subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                        hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail("Release cannot replace the captured emitter") })
                    XCTAssertEqual(commands, [direction == .next ? .beginNextEyesHold : .beginPreviousEyesHold,
                        .stageHoldReady, direction == .next ? .finishNextChangeHold : .finishPreviousChangeHold, .stageHoldClear])
                    XCTAssertEqual(wheel, [true, false])
                    XCTAssertNil(subject.physicalHoldContext)
                    XCTAssertFalse(subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                        hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail("Duplicate release") })
                }
            }
        }
    }

    func testImmediateEyesRejectsMissingNativeAdmissionInsteadOfUsingLegacyFallback() {
        let subject = VSCodeModeGestureClassifier(clock: ManualClock(), scheduler: ManualTickScheduler())
        let command = VSCodeNavigationCommand(source: .corsair, direction: .next, event: .press,
                                             scope: .defaultLayer, initialEyes: false)
        XCTAssertFalse(subject.handlePhysicalNavigation(command, inputTime: 0,
            hasTapNavigation: false, allowed: { false }) { _, _ in XCTFail("Missing proof cannot fall back to a legacy begin") })
        XCTAssertNil(subject.physicalHoldContext)
    }

    func testOptionalTapUsesOriginalIngressThresholdAndKeepsBeginVariant() {
        for duration in [0.199, 0.200, 0.201] {
            for eyes in [false, true] {
                let clock = ManualClock(), scheduler = ManualTickScheduler()
                let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: scheduler)
                var commands: [VSCodeModeCommand] = []
                func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
                    .init(source: .razer, direction: .previous, event: event, scope: .enteredVSCode, initialEyes: eyes)
                }
                _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0,
                    hasTapNavigation: true, allowed: { true }) { commands.append($0); _ = $1 }
                XCTAssertEqual(scheduler.interval, 0.2)
                clock.advance(by: duration)
                _ = subject.handlePhysicalNavigation(edge(.release), inputTime: duration,
                    hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail("Preference is captured on down") }
                XCTAssertEqual(commands, [eyes ? .beginPreviousEyesHold : .beginPreviousChangeHold,
                    duration < 0.2 ? .cancelNavigationHold : .finishPreviousChangeHold])
            }
        }
    }

    func testCancelConsumesBothEarlyAndReadyHoldWithOneOrderedBoundary() {
        for immediate in [false, true] {
            let clock = ManualClock(), scheduler = ManualTickScheduler()
            let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: scheduler)
            var commands: [VSCodeModeCommand] = []
            subject.onStageHoldReadyChange = { _ = subject.emitPhysicalCommand($0 ? .stageHoldReady : .stageHoldClear) }
            func edge(_ event: VSCodeNavigationCommand.Event, eyes: Bool = true) -> VSCodeNavigationCommand {
                .init(source: .corsair, direction: .next, event: event, scope: .defaultLayer, initialEyes: eyes)
            }
            _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0,
                hasTapNavigation: !immediate, allowed: { true }) { commands.append($0); _ = $1 }
            clock.advance(by: 0.05)
            _ = subject.handlePhysicalNavigation(edge(.cancel, eyes: false), inputTime: clock.now,
                hasTapNavigation: !immediate, allowed: { true }) { _, _ in XCTFail() }
            let expected: [VSCodeModeCommand] = [.beginNextEyesHold] + (immediate ? [.stageHoldReady] : [])
                + (immediate ? [.cancelMouseHoldAndUndo, .stageHoldClear]
                    : [.cancelNavigationHold, .undoLastStageAndAdvance, .stageHoldClear])
            XCTAssertEqual(commands, expected)
            _ = subject.handlePhysicalNavigation(edge(.cancel), inputTime: clock.now,
                hasTapNavigation: !immediate, allowed: { true }) { _, _ in XCTFail() }
            clock.advance(by: 0.5)
            _ = subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                hasTapNavigation: !immediate, allowed: { true }) { _, _ in XCTFail() }
            scheduler.fire()
            XCTAssertEqual(commands, expected, "Undo/cancel stays consumed until release")
        }
    }

    func testInterruptedUndoAlreadyOwnsItsSingleTerminalClear() {
        for source: MouseSource in [.corsair, .razer] {
            for replace in [false, true] {
                let clock = ManualClock()
                let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: ManualTickScheduler())
                var outputs: [VSCodeModeCommand] = []
                subject.onStageHoldReadyChange = { _ = subject.emitPhysicalCommand($0 ? .stageHoldReady : .stageHoldClear) }
                func edge(_ direction: VSCodeStagePreviewDirection, _ event: VSCodeNavigationCommand.Event) {
                    let command = VSCodeNavigationCommand(source: source, direction: direction, event: event,
                                                          scope: .defaultLayer, initialEyes: true)
                    _ = subject.handlePhysicalNavigation(command, inputTime: clock.now, hasTapNavigation: false,
                                                         allowed: { true }) { output, _ in outputs.append(output) }
                    clock.advance(by: 0.03)
                }
                edge(.next, .press)
                edge(.next, .cancel)
                if replace { edge(.previous, .press) }
                else { subject.cancel() }
                XCTAssertEqual(outputs.filter { $0 == .stageHoldClear }.count, 1)
                XCTAssertEqual(outputs.filter { $0 == .cancelMouseHoldAndUndo }.count, 1)
            }
        }
    }

    func testSessionLossRejectsQueuedOldPressAndCannotRearmOnLateCallback() {
        let clock = ManualClock(), scheduler = ManualTickScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: scheduler)
        var allowed = true
        var commands: [VSCodeModeCommand] = []
        let press = VSCodeNavigationCommand(source: .razer, direction: .next, event: .press,
                                           scope: .defaultLayer, initialEyes: true)
        _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: true,
            allowed: { allowed }) { commands.append($0); _ = $1 }
        clock.advance(by: 0.1)
        allowed = false
        subject.cancel()
        allowed = true
        XCTAssertFalse(subject.handlePhysicalNavigation(press, inputTime: 0.05, hasTapNavigation: false,
            allowed: { allowed }) { _, _ in XCTFail("Queued pre-lock press") })
        scheduler.fire()
        XCTAssertFalse(subject.isStageHoldReady)
        XCTAssertNil(subject.physicalHoldContext)
        XCTAssertEqual(commands, [.beginNextEyesHold])
    }

    func testFactoryTapPreferenceIsOffAndExplicitOptInPersists() throws {
        let name = "AgenticMouse.VSCodeHoldTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = VSCodeNavigationPreferences(defaults: defaults)
        XCTAssertFalse(settings.hasTapNavigation)
        settings.hasTapNavigation = true
        XCTAssertTrue(VSCodeNavigationPreferences(defaults: defaults).hasTapNavigation)
        settings.hasTapNavigation = false
        XCTAssertFalse(VSCodeNavigationPreferences(defaults: defaults).hasTapNavigation)
    }

    func testPhysicalDecoderRejectsWrongNamespaceWandAndIncompleteEdges() throws {
        let press = VSCodeNavigationCommand(source: .corsair, direction: .next, event: .press,
                                           scope: .defaultLayer, initialEyes: true)
        let data = try JSONEncoder().encode(press)
        XCTAssertEqual(try VSCodeNavigationCommand.decode(data), press)
        for (key, value) in [("command", "other" as Any), ("source", "wand"),
                             ("event", "repeat"), ("initialEyes", "true")] {
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            json[key] = value
            XCTAssertThrowsError(try VSCodeNavigationCommand.decode(JSONSerialization.data(withJSONObject: json)))
        }
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "scope")
        XCTAssertThrowsError(try VSCodeNavigationCommand.decode(JSONSerialization.data(withJSONObject: json)))
    }

    func testPartnerCannotCancelImmediateReadinessOrRestartItsDeadline() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                let clock = ManualClock(), timer = ManualTickScheduler()
                let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                let modifier = VSCodeStagePreviewModifierState()
                subject.onStageRangeWheelReadyChange = { ready in
                    if ready { modifier.activateDefaultForReadyStage(source: source, appSpecificModeActive: false) }
                }
                let press = VSCodeNavigationCommand(source: source, direction: direction, event: .press,
                                                   scope: .defaultLayer, initialEyes: true)
                var outputs: [VSCodeModeCommand] = []
                _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: false,
                    allowed: { true }) { outputs.append($0); _ = $1 }
                clock.advance(by: 0.02)
                // The physical partner uses the modifier state, not the wand's
                // momentary adjacency API. Both cells share this toggle command.
                XCTAssertEqual(modifier.handle(.init(source: source),
                    whileStageRangeActive: subject.isStageHoldReady), false)
                XCTAssertFalse(modifier.isActive(for: source))
                XCTAssertTrue(subject.isStageHoldReady)
                XCTAssertFalse(timer.isRunning)
                XCTAssertEqual(outputs.count, 1, "The partner neither replays BEGIN nor adds another timer")
            }
        }
    }

    func testWrongSourceDirectionScopeAndVariantCannotFinishCapturedHold() {
        let clock = ManualClock(), timer = ManualTickScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
        var outputs: [VSCodeModeCommand] = []
        let press = VSCodeNavigationCommand(source: .corsair, direction: .next, event: .press,
                                           scope: .defaultLayer, initialEyes: true)
        _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: false,
            allowed: { true }) { outputs.append($0); _ = $1 }
        clock.advance(by: 0.05)
        let invalid: [VSCodeNavigationCommand] = [
            .init(source: .razer, direction: .next, event: .release, scope: .defaultLayer, initialEyes: true),
            .init(source: .corsair, direction: .previous, event: .release, scope: .defaultLayer, initialEyes: true),
            .init(source: .corsair, direction: .next, event: .release, scope: .enteredVSCode, initialEyes: true),
            .init(source: .corsair, direction: .next, event: .release, scope: .defaultLayer, initialEyes: false)]
        for edge in invalid {
            XCTAssertFalse(subject.handlePhysicalNavigation(edge, inputTime: clock.now,
                hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail() })
            XCTAssertTrue(subject.isStageHoldReady)
        }
        XCTAssertEqual(outputs, [.beginNextEyesHold])
    }

    func testReentrantBeginFailureAndReadyFailureCannotArmTheWheel() {
        for failAtReady in [false, true] {
            let clock = ManualClock(), timer = ManualTickScheduler()
            let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
            var wheel: [Bool] = []
            subject.onStageRangeWheelReadyChange = { wheel.append($0) }
            if failAtReady { subject.onStageHoldReadyChange = { if $0 { subject.cancel() } } }
            let press = VSCodeNavigationCommand(source: .razer, direction: .previous, event: .press,
                                               scope: .enteredVSCode, initialEyes: true)
            _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: false,
                allowed: { true }) { _, _ in if !failAtReady { subject.cancel() } }
            XCTAssertNil(subject.physicalHoldContext)
            XCTAssertFalse(subject.isStageHoldReady)
            XCTAssertFalse(timer.isRunning)
            XCTAssertFalse(wheel.contains(true))
        }
    }

    func testHostOrForegroundLossCannotSendTerminalOutputToAReplacementOwner() {
        let clock = ManualClock(), timer = ManualTickScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
        var admitted = true
        var outputs: [VSCodeModeCommand] = []
        let press = VSCodeNavigationCommand(source: .corsair, direction: .next, event: .press,
                                           scope: .defaultLayer, initialEyes: true)
        _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: false,
            allowed: { admitted }) { outputs.append($0); _ = $1 }
        admitted = false; clock.advance(by: 0.01)
        let release = VSCodeNavigationCommand(source: .corsair, direction: .next, event: .release,
                                             scope: .defaultLayer, initialEyes: true)
        XCTAssertFalse(subject.handlePhysicalNavigation(release, inputTime: clock.now,
            hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail("New owner cannot replace captured admission") })
        XCTAssertEqual(outputs, [.beginNextEyesHold])
        XCTAssertNil(subject.physicalHoldContext)
        XCTAssertFalse(subject.isStageHoldReady)
    }

    func testOldQueuedReleaseCannotFinishANewerSameDirectionHold() {
        let clock = ManualClock(), timer = ManualTickScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
        var outputs: [VSCodeModeCommand] = []
        func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
            .init(source: .razer, direction: .next, event: event, scope: .defaultLayer, initialEyes: true)
        }
        _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0, hasTapNavigation: false,
            allowed: { true }) { outputs.append($0); _ = $1 }
        clock.set(0.01)
        _ = subject.handlePhysicalNavigation(edge(.release), inputTime: 0.01, hasTapNavigation: false,
            allowed: { true }) { _, _ in XCTFail() }
        clock.set(0.02)
        _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0.02, hasTapNavigation: false,
            allowed: { true }) { outputs.append($0); _ = $1 }
        XCTAssertFalse(subject.handlePhysicalNavigation(edge(.release), inputTime: 0.01, hasTapNavigation: false,
            allowed: { true }) { _, _ in XCTFail() })
        XCTAssertEqual(outputs, [.beginNextEyesHold, .finishNextChangeHold, .beginNextEyesHold])
        XCTAssertTrue(subject.isStageHoldReady)
    }

    func testLegacyTimerSurvivesThePartnerButNotAStaleScheduledGeneration() {
        let clock = ManualClock(), timer = RetainedCallbackScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
        let modifier = VSCodeStagePreviewModifierState()
        subject.onStageRangeWheelReadyChange = { ready in
            if ready { modifier.activateDefaultForReadyStage(source: .corsair, appSpecificModeActive: false) }
        }
        let press = VSCodeNavigationCommand(source: .corsair, direction: .next, event: .press,
                                           scope: .defaultLayer, initialEyes: true)
        _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: true,
            allowed: { true }) { _, _ in }
        let old = timer.lastHandler
        subject.cancel()
        _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: true,
            allowed: { true }) { _, _ in }
        clock.set(0.1)
        XCTAssertNil(modifier.handle(.init(source: .corsair), whileStageRangeActive: subject.isStageHoldReady))
        old?()
        XCTAssertFalse(subject.isStageHoldReady, "A queued callback cannot own a new hold, even at the same timestamp")
        clock.set(0.2)
        timer.lastHandler?()
        XCTAssertTrue(subject.isStageHoldReady, "The partner does not cancel or restart the original optional deadline")
        XCTAssertTrue(modifier.isActive(for: .corsair))
    }

    func testImmediateAdjacentChordRetainsQuickUndoButLateChordOnlyCancels() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for scope in [VSCodeNavigationCommand.Scope.defaultLayer, .enteredVSCode] {
                    for elapsed in [0.199, 0.200, 0.201] {
                        let clock = ManualClock(), timer = ManualTickScheduler()
                        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                        var outputs: [VSCodeModeCommand] = []
                        func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
                            .init(source: source, direction: direction, event: event, scope: scope, initialEyes: true)
                        }
                        subject.onStageHoldReadyChange = { _ = subject.emitPhysicalCommand($0 ? .stageHoldReady : .stageHoldClear) }
                        _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0, hasTapNavigation: false,
                            allowed: { true }) { outputs.append($0); _ = $1 }
                        clock.set(elapsed)
                        _ = subject.handlePhysicalNavigation(edge(.cancel), inputTime: elapsed,
                            hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail() }
                        let prefix: [VSCodeModeCommand] = [direction == .next ? .beginNextEyesHold : .beginPreviousEyesHold, .stageHoldReady]
                        let terminal: [VSCodeModeCommand] = elapsed < 0.2
                            ? [.cancelMouseHoldAndUndo, .stageHoldClear]
                            : [.cancelNavigationHold, .undoLastStageAndAdvance, .stageHoldClear]
                        XCTAssertEqual(outputs, prefix + terminal)
                        XCTAssertFalse(timer.isRunning, "Quick Undo classification adds no default timer")
                        _ = subject.handlePhysicalNavigation(edge(.cancel), inputTime: elapsed,
                            hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail() }
                        clock.advance(by: 1)
                        _ = subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                            hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail() }
                        XCTAssertEqual(outputs, prefix + terminal, "Duplicate chord and owner release are inert")
                    }
                }
            }
        }
    }

    func testCapturedOwnerCanBeCancelledAcrossDefaultAndEnteredVSCodeWithoutRetargeting() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for original in [VSCodeNavigationCommand.Scope.defaultLayer, .enteredVSCode] {
                    let current: VSCodeNavigationCommand.Scope = original == .defaultLayer ? .enteredVSCode : .defaultLayer
                    let clock = ManualClock(), timer = ManualTickScheduler()
                    let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                    var outputs: [VSCodeModeCommand] = []
                    var owners: [VSCodeNavigationCommand.Scope] = []
                    let press = VSCodeNavigationCommand(source: source, direction: direction, event: .press,
                                                       scope: original, initialEyes: true)
                    _ = subject.handlePhysicalNavigation(press, inputTime: 0, hasTapNavigation: false,
                        allowed: { true }) { outputs.append($0); owners.append($1.press.scope) }
                    clock.set(0.1)
                    let cancel = VSCodeNavigationCommand(source: source, direction: direction, event: .cancel,
                                                        scope: current, initialEyes: false)
                    XCTAssertTrue(subject.handlePhysicalNavigation(cancel, inputTime: clock.now,
                        hasTapNavigation: false, allowed: { false }) { _, _ in XCTFail("Current page cannot replace captured delivery") })
                    XCTAssertEqual(outputs, [direction == .next ? .beginNextEyesHold : .beginPreviousEyesHold, .cancelMouseHoldAndUndo])
                    XCTAssertEqual(owners, [original, original])
                    XCTAssertFalse(timer.isRunning)
                }
            }
        }
    }
}

private final class RetainedCallbackScheduler: TickScheduler {
    var isRunning = false
    var lastHandler: (() -> Void)?
    func start(interval: TimeInterval, handler: @escaping () -> Void) {
        isRunning = true; lastHandler = handler
    }
    func stop() { isRunning = false }
}
