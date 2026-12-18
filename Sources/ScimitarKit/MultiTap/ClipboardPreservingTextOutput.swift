#if canImport(AppKit) && canImport(CoreGraphics)
import AppKit
import CoreGraphics
import Foundation

/// Delivers Keypad characters through the ordinary foreground paste route.
///
/// Many Chromium and custom text controls accept Command-V more reliably than
/// Unicode-stamped CGEvents and do not expose their focused editor through AX.
/// Every paste is therefore a short, ownership-marked lease: the existing
/// pasteboard is snapshotted, the character plus a private marker is installed,
/// Command-V is posted only while the original target still owns focus, and the
/// snapshot is restored only if no person or application changed the clipboard
/// in the meantime. Consecutive Keypad commits share the original snapshot.
public final class ClipboardPreservingTextOutput: TextOutput {
    typealias EventPoster = (CGEvent, pid_t?) -> Void
    typealias RestoreScheduler = ClipboardPasteSession.RestoreScheduler

    private static let commandKeyCode: CGKeyCode = 0x37
    private static let pasteKeyCode: CGKeyCode = 0x09
    private static let deleteKeyCode: CGKeyCode = 0x33
    private static let returnKeyCode: CGKeyCode = 0x24

    private let permission: AccessibilityPermissionChecking
    private let targetResolver: TextTargetResolving
    private let pasteSession: ClipboardPasteSession
    private let postEvent: EventPoster
    private let interEventDelay: TimeInterval
    private let log: Log

    public init(
        permission: AccessibilityPermissionChecking = AccessibilityPermission(),
        targetResolver: TextTargetResolving,
        log: Log,
        interEventDelay: TimeInterval = 0.01,
        restoreDelay: TimeInterval = 0.25
    ) {
        self.permission = permission
        self.targetResolver = targetResolver
        self.pasteSession = ClipboardPasteSession(restoreDelay: restoreDelay)
        self.postEvent = { event, pid in
            if let pid { event.postToPid(pid) } else { event.post(tap: .cghidEventTap) }
        }
        self.interEventDelay = interEventDelay
        self.log = log
    }

    init(
        permission: AccessibilityPermissionChecking,
        targetResolver: TextTargetResolving,
        pasteboard: NSPasteboard,
        postEvent: @escaping EventPoster,
        scheduleRestore: @escaping RestoreScheduler,
        interEventDelay: TimeInterval = 0,
        restoreDelay: TimeInterval = 0.25,
        log: Log
    ) {
        self.permission = permission
        self.targetResolver = targetResolver
        self.pasteSession = ClipboardPasteSession(
            pasteboard: pasteboard, restoreDelay: restoreDelay, scheduleRestore: scheduleRestore
        )
        self.postEvent = postEvent
        self.interEventDelay = interEventDelay
        self.log = log
    }

    public func apply(_ commands: [TextCommand], to target: TextTarget) throws {
        guard !commands.isEmpty else { return }
        guard permission.isTrusted else { throw TextOutputError.accessibilityPermissionMissing }
        try verify(target)

        guard let source = CGEventSource(stateID: .privateState) else {
            throw TextOutputError.eventSourceUnavailable
        }
        source.localEventsSuppressionInterval = 0

        for command in commands {
            try verify(target)
            switch command {
            case .insert(let text):
                try paste(text, source: source, target: target)
            case .deleteBackward(let count):
                for _ in 0..<max(0, count) {
                    try verify(target)
                    try tapKey(Self.deleteKeyCode, flags: [], source: source, target: target)
                }
            case .deleteWordBackward:
                try tapKey(Self.deleteKeyCode, flags: .maskAlternate, source: source, target: target)
            case .newline:
                try tapKey(Self.returnKeyCode, flags: [], source: source, target: target)
            }
        }
    }

    private func paste(_ text: String, source: CGEventSource, target: TextTarget) throws {
        guard let commandDown = CGEvent(
            keyboardEventSource: source,
            virtualKey: Self.commandKeyCode,
            keyDown: true
        ), let pasteDown = CGEvent(
            keyboardEventSource: source,
            virtualKey: Self.pasteKeyCode,
            keyDown: true
        ), let pasteUp = CGEvent(
            keyboardEventSource: source,
            virtualKey: Self.pasteKeyCode,
            keyDown: false
        ), let commandUp = CGEvent(
            keyboardEventSource: source,
            virtualKey: Self.commandKeyCode,
            keyDown: false
        ) else {
            throw TextOutputError.eventSourceUnavailable
        }

        commandDown.flags = .maskCommand
        pasteDown.flags = .maskCommand
        pasteUp.flags = .maskCommand
        commandUp.flags = []

        guard !text.isEmpty else { return }
        try pasteSession.paste(text) { ownsClipboard in
            try verify(target)
            postEvent(commandDown, nil)
            defer { postEvent(commandUp, nil) }
            wait()
            try verify(target)
            guard ownsClipboard() else { throw TextOutputError.targetChanged }
            postEvent(pasteDown, nil)
            wait()
            postEvent(pasteUp, nil)
            wait()
        }
        log.debug("Keypad paste posted with clipboard restoration armed")
    }

    private func tapKey(
        _ keyCode: CGKeyCode,
        flags: CGEventFlags,
        source: CGEventSource,
        target: TextTarget
    ) throws {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        else { throw TextOutputError.eventSourceUnavailable }
        down.flags = flags
        up.flags = flags
        try verify(target)
        postEvent(down, target.processIdentifier)
        wait()
        postEvent(up, target.processIdentifier)
    }

    private func verify(_ target: TextTarget) throws {
        guard let current = targetResolver.resolveCurrentTarget().target else {
            throw TextOutputError.targetChanged
        }
        switch target.anchor {
        case .focusedElement:
            guard current == target else { throw TextOutputError.targetChanged }
        case .frontmostApplication:
            // A Chromium editor can alternate between hiding and exposing its
            // exact AX element while keyboard focus stays put. The fallback's
            // contract is deliberately application-scoped: the same PID may
            // gain a stronger exact-element anchor without invalidating the
            // pending Keypad commit, but any app switch still fails closed.
            guard current.processIdentifier == target.processIdentifier else {
                throw TextOutputError.targetChanged
            }
        }
    }

    private func wait() {
        guard interEventDelay > 0 else { return }
        Thread.sleep(forTimeInterval: interEventDelay)
    }
}

/// Keypad and Codex share clipboard ownership rules. Each caller keeps its own
/// target checks and key delivery. A later copy always wins. — GPT-6.3 Astra
public final class ClipboardPasteSession {
    public typealias RestoreScheduler = (TimeInterval, @escaping () -> Void) -> Void

    private let pasteboard: NSPasteboard
    private let scheduleRestore: RestoreScheduler
    private let restoreDelay: TimeInterval
    private var originalSnapshot: PasteboardSnapshot?
    private var activeLease: Lease?

    public init(
        pasteboard: NSPasteboard = .general,
        restoreDelay: TimeInterval = 0.25,
        scheduleRestore: @escaping RestoreScheduler = { delay, action in
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: action)
        }
    ) {
        self.pasteboard = pasteboard
        self.restoreDelay = restoreDelay
        self.scheduleRestore = scheduleRestore
    }

    public func paste<Value>(_ text: String, send: (_ ownsClipboard: () -> Bool) throws -> Value) throws -> Value {
        guard !text.isEmpty else { throw TextOutputError.eventSourceUnavailable }

        let revision = pasteboard.changeCount
        let snapshot: PasteboardSnapshot
        if let lease = activeLease, owns(lease), let originalSnapshot {
            snapshot = originalSnapshot
        } else {
            snapshot = PasteboardSnapshot(capturing: pasteboard)
        }

        let identifier = UUID().uuidString
        let item = NSPasteboardItem()
        guard item.setString(text, forType: .string),
              item.setString(identifier, forType: Self.markerType),
              pasteboard.changeCount == revision else { throw TextOutputError.targetChanged }
        let cleared = pasteboard.clearContents()
        guard pasteboard.writeObjects([item]) else {
            if pasteboard.changeCount == cleared { snapshot.restore(to: pasteboard) }
            throw TextOutputError.eventSourceUnavailable
        }

        let lease = Lease(identifier: identifier, expectedText: text, changeCount: pasteboard.changeCount)
        guard owns(lease) else { throw TextOutputError.targetChanged }
        originalSnapshot = snapshot
        activeLease = lease
        let result: Value
        do {
            result = try send { self.owns(lease) }
        } catch {
            restoreIfOwned(lease, snapshot: snapshot)
            throw error
        }
        scheduleRestore(restoreDelay) { [self] in
            restoreIfOwned(lease, snapshot: snapshot)
        }
        return result
    }

    private func owns(_ lease: Lease) -> Bool {
        lease.isOwned(on: pasteboard, markerType: Self.markerType)
    }

    private func restoreIfOwned(_ lease: Lease, snapshot: PasteboardSnapshot) {
        guard activeLease == lease else { return }
        if owns(lease) { snapshot.restore(to: pasteboard) }
        activeLease = nil
        originalSnapshot = nil
    }

    private static let markerType = NSPasteboard.PasteboardType(
        "com.ethansk.agentic-mouse.keypad-paste-session"
    )

    private struct Lease: Equatable {
        let identifier: String
        let expectedText: String
        let changeCount: Int

        func isOwned(on pasteboard: NSPasteboard, markerType: NSPasteboard.PasteboardType) -> Bool {
            pasteboard.changeCount == changeCount
                && pasteboard.string(forType: .string) == expectedText
                && pasteboard.string(forType: markerType) == identifier
        }
    }
}
#endif
