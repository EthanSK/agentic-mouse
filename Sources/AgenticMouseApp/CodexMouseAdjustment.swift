import AppKit
import CodexModelBarCore
import CodexNativeControls
import ScimitarKit

/// Sends one configured speed/reasoning shortcut to Codex's current focus.
/// Ethan's direct-shortcut policy: no composer discovery, activation,
/// selection changes, state reads or delayed retry participates. — GPT-6.1 Sol
@MainActor
final class CodexMouseAdjustment {
    typealias ShortcutReader = @MainActor (CodexShortcuts.Command) -> CodexShortcuts.Shortcut?
    typealias ShortcutPoster = @MainActor (
        CodexShortcuts.Shortcut, pid_t, () -> Bool
    ) -> Bool
    typealias Feedback = @MainActor (CodexShortcutController.Family, CodexActionFeedback) -> Void

    private let readShortcut: ShortcutReader
    private let postShortcut: ShortcutPoster
    private let feedback: Feedback
    private let diagnostics = DiagnosticLog(url: FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/Agentic Mouse/codex-shortcuts.log"))

    init(
        readShortcut: @escaping ShortcutReader = CodexShortcuts.load,
        postShortcut: ShortcutPoster? = nil,
        feedback: @escaping Feedback = { _, _ in }
    ) {
        self.readShortcut = readShortcut
        self.postShortcut = postShortcut ?? { shortcut, pid, canPost in
            CodexNativeKey.post(shortcut, pid: pid, canPost: canPost)
        }
        self.feedback = feedback
    }

    func perform(
        _ command: CodexShortcuts.Command, pid: pid_t, reportFeedback: Bool = true, canPost: () -> Bool
    ) -> Bool {
        guard canPost() else {
            record(command, outcome: "input-blocked")
            return false
        }
        guard let shortcut = readShortcut(command) else {
            record(command, outcome: "missing-binding")
            return false
        }
        // The private transport rechecks the OS/session/target gate immediately
        // before its balanced pair. A sent pair is not effect confirmation.
        let sent = postShortcut(shortcut, pid, canPost)
        record(command, outcome: sent ? "sent-unverified" : "not-sent")
        if sent && reportFeedback {
            let family: CodexShortcutController.Family = command == .cycleSpeed ? .speed : .reasoning
            // Review finding 3 — Claude Opus 5.5: preserve the dispatched
            // Reasoning direction and describe our deliberate lack of readback.
            let control: WheelChordControl = command == .cycleSpeed ? .codexResponseSpeed : .codexReasoningEffort
            let direction: WheelChordDirection = command == .increaseReasoning ? .down : .up
            let title = control.feedbackActionTitle(for: direction) ?? control.actionTitle
            // Feedback remains asynchronous like the old adapter, so the caller
            // can bind it to the source HUD before delivery. It never delays keys.
            DispatchQueue.main.async { [feedback] in
                feedback(family, .sentUnverified("\(title) sent — not checked"))
            }
        }
        return sent
    }

    private func record(_ command: CodexShortcuts.Command, outcome: String) {
        diagnostics.append("direct-shortcut command=\(command.rawValue) outcome=\(outcome)")
    }
}
