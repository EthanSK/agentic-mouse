import AppKit
import CodexNativeControls
import Darwin
import ScimitarKit

/// Delivers Codex's own configured keyboard shortcuts. Renderer-owned commands
/// can target the process without activation. Foreground Electron accelerators
/// use their individually proven system transport, while Voice Mode uses its
/// dedicated app-scoped command binding. A separate session-security provider
/// blocks every event while the macOS user session is inactive.
@MainActor
final class CodexModeActionExecutor {
    typealias ActionError = ApplicationShortcutDispatcher.DispatchError
    typealias Shortcut = ApplicationShortcutDispatcher.Shortcut

    typealias TargetProcessResolver = @MainActor () -> pid_t?
    typealias EventPoster = @MainActor (
        _ pid: pid_t,
        _ keyCode: CGKeyCode,
        _ flags: CGEventFlags,
        _ isDown: Bool
    ) -> Bool
    typealias AccessibilityTrustProvider = @MainActor () -> Bool
    typealias InputAllowedProvider = @MainActor () -> Bool
    typealias FeedbackHandler = @MainActor (CodexActionFeedback) -> Void
    static let hyper: CGEventFlags = [
        .maskCommand, .maskControl, .maskAlternate, .maskShift,
    ]

    /// Dedicated, additive bindings leave the ordinary keyboard map intact.
    /// Chat navigation must not share Codex's Next/Previous Tab accelerators:
    /// those route to an open side panel before the main sidebar.
    static let previousChatShortcut = Shortcut(keyCode: 105, flags: hyper) // F13
    static let nextChatShortcut = Shortcut(keyCode: 107, flags: hyper) // F14
    static let newTaskShortcut = Shortcut(keyCode: 45, flags: .maskCommand)
    static let togglePinShortcut = Shortcut(
        keyCode: 35,
        flags: [.maskCommand, .maskAlternate]
    )
    static let openSideChatShortcut = Shortcut(
        // Ethan uses Dvorak - QWERTY Cmd. With Command+Option held, Codex's
        // semantic "S" accelerator is reached from the physical semicolon
        // position, not the QWERTY S position.
        keyCode: 41, // physical semicolon; logical S in this modifier/layout path
        flags: [.maskCommand, .maskAlternate]
    )
    static let closeTabShortcut = Shortcut(keyCode: 13, flags: .maskCommand) // Command-W
    // Codex pairs Command-W with Command-Shift-T, including when global tabs
    // are enabled. The Option variants are the separate side-panel commands.
    static let reopenClosedTabShortcut = Shortcut(keyCode: 17, flags: [.maskCommand, .maskShift])
    static let voiceModeShortcut = Shortcut(keyCode: 64, flags: hyper) // Codex's configured "Toggle voice chat", delivered privately like Ethan's HeyChat.
    static let submitShortcut = Shortcut(keyCode: 36, flags: [])

    private let resolveCodex: TargetProcessResolver
    private let isActive: ApplicationShortcutDispatcher.TargetProcessIsActive
    private let pasteSession: ClipboardPasteSession
    private let shortcutDispatcher: ApplicationShortcutDispatcher
    private let voiceShortcutDispatcher: ApplicationShortcutDispatcher
    private let accessibilityTrusted: AccessibilityTrustProvider
    private let inputAllowed: InputAllowedProvider
    private let requestResponseSpeed: @MainActor (CodexResponseSpeedAction) -> Bool
    private let requestReasoningEffort: @MainActor (CodexReasoningEffortAction) -> Bool
    private let cancelReasoningRequest: @MainActor () -> Bool
    private let readPinRoute: @MainActor () -> CodexPinnedChatRoute?
    private let openPinnedChat: @MainActor (UUID, pid_t) -> Bool
    private var pendingPinNavigation: Task<Void, Never>?
    private var responseSpeedPending = false
    private var reasoningEffortPending = false

    init(
        targetProcessResolver: @escaping TargetProcessResolver = {
            let applications = NSRunningApplication.runningApplications(
                withBundleIdentifier: CodexMode.bundleIdentifier
            )
            return applications.first(where: { $0.isActive })?.processIdentifier
                ?? applications.first(where: { !$0.isTerminated })?.processIdentifier
        },
        postEvent: EventPoster? = nil,
        targetProcessIsActive: @escaping ApplicationShortcutDispatcher.TargetProcessIsActive = {
            NSRunningApplication(processIdentifier: $0)?.isActive == true
        },
        postSystemShortcut: ApplicationShortcutDispatcher.SystemShortcutPoster? = nil,
        postHardwareSystemShortcut: ApplicationShortcutDispatcher.HardwareSystemShortcutPoster? = nil,
        accessibilityTrusted: @escaping AccessibilityTrustProvider = AXIsProcessTrusted,
        inputAllowed: @escaping InputAllowedProvider = { true },
        requestResponseSpeed: (@MainActor (CodexResponseSpeedAction) -> Bool)? = nil,
        requestReasoningEffort: (@MainActor (CodexReasoningEffortAction) -> Bool)? = nil,
        cancelReasoningRequest: (@MainActor () -> Bool)? = nil,
        requestNativeCommand: (@MainActor (CodexShortcuts.Command) -> Bool)? = nil,
        adjustmentFeedback: @escaping CodexMouseAdjustment.Feedback = { _, _ in },
        readNativeShortcut: @escaping CodexMouseAdjustment.ShortcutReader = CodexShortcuts.load,
        postNativeShortcut: CodexMouseAdjustment.ShortcutPoster? = nil,
        readPinRoute: @escaping @MainActor () -> CodexPinnedChatRoute? = { CodexPinnedChatRoute.read() },
        openPinnedChat: @escaping @MainActor (UUID, pid_t) -> Bool = CodexPinnedChatRoute.open,
        pasteSession: ClipboardPasteSession = ClipboardPasteSession()
    ) {
        self.resolveCodex = targetProcessResolver
        self.isActive = targetProcessIsActive
        self.readPinRoute = readPinRoute
        self.openPinnedChat = openPinnedChat
        self.pasteSession = pasteSession
        self.shortcutDispatcher = ApplicationShortcutDispatcher(
            targetProcessResolver: { _ in targetProcessResolver() },
            postEvent: postEvent,
            targetProcessIsActive: targetProcessIsActive,
            postSystemShortcut: postSystemShortcut,
            postHardwareSystemShortcut: postHardwareSystemShortcut,
            accessibilityTrusted: accessibilityTrusted,
            inputAllowed: inputAllowed
        )
        let voiceEventSource = CGEventSource(stateID: .privateState)
        self.voiceShortcutDispatcher = ApplicationShortcutDispatcher(
            targetProcessResolver: { _ in targetProcessResolver() },
            postEvent: postEvent ?? { pid, keyCode, flags, isDown in
                guard let voiceEventSource, let event = Self.voiceKeyboardEvent(
                    source: voiceEventSource, keyCode: keyCode, flags: flags, isDown: isDown
                ) else { return false }
                event.postToPid(pid)
                return true
            },
            accessibilityTrusted: accessibilityTrusted,
            inputAllowed: inputAllowed
        )
        self.accessibilityTrusted = accessibilityTrusted
        self.inputAllowed = inputAllowed
        // Ethan: send configured Codex shortcuts directly. The shared parser
        // and private key transport remain; AX focus/verification must not gate
        // a physical gesture. — GPT-6.1 Sol
        let adjustment = CodexMouseAdjustment(
            readShortcut: readNativeShortcut,
            postShortcut: postNativeShortcut,
            feedback: { family, feedback in
                guard inputAllowed(), accessibilityTrusted() else { return }
                adjustmentFeedback(family, feedback)
            }
        )
        let postNative: @MainActor (CodexShortcuts.Command) -> Bool = requestNativeCommand ?? { command in
            guard let pid = targetProcessResolver() else { return false }
            return adjustment.perform(command, pid: pid) {
                inputAllowed() && accessibilityTrusted() && targetProcessResolver() == pid
            }
        }
        self.requestResponseSpeed = requestResponseSpeed ?? { action in
            if action == .cancel { return true } // Direct dispatch leaves no queued shortcut.
            return postNative(.cycleSpeed) // One native forward cycle in either wheel direction.
        }
        self.requestReasoningEffort = requestReasoningEffort ?? { action in
            postNative(action == .increase ? .increaseReasoning : .decreaseReasoning)
        }
        self.cancelReasoningRequest = cancelReasoningRequest ?? { true }
    }

    func perform(
        _ action: CodexModeAction,
        requestAllowed: @escaping InputAllowedProvider = { true },
        feedback: FeedbackHandler? = nil
    ) -> Result<Void, ActionError> {
        guard inputAllowed() else {
            return .failure(ActionError(
                description: "Mouse commands are disabled while macOS is locked"
            ))
        }
        guard accessibilityTrusted() else {
            return .failure(ActionError(
                description: "Accessibility permission is required for Codex shortcuts"
            ))
        }
        pendingPinNavigation?.cancel()
        let result: Result<Void, ActionError>
        switch action {
        case .newTask:
            result = postShortcut(Self.newTaskShortcut)
        case .togglePin:
            result = togglePin()
        case .pasteVoiceCommand:
            result = pasteVoiceCommand(requestAllowed: requestAllowed)
        case .toggleVoiceMode:
            result = voiceShortcutDispatcher.perform(
                Self.voiceModeShortcut,
                targetBundleIdentifier: CodexMode.bundleIdentifier,
                targetDisplayName: "Codex"
            )
        case .openSideChat:
            result = postForegroundShortcut(Self.openSideChatShortcut)
        case .closeTab:
            result = postForegroundShortcut(Self.closeTabShortcut)
        case .pressEnter:
            result = postShortcut(Self.submitShortcut)
        }

        guard case .success = result, let feedback else { return result }
        // Review finding 3 — Claude Opus 5.5: dispatch is known; the effect
        // deliberately is not read back under Ethan's direct-shortcut policy.
        feedback(.sentUnverified("\(action.title) sent — not checked"))
        return result
    }

    /// Both mice and the Wand keep one native toggle. A released Wand
    /// closes its controls, but the accepted unpin still owns navigation.
    /// Background shortcuts must never activate a window. — GPT-6.3 Astra
    private func togglePin() -> Result<Void, ActionError> {
        guard let pid = resolveCodex(), isActive(pid) else { return postShortcut(Self.togglePinShortcut) }
        let route = readPinRoute()
        let sidebar = route == nil ? CodexPinNavigation.capture(pid: pid) : nil
        let result = shortcutDispatcher.perform(
            Self.togglePinShortcut,
            targetBundleIdentifier: CodexMode.bundleIdentifier,
            targetDisplayName: "Codex",
            targetProcessIdentifier: pid
        )
        guard case .success = result else { return result }
        let allowed: InputAllowedProvider = { [weak self] in
            guard let self else { return false }
            return self.inputAllowed() && self.accessibilityTrusted()
                && self.isActive(pid) && self.resolveCodex() == pid
        }
        if let route, route.unpinDestination != nil {
            pendingPinNavigation = Task { [readPinRoute, openPinnedChat] in
                await route.advance(allowed: allowed, read: readPinRoute) { openPinnedChat($0, pid) }
            }
        } else if let sidebar {
            pendingPinNavigation = Task { await sidebar.advance(pid: pid, allowed: allowed) }
        }
        return result
    }

    func reopenClosedTab() -> Result<Void, ActionError> {
        postForegroundShortcut(Self.reopenClosedTabShortcut)
    }

    func cancelPendingActions() {
        pendingPinNavigation?.cancel()
        cancelResponseSpeed()
        cancelReasoningEffort()
    }

    func cancelReasoningEffort() {
        guard reasoningEffortPending else { return }
        reasoningEffortPending = false
        // Release and teardown cancel only queued ratchets, including after lock.
        _ = cancelReasoningRequest()
    }

    func cancelResponseSpeed() {
        guard responseSpeedPending else { return }
        responseSpeedPending = false
        // This is cancellation only, so it remains safe after the lock gate
        // closes. An unused click must never launch the external handler.
        _ = requestResponseSpeed(.cancel)
    }

    /// Ethan: "just click the speed button". Use the existing completed-hold
    /// record: any wheel input suppresses the click, including consumed input.
    /// A Wand tilt counts too. Teardown clears the wheel without a click.
    func performResponseSpeedClick(_ release: WheelChordStateMachine.Release) -> Result<Void, ActionError>? {
        guard release.control == .codexResponseSpeed,
              !release.didObserveWheelInput else { return nil }
        return performResponseSpeed(.increase) // Both directions already mean one native forward cycle.
    }

    func performResponseSpeed(_ action: CodexResponseSpeedAction) -> Result<Void, ActionError> {
        guard inputAllowed() else {
            return .failure(ActionError(description: "Mouse commands are disabled while macOS is locked"))
        }
        guard accessibilityTrusted() else {
            return .failure(ActionError(description: "Accessibility permission is required for Codex shortcuts"))
        }
        guard requestResponseSpeed(action) else {
            return .failure(ActionError(description: "Could not deliver the Codex shortcut"))
        }
        responseSpeedPending = true
        return .success(())
    }

    func performReasoningEffort(
        _ action: CodexReasoningEffortAction
    ) -> Result<Void, ActionError> {
        guard inputAllowed() else {
            return .failure(ActionError(description: "Mouse commands are disabled while macOS is locked"))
        }
        guard accessibilityTrusted() else {
            return .failure(ActionError(description: "Accessibility permission is required for Codex shortcuts"))
        }
        guard requestReasoningEffort(action) else {
            return .failure(ActionError(description: "Could not deliver the Codex shortcut"))
        }
        reasoningEffortPending = true
        return .success(())
    }

    func performChatHistory(
        _ action: CodexChatHistoryAction
    ) -> Result<Void, ActionError> {
        pendingPinNavigation?.cancel()
        return postShortcut(
            action == .forward
                ? Self.nextChatShortcut
                : Self.previousChatShortcut
        )
    }

    // Ethan's “just paste /voice” uses the current insertion point. Never
    // activate another chat, select the draft or send Return. — GPT-6.3 Astra
    private func pasteVoiceCommand(requestAllowed: InputAllowedProvider) -> Result<Void, ActionError> {
        guard requestAllowed(), let pid = resolveCodex(), isActive(pid) else {
            return .failure(ActionError(description: "Click the Codex chat box first"))
        }
        do {
            return try pasteSession.paste(CodexMode.voiceCommand) { ownsClipboard in
                guard requestAllowed(), inputAllowed(), accessibilityTrusted(),
                      resolveCodex() == pid, isActive(pid), ownsClipboard() else {
                    throw TextOutputError.targetChanged
                }
                // The dispatcher rechecks the session, OS permission and foreground
                // PID before posting. Even a failed key-up may follow a delivered
                // paste, so keep the normal restoration window and never retry.
                return shortcutDispatcher.perform(
                    Shortcut(keyCode: 9, flags: .maskCommand),
                    targetBundleIdentifier: CodexMode.bundleIdentifier,
                    targetDisplayName: "Codex",
                    targetProcessIdentifier: pid
                )
            }
        } catch {
            return .failure(ActionError(description: "Could not paste into Codex"))
        }
    }

    private func postShortcut(_ shortcut: Shortcut) -> Result<Void, ActionError> {
        shortcutDispatcher.perform(
            shortcut,
            targetBundleIdentifier: CodexMode.bundleIdentifier,
            targetDisplayName: "Codex"
        )
    }

    /// HeyChat's established pattern: private event state, fresh timestamps,
    /// then postToPid. Never broadcast Voice's modifier chord to global
    /// recorders, and never alter the transport of other Codex shortcuts.
    static func voiceKeyboardEvent(
        source: CGEventSource, keyCode: CGKeyCode, flags: CGEventFlags, isDown: Bool
    ) -> CGEvent? {
        guard let event = CGEvent(
                keyboardEventSource: source, virtualKey: keyCode, keyDown: isDown
              ) else { return nil }
        event.flags = flags
        event.timestamp = mach_absolute_time()
        return event
    }

    private func postForegroundShortcut(_ shortcut: Shortcut) -> Result<Void, ActionError> {
        shortcutDispatcher.performForegroundSystemShortcut(
            shortcut,
            targetBundleIdentifier: CodexMode.bundleIdentifier,
            targetDisplayName: "Codex"
        )
    }

}
