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

    func testStateReaderUsesOnlyCodexPinnedThreadIds() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let stateURL = directory.appendingPathComponent("state.json")
        let data = try JSONSerialization.data(withJSONObject: [
            "pinned-thread-ids": ["thread-a", "thread-b"],
            "unrelated": ["thread-c"],
        ])
        try data.write(to: stateURL)

        XCTAssertEqual(
            try CodexPinnedThreadStateReader(stateURL: stateURL).read(),
            ["thread-a", "thread-b"]
        )
    }
}
