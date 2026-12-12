import AppKit
import ApplicationServices
import OSLog

/// A finite client of Stay's supported scripting commands, called only by the
/// existing explicit Organize Windows transaction. It owns no input or layout.
/// — GPT-6.1 Sol
actor StayLayoutRecoveryController {
    // Reuse the existing exact BSD lifetime/executable primitive, not a second
    // process identity implementation or the VS Code capability/receipt gate. — GPT-6.1 Sol
    typealias Owner = VSCodeEyesHostProof.NativeProcess
    enum Authorization: String, Sendable {
        case ready = "Ready", permission = "Needs permission", denied = "Allow in Settings"
        case unavailable = "Open Stay", busy = "Recovery in progress"
    }
    enum Outcome: Equatable, Sendable {
        case shortcutOnly(String)
        case requested
        case notConfirmed(String)
    }
    struct Operations: Sendable {
        var owner: @Sendable () -> Owner?
        var openIfNeeded: @Sendable () async -> Owner? = { nil }
        var profile: @Sendable () throws -> StayLayoutProfile
        var displays: @Sendable () throws -> [StayLiveDisplay]
        var permission: @Sendable (Owner, Bool) -> Authorization
        var activate: @Sendable (Owner, String) throws -> Bool
        var restore: @Sendable (Owner) throws -> Bool
    }
    private let operations: Operations
    private let log = Logger(subsystem: "com.ethan.agentic-mouse", category: "Stay")
    private var hasTransaction = false

    init(operations: Operations = StayLayoutRecoveryController.production) { self.operations = operations }

    func authorization(request: Bool = false) -> Authorization {
        guard !hasTransaction else { return .busy }
        guard let owner = operations.owner() else { return .unavailable }
        return operations.permission(owner, request)
    }

    func recover(isAllowed: @Sendable () async -> Bool) async -> Outcome {
        guard !hasTransaction else { return .notConfirmed("Recovery is already in progress") }
        hasTransaction = true
        defer { hasTransaction = false }
        guard !Task.isCancelled, await isAllowed() else { return .notConfirmed("Organize Windows admission is no longer current") }
        let owner: Owner
        if let running = operations.owner() {
            owner = running
        } else {
            let started = ProcessInfo.processInfo.systemUptime
            log.notice("Organize Windows waiting for Stay to launch in the background")
            guard let opened = await operations.openIfNeeded(), !Task.isCancelled, await isAllowed(),
                  operations.owner() == opened else {
                return .notConfirmed("Stay failed to become ready or the request expired")
            }
            owner = opened
            log.notice("Stay ready after \(Int((ProcessInfo.processInfo.systemUptime - started) * 1000)) ms")
        }
        guard let profile = try? operations.profile(),
              let before = try? operations.displays() else { return .shortcutOnly("Saved display metadata is unavailable") }
        let plan = StayRecoveryPlan.make(profile: profile, live: before)
        guard case .activate(let pairs) = plan else {
            return .shortcutOnly(plan == .unchanged ? "Saved displays already match" : "Displays are unknown, incompatible or ambiguous")
        }
        // An unavailable permission is known BEFORE sending any event. Only
        // this no-dispatch path may retain the original single hotkey fallback.
        guard operations.permission(owner, false) == .ready else { return .shortcutOnly("Native recovery needs Automation access to Stay") }
        guard !Task.isCancelled, await isAllowed(), operations.owner() == owner,
              (try? operations.profile()) == profile,
              (try? operations.displays()) == before else { return .notConfirmed("Input, Stay lifetime or saved/current display state changed") }
        do {
            // Stay, not Agentic Mouse, applies the named saved configuration.
            // Never Store, rewrite its database, change a mode or guess an ID.
            guard try operations.activate(owner, profile.name) else { return .notConfirmed("Stay declined Make Display Configuration Active") }
            guard !Task.isCancelled, await isAllowed(), operations.owner() == owner,
                  operations.permission(owner, false) == .ready,
                  let afterProfile = try? operations.profile(),
                  Self.sameSavedLayout(profile, afterProfile, pairs: pairs),
                  let after = try? operations.displays(),
                  after.sorted(by: { $0.id < $1.id }) == pairs.map({ $0.live.repositioned(to: $0.saved.bounds) })
                    .sorted(by: { $0.id < $1.id }) else { return .notConfirmed("Stay lifetime, permission, layout or display mode changed after activation") }
            return try operations.restore(owner) ? .requested : .notConfirmed("Stay declined Restore Windows")
        } catch {
            // Timeout/error may follow delivery. No hotkey fallback, replay or
            // assertion that nothing happened is safe after an event was sent.
            return .notConfirmed("Stay native request unconfirmed; error code \((error as NSError).code)")
        }
    }

    private static func sameSavedLayout(_ before: StayLayoutProfile, _ after: StayLayoutProfile,
                                        pairs: [StayRecoveryPlan.Pair]) -> Bool {
        guard before.row == after.row, before.name == after.name,
              before.displays.count == after.displays.count,
              Set(after.displays.map(\.row)).count == after.displays.count else { return false }
        return after.displays.allSatisfy { next in
            guard let pair = pairs.first(where: { $0.saved.row == next.row }) else { return false }
            let old = pair.saved
            return old.bounds == next.bounds && old.vendor == next.vendor && old.serial == next.serial
                && old.productName == next.productName
                && (old.model == next.model || (pair.live.isBuiltIn && old.isKnownBuiltIn && next.model == pair.live.model))
        }
    }

    private static let bundleID = "com.cordlessdog.Stay"

    private static func runningApps() -> [NSRunningApplication] {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).filter { !$0.isTerminated }
    }

    private static func readyOwner() -> Owner? {
        let apps = runningApps()
        guard apps.count == 1, let app = apps.first, app.isFinishedLaunching, let executable = app.executableURL,
              let owner = Owner.read(app.processIdentifier), owner.path == executable.path else { return nil }
        return owner
    }

    /// Only an explicit Organize Windows press opens Stay. A late Launch
    /// Services reply can never post the shortcut. Found and fixed by GPT-6.3 Astra.
    private static func openForRestore() async -> Owner? {
        guard !Task.isCancelled else { return nil }
        let apps = runningApps()
        guard apps.count <= 1 else { return nil }
        let deadline = ContinuousClock.now.advanced(by: .seconds(8))
        let pid: pid_t
        if let app = apps.first {
            pid = app.processIdentifier
        } else {
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID),
                  Bundle(url: url)?.bundleIdentifier == bundleID else { return nil }
            let options = NSWorkspace.OpenConfiguration()
            options.activates = false
            options.createsNewApplicationInstance = false
            options.promptsUserIfNeeded = false
            let (events, reply) = AsyncStream<pid_t>.makeStream()
            let timeout = Task {
                try? await Task.sleep(until: deadline, clock: .continuous)
                reply.finish()
            }
            defer { timeout.cancel(); reply.finish() }
            NSWorkspace.shared.openApplication(at: url, configuration: options) { app, error in
                if error == nil, let app, app.bundleIdentifier == bundleID { reply.yield(app.processIdentifier) }
                reply.finish()
            }
            var iterator = events.makeAsyncIterator()
            guard let launched = await iterator.next() else { return nil }
            pid = launched
        }
        // Stay can report finished launching before its menu or shortcut
        // exists. Only during this press, wait for the same process to serve
        // its menu. Do not require Restore to be enabled before drift recovery.
        // Observing a transient NSRunningApplication with KVO crashed on
        // teardown. Found and fixed by GPT-6.3 Astra.
        guard let launched = Owner.read(pid) else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.12)
        while !Task.isCancelled, ContinuousClock.now < deadline, Owner.read(pid) == launched {
            var bar: CFTypeRef?
            if readyOwner() == launched,
               AXUIElementCopyAttributeValue(app, kAXExtrasMenuBarAttribute as CFString, &bar) == .success,
               bar != nil, ContinuousClock.now < deadline { return launched }
            do { try await Task.sleep(for: .milliseconds(75)) } catch { return nil }
        }
        return nil
    }

    private static var production: Operations {
        .init(owner: { readyOwner() }, openIfNeeded: { await openForRestore() }, profile: {
            try StayLayoutMetadataReader().read(name: "Agentic Mouse Layout v1")
        }, displays: {
            var count: UInt32 = 0
            guard CGGetOnlineDisplayList(0, nil, &count) == .success, (1...8).contains(count) else { throw Failure.unavailable }
            var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
            guard CGGetOnlineDisplayList(count, &ids, &count) == .success, Int(count) == ids.count else { throw Failure.unavailable }
            return ids.map { id in
                let mode = CGDisplayCopyDisplayMode(id)
                return StayLiveDisplay(id: id, vendor: CGDisplayVendorNumber(id), model: CGDisplayModelNumber(id),
                    serial: CGDisplaySerialNumber(id), bounds: CGDisplayBounds(id),
                    isBuiltIn: CGDisplayIsBuiltin(id) != 0, isMirrored: CGDisplayIsInMirrorSet(id) != 0,
                    rotation: CGDisplayRotation(id), pixelWidth: mode?.pixelWidth ?? 0,
                    pixelHeight: mode?.pixelHeight ?? 0, refreshRate: mode?.refreshRate ?? 0,
                    colorSpace: CGDisplayCopyColorSpace(id).name as String?)
            }.sorted { $0.id < $1.id }
        }, permission: { owner, request in
            guard Owner.read(owner.pid) == owner else { return .unavailable }
            let target = NSAppleEventDescriptor(processIdentifier: owner.pid)
            let result = AEDeterminePermissionToAutomateTarget(target.aeDesc, 0x53746179, typeWildCard, request)
            if result == noErr { return .ready }
            if result == errAEEventWouldRequireUserConsent { return .permission }
            return result == errAEEventNotPermitted ? .denied : .unavailable
        }, activate: { owner, name in
            try send(owner: owner, event: 0x4d6b4163, name: name)
        }, restore: { owner in
            try send(owner: owner, event: 0x52416c6c)
        })
    }

    private enum Failure: Error { case unavailable }
    private static func send(owner: Owner, event: AEEventID, name: String? = nil) throws -> Bool {
        guard Owner.read(owner.pid) == owner else { throw Failure.unavailable }
        let command = NSAppleEventDescriptor(eventClass: 0x53746179, eventID: event,
            targetDescriptor: NSAppleEventDescriptor(processIdentifier: owner.pid),
            returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
        if let name { command.setParam(NSAppleEventDescriptor(string: name), forKeyword: 0x534e616d) }
        let reply = try command.sendEvent(options: [.waitForReply, .neverInteract], timeout: 1)
        guard (reply.paramDescriptor(forKeyword: AEKeyword(keyErrorNumber))?.int32Value ?? 0) == 0,
              let result = reply.paramDescriptor(forKeyword: AEKeyword(keyDirectObject)),
              result.descriptorType == typeBoolean else { throw Failure.unavailable }
        return result.booleanValue
    }
}
