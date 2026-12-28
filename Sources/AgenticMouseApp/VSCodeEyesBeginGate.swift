// One-session admission for Better Git's atomic Default Eyes begin. The owner
// explicitly qualifies every running extension host before sending enable;
// installed version files never grant this lease. No cross-app probe protocol.
import AppKit
import Darwin
import ScimitarKit

@MainActor
final class VSCodeEyesBeginGate {
    static let variableName = "agentic_mouse_vscode_eyes_begin_v2_expires_at"

    enum ReadinessLoss: String {
        case sessionUnavailable = "session access unavailable"
        case processesUnavailable = "admitted processes unavailable"
        case leaseFailure = "Karabiner Eyes lease failed"
    }

    struct Command: Decodable {
        let command: String
        let enabled: Bool
        let codePID: Int32?
        let hostPIDs: [Int32]?
        enum CodingKeys: String, CodingKey {
            case command, enabled
            case codePID = "code_pid"
            case hostPIDs = "host_pids"
        }
        static func decode(_ data: Data) throws -> Self {
            let value = try JSONDecoder().decode(Self.self, from: data)
            guard value.command == "agentic_mouse_vscode_eyes_begin_gate" else {
                throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "wrong gate namespace"))
            }
            return value
        }
    }

    typealias WatchProcess = @MainActor (Int32, DispatchSource.ProcessEvent, @escaping @MainActor () -> Void) -> (() -> Void)?
    private let lease: ColorProofLeaseControlling
    private let scheduler: TickScheduler
    private let usesLegacyTap: () -> Bool
    private var publishing = false
    private let allowed: () -> Bool
    private let validate: @MainActor (Int32, [Int32]) -> Bool
    private let watch: WatchProcess
    private var cancelWatches: [() -> Void] = []
    private var generation = 0
    private(set) var isEnabled = false
    var onProcessInvalidation: (() -> Void)?
    var onReadinessLoss: ((ReadinessLoss) -> Void)?

    init(lease: ColorProofLeaseControlling, scheduler: TickScheduler,
         usesLegacyTap: @escaping () -> Bool, allowed: @escaping () -> Bool,
         validate: @escaping @MainActor (Int32, [Int32]) -> Bool = VSCodeEyesBeginGate.validateProcesses,
         watch: @escaping WatchProcess = VSCodeEyesBeginGate.watchProcess) {
        self.lease = lease; self.scheduler = scheduler; self.allowed = allowed
        self.usesLegacyTap = usesLegacyTap
        self.validate = validate; self.watch = watch
        lease.deactivate() // Clear any previous companion’s routing choice once at startup.
    }

    @discardableResult
    func handle(_ command: Command, watchedCodePID: Int32? = nil) -> Bool {
        reset()
        guard command.enabled else { return true }
        guard allowed(), let codePID = command.codePID, let hostPIDs = command.hostPIDs,
              codePID > 1, !hostPIDs.isEmpty, hostPIDs.count <= 64,
              hostPIDs.allSatisfy({ $0 > 1 && $0 != codePID }),
              Set(hostPIDs).count == hostPIDs.count,
              validate(codePID, hostPIDs) else { return false }
        let token = generation
        // The receipt observer already watches this exact main for fork/exec/exit.
        // Direct gate commands still install their own main watch. Two overlapping
        // watches used to revoke the same proof twice. Found by Gemini 4 Neon. Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
        let processesToWatch = watchedCodePID == codePID ? hostPIDs : [codePID] + hostPIDs
        for pid in processesToWatch {
            guard let cancel = watch(pid, Self.events(for: pid, codePID: codePID), { [weak self] in
                guard let self, self.generation == token else { return }
                self.reset()
                self.onProcessInvalidation?()
            }) else { reset(); return false }
            cancelWatches.append(cancel)
        }
        // Catch exit between validation and installing the process observers.
        guard validate(codePID, hostPIDs) else { reset(); return false }
        // Ethan's "extra check": both initialEyes variants start in Eyes by
        // default. Only legacy single-tap routing needs a Karabiner expiry.
        // Keep the process watches and the press-time owner checks in both modes.
        // — GPT-6.3 Astra
        isEnabled = true
        guard usesLegacyTap() else { return true }
        publishing = true
        do { try lease.activate() } catch { reset(); return false }
        scheduler.start(interval: 2) { [weak self] in
            guard let self, self.generation == token, self.isEnabled, self.publishing else { return }
            guard self.allowed() else { self.revokeReadiness(.sessionUnavailable); return }
            guard self.validate(codePID, hostPIDs) else { self.revokeReadiness(.processesUnavailable); return }
            do { try self.lease.renew() } catch { self.revokeReadiness(.leaseFailure) }
        }
        return true
    }

    /// The asynchronous writer must use the same fail-closed notification as a
    /// synchronous renewal error. Reset alone stranded the observer until another
    /// physical press. Found and fixed by GPT-6.1 Sol. — GPT-6.1 Sol
    func leaseDidFail() {
        guard publishing else { return }
        revokeReadiness(.leaseFailure)
    }

    func reset() {
        generation &+= 1
        isEnabled = false
        scheduler.stop()
        cancelWatches.forEach { $0() }; cancelWatches.removeAll()
        if publishing {
            publishing = false
            lease.deactivate()
        }
    }

    private func revokeReadiness(_ reason: ReadinessLoss) {
        let wasEnabled = isEnabled
        reset()
        if wasEnabled { onReadinessLoss?(reason) }
    }

    private static func validateProcesses(_ codePID: Int32, _ hostPIDs: [Int32]) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: codePID), !app.isTerminated,
              app.bundleIdentifier == "com.microsoft.VSCode", let bundle = app.bundleURL else { return false }
        return hostPIDs.allSatisfy { pid in
            // proc_info.h defines PROC_PIDPATHINFO_MAXSIZE as 4 * MAXPATHLEN;
            // that compound macro is not imported by Swift on all SDKs.
            var path = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
            guard proc_pidpath(pid, &path, UInt32(path.count)) > 0 else { return false }
            return String(cString: path).hasPrefix(bundle.path + "/Contents/Frameworks/")
                && kill(pid, 0) == 0
        }
    }

    static func events(for pid: Int32, codePID: Int32) -> DispatchSource.ProcessEvent {
        // Git and language-worker children are routine extension-host work.
        // They neither change that host's identity nor justify a Code --status
        // query. Only the Code main process watches fork for new host creation.
        pid == codePID ? [.exit, .fork, .exec] : [.exit, .exec]
    }

    private static func watchProcess(_ pid: Int32, events: DispatchSource.ProcessEvent, changed: @escaping @MainActor () -> Void) -> (() -> Void)? {
        guard kill(pid, 0) == 0 else { return nil }
        let source = DispatchSource.makeProcessSource(identifier: pid, eventMask: events, queue: .main)
        source.setEventHandler { MainActor.assumeIsolated { changed() } }
        source.resume()
        return { source.cancel() }
    }
}
