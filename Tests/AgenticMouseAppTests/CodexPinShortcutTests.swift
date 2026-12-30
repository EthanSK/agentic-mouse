import AppKit
@testable import AgenticMouseApp
import XCTest

final class CodexPinShortcutTests: XCTestCase {
    // The Wand may dismiss immediately. The target keyboard event is the
    // whole handoff to Codex and its Model Bar. — GPT-6.3 Astra
    @MainActor
    func testSingleNativeToggleAndNoExtraKeyWhenClosingWand() async throws {
        var panelOpen = true
        var phases = [Bool]()
        let executor = CodexModeActionExecutor(
            targetProcessResolver: { 42 },
            postEvent: { pid, key, flags, down in
                XCTAssertEqual(pid, 42)
                XCTAssertEqual(key, 35)
                XCTAssertEqual(flags, [.maskCommand, .maskAlternate])
                phases.append(down)
                return true
            },
            targetProcessIsActive: { $0 == 42 },
            accessibilityTrusted: { true }
        )
        try executor.perform(.togglePin, requestAllowed: { panelOpen }).get()
        panelOpen = false
        executor.cancelPendingActions()
        XCTAssertEqual(phases, [true, false])
    }
}
