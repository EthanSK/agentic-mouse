import AppKit
import ScimitarKit

@MainActor
protocol SessionActivityObserving: AnyObject {
    var onSessionBecameActive: (() -> Void)? { get set }
    var onSessionResignedActive: (() -> Void)? { get set }
    var onSessionMayBeAvailable: (() -> Void)? { get set }
    func start()
    func stop()
}

/// Observes public NSWorkspace user-session, sleep/wake, and application
/// activation notifications. Loginwindow activation is an immediate lockdown;
/// leaving it or waking a display only arms positive user-input proof.
///
/// Apple guarantees that an app launched into an inactive session receives
/// `sessionDidResignActiveNotification` between will-finish and did-finish
/// launching. AppDelegate therefore starts this observer in will-finish and
/// confirms the session only after did-finish.
@MainActor
final class WorkspaceSessionActivityObserver: NSObject, SessionActivityObserving {
    var onSessionBecameActive: (() -> Void)?
    var onSessionResignedActive: (() -> Void)?
    var onSessionMayBeAvailable: (() -> Void)?

    private let center: NotificationCenter
    private var isStarted = false
    private var sessionIsActive = true
    private var loginWindowOwnsSession = false

    init(center: NotificationCenter = NSWorkspace.shared.notificationCenter) {
        self.center = center
        super.init()
    }

    func start() {
        guard !isStarted else { return }
        isStarted = true
        sessionIsActive = true
        center.addObserver(
            self,
            selector: #selector(sessionBecameActive),
            name: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(sessionResignedActive),
            name: NSWorkspace.sessionDidResignActiveNotification,
            object: nil
        )
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification] {
            center.addObserver(
                self,
                selector: #selector(systemBecameUnavailable),
                name: name,
                object: nil
            )
        }
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            center.addObserver(
                self,
                selector: #selector(systemBecameAvailable),
                name: name,
                object: nil
            )
        }
        center.addObserver(
            self,
            selector: #selector(applicationDidActivate),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
    }

    func stop() {
        guard isStarted else { return }
        center.removeObserver(self)
        isStarted = false
    }

    @objc private func sessionBecameActive(_ notification: Notification) {
        sessionIsActive = true
        loginWindowOwnsSession = false
        onSessionBecameActive?()
    }

    @objc private func sessionResignedActive(_ notification: Notification) {
        sessionIsActive = false
        onSessionResignedActive?()
    }

    @objc private func systemBecameUnavailable(_ notification: Notification) {
        onSessionResignedActive?()
    }

    @objc private func systemBecameAvailable(_ notification: Notification) {
        // Display/system sleep is a temporary fail-closed boundary. Restore
        // only when no real session-resign event occurred; a locked or
        // switched-out session must wait for sessionDidBecomeActive.
        if sessionIsActive, !loginWindowOwnsSession {
            onSessionMayBeAvailable?()
        }
    }

    // NSRunningApplication can report the executable itself as the bundle
    // URL of a standalone tool. An enclosing app bundle remains distinct.
    static func isStandalone(executable: URL?, bundleURL: URL?, policy: NSApplication.ActivationPolicy) -> Bool {
        // An accessory tool can become active from its window without a Dock icon.
        guard policy == .regular || policy == .accessory else { return false }
        guard let executable, executable.isFileURL, !executable.hasDirectoryPath else { return false }
        return bundleURL == nil || bundleURL?.standardizedFileURL == executable.standardizedFileURL
    }

    @objc private func applicationDidActivate(_ notification: Notification) {
        guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
                as? NSRunningApplication
        else { handleActivatedBundleIdentifier(nil); return }
        let bundle = application.bundleIdentifier
        handleActivatedBundleIdentifier(bundle, activeBareTool:
            bundle == nil && application.processIdentifier > 1 && application.isActive &&
            !application.isTerminated && application == NSWorkspace.shared.frontmostApplication &&
            Self.isStandalone(executable: application.executableURL, bundleURL: application.bundleURL, policy: application.activationPolicy))
    }

    func handleActivatedBundleIdentifier(_ bundleIdentifier: String?, activeBareTool: Bool = false) {
        // An unbundled foreground tool can own the keyboard on an already
        // unlocked desktop. Clearing the lease here would swallow both the
        // recording button and its availability check before either app saw it.
        // Never grant, restore or renew a lease on this evidence. After launch,
        // lock or sleep the ordinary input proof still requires a normal app.
        if bundleIdentifier == nil, activeBareTool { return }
        if GlobalInputLaunchSessionUnlockProof.blocksSession(bundleIdentifier) {
            loginWindowOwnsSession = true
            onSessionResignedActive?()
        } else if loginWindowOwnsSession {
            loginWindowOwnsSession = false
            if sessionIsActive { onSessionMayBeAvailable?() }
        }
    }

    deinit { center.removeObserver(self) }
}

/// Only the global input boundary waits for its initial write to complete.
/// Ordinary mode leases keep their asynchronous activation contract. — GPT-6.2 Astra
protocol SessionSecurityLease: ColorProofLeaseControlling {
    @MainActor func activate(whenWritten: @escaping @MainActor () -> Void) throws
}

/// Owns the fail-closed permission for every Agentic Mouse command.
///
/// Karabiner receives an absolute three-second lease, renewed every second only
/// while the macOS user session is active. Lock/switch-out clears it
/// immediately. A crash, kill, missing CLI, or stalled writer lets it expire,
/// so the generated locked-session sink consumes the exact mouse transports.
@MainActor
final class SessionSecurityController {
    nonisolated static let variableName = "agentic_mouse_session_unlocked_expires_at"

    enum State: Equatable {
        case awaitingLaunchConfirmation
        case unlocked
        case locked
    }

    private let observer: SessionActivityObserving
    private let lease: SessionSecurityLease
    private let scheduler: TickScheduler
    private let launchUnlockProof: LaunchSessionUnlockProofObserving
    private let heartbeatInterval: TimeInterval
    private let log: Log
    private let recoverableLeaseError: (Error) -> Bool
    private(set) var state: State = .awaitingLaunchConfirmation
    private(set) var leaseFailed = false
    private var started = false
    private var sessionIsActive = false
    private var awaitingInputProof = false
    private var recoveryAttempt = 0
    private var pendingUnlock: UUID?

    var onLockdown: (() -> Void)?
    var onUnlock: (() -> Void)?
    var isUnlocked: Bool { state == .unlocked }

    init(
        observer: SessionActivityObserving,
        lease: SessionSecurityLease,
        scheduler: TickScheduler,
        launchUnlockProof: LaunchSessionUnlockProofObserving? = nil,
        log: Log,
        heartbeatInterval: TimeInterval = 1,
        recoverableLeaseError: @escaping (Error) -> Bool = { error in
            guard let error = error as? KarabinerModeBridgeError else { return false }
            switch error {
            case .commandLineUnavailable, .commandLineFailed, .commandLineTimedOut, .commandLineAcknowledgementMissing:
                return true
            case .socketPathOccupied, .systemCall:
                return false
            }
        }
    ) {
        self.observer = observer
        self.lease = lease
        self.scheduler = scheduler
        self.launchUnlockProof = launchUnlockProof ?? GlobalInputLaunchSessionUnlockProof()
        self.log = log
        self.heartbeatInterval = heartbeatInterval
        self.recoverableLeaseError = recoverableLeaseError
    }

    func start() {
        guard !started else { return }
        started = true
        state = .awaitingLaunchConfirmation
        sessionIsActive = false
        awaitingInputProof = false
        recoveryAttempt = 0
        scheduler.stop()
        launchUnlockProof.stop()
        lease.deactivate()
        launchUnlockProof.onUnlockedInput = { [weak self] in
            guard let self,
                  self.awaitingInputProof,
                  self.sessionIsActive
            else { return }
            self.markUnlocked()
        }
        observer.onSessionBecameActive = { [weak self] in self?.markUnlocked() }
        observer.onSessionResignedActive = { [weak self] in self?.markLocked() }
        observer.onSessionMayBeAvailable = { [weak self] in self?.beginUnlockProof() }
        observer.start()
        log.info("mouse command security boundary awaiting session confirmation")
    }

    /// Call from applicationDidFinishLaunching. A supervised relaunch can occur
    /// while loginwindow owns an ordinary locked session without a synchronous
    /// NSWorkspace state query, so launch remains closed until the session
    /// delivers positive global input or an explicit became-active notification.
    func confirmActiveSessionAfterLaunch() {
        guard state == .awaitingLaunchConfirmation else { return }
        beginUnlockProof()
    }

    private func beginUnlockProof() {
        guard started else { return }
        sessionIsActive = true
        awaitingInputProof = true
        guard ensureUnlockProofMonitoring() else {
            state = .locked
            log.error("could not observe unlocked-session input; mouse commands remain disabled")
            onLockdown?()
            return
        }
        log.info("mouse command security boundary awaiting unlocked-session input proof")
    }

    @discardableResult
    func ensureUnlockProofMonitoring() -> Bool {
        guard started, awaitingInputProof, state != .unlocked else { return true }
        return launchUnlockProof.start()
    }

    func markUnlocked() {
        guard started else { return }
        launchUnlockProof.stop()
        awaitingInputProof = false
        sessionIsActive = true
        attemptToUnlock()
    }

    private func attemptToUnlock() {
        guard started, sessionIsActive, !isUnlocked, pendingUnlock == nil else { return }
        let attempt = UUID()
        pendingUnlock = attempt
        scheduler.stop()
        do {
            // Queuing a write is not a successful unlock. Publishing it here
            // reopened Eyes and reset the backoff throughout a daemon outage.
            // Found by GPT-6.2 Astra. Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
            try lease.activate { [weak self] in
                guard let self, self.pendingUnlock == attempt, self.started, self.sessionIsActive else { return }
                self.pendingUnlock = nil
                self.recoveryAttempt = 0
                self.leaseFailed = false
                self.state = .unlocked
                self.scheduler.start(interval: self.heartbeatInterval) { [weak self] in self?.renew() }
                self.log.info("macOS user session active; mouse commands enabled")
                self.onUnlock?()
            }
        } catch {
            failClosed(error, retryIfRecoverable: true)
        }
    }

    func markLocked() {
        guard started else { return }
        launchUnlockProof.stop()
        sessionIsActive = false
        pendingUnlock = nil
        leaseFailed = false
        awaitingInputProof = false
        recoveryAttempt = 0
        let changed = state != .locked
        state = .locked
        scheduler.stop()
        lease.deactivate()
        if changed {
            log.notice("macOS user session inactive; mouse commands disabled")
            onLockdown?()
        }
    }

    func handleLeaseFailure(_ error: Error) {
        failClosed(error, retryIfRecoverable: true)
    }

    func stop() {
        guard started else { return }
        started = false
        pendingUnlock = nil
        sessionIsActive = false
        awaitingInputProof = false
        recoveryAttempt = 0
        state = .locked
        scheduler.stop()
        launchUnlockProof.stop()
        lease.deactivate()
        observer.stop()
        observer.onSessionBecameActive = nil
        observer.onSessionResignedActive = nil
        observer.onSessionMayBeAvailable = nil
        launchUnlockProof.onUnlockedInput = nil
    }

    private func renew() {
        guard state == .unlocked else { return }
        do {
            try lease.renew()
        } catch {
            failClosed(error, retryIfRecoverable: true)
        }
    }

    private func failClosed(_ error: Error, retryIfRecoverable: Bool) {
        pendingUnlock = nil
        leaseFailed = true
        let changed = state != .locked
        state = .locked
        scheduler.stop()
        lease.deactivate()
        log.error("mouse command security lease failed closed: \(error)")
        if changed { onLockdown?() }
        if retryIfRecoverable,
           started,
           sessionIsActive,
           recoverableLeaseError(error) {
            scheduleRecoveryAttempt()
        }
    }

    private func scheduleRecoveryAttempt() {
        let delays: [TimeInterval] = [1, 2, 5, 10, 30]
        let delay = delays[min(recoveryAttempt, delays.count - 1)]
        recoveryAttempt += 1
        log.notice("Karabiner security lease recovery scheduled in \(delay) seconds")
        scheduler.start(interval: delay) { [weak self] in
            self?.attemptToUnlock()
        }
    }
}
