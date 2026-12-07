// Replays accepted physical-hold interruptions without a receiver or Git input.
import XCTest
@testable import ScimitarKit

final class VSCodePhysicalHoldInterruptionTests: XCTestCase {
    func testCancellationStillRefusesLostSessionAccessibilityAndForeground() {
        for boundary in [
            VSCodePhysicalHoldAdmission(hasSessionAccess: false, hasAccessibility: true, hasOriginalForegroundTarget: true, hasSourceDevice: false),
            .init(hasSessionAccess: true, hasAccessibility: false, hasOriginalForegroundTarget: true, hasSourceDevice: false),
            .init(hasSessionAccess: true, hasAccessibility: true, hasOriginalForegroundTarget: false, hasSourceDevice: false),
        ] {
            for source in [MouseSource.corsair, .razer] {
                let clock = ManualClock(), timer = ManualTickScheduler()
                let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                var outputs: [VSCodeModeCommand] = []
                let press = VSCodeNavigationCommand(source: source, direction: .next,
                    event: .press, scope: .enteredVSCode, initialEyes: true)
                _ = subject.handlePhysicalNavigation(press, inputTime: 0,
                    hasTapNavigation: false, allowed: { true }, cancel: { _ in
                        if boundary.allowsCapturedCancellation { outputs.append(.cancelMouseHold) }
                    }) { outputs.append($0); _ = $1 }
                subject.cancel(); timer.fire()
                XCTAssertFalse(boundary.allowsInput)
                XCTAssertEqual(outputs, [.beginNextEyesHold])
                XCTAssertNil(subject.physicalHoldContext)
                XCTAssertFalse(timer.isRunning)
            }
        }
    }

    func testDeviceLossRetiresOnlyTheCapturedHoldWithoutAdmittingNewInput() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                let clock = ManualClock(), timer = ManualTickScheduler()
                let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                var present = true, outputs: [VSCodeModeCommand] = []
                func boundary() -> VSCodePhysicalHoldAdmission {
                    .init(hasSessionAccess: true, hasAccessibility: true,
                          hasOriginalForegroundTarget: true, hasSourceDevice: present)
                }
                let press = VSCodeNavigationCommand(source: source, direction: direction,
                    event: .press, scope: .defaultLayer, initialEyes: true)
                _ = subject.handlePhysicalNavigation(press, inputTime: 0,
                    hasTapNavigation: false, allowed: { boundary().allowsInput }, cancel: { _ in
                        if boundary().allowsCapturedCancellation { outputs.append(.cancelMouseHold) }
                    }) { outputs.append($0); _ = $1 }
                present = false // Real recovery callbacks publish absence before teardown.
                XCTAssertFalse(boundary().allowsInput)
                subject.cancel(); subject.cancel()
                XCTAssertEqual(outputs, [direction == .next ? .beginNextEyesHold : .beginPreviousEyesHold, .cancelMouseHold])
                XCTAssertFalse(subject.handlePhysicalNavigation(press, inputTime: 0,
                    hasTapNavigation: false, allowed: { boundary().allowsInput }) { _, _ in XCTFail("No absent-device BEGIN") })
                XCTAssertFalse(timer.isRunning)
            }
        }
    }

    func testQualifiedNativeImmediateEyesDoesNotDependOnTheKarabinerRouteBit() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for scope in [VSCodeNavigationCommand.Scope.defaultLayer, .enteredVSCode] {
                    let clock = ManualClock(), timer = ManualTickScheduler()
                    let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                    var outputs: [VSCodeModeCommand] = []
                    func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
                        .init(source: source, direction: direction, event: event, scope: scope, initialEyes: false)
                    }
                    XCTAssertTrue(subject.handlePhysicalNavigation(edge(.press), inputTime: 0,
                        hasTapNavigation: false, allowed: { true }) { outputs.append($0); _ = $1 })
                    XCTAssertEqual(subject.physicalHoldContext?.press.initialEyes, false,
                        "The original raw metadata is retained for exact release pairing")
                    XCTAssertEqual(subject.physicalHoldContext?.startsInEyes, true)
                    XCTAssertTrue(subject.isStageHoldReady)
                    XCTAssertFalse(timer.isRunning)
                    clock.advance(by: 0.01)
                    let wrongEcho = VSCodeNavigationCommand(source: source, direction: direction,
                        event: .release, scope: scope, initialEyes: true)
                    XCTAssertFalse(subject.handlePhysicalNavigation(wrongEcho, inputTime: clock.now,
                        hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail() })
                    XCTAssertTrue(subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                        hasTapNavigation: false, allowed: { false }) { _, _ in XCTFail() })
                    XCTAssertEqual(outputs, [direction == .next ? .beginNextEyesHold : .beginPreviousEyesHold,
                        direction == .next ? .finishNextChangeHold : .finishPreviousChangeHold])
                }
            }
        }
    }

    func testRepeatedDownCannotInventANewGenerationAfterAPageOrProofVariantChange() {
        let clock = ManualClock(), timer = ManualTickScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
        var outputs: [VSCodeModeCommand] = []
        let press = VSCodeNavigationCommand(source: .corsair, direction: .next,
            event: .press, scope: .defaultLayer, initialEyes: true)
        _ = subject.handlePhysicalNavigation(press, inputTime: 0,
            hasTapNavigation: false, allowed: { true }) { outputs.append($0); _ = $1 }
        let owner = subject.physicalHoldContext
        clock.advance(by: 0.01)
        let repeated = VSCodeNavigationCommand(source: .corsair, direction: .next,
            event: .press, scope: .enteredVSCode, initialEyes: false)
        _ = subject.handlePhysicalNavigation(repeated, inputTime: clock.now,
            hasTapNavigation: true, allowed: { true }) { _, _ in XCTFail("No second physical press exists") }
        XCTAssertEqual(subject.physicalHoldContext, owner)
        XCTAssertEqual(outputs, [.beginNextEyesHold])
        XCTAssertFalse(timer.isRunning)
    }

    func testAcceptedHoldTeardownSendsAnExplicitNonGitCancellation() {
        let clock = ManualClock(), timer = ManualTickScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
        var commands: [VSCodeModeCommand] = []
        let press = VSCodeNavigationCommand(source: .corsair, direction: .next,
            event: .press, scope: .enteredVSCode, initialEyes: true)
        _ = subject.handlePhysicalNavigation(press, inputTime: 0,
            hasTapNavigation: false, allowed: { true },
            cancel: { _ in commands.append(.cancelMouseHold) }) { commands.append($0); _ = $1 }
        subject.cancel()
        XCTAssertEqual(commands.map(\.rawValue), ["beginNextEyesHold", "cancelMouseHold"],
            "Local teardown must retire the accepted receiver hold without FINISH or Undo")
        subject.cancel()
        XCTAssertEqual(commands.count, 2, "Cancellation is generation-owned and sent at most once")
    }

    func testProofLossUsesCapturedCancelOnlyAndNeverFinishOrUndo() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for scope in [VSCodeNavigationCommand.Scope.defaultLayer, .enteredVSCode] {
                    for canProveOriginalOwner in [false, true] {
                        let clock = ManualClock(), timer = ManualTickScheduler()
                        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                        var admitted = true, commands: [VSCodeModeCommand] = []
                        func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
                            .init(source: source, direction: direction, event: event, scope: scope, initialEyes: true)
                        }
                        _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0,
                            hasTapNavigation: false, allowed: { admitted }, cancel: { context in
                                XCTAssertEqual(subject.physicalHoldContext, context)
                                if canProveOriginalOwner { commands.append(.cancelMouseHold) }
                            }) { commands.append($0); _ = $1 }
                        admitted = false
                        clock.advance(by: 0.1)
                        XCTAssertFalse(subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                            hasTapNavigation: false, allowed: { true }) { _, _ in XCTFail("Cannot substitute a new owner") })
                        subject.cancel(); timer.fire()
                        XCTAssertEqual(commands.map(\.rawValue),
                            [direction == .next ? "beginNextEyesHold" : "beginPreviousEyesHold"]
                            + (canProveOriginalOwner ? ["cancelMouseHold"] : []))
                        XCTAssertNil(subject.physicalHoldContext)
                        XCTAssertFalse(timer.isRunning)
                    }
                }
            }
        }
    }

    func testOptionalReadinessAndStageDoubleClickUseOneIndependentSchedule() {
        for releaseBeforeStageDeadline in [false, true] {
            let clock = ManualClock(), timer = ManualTickScheduler()
            let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
            var commands: [VSCodeModeCommand] = []
            func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
                .init(source: .razer, direction: .previous, event: event, scope: .enteredVSCode, initialEyes: true)
            }
            _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0,
                hasTapNavigation: true, allowed: { true }) { commands.append($0); _ = $1 }
            clock.advance(by: 0.05)
            subject.handlePress(action: .stageAndNext) { commands.append($0) }
            XCTAssertEqual(timer.interval!, 0.15, accuracy: 0.0001)
            clock.set(0.2); timer.fire()
            XCTAssertTrue(subject.isStageHoldReady)
            XCTAssertEqual(commands, [.beginPreviousEyesHold])
            if releaseBeforeStageDeadline {
                clock.set(0.25)
                _ = subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                    hasTapNavigation: true, allowed: { true }) { _, _ in XCTFail() }
            }
            XCTAssertTrue(timer.isRunning, "Owner readiness/release cannot discard a separate Stage click")
            clock.set(0.35); timer.fire()
            XCTAssertEqual(commands, [.beginPreviousEyesHold]
                + (releaseBeforeStageDeadline ? [.finishPreviousChangeHold] : []) + [.stageAndNext])
            XCTAssertFalse(timer.isRunning)
        }
    }

    func testStaleWheelAndPlayHaveNoAuthorityOverTheCurrentHold() {
        let clock = ManualClock(now: 2), timer = ManualTickScheduler()
        let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
        let press = VSCodeNavigationCommand(source: .corsair, direction: .next,
            event: .press, scope: .defaultLayer, initialEyes: true)
        _ = subject.handlePhysicalNavigation(press, inputTime: 2,
            hasTapNavigation: false, allowed: { true }) { _, _ in }
        let owner = subject.physicalHoldContext
        clock.set(3)
        for input in [1.9, 2.0, 3.01, .nan] {
            XCTAssertFalse(subject.acceptsPhysicalInput(at: input, maxAge: 0.75))
        }
        XCTAssertFalse(subject.acceptsPhysicalInput(at: 1.9, maxAge: .infinity))
        XCTAssertTrue(subject.acceptsPhysicalInput(at: 2, maxAge: .infinity))
        XCTAssertTrue(subject.acceptsPhysicalInput(at: 2.9, maxAge: 0.75))
        XCTAssertEqual(subject.physicalHoldContext, owner)
        XCTAssertTrue(subject.isStageHoldReady)
    }

    func testUnrelatedEnteredPageActionsKeepThePhysicalOwnerUntilItsRelease() {
        for source in [MouseSource.corsair, .razer] {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for action in [VSCodeModeAction.find, .closeTab, .toggleTerminal] {
                    let clock = ManualClock(), timer = ManualTickScheduler()
                    let subject = VSCodeModeGestureClassifier(clock: clock, scheduler: timer)
                    var commands: [VSCodeModeCommand] = []
                    func edge(_ event: VSCodeNavigationCommand.Event) -> VSCodeNavigationCommand {
                        .init(source: source, direction: direction, event: event,
                              scope: .enteredVSCode, initialEyes: true)
                    }
                    _ = subject.handlePhysicalNavigation(edge(.press), inputTime: 0,
                        hasTapNavigation: false, allowed: { true }) { commands.append($0); _ = $1 }
                    let owner = subject.physicalHoldContext
                    subject.handlePress(action: action) { commands.append($0) }
                    XCTAssertEqual(subject.physicalHoldContext, owner)
                    XCTAssertTrue(subject.isStageHoldReady)
                    clock.advance(by: 0.05)
                    XCTAssertTrue(subject.handlePhysicalNavigation(edge(.release), inputTime: clock.now,
                        hasTapNavigation: false, allowed: { false }) { _, _ in XCTFail() })
                    XCTAssertEqual(commands, [direction == .next ? .beginNextEyesHold : .beginPreviousEyesHold,
                        action.singlePressCommand,
                        direction == .next ? .finishNextChangeHold : .finishPreviousChangeHold])
                }
            }
        }
    }
}
