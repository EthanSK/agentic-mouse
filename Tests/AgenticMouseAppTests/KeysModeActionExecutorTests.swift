@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class KeysModeActionExecutorTests: XCTestCase {
    func testWandRedoShiftsUndoAndHonoursTheKeyboardGates() throws {
        var events: [(CGKeyCode, CGEventFlags, Bool)] = []
        var allowed = false, trusted = false
        let keys = KeysModeActionExecutor(
            postEvent: { events.append(($0, $1, $2)); return true },
            accessibilityTrusted: { trusted }, inputAllowed: { allowed }
        )
        XCTAssertThrowsError(try keys.performRedo().get())
        allowed = true
        XCTAssertThrowsError(try keys.performRedo().get())
        XCTAssertTrue(events.isEmpty)
        trusted = true
        try keys.perform(.undo).get()
        try keys.performRedo().get()
        XCTAssertEqual(events.map { $0.0 }, [6, 6, 6, 6])
        XCTAssertEqual(events.map { $0.1 }, [.maskCommand, .maskCommand,
                                             [.maskCommand, .maskShift], [.maskCommand, .maskShift]])
        XCTAssertEqual(events.map { $0.2 }, [true, false, true, false])
    }

    func testEveryKeyPostsExactlyOneNativeDownUpCycle() {
        var events: [(CGKeyCode, CGEventFlags, Bool)] = []
        var systemEvents: [(Int32, Bool)] = []
        let executor = KeysModeActionExecutor(
            postEvent: { keyCode, flags, isDown in
                events.append((keyCode, flags, isDown))
                return true
            },
            postSystemEvent: { keyType, isDown in
                systemEvents.append((keyType, isDown))
                return true
            },
            postText: { _ in true },
            accessibilityTrusted: { true },
            passwordProvider: { "not-a-real-secret" }
        )

        for action in KeysModeAction.allCases where action != .holdShift {
            guard case .success = executor.perform(action) else {
                return XCTFail("\(action) should post")
            }
        }

        XCTAssertEqual(
            events.map(\.0),
            [126, 126, 125, 125, 123, 123, 124, 124, 6, 6, 49, 49, 51, 51, 1, 1]
        )
        XCTAssertEqual(
            events.map(\.1),
            [
                [], [],
                [], [],
                [], [],
                [], [],
                .maskCommand, .maskCommand,
                [], [],
                [], [],
                .maskCommand, .maskCommand,
            ]
        )
        XCTAssertEqual(
            events.map(\.2),
            [
                true, false,
                true, false,
                true, false,
                true, false,
                true, false,
                true, false,
                true, false,
                true, false,
            ]
        )
        XCTAssertTrue(systemEvents.isEmpty)
    }

    func testHeldShiftRejectsSyntheticTapFallback() {
        var posted = false
        let executor = KeysModeActionExecutor(
            postEvent: { _, _, _ in posted = true; return true },
            accessibilityTrusted: { true }
        )
        guard case .failure(.nativeInputRequired) = executor.perform(.holdShift) else {
            return XCTFail("Shift must retain Karabiner's physical press/release lifetime")
        }
        XCTAssertFalse(posted)
    }

    func testMediaTracksPostOneNativeConsumerKeyCycleInEachDirection() {
        var systemEvents: [(Int32, Bool)] = []
        let executor = KeysModeActionExecutor(
            postSystemEvent: { keyType, isDown in
                systemEvents.append((keyType, isDown))
                return true
            },
            accessibilityTrusted: { true }
        )

        guard case .success = executor.perform(MediaTrackAction.next),
              case .success = executor.perform(MediaTrackAction.previous)
        else { return XCTFail("both media directions should post") }
        XCTAssertEqual(systemEvents.map(\.1), [true, false, true, false])
        XCTAssertEqual(systemEvents[0].0, systemEvents[1].0)
        XCTAssertEqual(systemEvents[2].0, systemEvents[3].0)
        XCTAssertNotEqual(systemEvents[0].0, systemEvents[2].0)
    }

    func testPasswordUsesDirectTextWithoutPostingAKeyCode() {
        var postedText: [String] = []
        var postedKey = false
        let executor = KeysModeActionExecutor(
            postEvent: { _, _, _ in postedKey = true; return true },
            postText: { postedText.append($0); return true },
            accessibilityTrusted: { true },
            passwordProvider: { "not-a-real-secret" }
        )

        guard case .success = executor.performStoredPassword() else {
            return XCTFail("configured password should be typed")
        }
        XCTAssertEqual(postedText, ["not-a-real-secret"])
        XCTAssertFalse(postedKey)
    }

    func testPlayPausePostsOneConsumerCycleAndHonorsTheInputGate() {
        var events: [(Int32, Bool)] = []
        let executor = KeysModeActionExecutor(postSystemEvent: { key, down in events.append((key,down)); return true }, accessibilityTrusted: { true })
        guard case .success = executor.performPlayPause() else { return XCTFail("Play/Pause should post") }
        XCTAssertEqual(events.map(\.0), [16,16])
        XCTAssertEqual(events.map(\.1), [true,false])
        let blocked = KeysModeActionExecutor(postSystemEvent: { key, down in events.append((key,down)); return true }, accessibilityTrusted: { true }, inputAllowed: { false })
        guard case .failure(.inputBlocked) = blocked.performPlayPause() else { return XCTFail("locked input must not toggle playback") }
        XCTAssertEqual(events.count,2)
    }

    func testMissingPasswordFailsWithoutPostingText() {
        var posted = false
        let executor = KeysModeActionExecutor(
            postText: { _ in posted = true; return true },
            accessibilityTrusted: { true },
            passwordProvider: { nil }
        )
        guard case .failure(.passwordNotConfigured) = executor.performStoredPassword() else {
            return XCTFail("missing password should fail closed")
        }
        XCTAssertFalse(posted)
    }

    func testLockedSessionFailsBeforeReadingPassword() {
        var readPassword = false
        let executor = KeysModeActionExecutor(
            accessibilityTrusted: { true },
            inputAllowed: { false },
            passwordProvider: { readPassword = true; return "not-a-real-secret" }
        )
        guard case .failure(.inputBlocked) = executor.performStoredPassword() else {
            return XCTFail("locked sessions should reject password entry")
        }
        XCTAssertFalse(readPassword)
    }

    func testKeyUpIsAttemptedEvenWhenKeyDownFails() {
        var phases: [Bool] = []
        let executor = KeysModeActionExecutor(
            postEvent: { _, _, isDown in
                phases.append(isDown)
                return !isDown
            },
            accessibilityTrusted: { true }
        )

        guard case .failure(.eventCreationFailed) = executor.perform(.arrowUp) else {
            return XCTFail("failed key-down must report failure")
        }
        XCTAssertEqual(phases, [true, false])
    }

    func testMediaKeyUpIsAttemptedEvenWhenKeyDownFails() {
        var phases: [Bool] = []
        let executor = KeysModeActionExecutor(
            postSystemEvent: { _, isDown in
                phases.append(isDown)
                return !isDown
            },
            accessibilityTrusted: { true }
        )

        guard case .failure(.eventCreationFailed) = executor.perform(MediaTrackAction.next) else {
            return XCTFail("failed media key-down must report failure")
        }
        XCTAssertEqual(phases, [true, false])
    }

    func testMissingAccessibilityFailsBeforePosting() {
        var posted = false
        let executor = KeysModeActionExecutor(
            postEvent: { _, _, _ in posted = true; return true },
            accessibilityTrusted: { false }
        )
        guard case .failure(.accessibilityPermissionMissing) = executor.perform(.arrowLeft) else {
            return XCTFail("missing Accessibility must fail closed")
        }
        XCTAssertFalse(posted)
    }
}
