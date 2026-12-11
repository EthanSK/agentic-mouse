import Foundation
import ScimitarKit
import ServiceManagement

protocol AppServiceControlling: AnyObject {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
    func unregister(completionHandler: @escaping @Sendable (Error?) -> Void)
}

extension SMAppService: AppServiceControlling {}

protocol SupervisorRegistrationStoring: AnyObject {
    var registeredRevision: String? { get set }
    var hasLaunchAtLogin: Bool { get set }
}

final class UserDefaultsSupervisorRegistrationStore: SupervisorRegistrationStoring {
    private static let key = "runtimeSupervisorRegisteredRevision"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hasLaunchAtLogin: Bool {
        get { defaults.object(forKey: "launchAtLogin") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "launchAtLogin") }
    }

    var registeredRevision: String? {
        get { defaults.string(forKey: Self.key) }
        set { defaults.set(newValue, forKey: Self.key) }
    }
}

enum RuntimeSupervisorRegistrationError: Error {
    case recoveryCouldNotBeRestored
}

/// Ethan's “Launch at login” uses the signed helper while the app is running.
/// Quit must reap that helper, or it immediately reopens the app. Hand off to
/// macOS for the next login only, then remove that route once the helper takes
/// over again. Found and fixed by GPT-6.3 Astra. — GPT-6.3 Astra
@MainActor
final class LaunchAtLoginController {
    nonisolated static let supervisorBundleIdentifier =
        "com.ethan.agentic-mouse.runtime-supervisor"

    private let supervisorService: AppServiceControlling
    private let nextLoginService: AppServiceControlling
    private let store: SupervisorRegistrationStoring
    private var activeRevision: String?
    private var isRefreshing = false
    private var isDisarming = false
    var isChanging: Bool { isRefreshing || isDisarming }
    var hasLaunchAtLogin: Bool { store.hasLaunchAtLogin }

    init(
        supervisorService: AppServiceControlling = SMAppService.loginItem(
            identifier: LaunchAtLoginController.supervisorBundleIdentifier
        ),
        nextLoginService: AppServiceControlling = SMAppService.mainApp,
        store: SupervisorRegistrationStoring = UserDefaultsSupervisorRegistrationStore()
    ) {
        self.supervisorService = supervisorService
        self.nextLoginService = nextLoginService
        self.store = store
    }

    func ensureRegistered(
        revision: String,
        log: Log,
        onStatusChange: @escaping (String) -> Void = { _ in }
    ) -> String {
        guard !isChanging else { return "refreshing" }
        activeRevision = revision
        guard hasLaunchAtLogin else { return "off" }

        if nextLoginService.status == .requiresApproval, supervisorService.status != .enabled {
            return "requires approval"
        }

        switch supervisorService.status {
        case .requiresApproval:
            log.notice("Runtime self-recovery requires approval in System Settings")
            return "requires approval"
        case .enabled where store.registeredRevision == revision:
            removeNextLoginRegistration(log: log)
            return "enabled"
        case .enabled:
            isRefreshing = true
            log.info("Refreshing runtime self-recovery for revision \(revision)")
            supervisorService.unregister { [weak self] error in
                Task { @MainActor in
                    guard let self else { return }
                    self.isRefreshing = false
                    if let error {
                        log.error("Runtime self-recovery refresh failed while unregistering: \(error)")
                        onStatusChange("refresh failed")
                        return
                    }
                    onStatusChange(self.registerSupervisor(revision: revision, log: log))
                }
            }
            return "refreshing"
        case .notFound, .notRegistered:
            return registerSupervisor(revision: revision, log: log)
        @unknown default:
            return "unknown"
        }
    }

    func currentStatus(previous: String) -> String {
        guard hasLaunchAtLogin else { return "off" }
        switch supervisorService.status {
        case .enabled: return "enabled"
        case .requiresApproval: return "requires approval"
        case .notRegistered, .notFound:
            if nextLoginService.status == .requiresApproval { return "requires approval" }
            return previous == "enabled" ? "not registered" : previous
        @unknown default: return "unknown"
        }
    }

    func setLaunchAtLogin(_ enabled: Bool, revision: String, log: Log,
                          onStatusChange: @escaping (String) -> Void) {
        guard !isChanging else { return }
        if enabled {
            store.hasLaunchAtLogin = true
            onStatusChange(ensureRegistered(revision: revision, log: log, onStatusChange: onStatusChange))
        } else {
            disarm(.turnOff, log: log) { result in
                switch result {
                case .success: onStatusChange("off")
                case .failure: onStatusChange("could not turn off")
                }
            }
        }
    }

    enum DisarmReason { case quit, update, turnOff }

    /// Only changing the setting opts out. An update and a normal Quit both
    /// wait for Service Management to stop the old helper. — GPT-6.3 Astra
    func disarm(
        _ reason: DisarmReason, log: Log,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard !isChanging else {
            completion(.failure(RuntimeSupervisorRegistrationError.recoveryCouldNotBeRestored))
            return
        }
        let status = supervisorService.status
        if reason != .turnOff && status == .requiresApproval {
            // Keep the user's macOS denial intact. Found and fixed by GPT-6.3 Astra.
            completion(.success(()))
            return
        }
        let keepNextLogin = reason != .turnOff && hasLaunchAtLogin
        let needsHandoff = keepNextLogin && status == .enabled
        if needsHandoff && nextLoginService.status != .enabled {
            do {
                guard nextLoginService.status != .requiresApproval else {
                    throw RuntimeSupervisorRegistrationError.recoveryCouldNotBeRestored
                }
                try nextLoginService.register()
                guard nextLoginService.status == .enabled else {
                    throw RuntimeSupervisorRegistrationError.recoveryCouldNotBeRestored
                }
            } catch {
                log.error("Could not preserve launch at login: \(error)")
                completion(.failure(error))
                return
            }
        }
        isDisarming = true

        let finish: @Sendable (Error?) -> Void = { [weak self] error in
            Task { @MainActor in
                guard let self else { return }
                self.isDisarming = false
                if let error {
                    log.error("Could not disable runtime self-recovery for Quit: \(error)")
                    completion(.failure(error))
                    return
                }
                if needsHandoff && self.nextLoginService.status != .enabled {
                    self.restoreSupervisor(log: log)
                    completion(.failure(RuntimeSupervisorRegistrationError.recoveryCouldNotBeRestored))
                    return
                }
                if keepNextLogin {
                    self.store.registeredRevision = nil
                    if needsHandoff { log.info("Supervisor stopped, next login preserved") }
                    completion(.success(()))
                } else {
                    self.finishTurningOff(log: log, completion: completion)
                }
            }
        }

        switch status {
        case .enabled, .requiresApproval:
            supervisorService.unregister(completionHandler: finish)
        case .notRegistered, .notFound:
            finish(nil)
        @unknown default:
            finish(RuntimeSupervisorRegistrationError.recoveryCouldNotBeRestored)
        }
    }

    private func registerSupervisor(revision: String, log: Log) -> String {
        do {
            try supervisorService.register()
        } catch {
            log.error("Runtime self-recovery registration failed: \(error)")
            return "registration failed"
        }

        switch supervisorService.status {
        case .enabled:
            store.registeredRevision = revision
            removeNextLoginRegistration(log: log)
            log.info("Runtime self-recovery enabled")
            return "enabled"
        case .requiresApproval:
            log.notice("Runtime self-recovery registered and requires approval")
            return "requires approval"
        case .notFound:
            return "unavailable"
        case .notRegistered:
            return "not registered"
        @unknown default:
            return "unknown"
        }
    }

    private func finishTurningOff(
        log: Log,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        do {
            try unregisterIfNeeded(nextLoginService)
        } catch {
            if hasLaunchAtLogin { restoreSupervisor(log: log) }
            log.error("Could not disable launch at login: \(error)")
            completion(.failure(error))
            return
        }

        store.registeredRevision = nil
        store.hasLaunchAtLogin = false
        log.info("Launch at login and runtime recovery disabled")
        completion(.success(()))
    }

    private func restoreSupervisor(log: Log) {
        do {
            try supervisorService.register()
            guard supervisorService.status == .enabled else {
                throw RuntimeSupervisorRegistrationError.recoveryCouldNotBeRestored
            }
            if let activeRevision { store.registeredRevision = activeRevision }
        } catch {
            log.error("Could not restore runtime self-recovery: \(error)")
        }
    }

    private func removeNextLoginRegistration(log: Log) {
        do {
            let wasRegistered = nextLoginService.status == .enabled
                || nextLoginService.status == .requiresApproval
            try unregisterIfNeeded(nextLoginService)
            if wasRegistered {
                log.info("Removed next-login registration after enabling supervision")
            }
        } catch {
            // The single-instance guard prevents duplicate startup side effects,
            // so keep the working supervisor and make this cleanup visible.
            log.notice("Next-login registration could not be removed: \(error)")
        }
    }

    private func unregisterIfNeeded(_ service: AppServiceControlling) throws {
        switch service.status {
        case .enabled, .requiresApproval:
            try service.unregister()
        case .notRegistered, .notFound:
            return
        @unknown default:
            return
        }
    }
}
