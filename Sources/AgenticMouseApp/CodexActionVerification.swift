import Foundation

/// Truthful feedback for a Codex action dispatched by Agentic Mouse.
///
/// `confirmed` is reserved for an observed Codex-owned state transition or a
/// successful Codex-owned Accessibility action. A successful
/// `CGEvent.postToPid` is only `sent`: it proves delivery to the Codex process,
/// not that Codex accepted or completed the command.
enum CodexActionFeedback: Equatable, Sendable {
    case checking(String)
    case confirmed(String)
    case sentUnverified(String)
    case notConfirmed(String)
}

/// Reads the sidebar pin set persisted by the Codex desktop app itself.
///
/// The currently installed Codex app-server schema does not expose `isPinned`,
/// even though newer public protocol documentation does. This read-only state
/// is therefore the narrowest observable boundary available today. It is never
/// mutated by Agentic Mouse.
struct CodexPinnedThreadStateReader {
    enum ReadError: Error {
        case invalidState
    }

    let stateURL: URL

    init(
        stateURL: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".codex/.codex-global-state.json")
    ) {
        self.stateURL = stateURL
    }

    func read() throws -> Set<String> {
        let data = try Data(contentsOf: stateURL, options: .mappedIfSafe)
        let object = try JSONSerialization.jsonObject(with: data)
        guard let root = object as? [String: Any],
              let identifiers = root["pinned-thread-ids"] as? [String],
              identifiers.allSatisfy({ !$0.isEmpty }) else {
            throw ReadError.invalidState
        }
        return Set(identifiers)
    }
}
