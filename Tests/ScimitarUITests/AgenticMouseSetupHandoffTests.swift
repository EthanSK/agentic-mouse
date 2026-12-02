import XCTest
@testable import ScimitarUI

final class AgenticMouseSetupHandoffTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    func testRequestUsesTheActualOwnedPromptGuidesAndSafeFreshSetupState() throws {
        let reproduce = try String(contentsOf: root.appendingPathComponent("docs/REPRODUCE.md"), encoding: .utf8)
        let guide = try String(contentsOf: root.appendingPathComponent("docs/AGENT-SETUP.md"), encoding: .utf8)
        var snapshot = AgenticMouseControlSnapshot()
        snapshot.version = "v9.8.7 (654)"
        let request = try XCTUnwrap(AgenticMouseSetupHandoff.request(snapshot: snapshot, reproduction: reproduce, agentGuide: guide))
        XCTAssertTrue(request.hasPrefix("Set up Agentic Mouse from https://github.com/EthanSK/agentic-mouse on my Mac."))
        XCTAssertTrue(request.contains(guide))
        XCTAssertTrue(request.contains(reproduce))
        XCTAssertTrue(request.contains("v9.8.7 (654)"))
        XCTAssertTrue(request.contains("Karabiner profile selected: false"))
        XCTAssertTrue(request.contains("Complete runtime rules installed: false"))
        XCTAssertFalse(request.contains(NSHomeDirectory()))
    }

    func testMissingOwnedReferencesCannotInventASetupRequest() {
        let state = AgenticMouseControlSnapshot()
        XCTAssertNil(AgenticMouseSetupHandoff.request(snapshot: state, reproduction: "missing fenced prompt", agentGuide: "guide"))
        XCTAssertNil(AgenticMouseSetupHandoff.request(snapshot: state, reproduction: "```text\nrequest\n```", agentGuide: ""))
    }

    @MainActor
    func testMissingAgentLeavesTheRequestAvailableForCopyFallback() throws {
        var checked: [String] = []
        let agent = AgenticMouseSetupHandoff.availableAgent { identifier in checked.append(identifier); return nil }
        XCTAssertNil(agent)
        XCTAssertEqual(checked, ["com.openai.codex", "com.anthropic.claudefordesktop"])
        XCTAssertNotNil(AgenticMouseSetupHandoff.request(snapshot: .init(),
            reproduction: "```text\nReview my mouse setup before making changes.\n```", agentGuide: "Preserve my settings."))
    }

    @MainActor
    func testAvailableAgentResolvesAnInstalledApplicationWithoutACommandURL() {
        let url = URL(fileURLWithPath: "/Applications/Codex.app")
        let agent = AgenticMouseSetupHandoff.availableAgent { $0 == "com.openai.codex" ? url : nil }
        XCTAssertEqual(agent?.name, "Codex")
        XCTAssertEqual(agent?.url, url)
        XCTAssertTrue(agent?.url.isFileURL == true)
        XCTAssertNil(agent?.url.query)
    }
}
