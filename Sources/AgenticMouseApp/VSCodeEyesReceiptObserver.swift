// Event-driven recovery of Default Eyes admission after host/app/session changes.
// Better Git owns receipt files; this consumer never writes or removes them.
import AppKit
import Darwin
import Foundation

@MainActor
final class VSCodeEyesReceiptObserver {
    typealias TargetProvider = @MainActor () -> VSCodeEyesHostReceipts.Target?
    typealias ReadProof = (VSCodeEyesHostReceipts.Target, URL) -> Result<VSCodeEyesHostProof, VSCodeEyesHostReceipts.ReadFailure>
    private let gate: VSCodeEyesBeginGate
    private let directory: URL
    private let allowed: () -> Bool
    private let onStatus: (Bool) -> Void
    private let queue = DispatchQueue(label: "com.ethansk.agentic-mouse.eyes-host-proof", qos: .utility)
    private let reader: VSCodeEyesProcessReader
    private let targetProvider: TargetProvider
    private let readProof: ReadProof?
    private let observeCode: VSCodeEyesBeginGate.WatchProcess
    private let diagnostic: @Sendable (String) -> Void
    private var filesystem: DispatchSourceFileSystemObject?
    private var watchedDirectory: URL?
    private var observers: [NSObjectProtocol] = []
    private var started = false
    private var busy = false
    private var pending = false
    private var generation = 0
    private var admitted: VSCodeEyesHostProof?
    private var unchangedReceiptCandidate: VSCodeEyesHostProof?
    private var watcherID = UUID()
    private var codePID: Int32?
    private var cancelCodeWatch: (() -> Void)?
    private var hasAttemptedRecovery = false

    init(gate: VSCodeEyesBeginGate, directory: URL = VSCodeEyesHostReceipts.directory,
         allowed: @escaping () -> Bool, onStatus: @escaping (Bool) -> Void,
         targetProvider: @escaping TargetProvider = VSCodeEyesReceiptObserver.currentTarget,
         readProof: ReadProof? = nil,
         observeCode: @escaping VSCodeEyesBeginGate.WatchProcess = VSCodeEyesReceiptObserver.watchCode,
         diagnostic: @escaping @Sendable (String) -> Void = { _ in }) {
        self.gate = gate; self.directory = directory; self.allowed = allowed; self.onStatus = onStatus
        self.targetProvider = targetProvider
        self.observeCode = observeCode
        self.diagnostic = diagnostic
        self.reader = VSCodeEyesProcessReader()
        self.readProof = readProof
    }

    /// The exact watched host set for a native physical hold. A soft refresh
    /// retains this owner; missing/revoked proof cannot bootstrap Eyes or finish
    /// against a newly activated host. — GPT-6.1 Sol
    var atomicNavigationOwner: VSCodeEyesHostProof? {
        guard started, gate.isEnabled, targetProvider()?.pid == admitted?.code.pid,
              admitted?.capabilities.contains("atomic-default-eyes-begin-v2") == true else { return nil }
        return admitted
    }

    var supportsContinuousStagePreview: Bool {
        started && gate.isEnabled && targetProvider()?.pid == admitted?.code.pid
            && admitted?.capabilities.contains("continuous-eyes-review-v1") == true
    }

    var supportsContinuousStagePreviewClicks: Bool {
        supportsContinuousStagePreview && admitted?.capabilities.contains("continuous-eyes-review-click-v2") == true
    }

    /// A refused physical press requests one fresh proof, never a deferred BEGIN.
    /// A transient incomplete snapshot otherwise stays refused until an unrelated
    /// app/filesystem event, so release/repress alone cannot recover. In-flight
    /// reads keep their generation and are never duplicated by repeated presses.
    /// Both missing-owner and incomplete-native-evidence refusals use this route;
    /// the caller has already rejected the press before requesting another read.
    /// Found and fixed by GPT-6.1 Sol.
    func requestNavigationReadiness() {
        guard started, !busy, allowed() else { return }
        diagnostic("navigation press requested a fresh running-host proof")
        refresh()
    }

    func start() {
        guard !started else { return }
        started = true
        gate.onProcessInvalidation = { [weak self] in
            self?.diagnostic("admitted process changed; proof revoked")
            self?.invalidate()
            self?.refresh()
        }
        gate.onReadinessLoss = { [weak self] reason in
            self?.gateReadinessLost(reason)
        }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didActivateApplicationNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] notification in
                guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      app.bundleIdentifier == "com.microsoft.VSCode" else { return }
                MainActor.assumeIsolated {
                    self?.applicationChanged(pid: app.processIdentifier,
                        activated: notification.name == NSWorkspace.didActivateApplicationNotification)
                }
            })
        }
        refresh()
    }

    func stop() {
        started = false
        invalidate()
        filesystem?.cancel(); filesystem = nil; watchedDirectory = nil
        cancelCodeWatch?(); cancelCodeWatch = nil; codePID = nil
        observers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }; observers.removeAll()
        gate.onProcessInvalidation = nil
        gate.onReadinessLoss = nil
    }

    func invalidate() {
        let wasEnabled = gate.isEnabled
        generation &+= 1
        pending = false
        admitted = nil
        unchangedReceiptCandidate = nil
        reader.cancel()
        gate.reset()
        if wasEnabled { onStatus(false) }
    }

    func applicationChanged(pid: Int32, activated: Bool) {
        // macOS Code --status briefly launches its own windowless Code app.
        // Its launch/termination must not invalidate the query producing it.
        // The selected main's kernel watch owns its lifetime; new windows/hosts
        // publish receipts, and activation of another main revokes admission.
        guard activated || codePID == nil || codePID == pid else { return }
        if activated && codePID != pid { invalidate() }
        hasAttemptedRecovery = false
        readCurrentProof(reactivating: activated ? pid : nil)
    }

    func refresh() {
        hasAttemptedRecovery = false
        readCurrentProof()
    }

    /// Recover once from an independently revoked gate, with no retained input
    /// or stale proof. A second failure waits for a real app/file/process/session
    /// event or fresh press; it cannot become a read/write retry loop. This fixes
    /// silent gate loss, not the unretained trigger of a past physical failure.
    /// Found and fixed by GPT-6.1 Sol. — GPT-6.1 Sol
    private func gateReadinessLost(_ reason: VSCodeEyesBeginGate.ReadinessLoss) {
        guard started else { return }
        let canRecover = !hasAttemptedRecovery && allowed()
        diagnostic("gate revoked: \(reason.rawValue); \(canRecover ? "one fresh proof requested" : "waiting for a fresh external event")")
        invalidate()
        onStatus(false)
        guard canRecover else { return }
        hasAttemptedRecovery = true
        readCurrentProof()
    }

    private func readCurrentProof(reactivating pid: Int32? = nil) {
        guard started else { return }
        configureWatcher()
        guard allowed() else { invalidate(); return }
        // Ethan saw two numbered VS Code icons on Command-Tab. Code --status
        // launches another registered app. Only a return to the same watched
        // editor may join an existing read or try the full unchanged-proof
        // comparison below. A refused press still requests a fresh snapshot.
        // Found and fixed by GPT-6.3 Astra.
        let sameEditor = pid != nil && pid == codePID && pid == admitted?.code.pid && gate.isEnabled
        if sameEditor && busy { return }
        generation &+= 1
        guard !busy else { pending = true; return }
        guard let target = targetProvider() else {
            // The status helper can make a soft target snapshot ambiguous. Live
            // kernel/receipt watches still own revocation of the existing proof.
            // Found and fixed by GPT-6.1 Sol.
            if admitted != nil && gate.isEnabled {
                diagnostic("soft refresh has no unambiguous target; retained watched proof")
                return
            }
            cancelCodeWatch?(); cancelCodeWatch = nil; codePID = nil
            diagnostic("no unambiguous Code main process")
            admitted = nil; gate.reset(); onStatus(false); return
        }
        if codePID != target.pid {
            cancelCodeWatch?(); cancelCodeWatch = nil; codePID = target.pid
            cancelCodeWatch = observeCode(target.pid, [.fork, .exec, .exit], { [weak self] in
                guard let self, self.started, self.codePID == target.pid else { return }
                self.diagnostic("Code main process changed; proof revoked")
                self.invalidate(); self.refresh()
            })
        }
        guard cancelCodeWatch != nil else { gate.reset(); onStatus(false); return }
        let token = generation, directory = directory, diagnostic = diagnostic
        let candidate = unchangedReceiptCandidate ?? (sameEditor && target.pid == pid ? admitted : nil)
        // Both snapshot routes share the epoch captured before queuing any work. — GPT-6.2 Astra
        let run = reader.scopedRun()
        let readProof: ReadProof = self.readProof ?? { target, directory in
            VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, diagnostic: diagnostic)
        }
        busy = true; pending = false
        queue.async { [weak self] in
            let unchanged = candidate.flatMap {
                VSCodeEyesHostReceipts.unchangedProof($0, target: target, directory: directory, run: run)
            }
            let result = unchanged.map { Result<VSCodeEyesHostProof, VSCodeEyesHostReceipts.ReadFailure>.success($0) }
                ?? readProof(target, directory)
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.busy = false
                guard self.started else { return }
                if token == self.generation, self.allowed() {
                    self.unchangedReceiptCandidate = nil
                    let currentPID = self.targetProvider()?.pid
                    if case .success(let proof) = result, currentPID == target.pid {
                        // An unrelated worker fork may leave the qualified host set
                        // unchanged. Restore automatically; do not require a human.
                        if self.admitted != proof || !self.gate.isEnabled {
                            let command = VSCodeEyesBeginGate.Command(command: "agentic_mouse_vscode_eyes_begin_gate",
                                enabled: true, codePID: proof.code.pid, hostPIDs: proof.hosts.map(\.pid))
                            if self.gate.handle(command, watchedCodePID: self.codePID) { self.admitted = proof }
                            else { self.admitted = nil }
                            self.onStatus(self.gate.isEnabled)
                        }
                    } else {
                        let wasEnabled = self.gate.isEnabled
                        // Routine activation checks must not revoke still-watched
                        // proof because a read-only CLI snapshot failed. Actual
                        // process/receipt/session events invalidate before reading.
                        // Found and fixed by GPT-6.1 Sol.
                        if case .success(let proof) = result, currentPID == nil, wasEnabled, self.admitted == proof {
                            // The status helper may temporarily obscure the original
                            // main. Keep only the same fully rechecked, watched proof.
                            // Found by Gemini 4 Neon. Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
                            self.diagnostic("ambiguous completion; retained identical watched proof")
                        } else if case .failure(.processUnavailable) = result, wasEnabled,
                                  self.admitted?.code.pid == target.pid, currentPID == nil || currentPID == target.pid {
                            self.diagnostic("soft refresh incomplete; retained watched proof")
                        } else {
                            self.diagnostic("no complete running-host proof")
                            self.admitted = nil; self.gate.reset()
                            if wasEnabled { self.onStatus(false) }
                            // A changing native snapshot still refuses every
                            // input. Take at most one new complete snapshot,
                            // rather than stranding readiness until a click.
                            // Invalid receipts/capabilities never use this path.
                            // Found and fixed by GPT-6.1 Sol.
                            if case .failure(.incompleteNativeSet) = result, !self.hasAttemptedRecovery {
                                self.hasAttemptedRecovery = true
                                self.pending = true
                                self.diagnostic("incomplete native set; one fresh proof requested")
                            }
                        }
                    }
                }
                // Invalidation discards the result. Only a newer explicitly
                // requested read may start work again. Found by Gemini 4 Neon. Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
                if self.pending { self.readCurrentProof() }
            }
        }
    }

    private static func currentTarget() -> VSCodeEyesHostReceipts.Target? {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.microsoft.VSCode")
            .filter { !$0.isTerminated && kill($0.processIdentifier, 0) == 0 }
        // Code's own windowless status helper has the same bundle identifier.
        // The actually active main is unambiguous; background ambiguity remains
        // unqualified rather than guessing. Found and fixed by GPT-6.1 Sol.
        let active = apps.filter(\.isActive)
        guard let app = active.count == 1 ? active.first : (apps.count == 1 ? apps.first : nil),
              kill(app.processIdentifier, 0) == 0,
              let url = app.bundleURL else { return nil }
        return .init(pid: app.processIdentifier, appURL: url)
    }

    private static func watchCode(_ pid: Int32, events: DispatchSource.ProcessEvent, changed: @escaping @MainActor () -> Void) -> (() -> Void)? {
        guard kill(pid, 0) == 0 else { return nil }
        let source = DispatchSource.makeProcessSource(identifier: pid, eventMask: events, queue: .main)
        source.setEventHandler { MainActor.assumeIsolated { changed() } }
        source.resume()
        return { source.cancel() }
    }

    private func configureWatcher() {
        var ancestor = directory
        var isDirectory: ObjCBool = false
        while !FileManager.default.fileExists(atPath: ancestor.path, isDirectory: &isDirectory) || !isDirectory.boolValue {
            let parent = ancestor.deletingLastPathComponent()
            guard parent != ancestor else { return }
            ancestor = parent
        }
        guard watchedDirectory != ancestor else { return }
        let fd = open(ancestor.path, O_EVTONLY)
        guard fd >= 0 else { return }
        filesystem?.cancel()
        let token = UUID()
        watcherID = token
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename, .delete], queue: .main)
        source.setCancelHandler { close(fd) }
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.started, self.watcherID == token else { return }
                // A replaced directory needs a new descriptor even at the same path.
                if let flags = self.filesystem?.data, !flags.intersection([.rename, .delete]).isEmpty { self.watchedDirectory = nil }
                let candidate = self.watchedDirectory == self.directory
                    ? (self.admitted ?? self.unchangedReceiptCandidate) : nil
                self.diagnostic("receipt directory changed; proof revoked")
                self.invalidate()
                // Admission is already closed. Only a complete unchanged-byte,
                // child-set and kernel-lifetime comparison can skip Code --status.
                self.unchangedReceiptCandidate = candidate
                self.refresh()
            }
        }
        filesystem = source; watchedDirectory = ancestor; source.resume()
    }
}
