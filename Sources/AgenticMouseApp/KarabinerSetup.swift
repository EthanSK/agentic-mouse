import Darwin
import Foundation
import ScimitarKit
import ScimitarUI

/// Reads the vendor's live guidance and merges only the packaged, generated rule block.
/// The settings window calls this off-main; no driver or permission setting is changed. — GPT-6.1 Sol
enum KarabinerSetup {
    static var configurationURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config/karabiner/karabiner.json")
    }
    static var runtimeURL: URL? { Bundle.main.url(forResource: "agentic-mouse-runtime", withExtension: "json") }

    static func inspect(configurationURL: URL = configurationURL, runtimeURL: URL? = runtimeURL,
                        executablePath: String = KarabinerCLIModeLease.commandLinePath,
                        run: (String, [String]) throws -> String = { try KarabinerSetup.run($0, $1) }) -> AgenticMouseSetupSnapshot {
        var snapshot = AgenticMouseSetupSnapshot()
        if let document = try? ProfileDocument(data: Data(contentsOf: configurationURL)),
           let runtimeURL, let runtime = try? runtimeRules(Data(contentsOf: runtimeURL)) {
            snapshot.profiles = document.names
            snapshot.selectedProfile = document.selectedName
            snapshot.profilesWithRules = document.namesWithRules
            snapshot.rulesCurrent = document.selectedRulesMatch(runtime)
        } else { snapshot.configurationReadable = false }
        guard FileManager.default.isExecutableFile(atPath: executablePath) else {
            snapshot.connection = .missing
            return snapshot
        }
        snapshot.karabinerInstalled = true
        do {
            let guidance = try run(executablePath, ["--show-settings-window-guidance"])
            let value = try JSONDecoder().decode(Guidance.self, from: Data(guidance.utf8))
            snapshot.backgroundReady = value.context.agents && value.context.daemons
            snapshot.accessGranted = value.core.bundlePermissions.accessibility && value.core.bundlePermissions.inputMonitoring
                && value.core.currentPermissions.accessibility && value.core.currentPermissions.inputMonitoring
            snapshot.driverApproved = value.core.driverActivated
            snapshot.driverReady = value.core.driverConnected && value.core.serviceConnected
            snapshot.keyboardReady = value.core.keyboardReady
            snapshot.connection = try connection(guidance: Data(guidance.utf8))
            // Guidance does not expose pending reboot versus pending approval.
            // Only an explicit macOS extension state may strengthen that diagnosis. — GPT-6.1 Sol
            if let extensions = try? run("/usr/bin/systemextensionsctl", ["list"]) {
                let corsair = extensions.split(separator: "\n").filter { $0.contains("com.corsair.cue.main.VirtualHIDDeviceDriver") }
                snapshot.corsairDriverInstalled = !corsair.isEmpty
                snapshot.corsairDriverApproved = corsair.contains { $0.contains("[activated enabled]") }
                snapshot.corsairDriverAwaitingApproval = corsair.contains { $0.contains("[activated waiting for user]") }
                if snapshot.connection == .driverApproval || snapshot.connection == .driverDisconnected {
                    if requiresRestart(extensions) { snapshot.connection = .restartRequired }
                }
            }
        } catch { snapshot.connection = .unavailable }
        return snapshot
    }

    static func connection(guidance: Data) throws -> AgenticMouseSetupSnapshot.Connection {
        let value = try JSONDecoder().decode(Guidance.self, from: guidance)
        guard value.context.agents && value.context.daemons else { return .serviceStopped }
        guard !value.consolePermissionError, !value.core.configurationPermissionError,
              value.core.parseError.isEmpty else { return .configurationError }
        guard value.core.bundlePermissions.accessibility && value.core.bundlePermissions.inputMonitoring,
              value.core.currentPermissions.accessibility && value.core.currentPermissions.inputMonitoring else { return .permissions }
        if value.core.driverMismatch { return .driverVersionMismatch }
        if !value.core.driverActivated { return .driverApproval }
        if !value.core.driverConnected || !value.core.serviceConnected { return .driverDisconnected }
        guard let keyboardReady = value.core.keyboardReady else { return .unavailable }
        if !keyboardReady { return .virtualKeyboardUnavailable }
        if value.core.keyboardTypeMissing { return .configurationError }
        return .ready
    }

    static func requiresRestart(_ output: String) -> Bool {
        let lines = output.split(separator: "\n").filter { $0.contains("org.pqrs.Karabiner-DriverKit-VirtualHIDDevice") }
        guard !lines.contains(where: { $0.contains("[activated enabled]") || $0.contains("[activated waiting for user]") }) else { return false }
        return lines.contains { $0.contains("waiting to uninstall on reboot") || $0.contains("terminated waiting for reboot") }
    }

    static func selectProfile(_ name: String, configurationURL: URL = configurationURL,
                              run: (String, [String]) throws -> String = { try KarabinerSetup.run($0, $1) }) throws {
        let document = try ProfileDocument(data: Data(contentsOf: configurationURL))
        guard document.names.filter({ $0 == name }).count == 1 else { throw SetupError.invalidProfile }
        _ = try run(KarabinerCLIModeLease.commandLinePath, ["--select-profile", name])
        guard try ProfileDocument(data: Data(contentsOf: configurationURL)).selectedName == name else {
            throw SetupError.profileNotSelected
        }
    }

    /// Constructs the review from exact bytes; changing a profile or mapping while the sheet
    /// is open invalidates the install instead of overwriting newer settings. — GPT-6.1 Sol
    static func prepare(configurationURL: URL = configurationURL, runtimeURL: URL? = runtimeURL) throws -> InstallPlan {
        guard let runtimeURL else { throw SetupError.missingRuntime }
        let resolved = configurationURL.resolvingSymlinksInPath()
        let before = try Data(contentsOf: resolved)
        let runtime = try runtimeRules(Data(contentsOf: runtimeURL))
        let document = try ProfileDocument(data: before)
        guard let profile = document.selectedName else { throw SetupError.invalidProfile }
        let candidate = try document.replacingSelectedRules(with: runtime)
        return InstallPlan(configurationURL: configurationURL, resolvedURL: resolved,
                           before: before, after: candidate, profile: profile,
                           ruleCount: runtime.count)
    }

    static func apply(_ plan: InstallPlan, backupDirectory: URL, closeModes: () throws -> Void) throws -> URL {
        try plan.checkUnchanged()
        try closeModes()
        try plan.checkUnchanged()
        let manager = FileManager.default
        try manager.createDirectory(at: backupDirectory, withIntermediateDirectories: true,
                                    attributes: [.posixPermissions: 0o700])
        let backup = backupDirectory.appendingPathComponent("karabiner-\(UUID().uuidString.lowercased()).json")
        try plan.before.write(to: backup, options: .withoutOverwriting)
        try manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup.path)
        let temporary = plan.resolvedURL.deletingLastPathComponent()
            .appendingPathComponent(".agentic-mouse-\(UUID().uuidString).json")
        defer { try? manager.removeItem(at: temporary) }
        try plan.after.write(to: temporary, options: .withoutOverwriting)
        let attributes = try manager.attributesOfItem(atPath: plan.resolvedURL.path)
        try manager.setAttributes([.posixPermissions: attributes[.posixPermissions] ?? 0o600], ofItemAtPath: temporary.path)
        let descriptor = open(temporary.path, O_RDONLY)
        guard descriptor >= 0 else { throw SetupError.writeFailed }
        let synced = fsync(descriptor); close(descriptor)
        guard synced == 0 else { throw SetupError.writeFailed }
        try plan.checkUnchanged()
        guard rename(temporary.path, plan.resolvedURL.path) == 0 else { throw SetupError.writeFailed }
        guard try Data(contentsOf: plan.resolvedURL) == plan.after else { throw SetupError.writeFailed }
        return backup
    }

    struct InstallPlan {
        let configurationURL: URL
        let resolvedURL: URL
        let before: Data
        let after: Data
        let profile: String
        let ruleCount: Int

        func checkUnchanged() throws {
            guard configurationURL.resolvingSymlinksInPath() == resolvedURL,
                  try Data(contentsOf: resolvedURL) == before else { throw SetupError.configurationChanged }
        }
    }

    /// Retains arbitrary vendor/profile fields; only the selected contiguous Agentic block
    /// is replaced. The generated artifact remains the single editable mapping source. — GPT-6.1 Sol
    struct ProfileDocument {
        private let document: [String: Any]
        private let profiles: [[String: Any]]
        private let selected: Int?
        var names: [String] { profiles.compactMap { $0["name"] as? String } }
        var selectedName: String? { selected.flatMap { profiles[$0]["name"] as? String } }
        var namesWithRules: [String] {
            profiles.compactMap { profile in
                guard Self.rules(profile).contains(where: isAgentic) else { return nil }
                return profile["name"] as? String
            }
        }

        init(data: Data) throws {
            guard let document = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let profiles = document["profiles"] as? [[String: Any]], !profiles.isEmpty,
                  profiles.allSatisfy({ ($0["name"] as? String)?.isEmpty == false }) else { throw SetupError.invalidProfile }
            let selected = profiles.indices.filter { profiles[$0]["selected"] as? Bool == true }
            self.document = document
            self.profiles = profiles
            self.selected = selected.count == 1 ? selected[0] : nil
        }

        func selectedRulesMatch(_ runtime: [[String: Any]]) -> Bool {
            guard let selected else { return false }
            let rules = Self.rules(profiles[selected])
            let indices = rules.indices.filter { isAgentic(rules[$0]) }
            guard let first = indices.first, let last = indices.last,
                  indices == Array(first...last) else { return false }
            return NSArray(array: rules.filter(isAgentic)).isEqual(to: runtime)
        }

        func replacingSelectedRules(with runtime: [[String: Any]]) throws -> Data {
            guard let selected else { throw SetupError.invalidProfile }
            var profiles = profiles
            var profile = profiles[selected]
            if let existing = profile["complex_modifications"], !(existing is [String: Any]) { throw SetupError.invalidProfile }
            var modifications = profile["complex_modifications"] as? [String: Any] ?? [:]
            if let existing = modifications["rules"], !(existing is [[String: Any]]) { throw SetupError.invalidProfile }
            var rules = Self.rules(profile)
            let indices = rules.indices.filter { isAgentic(rules[$0]) }
            if let first = indices.first, let last = indices.last,
               indices != Array(first...last) { throw SetupError.splitRules }
            let lower = indices.first ?? 0
            rules.replaceSubrange(lower..<(indices.last.map { $0 + 1 } ?? lower), with: runtime)
            modifications["rules"] = rules
            profile["complex_modifications"] = modifications
            profiles[selected] = profile
            var result = document
            result["profiles"] = profiles
            var data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
            data.append(0x0a)
            return data
        }

        private static func rules(_ profile: [String: Any]) -> [[String: Any]] {
            (profile["complex_modifications"] as? [String: Any])?["rules"] as? [[String: Any]] ?? []
        }
    }

    static func runtimeRules(_ data: Data, home: URL = FileManager.default.homeDirectoryForCurrentUser) throws -> [[String: Any]] {
        guard let document = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rules = document["rules"] as? [[String: Any]], !rules.isEmpty,
              rules.allSatisfy(isAgentic),
              rules.filter({ $0["description"] as? String == "Agentic Mouse — Modes (expiring, exact-device)" }).count == 1 else {
            throw SetupError.missingRuntime
        }
        // Karabiner treats endpoint literally. Resolve only Agent Flow's recording
        // messages, identically for setup status and installation. Keep user paths
        // out of published rules and leave all other user commands alone.
        return try rules.map { rule in
            guard var entries = rule["manipulators"] as? [[String: Any]] else { return rule }
            var result = rule
            for index in entries.indices {
                for edge in ["to", "to_after_key_up"] {
                    guard var events = entries[index][edge] as? [[String: Any]] else { continue }
                    for i in events.indices {
                        guard var command = events[i]["send_user_command"] as? [String: Any],
                              let payload = command["payload"] as? [String: Any],
                              payload["action"] as? String == "primaryRecordingMouse" else { continue }
                        guard let path = command["endpoint"] as? String, path.hasPrefix("~/"),
                              !path.split(separator: "/").contains("..") else { throw SetupError.missingRuntime }
                        let endpoint = home.appendingPathComponent(String(path.dropFirst(2))).path
                        guard endpoint.utf8.count < MemoryLayout.size(ofValue: sockaddr_un().sun_path)
                        else { throw SetupError.missingRuntime }
                        command["endpoint"] = endpoint
                        events[i]["send_user_command"] = command
                    }
                    entries[index][edge] = events
                }
            }
            result["manipulators"] = entries
            return result
        }
    }

    private static func isAgentic(_ rule: [String: Any]) -> Bool {
        (rule["description"] as? String)?.hasPrefix("Agentic Mouse — ") == true
    }

    /// Finite CLI work owns only its child, never Karabiner's services. Pipe output is
    /// bounded and never logged because vendor diagnostics can include private data. — GPT-6.1 Sol
    static func run(_ executable: String, _ arguments: [String], timeout: TimeInterval = 2) throws -> String {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = ChildProcessEnvironment.minimal
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        let deadline = DispatchWorkItem { [weak process] in
            if let process, process.isRunning { process.terminate(); kill(process.processIdentifier, SIGKILL) }
        }
        defer { deadline.cancel(); try? pipe.fileHandleForReading.close() }
        try process.run()
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout, execute: deadline)
        var output = Data()
        while true {
            let next = pipe.fileHandleForReading.readData(ofLength: 4096)
            if next.isEmpty { break }
            output.append(next)
            if output.count > 128 * 1024 {
                if process.isRunning { process.terminate(); kill(process.processIdentifier, SIGKILL) }
                process.waitUntilExit()
                throw SetupError.queryFailed
            }
        }
        process.waitUntilExit()
        guard process.terminationStatus == 0, let text = String(data: output, encoding: .utf8) else { throw SetupError.queryFailed }
        return text
    }

    enum SetupError: Error, LocalizedError {
        case invalidProfile, missingRuntime, splitRules, configurationChanged, writeFailed, queryFailed, profileNotSelected
        var errorDescription: String? {
            switch self {
            case .invalidProfile: return "Choose one valid profile in Karabiner, then check again."
            case .missingRuntime: return "The complete Agentic Mouse rules are missing from this app. Reinstall Agentic Mouse."
            case .splitRules: return "Agentic Mouse rules are mixed between other rules. Review their order in Karabiner before updating."
            case .configurationChanged: return "Karabiner settings changed while this notice was open. Check again before adding rules."
            case .writeFailed: return "Could not save Karabiner settings. Check file access; the backup is in Agentic Mouse's Setup Backups folder."
            case .queryFailed: return "Karabiner did not finish the request. Open Karabiner and follow its setup notice."
            case .profileNotSelected: return "Karabiner has not selected that profile. Check its Profiles page, then try again."
            }
        }
    }

    private struct Guidance: Decodable {
        let consolePermissionError: Bool
        let context: Context
        let core: Core
        enum CodingKeys: String, CodingKey {
            case consolePermissionError = "console_user_server_karabiner_json_permission_error"
            case context = "guidance_context", core = "core_service_daemon_state"
        }
        struct Context: Decodable {
            let agents: Bool, daemons: Bool
            enum CodingKeys: String, CodingKey { case agents = "core_agents_running", daemons = "core_daemons_running" }
        }
        struct Permissions: Decodable {
            let accessibility: Bool, inputMonitoring: Bool
            enum CodingKeys: String, CodingKey {
                case accessibility = "accessibility_process_trusted", inputMonitoring = "iohid_listen_event_allowed"
            }
        }
        struct Core: Decodable {
            let bundlePermissions: Permissions, currentPermissions: Permissions
            let driverActivated: Bool, driverConnected: Bool, driverMismatch: Bool, serviceConnected: Bool
            let configurationPermissionError: Bool, parseError: String, keyboardTypeMissing: Bool
            let keyboardReady: Bool?
            enum CodingKeys: String, CodingKey {
                case bundlePermissions = "bundle_permission_check_result", currentPermissions = "current_process_permission_check_result"
                case driverActivated = "driver_activated", driverConnected = "driver_connected", driverMismatch = "driver_version_mismatched"
                case serviceConnected = "virtual_hid_device_service_client_connected", configurationPermissionError = "karabiner_json_permission_error"
                case parseError = "karabiner_json_parse_error_message", keyboardTypeMissing = "virtual_hid_keyboard_type_not_set"
                case keyboardReady = "virtual_hid_keyboard_ready"
            }
        }
    }
}
