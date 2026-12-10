import AppKit
import CodexNativeControls
import ScimitarKit
@testable import AgenticMouseApp
import XCTest

/// Inert key sinks exercise the production dispatch path without toggling a
/// real Voice call, changing a chat or borrowing focus. — GPT-6.1 Sol
@MainActor
final class CodexDirectShortcutTests: XCTestCase {
    func testVoicePinAndMicSendExactlyOnePairAndOnlyDispatchFeedback() {
        for action in [CodexModeAction.toggleVoiceMode, .togglePin, .toggleMicrophoneMute] {
            var events: [(CGKeyCode, Bool)] = []
            var feedback: [CodexActionFeedback] = []
            let executor = CodexModeActionExecutor(
                targetProcessResolver: { 42 },
                postEvent: { _, key, _, down in events.append((key, down)); return true },
                accessibilityTrusted: { true }
            )
            for _ in 0..<3 {
                guard case .success = executor.perform(action, feedback: { feedback.append($0) }) else {
                    return XCTFail("\(action) must dispatch without inspecting Codex state")
                }
            }
            let shortcut = action == .toggleVoiceMode ? CodexModeActionExecutor.voiceModeShortcut
                : action == .togglePin ? CodexModeActionExecutor.togglePinShortcut
                : CodexModeActionExecutor.microphoneShortcut
            XCTAssertEqual(events.map(\.0), Array(repeating: shortcut.keyCode, count: 6))
            XCTAssertEqual(events.map(\.1), [true, false, true, false, true, false])
            XCTAssertEqual(feedback, Array(repeating: .sentUnverified("\(action.title) sent — not checked"), count: 3))
            executor.cancelPendingActions()
            XCTAssertEqual(events.count, 6, "Cleanup must not replay or toggle anything")
        }
    }

    func testNativeFeedbackNamesTheDispatchedDirectionWithoutClaimingAnEffect() async {
        var feedback: [CodexActionFeedback] = []
        let delivered = expectation(description: "dispatch feedback")
        delivered.expectedFulfillmentCount = 3
        let adjustment = CodexMouseAdjustment(
            readShortcut: { _ in .init(keyCode: 126, flags: .maskControl, isArrow: true) },
            postShortcut: { _, _, _ in true },
            feedback: { _, result in feedback.append(result); delivered.fulfill() }
        )
        for command in [CodexShortcuts.Command.cycleSpeed, .increaseReasoning, .decreaseReasoning] {
            XCTAssertTrue(adjustment.perform(command, pid: 42, canPost: { true }))
        }
        await fulfillment(of: [delivered], timeout: 1)
        XCTAssertEqual(feedback, [
            .sentUnverified("Speed sent — not checked"),
            .sentUnverified("Reasoning Effort Up sent — not checked"),
            .sentUnverified("Reasoning Effort Down sent — not checked"),
        ])
    }

    func testSpeedAndReasoningPostCurrentConfiguredKeysBeforeReturning() throws {
        var bindings = Data("""
        [{"command":"composer.toggleFastMode","key":"Ctrl+Shift+S"},
         {"command":"composer.increaseReasoningEffort","key":"Command+Control+Up"},
         {"command":"composer.decreaseReasoningEffort","key":"Ctrl+Command+Down"}]
        """.utf8)
        var commands: [CodexShortcuts.Command] = []
        var events: [(pid_t, CGKeyCode, CGEventFlags, CGEventType)] = []
        let executor = CodexModeActionExecutor(
            targetProcessResolver: { 4242 },
            postSystemShortcut: { _ in XCTFail("No system/global shortcut"); return false },
            postHardwareSystemShortcut: { _ in XCTFail("No hardware/global shortcut"); return false },
            accessibilityTrusted: { true },
            readNativeShortcut: { command in
                commands.append(command)
                return CodexShortcuts.load(command, data: bindings, letterKey: { _, _ in 17 })
            },
            postNativeShortcut: { shortcut, pid, canPost in
                CodexNativeKey.post(shortcut, pid: pid, canPost: canPost) { event, pid in
                    events.append((pid, CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode)), event.flags, event.type))
                }
            }
        )
        for source in [MouseSource.corsair, .razer] {
            for direction in [WheelChordDirection.up, .down] {
                guard let speed = WheelChordControl.codexResponseSpeed.codexResponseSpeedAction(for: direction),
                      let reasoning = WheelChordControl.codexReasoningEffort.codexReasoningEffortAction(for: direction)
                else { return XCTFail("Both physical directions must resolve") }
                let count = events.count
                guard case .success = executor.performResponseSpeed(speed),
                      case .success = executor.performReasoningEffort(reasoning)
                else { return XCTFail("\(source) must send its configured command directly") }
                XCTAssertEqual(events.count, count + 4, "No queue, focus step or UI readback may postpone key delivery")
                XCTAssertEqual(events[count].1, 17)
                XCTAssertEqual(events[count + 2].1, reasoning == .increase ? 126 : 125)
                XCTAssertEqual(events[count].2, [.maskControl, .maskShift])
                XCTAssertEqual(events[count + 2].2, [.maskControl, .maskCommand])
                XCTAssertEqual(events[count...].map(\.0), [4242, 4242, 4242, 4242])
                XCTAssertEqual(events[count...].map(\.3), [.keyDown, .keyUp, .keyDown, .keyUp])
            }
        }
        bindings = Data("[{\"command\":\"composer.toggleFastMode\",\"key\":\"Ctrl+Command+Left\"}]".utf8)
        guard case .success = executor.performResponseSpeed(.increase) else { return XCTFail("Updated binding must be used") }
        XCTAssertEqual(events.suffix(2).map(\.1), [123, 123])
        let before = events.count
        guard case .failure = executor.performReasoningEffort(.increase) else { return XCTFail("Unassigned reasoning must fail, with no invented binding") }
        executor.cancelPendingActions()
        XCTAssertEqual(events.count, before)
        XCTAssertEqual(commands.count, 10)
    }

    func testDirectNativePathRefusesLockTrustAndReplacedTargetAtPostingEdge() {
        for blockedEdge in ["locked", "untrusted", "replaced"] {
            var allowed = true
            var trusted = true
            var pid: pid_t? = 42
            var posted = 0
            let executor = CodexModeActionExecutor(
                targetProcessResolver: { pid },
                accessibilityTrusted: { trusted },
                inputAllowed: { allowed },
                readNativeShortcut: { _ in
                    if blockedEdge == "locked" { allowed = false }
                    if blockedEdge == "untrusted" { trusted = false }
                    if blockedEdge == "replaced" { pid = 43 }
                    return .init(keyCode: 126, flags: .maskControl, isArrow: true)
                },
                postNativeShortcut: { shortcut, pid, canPost in
                    CodexNativeKey.post(shortcut, pid: pid, canPost: canPost) { _, _ in posted += 1 }
                }
            )
            guard case .failure = executor.performReasoningEffort(.increase) else {
                return XCTFail("\(blockedEdge) must refuse before posting")
            }
            XCTAssertEqual(posted, 0)
        }
    }

    func testMissingCodexDoesNotEvenReadOrFallbackToAConfiguredKey() {
        let executor = CodexModeActionExecutor(
            targetProcessResolver: { nil },
            accessibilityTrusted: { true },
            readNativeShortcut: { _ in XCTFail("No target, no key read"); return nil },
            postNativeShortcut: { _, _, _ in XCTFail("No target, no event"); return false }
        )
        guard case .failure = executor.performResponseSpeed(.increase),
              case .failure = executor.performReasoningEffort(.decrease)
        else { return XCTFail("Unavailable Codex must be reported") }
    }
}
