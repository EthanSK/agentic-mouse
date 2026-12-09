import Foundation
import XCTest
@testable import ScimitarKit

final class VSCodeReleaseClickTests: XCTestCase {
    private final class Scheduler: TickScheduler {
        var starts = 0
        var isRunning = false
        func start(interval: TimeInterval, handler: @escaping () -> Void) { starts += 1; isRunning = true }
        func stop() { isRunning = false }
    }

    private final class Fixture {
        let clock = ManualClock()
        let scheduler = Scheduler()
        let subject: VSCodeModeGestureClassifier
        let source: MouseSource
        let direction: VSCodeStagePreviewDirection
        let scope: VSCodeNavigationCommand.Scope
        let eyes: Bool
        var commands: [VSCodeModeCommand] = []
        var cancelled: [UInt64] = []
        var allowed = true
        init(_ source: MouseSource = .corsair, _ direction: VSCodeStagePreviewDirection = .next,
             _ scope: VSCodeNavigationCommand.Scope = .defaultLayer, eyes: Bool = true) {
            self.source = source; self.direction = direction; self.scope = scope; self.eyes = eyes
            subject = VSCodeModeGestureClassifier(clock: clock, scheduler: scheduler)
            subject.onStageHoldReadyChange = { [weak subject] ready in
                _ = subject?.emitPhysicalCommand(ready ? .stageHoldReady : .stageHoldClear)
            }
        }
        func edge(_ event: VSCodeNavigationCommand.Event,
                  direction: VSCodeStagePreviewDirection? = nil) -> VSCodeNavigationCommand {
            .init(source: source, direction: direction ?? self.direction, event: event, scope: scope, initialEyes: eyes)
        }
        @discardableResult
        func send(_ event: VSCodeNavigationCommand.Event, tap: Bool = false,
                  direction: VSCodeStagePreviewDirection? = nil, time: TimeInterval? = nil) -> Bool {
            subject.handlePhysicalNavigation(edge(event, direction: direction), inputTime: time ?? clock.now,
                hasTapNavigation: tap, hasReleaseClickNavigation: true,
                allowed: { [weak self] in self?.allowed == true },
                cancel: { [weak self] in self?.cancelled.append($0.generation) },
                emit: { [weak self] command, _ in self?.commands.append(command) })
        }
        var finish: VSCodeModeCommand { direction == .next ? .finishNextChangeHold : .finishPreviousChangeHold }
    }

    func testUntouchedReleaseMovesOnceAtEveryDurationOnBothMiceAndPagesWithoutStartingATimer() {
        for source in MouseSource.allCases.filter(\.isPhysicalAdapter) {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for scope in [VSCodeNavigationCommand.Scope.defaultLayer, .enteredVSCode] {
                    for eyes in [false, true] {
                        for duration in [0.0, 0.01, 0.199, 0.201, 60.0] {
                            let f = Fixture(source, direction, scope, eyes: eyes)
                            XCTAssertTrue(f.send(.press))
                            XCTAssertTrue(f.subject.isStageHoldReady)
                            XCTAssertFalse(f.commands.contains(.releaseNavigationClick), "Down never navigates")
                            f.clock.advance(by: duration)
                            XCTAssertTrue(f.send(.release))
                            XCTAssertEqual(f.commands.filter { $0 == .releaseNavigationClick }.count, 1)
                            XCTAssertFalse(f.commands.contains(f.finish))
                            XCTAssertEqual(f.commands.last, .stageHoldClear)
                            XCTAssertEqual(f.scheduler.starts, 0, "No click or readiness timer, even for a long untouched hold")
                            XCTAssertNil(f.subject.physicalHoldContext)
                            XCTAssertFalse(f.send(.release))
                            XCTAssertEqual(f.commands.filter { $0 == .releaseNavigationClick }.count, 1)
                        }
                    }
                }
            }
        }
    }

    func testExistingWheelObservationSuppressesClickEvenForPassThroughAmbiguityAndFailedRouting() {
        for source in MouseSource.allCases.filter(\.isPhysicalAdapter) {
            for direction in [VSCodeStagePreviewDirection.next, .previous] {
                for scenario in 0..<4 {
                    let f = Fixture(source, direction)
                    let wheel = WheelChordStateMachine(clock: f.clock)
                    f.send(.press); wheel.setActive(.vsCodeStageRange, for: source)
                    if scenario == 2 { wheel.setActive(.vsCodeStageRange, for: source == .corsair ? .razer : .corsair) }
                    _ = wheel.route(verticalDelta: scenario == 3 ? -1 : 1,
                        isContinuous: scenario == 1, scrollPhase: scenario == 1 ? 1 : 0)
                    XCTAssertTrue(wheel.didObserveWheelInput(.vsCodeStageRange, for: source))
                    XCTAssertFalse(wheel.didObserveWheelInput(.youtubeScrub, for: source))
                    f.clock.advance(by: 0.01)
                    // No navigation output is needed to consume a click: even
                    // an unrouted/failed detent belongs to the held gesture.
                    XCTAssertTrue(f.subject.notePhysicalHoldInteraction(source: source, at: f.clock.now))
                    f.send(.release)
                    XCTAssertTrue(f.commands.contains(f.finish))
                    XCTAssertFalse(f.commands.contains(.releaseNavigationClick))
                    wheel.clear(source: source)
                    XCTAssertFalse(wheel.didObserveWheelInput(.vsCodeStageRange, for: source))
                }
            }
        }
    }

    func testWrongSourceOldAndFutureInteractionCannotConsumeAnUntouchedClick() {
        let f = Fixture(.razer, .previous)
        f.clock.advance(by: 1); f.send(.press); f.clock.advance(by: 1)
        XCTAssertFalse(f.subject.notePhysicalHoldInteraction(source: .corsair, at: f.clock.now))
        XCTAssertFalse(f.subject.notePhysicalHoldInteraction(source: .razer, at: 0.9))
        XCTAssertFalse(f.subject.notePhysicalHoldInteraction(source: .razer, at: f.clock.now + 1))
        f.send(.release)
        XCTAssertTrue(f.commands.contains(.releaseNavigationClick))
    }

    func testPlayOrSelectionObservationKeepsTheHeldFinishWithoutAnExtraStep() {
        for source in MouseSource.allCases.filter(\.isPhysicalAdapter) {
            let f = Fixture(source); f.send(.press); f.clock.advance(by: 0.02)
            XCTAssertTrue(f.subject.notePhysicalHoldInteraction(source: source, at: f.clock.now))
            f.send(.release)
            XCTAssertEqual(f.commands.filter { $0 == f.finish }.count, 1)
            XCTAssertFalse(f.commands.contains(.releaseNavigationClick))
        }
    }

    func testEnteredActionAndAdjacentModeInteractionKeepHeldRelease() {
        for adjacent in [false, true] {
            let f = Fixture(.corsair, .next, .enteredVSCode); f.send(.press)
            if adjacent {
                XCTAssertTrue(f.subject.handleAdjacentPreviewChord(cell: PhysicalCell(rawValue: 9)!, phase: .press).handled)
            } else {
                f.subject.handlePress(action: .find) { f.commands.append($0) }
                XCTAssertTrue(f.commands.contains(.find))
            }
            f.clock.advance(by: 0.02); f.send(.release)
            XCTAssertTrue(f.commands.contains(f.finish))
            XCTAssertFalse(f.commands.contains(.releaseNavigationClick))
        }
    }

    func testHostSessionOrFocusLossCancelsItsCapturedOwnerAndCannotClickOnRelease() {
        for source in MouseSource.allCases.filter(\.isPhysicalAdapter) {
            let f = Fixture(source); f.send(.press); f.allowed = false; f.clock.advance(by: 0.01)
            XCTAssertFalse(f.send(.release))
            XCTAssertEqual(f.cancelled.count, 1)
            XCTAssertFalse(f.commands.contains(.releaseNavigationClick))
            XCTAssertFalse(f.commands.contains(f.finish))
            f.allowed = true
            XCTAssertFalse(f.send(.release))
        }
    }

    func testReplacementAndStaleReleaseCannotNavigateANewerHold() {
        let f = Fixture(); f.send(.press); f.clock.advance(by: 0.1)
        XCTAssertTrue(f.send(.press, direction: .previous))
        XCTAssertEqual(f.cancelled.count, 1)
        f.clock.advance(by: 0.1)
        XCTAssertFalse(f.send(.release))
        XCTAssertFalse(f.send(.release, direction: .previous, time: 0.05))
        XCTAssertTrue(f.send(.release, direction: .previous))
        XCTAssertEqual(f.commands.filter { $0 == .releaseNavigationClick }.count, 1)
    }

    func testDeliberateAdjacentUndoOrCancelConsumesTheLaterRelease() {
        for duration in [0.05, 0.25] {
            let f = Fixture(); f.send(.press); f.clock.advance(by: duration)
            XCTAssertTrue(f.send(.cancel))
            let before = f.commands
            f.clock.advance(by: 0.01); f.send(.release)
            XCTAssertEqual(f.commands, before)
            XCTAssertFalse(f.commands.contains(.releaseNavigationClick))
            if duration < 0.2 { XCTAssertTrue(f.commands.contains(.cancelMouseHoldAndUndo)) }
            else { XCTAssertTrue(f.commands.contains(.cancelNavigationHold)) }
        }
    }

    func testExplicitLegacyOptInRetainsItsOwnTimerAndReleaseClassification() {
        for duration in [0.01, 0.201] {
            let f = Fixture(); f.send(.press, tap: true)
            XCTAssertGreaterThan(f.scheduler.starts, 0)
            f.clock.advance(by: duration); f.send(.release, tap: true)
            XCTAssertTrue(f.commands.contains(duration < 0.2 ? .cancelNavigationHold : f.finish))
            XCTAssertFalse(f.commands.contains(.releaseNavigationClick))
        }
    }
}
