import Foundation
@testable import AgenticMouseApp
import XCTest

@MainActor
final class CodexActionVerificationTests: XCTestCase {
    // Review finding 4 — Claude Opus 5.5: keep this neighbouring transport
    // regression even though the optional readback verifiers were retired.
    func testCloseTabFeedbackDoesNotClaimCodexStateWasConfirmed() {
        var feedback: [CodexActionFeedback] = []
        let executor = CodexModeActionExecutor(
            targetProcessResolver: { 42 },
            postEvent: { _, _, _, _ in true },
            targetProcessIsActive: { $0 == 42 },
            postSystemShortcut: { _ in true },
            accessibilityTrusted: { true }
        )
        guard case .success = executor.perform(.closeTab, feedback: { feedback.append($0) }) else {
            return XCTFail("close tab should dispatch")
        }
        XCTAssertEqual(feedback, [.sentUnverified("⌘W Close tab sent — not checked")])
    }
}
