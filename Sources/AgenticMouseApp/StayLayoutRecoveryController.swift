import AppKit
import ApplicationServices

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
        var profile: @Sendable () throws -> StayLayoutProfile
        var displays: @Sendable () throws -> [StayLiveDisplay]
        var permission: @Sendable (Owner, Bool) -> Authorization
        var activate: @Sendable (Owner, String) throws -> Bool
        var restore: @Sendable (Owner) throws -> Bool
    }
    private let operations: Operations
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
        guard let owner = operations.owner(), let profile = try? operations.profile(),
              let before = try? operations.displays() else { return .shortcutOnly("Saved display metadata or Stay owner is unavailable") }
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

    private static var production: Operations {
        .init(owner: {
            let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.cordlessdog.Stay")
                .filter { !$0.isTerminated }
            guard apps.count == 1, let app = apps.first, let executable = app.executableURL,
                  let owner = Owner.read(app.processIdentifier), owner.path == executable.path else { return nil }
            return owner
        }, profile: {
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
