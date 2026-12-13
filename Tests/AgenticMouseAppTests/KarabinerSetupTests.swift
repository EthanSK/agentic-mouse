import Foundation
import ScimitarUI
import XCTest
@testable import AgenticMouseApp

/// Setup fixtures never call the installed CLI, touch live mappings or emit input. — GPT-6.1 Sol
final class KarabinerSetupTests: XCTestCase {
    private var root: URL!
    private var live: URL { root.appendingPathComponent("karabiner.json") }
    private var runtime: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Karabiner/generated/agentic-mouse-runtime.json")
    }

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }

    func testRecordingEndpointsBelongToInstallingUser() throws {
        let data = try Data(contentsOf: runtime)
        let home = URL(fileURLWithPath: "/Users/Test Owner")
        let rules = try KarabinerSetup.runtimeRules(data, home: home)
        let commands = rules.flatMap { $0["manipulators"] as? [[String: Any]] ?? [] }.flatMap {
            ($0["to"] as? [[String: Any]] ?? []) + ($0["to_after_key_up"] as? [[String: Any]] ?? [])
        }.compactMap { $0["send_user_command"] as? [String: Any] }
        let paths = commands.compactMap { $0["endpoint"] as? String }
        XCTAssertEqual(paths, Array(repeating: "/Users/Test Owner/Library/Application Support/VoiceInkPlusPlus/MouseInput/p.sock", count: 4))
        XCTAssertThrowsError(try KarabinerSetup.runtimeRules(data, home: URL(fileURLWithPath: "/" + String(repeating: "a", count: 105))))
    }

    func testInitialInstallPreservesOtherProfilesDevicesAndRulesAndExactBackup() throws {
        let original = fixture()
        let before = try JSONSerialization.data(withJSONObject: original)
        try before.write(to: live)
        let plan = try KarabinerSetup.prepare(configurationURL: live, runtimeURL: runtime)
        XCTAssertEqual(try Data(contentsOf: live), before)
        var closed = false
        let backup = try KarabinerSetup.apply(plan, backupDirectory: root.appendingPathComponent("backups")) { closed = true }
        XCTAssertTrue(closed)
        XCTAssertEqual(try Data(contentsOf: backup), before)
        let after = try JSONSerialization.jsonObject(with: Data(contentsOf: live)) as! [String: Any]
        var expected = original
        var profiles = original["profiles"] as! [[String: Any]]
        var modifications = profiles[0]["complex_modifications"] as! [String: Any]
        modifications["rules"] = try KarabinerSetup.runtimeRules(Data(contentsOf: runtime)) + (modifications["rules"] as! [[String: Any]])
        profiles[0]["complex_modifications"] = modifications
        expected["profiles"] = profiles
        XCTAssertTrue(NSDictionary(dictionary: after).isEqual(to: expected))
        XCTAssertTrue(try KarabinerSetup.ProfileDocument(data: Data(contentsOf: live))
            .selectedRulesMatch(KarabinerSetup.runtimeRules(Data(contentsOf: runtime))))
        let attributes = try FileManager.default.attributesOfItem(atPath: backup.path)
        XCTAssertEqual((attributes[.posixPermissions] as? NSNumber)?.intValue, 0o600)
    }

    func testStalePlanRefusesBeforeClosingOrWriting() throws {
        try JSONSerialization.data(withJSONObject: fixture()).write(to: live)
        let plan = try KarabinerSetup.prepare(configurationURL: live, runtimeURL: runtime)
        let newer = Data("newer settings".utf8)
        try newer.write(to: live)
        var closed = false
        XCTAssertThrowsError(try KarabinerSetup.apply(plan, backupDirectory: root.appendingPathComponent("backups")) { closed = true })
        XCTAssertFalse(closed)
        XCTAssertEqual(try Data(contentsOf: live), newer)
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("backups").path))
    }

    func testEditDuringCoordinatorCloseAlsoRefusesWrite() throws {
        try JSONSerialization.data(withJSONObject: fixture()).write(to: live)
        let plan = try KarabinerSetup.prepare(configurationURL: live, runtimeURL: runtime)
        XCTAssertThrowsError(try KarabinerSetup.apply(plan, backupDirectory: root.appendingPathComponent("backups")) {
            try Data("changed during close".utf8).write(to: live)
        })
        XCTAssertEqual(try String(contentsOf: live), "changed during close")
    }

    func testSplitRuleBlockRefusesAndBaseArtifactIsRejected() throws {
        var document = fixture()
        var profiles = document["profiles"] as! [[String: Any]]
        profiles[0]["complex_modifications"] = ["rules": [
            ["description": "Agentic Mouse — first"], ["description": "Keep me"], ["description": "Agentic Mouse — last"]]]
        document["profiles"] = profiles
        try JSONSerialization.data(withJSONObject: document).write(to: live)
        XCTAssertThrowsError(try KarabinerSetup.prepare(configurationURL: live, runtimeURL: runtime))
        let base = runtime.deletingLastPathComponent().appendingPathComponent("agentic-mouse.json")
        XCTAssertThrowsError(try KarabinerSetup.runtimeRules(Data(contentsOf: base)))
    }

    func testSymlinkIsPreservedAndRetargetingInvalidatesPlan() throws {
        let actual = root.appendingPathComponent("actual.json")
        try JSONSerialization.data(withJSONObject: fixture()).write(to: actual)
        try FileManager.default.createSymbolicLink(at: live, withDestinationURL: actual)
        let plan = try KarabinerSetup.prepare(configurationURL: live, runtimeURL: runtime)
        _ = try KarabinerSetup.apply(plan, backupDirectory: root.appendingPathComponent("backups"), closeModes: {})
        XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath: live.path), actual.path)
        let plan2 = try KarabinerSetup.prepare(configurationURL: live, runtimeURL: runtime)
        let other = root.appendingPathComponent("other.json")
        try plan2.before.write(to: other)
        try FileManager.default.removeItem(at: live)
        try FileManager.default.createSymbolicLink(at: live, withDestinationURL: other)
        XCTAssertThrowsError(try plan2.checkUnchanged())
    }

    func testDriverAndPermissionFailuresCannotReportReady() throws {
        var value = guidance()
        XCTAssertEqual(try classify(value), .ready)
        var core = value["core_service_daemon_state"] as! [String: Any]
        core["driver_connected"] = false
        value["core_service_daemon_state"] = core
        XCTAssertEqual(try classify(value), .driverDisconnected)
        core["driver_activated"] = false
        value["core_service_daemon_state"] = core
        XCTAssertEqual(try classify(value), .driverApproval)
        core["current_process_permission_check_result"] = ["accessibility_process_trusted": true, "iohid_listen_event_allowed": false]
        value["core_service_daemon_state"] = core
        XCTAssertEqual(try classify(value), .permissions)
        XCTAssertThrowsError(try KarabinerSetup.connection(guidance: Data("{}".utf8)))
    }

    func testMissingOrUnreadyVirtualKeyboardCannotReportReady() throws {
        var value = guidance()
        var core = value["core_service_daemon_state"] as! [String: Any]
        core.removeValue(forKey: "virtual_hid_keyboard_ready")
        value["core_service_daemon_state"] = core
        XCTAssertEqual(try classify(value), .unavailable)
        core["virtual_hid_keyboard_ready"] = false
        value["core_service_daemon_state"] = core
        XCTAssertEqual(try classify(value), .virtualKeyboardUnavailable)
    }

    func testReadyCurrentDriverWinsOverOldPendingRebootEntry() throws {
        try JSONSerialization.data(withJSONObject: fixture()).write(to: live)
        let data = try JSONSerialization.data(withJSONObject: guidance())
        var systemRead = false
        let result = KarabinerSetup.inspect(configurationURL: live, runtimeURL: runtime, executablePath: "/bin/echo") { _, args in
            if args == ["list"] { systemRead = true; return "org.pqrs.Karabiner-DriverKit-VirtualHIDDevice [terminated waiting to uninstall on reboot]" }
            return String(decoding: data, as: UTF8.self)
        }
        XCTAssertEqual(result.connection, .ready)
        XCTAssertTrue(systemRead)
        XCTAssertFalse(KarabinerSetup.requiresRestart("unrelated.driver [terminated waiting to uninstall on reboot]"))
        XCTAssertTrue(KarabinerSetup.requiresRestart("org.pqrs.Karabiner-DriverKit-VirtualHIDDevice [terminated waiting to uninstall on reboot]"))
        XCTAssertFalse(KarabinerSetup.requiresRestart("org.pqrs.Karabiner-DriverKit-VirtualHIDDevice [terminated waiting to uninstall on reboot]\norg.pqrs.Karabiner-DriverKit-VirtualHIDDevice [activated waiting for user]"))
    }

    func testCLIIsBoundedAndOutputIsCapped() throws {
        let helper = root.appendingPathComponent("helper")
        try Data("#!/bin/sh\nexec /bin/sleep 30\n".utf8).write(to: helper)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        let started = Date()
        XCTAssertThrowsError(try KarabinerSetup.run(helper.path, [], timeout: 0.1))
        XCTAssertLessThan(Date().timeIntervalSince(started), 2)
        XCTAssertThrowsError(try KarabinerSetup.run("/usr/bin/yes", [], timeout: 1))
    }

    private func classify(_ value: [String: Any]) throws -> ScimitarUI.AgenticMouseSetupSnapshot.Connection {
        try KarabinerSetup.connection(guidance: JSONSerialization.data(withJSONObject: value))
    }
    private func fixture() -> [String: Any] {
        ["global": ["show_in_menu_bar": false], "profiles": [
            ["name": "Default", "selected": true, "devices": [["keep": "mouse setting"]], "simple_modifications": [["keep": "key setting"]],
             "complex_modifications": ["parameters": ["basic.to_if_alone_timeout_milliseconds": 250], "rules": [["description": "Keep keyboard rule", "manipulators": []]]]],
            ["name": "Other", "selected": false, "devices": [["keep": "other device"]]]]]
    }
    private func guidance() -> [String: Any] {
        ["console_user_server_karabiner_json_permission_error": false,
         "guidance_context": ["core_agents_running": true, "core_daemons_running": true],
         "core_service_daemon_state": [
            "bundle_permission_check_result": ["accessibility_process_trusted": true, "iohid_listen_event_allowed": true],
            "current_process_permission_check_result": ["accessibility_process_trusted": true, "iohid_listen_event_allowed": true],
            "driver_activated": true, "driver_connected": true, "driver_version_mismatched": false,
            "virtual_hid_device_service_client_connected": true, "virtual_hid_keyboard_type_not_set": false,
            "virtual_hid_keyboard_ready": true,
            "karabiner_json_parse_error_message": "", "karabiner_json_permission_error": false]]
    }
}
