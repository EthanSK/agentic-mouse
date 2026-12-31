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
