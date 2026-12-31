// Verify what the HUD does with the Receiver’s actual command sequence. — GPT-6.3 Astra
import XCTest
@testable import ScimitarKit

/// The receiver sends a final cumulative motion, park, then a fresh choose ID.
/// Test those real wire phases, including Utility (home and Utility share .modes).
final class WandReceiverReleaseContractTests: XCTestCase {
    func testHeldReleaseUsesEveryOrdinaryHomeActionOnce() throws {
        for cell in [PhysicalCell.wandPlayPause,
                     PhysicalCell(rawValue: 7)!, .wandSpace, .wandHandwriting, .wandNextTrack, .youtubeScrubWheelControl, .wandYouTubePlayPause, .wandUndo, .wandRedo, .wandCodexNewChat] {
            let fixture = Fixture()
            fixture.select(cell)
            let repeats = cell == .youtubeScrubWheelControl
            XCTAssertEqual(fixture.actions, [cell])
            // Only the inner YouTube control stays open for another click or scrub.
            XCTAssertEqual(fixture.control.isOpen, repeats)
            XCTAssertEqual(fixture.contexts.last, repeats, "the receiver follows this context")
            fixture.chooseAgain()
            XCTAssertEqual(fixture.actions, [cell], "a repeated terminal command never acts twice")
        }
    }

    func testKeysSweepChoosesOnlyTheFinalBandHeldAndParked() throws {
        // Aim straight through Keys, independently of the actions’ own resting positions.
        // A fast sweep must cross Redo silently on its way to Undo. — GPT-6.3 Astra
        let tuning = WandRadialTuning()
        for held in [true, false] {
            for (reach, expected) in [(tuning.outerRestingDegrees, PhysicalCell.wandRedo), (90.0, .wandUndo)] {
                let fixture = Fixture()
                fixture.send("open", id: UUID().uuidString, sequence: 1)
                let layout = fixture.target.wandRadialLayout
                let direction = layout.direction(at: try XCTUnwrap(layout.ringIndex(of: .keysModeEntry)))
                let id = UUID().uuidString
                fixture.send(held ? "navigate" : "hover", id: id, sequence: 1)
                if held { fixture.send("qualify", id: id, sequence: 2) }
                for (index, distance) in [tuning.restingDegrees, tuning.outerRestingDegrees, reach].enumerated() {
                    fixture.send("motion", id: id, sequence: 3 + index,
                                 x: direction.x * distance, y: direction.y * distance)
                }
                XCTAssertEqual(fixture.control.focusedCell, expected)
                fixture.send("park", id: id, sequence: 6)
                XCTAssertTrue(fixture.actions.isEmpty)
                for _ in 0..<2 {
                    fixture.send(held ? "choose" : "activate", id: fixture.chooseID, sequence: 1)
                }
                XCTAssertEqual(fixture.actions, [expected])
                XCTAssertEqual(fixture.control.isOpen, !held)
            }
        }
    }

    func testHeldReleaseOpensEachHomeSubmenuAndRetainsIt() throws {
        for (raw, page) in [(2, ModePickerPage.appSpecific), (9, .keys), (12, .modes)] {
            let fixture = Fixture()
            fixture.select(PhysicalCell(rawValue: raw)!)
            XCTAssertTrue(fixture.control.isOpen)
            XCTAssertEqual(fixture.target.page, page)
            XCTAssertFalse(fixture.target.isWandHome)
            let generation = fixture.target.pageGeneration
            fixture.chooseAgain()
            XCTAssertEqual(fixture.target.pageGeneration, generation)
            XCTAssertEqual(fixture.target.page, page)
            XCTAssertTrue(fixture.actions.isEmpty)
        }
    }

    func testWandUtilityQuitWaitsForTheFinalChoiceAndRejectsReplay() {
        for phase in ["activate", "choose"] {
            let fixture = Fixture()
            var attempted: [ModeUtilityAction] = []
            fixture.target.onUtilityAction = { source, action in
                XCTAssertEqual(source, .wand)
                attempted.append(action)
                return .performed
            }
            fixture.select(.modePickerEntry)
            XCTAssertFalse(fixture.target.isWandHome)
            let id = UUID().uuidString
            fixture.send("navigate", id: id, sequence: 1)
            fixture.send("qualify", id: id, sequence: 2)
            let point = WandRadialNavigator.restingPosition(of: .wandQuitApp, in: fixture.target.wandRadialLayout)
            fixture.send("motion", id: id, sequence: 3, x: point.x, y: point.y)
            XCTAssertEqual(fixture.control.focusedCell, .wandQuitApp)
            fixture.send("park", id: id, sequence: 4)
            XCTAssertTrue(attempted.isEmpty, "Aiming at Quit App never closes an app")
            let choice = UUID().uuidString
            fixture.send(phase, id: choice, sequence: 1)
            XCTAssertEqual(attempted, [.quitApp], phase)
            fixture.send(phase, id: choice, sequence: 1)
            XCTAssertEqual(attempted, [.quitApp])
            XCTAssertTrue(fixture.actions.isEmpty)
        }
    }

    func testASequenceOneChooseHasItsOwnIdentityAfterHighSequenceNavigation() {
        let fixture = Fixture()
        fixture.select(PhysicalCell(rawValue: 12)!, finalSequence: 900)
        XCTAssertTrue(fixture.control.isOpen)
        XCTAssertFalse(fixture.target.isWandHome)
        XCTAssertEqual(fixture.target.page, .modes)
    }

    private final class Fixture {
        let clock = ManualClock(now: 100)
        let tick = ManualTickScheduler()
        let target: ModePickerCoordinator
        let control: WandPersistentController
        var actions: [PhysicalCell] = []
        var contexts: [Bool] = []
        let chooseID = UUID().uuidString

        init() {
            target = ModePickerCoordinator(lease: WandModeLease(), hud: RecordingModeHUDPresenter(),
                scheduler: ManualTickScheduler(), log: Log(category: "test", sink: NullLogSink()))
            target.resolveFrontmostApp = {
                FrontmostAppModeContext(target: .chrome, displayName: "Chrome", bundleIdentifier: "com.google.Chrome")
            }
            control = WandPersistentController(target: target, scheduler: tick, clock: clock)
            target.onWandHomeInput = { [unowned self] in actions.append($0); return true }
            control.onContext = { [unowned self] in contexts.append($0) }
        }

        func send(_ phase: String, id: String, sequence: Int, x: Double = 0, y: Double = 0) {
            let wire: [String: Any] = ["command": "agentic_mouse_wand_control", "version": 1,
                "phase": phase, "id": id, "seq": sequence, "x": x, "y": y]
            let data = try! JSONSerialization.data(withJSONObject: wire)
            control.handle(try! WandPersistentCommand.decodeIfPresent(data)!)
        }

        func select(_ cell: PhysicalCell, finalSequence: Int = 3) {
            let id = UUID().uuidString
            send("open", id: UUID().uuidString, sequence: 1)
            send("navigate", id: id, sequence: 1)
            send("qualify", id: id, sequence: 2)
            let point = WandRadialNavigator.restingPosition(of: cell, in: target.wandRadialLayout)
            send("motion", id: id, sequence: finalSequence, x: point.x, y: point.y)
            XCTAssertEqual(control.focusedCell, cell)
            send("motion", id: id, sequence: finalSequence + 1, x: point.x, y: point.y)
            send("park", id: id, sequence: finalSequence + 2)
            chooseAgain()
        }

        func chooseAgain() { send("choose", id: chooseID, sequence: 1) }
    }
}
