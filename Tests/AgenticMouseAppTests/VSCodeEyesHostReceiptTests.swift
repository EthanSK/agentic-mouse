// Check running-host proof and event-driven recovery with private test receipts.
import Foundation
import ScimitarKit
import XCTest
@testable import AgenticMouseApp

final class VSCodeEyesHostReceiptTests: XCTestCase {
    private let app = URL(fileURLWithPath: "/Applications/Visual Studio Code.app")
    private let activation = "CA13C361-A19C-4FCE-9CBC-8092F6776753"
    private let codeStart = "Fri Oct 30 16:22:21 2026"
    private let hostStart = "Tue Nov 3 00:04:30 2026"

    private func payload(host: Int32 = 222) -> [String: Any] {
        ["schemaVersion": 1, "extensionVersion": "1.3.2", "capabilities": ["atomic-default-eyes-begin-v2"],
         "activationId": activation, "hostPid": host, "hostStartTime": hostStart,
         "codePid": 111, "codeStartTime": codeStart]
    }

    private func decode(_ value: [String: Any], filename: String? = nil) throws -> VSCodeEyesHostReceipts.Receipt? {
        VSCodeEyesHostReceipts.Receipt.decode(try JSONSerialization.data(withJSONObject: value),
            filename: filename ?? "\(value["hostPid"]!)-\(activation).json")
    }

    func testUTCStartParsingPreservesPathsContainingSpaces() {
        let processes = VSCodeEyesHostReceipts.processes(" 111  Fri Oct 30 16:22:21 2026     \(app.path)/Contents/MacOS/Code\n222 Tue Nov  3 00:04:30 2026     \(app.path)/Contents/Frameworks/Code Helper (Plugin).app/Contents/MacOS/Code Helper (Plugin)")
        XCTAssertEqual(processes[111]?.path, app.path + "/Contents/MacOS/Code", "macOS ps pads the executable column; padding is not part of the path")
        XCTAssertEqual(processes[222]?.path, app.path + "/Contents/Frameworks/Code Helper (Plugin).app/Contents/MacOS/Code Helper (Plugin)")
        XCTAssertEqual(processes[222]?.startTime, hostStart)
        XCTAssertTrue(processes[222]?.path.hasSuffix("Code Helper (Plugin)") == true)
    }

    func testReceiptRejectsMalformedUnsupportedAndMismatchedIdentity() throws {
        XCTAssertNotNil(try decode(payload()))
        for (key, bad) in [("schemaVersion", 2 as Any), ("extensionVersion", "1.3.1"),
                           ("extensionVersion", "1.3.2.extra"), ("capabilities", []),
                           ("capabilities", ["atomic-default-eyes-begin-v1"]),
                           ("hostPid", 0), ("activationId", "not-a-uuid")] {
            var value = payload(); value[key] = bad
            XCTAssertNil(try decode(value), key)
        }
        XCTAssertNil(try decode(payload(), filename: "333-\(activation).json"))
        XCTAssertNil(VSCodeEyesHostReceipts.Receipt.decode(Data(repeating: 32, count: 8193), filename: "222-\(activation).json"))
    }

    func testEveryActualHostNeedsItsOwnLivePIDStartAndCodeIdentity() throws {
        let code = VSCodeEyesHostProof.ProcessIdentity(pid: 111, startTime: codeStart, path: app.path + "/Contents/MacOS/Code")
        let host = VSCodeEyesHostProof.ProcessIdentity(pid: 222, startTime: hostStart, path: app.path + "/Contents/Frameworks/Code Helper (Plugin)")
        let other = VSCodeEyesHostProof.ProcessIdentity(pid: 333, startTime: hostStart, path: host.path)
        let target = VSCodeEyesHostReceipts.Target(pid: 111, appURL: app)
        let receipts = [try XCTUnwrap(decode(payload()))]
        XCTAssertNotNil(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222], processes: [111: code, 222: host], receipts: receipts))
        XCTAssertNil(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222, 333], processes: [111: code, 222: host, 333: other], receipts: receipts), "One upgraded window cannot qualify an older second host")
        let reused = VSCodeEyesHostProof.ProcessIdentity(pid: 222, startTime: "Tue Nov 3 01:00:00 2026", path: host.path)
        XCTAssertNil(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222], processes: [111: code, 222: reused], receipts: receipts))
        let foreign = VSCodeEyesHostProof.ProcessIdentity(pid: 222, startTime: hostStart, path: "/bin/other")
        XCTAssertNil(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222], processes: [111: code, 222: foreign], receipts: receipts))
        let replacedCode = VSCodeEyesHostProof.ProcessIdentity(pid: 111, startTime: "Tue Nov 3 02:00:00 2026", path: code.path)
        XCTAssertNil(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222], processes: [111: replacedCode, 222: host], receipts: receipts))
    }

    func testContinuousPlayCapabilityNeedsEveryCurrentHostWithoutBlockingOrdinaryEyes() throws {
        let code = VSCodeEyesHostProof.ProcessIdentity(pid: 111, startTime: codeStart, path: app.path + "/Contents/MacOS/Code")
        let first = VSCodeEyesHostProof.ProcessIdentity(pid: 222, startTime: hostStart, path: app.path + "/Contents/Frameworks/Code Helper (Plugin)")
        let second = VSCodeEyesHostProof.ProcessIdentity(pid: 333, startTime: hostStart, path: first.path)
        var modern = payload(); modern["capabilities"] = ["atomic-default-eyes-begin-v2", "continuous-eyes-review-v1", "continuous-eyes-review-click-v2"]
        let target = VSCodeEyesHostReceipts.Target(pid: 111, appURL: app)
        let mixed = try XCTUnwrap(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222,333],
            processes: [111:code,222:first,333:second], receipts: [try XCTUnwrap(decode(modern)), try XCTUnwrap(decode(payload(host:333)))]))
        XCTAssertTrue(mixed.capabilities.contains("atomic-default-eyes-begin-v2"))
        XCTAssertFalse(mixed.capabilities.contains("continuous-eyes-review-v1"))
        XCTAssertFalse(mixed.capabilities.contains("continuous-eyes-review-click-v2"))
        var other = modern; other["hostPid"] = 333
        let ready = try XCTUnwrap(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222,333],
            processes: [111:code,222:first,333:second], receipts: [try XCTUnwrap(decode(modern)), try XCTUnwrap(decode(other))]))
        XCTAssertTrue(ready.capabilities.contains("continuous-eyes-review-v1"))
        XCTAssertTrue(ready.capabilities.contains("continuous-eyes-review-click-v2"))
    }

    func testFiniteProcessReaderUsesTheContractsLocaleAndTimezone() throws {
        let reader = VSCodeEyesProcessReader()
        let executable = URL(fileURLWithPath: "/usr/bin/printenv")
        // BSD printenv accepts one name; extra names are silently ignored.
        XCTAssertEqual(try reader.run(executable, ["LC_ALL"]), "C\n")
        XCTAssertEqual(try reader.run(executable, ["TZ"]), "UTC\n")
        XCTAssertEqual(try reader.run(executable, ["VSCODE_CLI"]), "1\n")
        let environment = try reader.run(URL(fileURLWithPath: "/usr/bin/env"), [])
        let keys = Set(environment.split(separator: "\n").map { String($0.split(separator: "=", maxSplits: 1)[0]) })
        XCTAssertEqual(keys, ["PATH", "HOME", "USER", "LOGNAME", "TMPDIR", "LC_ALL", "LANG", "TZ", "VSCODE_CLI"],
            "A read-only CLI must not inherit credentials or another app's bootstrap environment")
    }

    func testFiniteReaderRejectsIncompleteOutputAfterShellExits() throws {
        let reader = VSCodeEyesProcessReader(timeout: 0.25)
        let started = ProcessInfo.processInfo.systemUptime
        XCTAssertThrowsError(try reader.run(URL(fileURLWithPath: "/bin/sh"),
                                            ["-c", "/bin/sleep 2 & printf partial; exit 0"]))
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - started, 1.75)
        XCTAssertEqual(try reader.run(URL(fileURLWithPath: "/bin/echo"), ["complete"]), "complete\n")
    }

    func testFiniteReaderCancelsAndReapsOnlyItsRunningChild() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let signalDirectory = root.appendingPathComponent("signals")
        try FileManager.default.createDirectory(at: signalDirectory, withIntermediateDirectories: false)
        let descriptor = open(signalDirectory.path, O_EVTONLY)
        XCTAssertGreaterThanOrEqual(descriptor, 0)
        guard descriptor >= 0 else { return }
        let reader = VSCodeEyesProcessReader(timeout: 3)
        let watcher = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: .write,
                                                               queue: .global())
        watcher.setEventHandler { reader.cancel() }
        watcher.setCancelHandler { close(descriptor) }
        watcher.resume()
        defer { watcher.cancel() }
        // Publish a complete PID before requesting cancellation.
        let pidFile = root.appendingPathComponent("child.pid")
        let script = "printf '%s' $$ > \"$1\"; mkdir \"$2/ready\"; exec /bin/sleep 5"
        let start = ProcessInfo.processInfo.systemUptime
        XCTAssertThrowsError(try reader.run(URL(fileURLWithPath: "/bin/sh"), ["-c", script, "fixture", pidFile.path, signalDirectory.path]))
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - start, 2.5)
        let pid = try XCTUnwrap(Int32(String(contentsOf: pidFile, encoding: .utf8)))
        XCTAssertEqual(kill(pid, 0), -1)
        XCTAssertEqual(errno, ESRCH)
    }

    func testCancelledBatchCannotLaunchTheNextChildOrStartAfterInvalidation() throws {
        let reader = VSCodeEyesProcessReader()
        let beforeFirst = reader.scopedRun()
        reader.cancel()
        let marker = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: marker) }
        let touch = URL(fileURLWithPath: "/usr/bin/touch")
        XCTAssertThrowsError(try beforeFirst(touch, [marker.path]))
        let betweenChildren = reader.scopedRun()
        XCTAssertEqual(try betweenChildren(URL(fileURLWithPath: "/bin/echo"), ["first"]), "first\n")
        reader.cancel()
        XCTAssertThrowsError(try betweenChildren(touch, [marker.path]))
        XCTAssertFalse(FileManager.default.fileExists(atPath: marker.path))
        _ = try reader.scopedRun()(touch, [marker.path])
        XCTAssertTrue(FileManager.default.fileExists(atPath: marker.path))
    }

    func testFiniteReaderRejectsOversizedAndInvalidOutput() throws {
        let reader = VSCodeEyesProcessReader()
        XCTAssertThrowsError(try reader.run(URL(fileURLWithPath: "/bin/dd"),
                                            ["if=/dev/zero", "bs=1024", "count=257"]))
        XCTAssertThrowsError(try reader.run(URL(fileURLWithPath: "/bin/sh"), ["-c", "printf '\\377'"]))
    }

    func testExplicitQuickUndoRequiresTheCapabilityInEveryCurrentHost() throws {
        let code = VSCodeEyesHostProof.ProcessIdentity(pid: 111, startTime: codeStart, path: app.path + "/Contents/MacOS/Code")
        let first = VSCodeEyesHostProof.ProcessIdentity(pid: 222, startTime: hostStart, path: app.path + "/Contents/Frameworks/Code Helper (Plugin)")
        let second = VSCodeEyesHostProof.ProcessIdentity(pid: 333, startTime: hostStart, path: first.path)
        let target = VSCodeEyesHostReceipts.Target(pid: 111, appURL: app)
        var modern = payload(); modern["capabilities"] = Array(VSCodeNavigationCommand.immediateEyesCapabilities)
        let mixed = try XCTUnwrap(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222,333],
            processes: [111:code,222:first,333:second], receipts: [try XCTUnwrap(decode(modern)), try XCTUnwrap(decode(payload(host:333)))]))
        XCTAssertFalse(mixed.capabilities.contains(VSCodeNavigationCommand.immediateEyesUndoCapability), "A modern first window cannot qualify an old second host")
        XCTAssertFalse(VSCodeNavigationCommand.immediateEyesCapabilities.isSubset(of: mixed.capabilities))
        modern["hostPid"] = 333
        var primary = modern; primary["hostPid"] = 222
        let ready = try XCTUnwrap(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222,333],
            processes: [111:code,222:first,333:second], receipts: [try XCTUnwrap(decode(primary)), try XCTUnwrap(decode(modern))]))
        XCTAssertTrue(ready.capabilities.contains(VSCodeNavigationCommand.immediateEyesUndoCapability))
        XCTAssertTrue(VSCodeNavigationCommand.immediateEyesCapabilities.isSubset(of: ready.capabilities))
        modern["capabilities"] = ["atomic-default-eyes-begin-v2", VSCodeNavigationCommand.immediateEyesUndoCapability]
        let missingCancel = try XCTUnwrap(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222,333],
            processes: [111:code,222:first,333:second], receipts: [try XCTUnwrap(decode(primary)), try XCTUnwrap(decode(modern))]))
        XCTAssertFalse(VSCodeNavigationCommand.immediateEyesCapabilities.isSubset(of: missingCancel.capabilities),
            "Atomic Eyes and Undo without safe cancellation is still insufficient in one window")
    }

    func testReleaseClickNeedsTheCompleteCapabilitySetFromEveryCurrentHost() throws {
        let code = VSCodeEyesHostProof.ProcessIdentity(pid: 111, startTime: codeStart, path: app.path + "/Contents/MacOS/Code")
        let first = VSCodeEyesHostProof.ProcessIdentity(pid: 222, startTime: hostStart, path: app.path + "/Contents/Frameworks/Code Helper (Plugin)")
        let second = VSCodeEyesHostProof.ProcessIdentity(pid: 333, startTime: hostStart, path: first.path)
        let target = VSCodeEyesHostReceipts.Target(pid: 111, appURL: app)
        var primary = payload(); primary["capabilities"] = Array(VSCodeNavigationCommand.releaseClickCapabilities)
        for missing in VSCodeNavigationCommand.releaseClickCapabilities {
            var other = primary; other["hostPid"] = 333
            other["capabilities"] = Array(VSCodeNavigationCommand.releaseClickCapabilities.subtracting([missing]))
            let receipts = try [decode(primary), decode(other)].compactMap { $0 }
            let proof = VSCodeEyesHostReceipts.qualify(target: target, hosts: [222,333],
                processes: [111:code,222:first,333:second], receipts: receipts)
            XCTAssertFalse(VSCodeNavigationCommand.releaseClickCapabilities.isSubset(of: proof?.capabilities ?? []), missing)
        }
        var other = primary; other["hostPid"] = 333
        let ready = try XCTUnwrap(VSCodeEyesHostReceipts.qualify(target: target, hosts: [222,333],
            processes: [111:code,222:first,333:second], receipts: [try XCTUnwrap(decode(primary)), try XCTUnwrap(decode(other))]))
        XCTAssertTrue(VSCodeNavigationCommand.releaseClickCapabilities.isSubset(of: ready.capabilities))
        XCTAssertFalse(ready.hasCurrentNativeProcesses, "Capabilities alone cannot manufacture live kernel proof")
    }

    func testPIDWrapRecoversOmittedHostsButNeverAnOmittedRenderer() throws {
        let target = VSCodeEyesHostReceipts.Target(pid: 900, appURL: app)
        let graph = try XCTUnwrap(VSCodeEyesHostReceipts.parents("100 900\n200 900\n900 1\n950 900\n960 900"))
        func identity(_ pid: Int32, _ role: String) -> VSCodeEyesHostProof.ProcessIdentity {
            .init(pid: pid, startTime: hostStart,
                  path: app.path + "/Contents/Frameworks/Code Helper (\(role)).app/Contents/MacOS/Code Helper (\(role))")
        }
        var identities: [Int32: VSCodeEyesHostProof.ProcessIdentity] = [
            900: .init(pid: 900, startTime: codeStart, path: app.path + "/Contents/MacOS/Code"),
            100: identity(100, "Plugin"), 200: identity(200, "Plugin"),
            950: identity(950, "Renderer"), 960: identity(960, "Renderer")]
        let status = "0 1 950 window [1]\n0 1 960 window [2]"
        XCTAssertEqual(VSCodeEyesHostReceipts.nativeHostPIDs(target: target, status: status, parents: graph, processes: identities), [100, 200])
        XCTAssertEqual(VSCodeEyesHostReceipts.nativeHostPIDs(target: target, status: status + "\n0 1 100 extension-host [1]", parents: graph, processes: identities), [100, 200])
        XCTAssertEqual(VSCodeEyesHostReceipts.nativeHostPIDs(target: target, status: status + "\n0 1 100 extension-host [1]\n0 1 200 extension-host [2]", parents: graph, processes: identities), [100, 200])
        for bad in ["0 1 950 window [1]\n0 1 100 extension-host [1]", // Hidden second window and host.
                    status + "\n0 1 777 extension-host [1]", // Unknown host.
                    status + "\n0 1 100 extension-host [3]", // Unknown window.
                    status + "\n0 1 950 window [1]", // Duplicate window.
                    status + "\n0 1 100 extension-host [1]\n0 1 200 extension-host [1]"] {
            XCTAssertNil(VSCodeEyesHostReceipts.nativeHostPIDs(target: target, status: bad, parents: graph, processes: identities))
        }
        // The omitted renderer may sort before Code too. CLI's remaining pair
        // looks complete, but independent native coverage must still refuse it.
        identities[200] = identity(200, "Renderer")
        identities[960] = identity(960, "Plugin")
        let partial = "0 1 950 window [1]\n0 1 960 extension-host [1]"
        XCTAssertNil(VSCodeEyesHostReceipts.nativeHostPIDs(target: target, status: partial, parents: graph, processes: identities))
        identities.removeValue(forKey: 200)
        XCTAssertNil(VSCodeEyesHostReceipts.nativeHostPIDs(target: target, status: status, parents: graph, processes: identities))
        XCTAssertNil(VSCodeEyesHostReceipts.parents("900 1\n900 2"))
        XCTAssertNil(VSCodeEyesHostReceipts.parents("900 1\ntruncated"))
    }

    func testReaderChecksPermissionsAndIgnoresStaleMalformedOrSymlinkFiles() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-receipts-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("222-\(activation).json")
        try JSONSerialization.data(withJSONObject: payload()).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        let target = VSCodeEyesHostReceipts.Target(pid: 111, appURL: app)
        var reportedStatus = "0 10 444 window [1]\n0 10 222 extension-host [1]"
        var reparentOnRecheck = false
        var newChildOnRecheck = false
        var parentReads = 0
        let run: (URL, [String]) throws -> String = { executable, arguments in
            if executable.lastPathComponent == "code" { return reportedStatus }
            if arguments.last == "pid=,ppid=" {
                parentReads += 1
                if parentReads.isMultiple(of: 2) {
                    if reparentOnRecheck { return "111 1\n222 999\n444 111" }
                    if newChildOnRecheck { return "111 1\n222 111\n444 111\n100 111" }
                }
                return "111 1\n222 111\n444 111"
            }
            return "111 Fri Oct 30 16:22:21 2026 \(self.app.path)/Contents/MacOS/Code\n222 Tue Nov 3 00:04:30 2026 \(self.app.path)/Contents/Frameworks/Code Helper (Plugin).app/Contents/MacOS/Code Helper (Plugin)\n444 Tue Nov 3 00:04:30 2026 \(self.app.path)/Contents/Frameworks/Code Helper (Renderer).app/Contents/MacOS/Code Helper (Renderer)"
        }
        let nativeProcess: (Int32) -> VSCodeEyesHostProof.NativeProcess? = { pid in
            let plugin = "/Contents/Frameworks/Code Helper (Plugin).app/Contents/MacOS/Code Helper (Plugin)"
            return .init(pid: pid, parent: pid == 111 ? 1 : 111, seconds: 10, microseconds: 1,
                         path: self.app.path + (pid == 111 ? "/Contents/MacOS/Code" : plugin))
        }
        XCTAssertEqual(VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run,
            nativeProcess: { $0 == 222 ? nil : nativeProcess($0) }), .failure(.incompleteNativeSet))
        XCTAssertNotNil(try? VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, nativeProcess: nativeProcess).get())
        reportedStatus = "0 10 444 window [1]"
        XCTAssertNotNil(try? VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, nativeProcess: nativeProcess).get(), "Missing Code host label can recover only through independent native identity and the real receipt")
        reparentOnRecheck = true
        XCTAssertEqual(VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, nativeProcess: nativeProcess), .failure(.incompleteNativeSet))
        reparentOnRecheck = false
        newChildOnRecheck = true
        XCTAssertEqual(VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, nativeProcess: nativeProcess), .failure(.incompleteNativeSet), "A new Code child during the read cannot inherit a snapshot taken before it existed")
        newChildOnRecheck = false
        XCTAssertEqual(VSCodeEyesHostReceipts.read(target: target, directory: directory,
            run: { _, _ in throw CocoaError(.fileReadUnknown) }), .failure(.processUnavailable))
        try Data("invalid".utf8).write(to: directory.appendingPathComponent("invalid.json"))
        XCTAssertNotNil(try? VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, nativeProcess: nativeProcess).get())
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
        XCTAssertEqual(VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, nativeProcess: nativeProcess), .failure(.unqualified))
        try FileManager.default.removeItem(at: file)
        try FileManager.default.createSymbolicLink(at: file, withDestinationURL: directory.appendingPathComponent("invalid.json"))
        XCTAssertNil(try? VSCodeEyesHostReceipts.read(target: target, directory: directory, run: run, nativeProcess: nativeProcess).get())
    }
}

@MainActor
final class VSCodeEyesReceiptObserverTests: XCTestCase {
    func testIncompleteNativeSetGetsOneFreshSnapshotButNeverAdmissionOrAnInputReplay() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-incomplete-recovery-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let refusedTwice = expectation(description: "the one recovery snapshot is still incomplete")
        let recovered = expectation(description: "a genuine later event can read complete proof")
        let reads = ReceiptReadCounter()
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")], capabilities: VSCodeNavigationCommand.releaseClickCapabilities)
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { recovered.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in
                reads.increment()
                if reads.value <= 2 { return .failure(.incompleteNativeSet) }
                return .success(proof)
            }, observeCode: { _, _, _ in {} }, diagnostic: {
                if $0 == "no complete running-host proof", reads.value == 2 { refusedTwice.fulfill() }
            })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [refusedTwice], timeout: 3)
        XCTAssertNil(observer.atomicNavigationOwner)
        XCTAssertFalse(gate.isEnabled)
        XCTAssertEqual(reads.value, 2, "Persistent native ambiguity must not cause a probe loop")
        observer.requestNavigationReadiness()
        XCTAssertNil(observer.atomicNavigationOwner, "The refused input cannot inherit future proof")
        await fulfillment(of: [recovered], timeout: 3)
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        XCTAssertEqual(reads.value, 3)
    }

    func testOneCompleteSnapshotRecoversFromNativeSetChurnWithoutAnotherPress() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-native-churn-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let recovered = expectation(description: "one fresh native snapshot qualifies")
        let reads = ReceiptReadCounter()
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")], capabilities: VSCodeNavigationCommand.releaseClickCapabilities)
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { recovered.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in reads.increment(); return reads.value == 1 ? .failure(.incompleteNativeSet) : .success(proof) },
            observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [recovered], timeout: 3)
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        XCTAssertEqual(reads.value, 2)
    }

    func testQueuedLeaseFailureNotifiesTheObserverAndFreshProofRecovers() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-queued-lease-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let firstWrite = expectation(description: "the actual serialized writer activated its lease")
        let replacementWrite = expectation(description: "fresh proof activated a replacement lease")
        let recovered = expectation(description: "the queued failure reached the observer")
        let writes = ReceiptReadCounter(), reads = ReceiptReadCounter(), scheduler = ManualTickScheduler()
        let lease = KarabinerCLIModeLease(leaseDuration: 3, executablePath: { "/usr/bin/true" },
            updateVariables: { _, variables in
                guard variables.values.contains(where: { $0 > 0 }) else { return }
                writes.increment()
                switch writes.value {
                case 1: firstWrite.fulfill()
                case 2: throw KarabinerModeBridgeError.commandLineTimedOut
                case 3: replacementWrite.fulfill()
                default: XCTFail("No unbounded lease retry is allowed")
                }
            })
        let gate = VSCodeEyesBeginGate(lease: lease, scheduler: scheduler, usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        lease.onFailure = { [weak gate] _ in MainActor.assumeIsolated { gate?.leaseDidFail() } }
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: VSCodeNavigationCommand.releaseClickCapabilities)
        var admissions = 0
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { admissions += 1; if admissions == 2 { recovered.fulfill() } } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in reads.increment(); return .success(proof) }, observeCode: { _, _, _ in {} })
        defer { observer.stop(); lease.onFailure = nil }
        observer.start(); await fulfillment(of: [firstWrite], timeout: 3)
        scheduler.fire()
        await fulfillment(of: [recovered, replacementWrite], timeout: 3)
        XCTAssertEqual(reads.value, 2)
        XCTAssertEqual(writes.value, 3)
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
    }

    func testRepeatedLeaseLossStopsAfterOneRecoveryAndSessionDenialCannotRetry() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-bounded-recovery-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let initial = expectation(description: "initial proof"), recovered = expectation(description: "one recovery")
        let freshPress = expectation(description: "a new external press may request another proof")
        let reads = ReceiptReadCounter(), lease = ReceiptLease(), scheduler = ManualTickScheduler()
        var allowed = true, admissions = 0
        let gate = VSCodeEyesBeginGate(lease: lease, scheduler: scheduler, usesLegacyTap: { true }, allowed: { allowed },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: VSCodeNavigationCommand.releaseClickCapabilities)
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { allowed },
            onStatus: { enabled in
                guard enabled else { return }
                admissions += 1
                switch admissions { case 1: initial.fulfill(); case 2: recovered.fulfill(); case 3: freshPress.fulfill()
                default: XCTFail("No automatic requalification loop is allowed") }
            }, targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in reads.increment(); return .success(proof) }, observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [initial], timeout: 3)
        lease.failedRenewals = 1; scheduler.fire()
        await fulfillment(of: [recovered], timeout: 3)
        lease.failedRenewals = 1; scheduler.fire()
        XCTAssertFalse(gate.isEnabled)
        XCTAssertNil(observer.atomicNavigationOwner)
        XCTAssertEqual(reads.value, 2)
        observer.requestNavigationReadiness()
        await fulfillment(of: [freshPress], timeout: 3)
        allowed = false; scheduler.fire()
        XCTAssertFalse(gate.isEnabled)
        XCTAssertNil(observer.atomicNavigationOwner)
        observer.requestNavigationReadiness()
        XCTAssertEqual(reads.value, 3, "Session denial must not start recovery or replay any prior input")
    }

    func testGateRecoveryCannotReuseARejectedOrReplacedReceiver() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-revoked-recovery-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let initial = expectation(description: "initial proof"), refused = expectation(description: "recovery proof is rejected")
        let replaced = expectation(description: "only fresh replacement proof can requalify")
        let reads = ReceiptReadCounter(), lease = ReceiptLease(), scheduler = ManualTickScheduler()
        let gate = VSCodeEyesBeginGate(lease: lease, scheduler: scheduler, usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let old = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "old", path: "host")], capabilities: VSCodeNavigationCommand.releaseClickCapabilities)
        let new = VSCodeEyesHostProof(code: old.code,
            hosts: [.init(pid: 333, startTime: "new", path: "host")], capabilities: VSCodeNavigationCommand.releaseClickCapabilities)
        var admissions = 0
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { admissions += 1; if admissions == 1 { initial.fulfill() } else { replaced.fulfill() } } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in
                reads.increment()
                switch reads.value { case 1: return .success(old); case 2: return .failure(.unqualified); default: return .success(new) }
            }, observeCode: { _, _, _ in {} }, diagnostic: { if $0 == "no complete running-host proof" { refused.fulfill() } })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [initial], timeout: 3)
        lease.failedRenewals = 1; scheduler.fire()
        await fulfillment(of: [refused], timeout: 3)
        XCTAssertNil(observer.atomicNavigationOwner)
        XCTAssertFalse(gate.isEnabled)
        XCTAssertEqual(reads.value, 2)
        observer.requestNavigationReadiness()
        XCTAssertNil(observer.atomicNavigationOwner, "The new press cannot use a future replacement proof")
        await fulfillment(of: [replaced], timeout: 3)
        XCTAssertEqual(observer.atomicNavigationOwner, new)
        XCTAssertNotEqual(observer.atomicNavigationOwner, old)
    }

    func testLostLeaseRequalifiesOnceWithoutWaitingForAnotherMousePress() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-lease-recovery-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let initial = expectation(description: "initial hosts qualified")
        let recovered = expectation(description: "one fresh proof recovers the failed lease")
        let reads = ReceiptReadCounter(), lease = ReceiptLease(), scheduler = ManualTickScheduler()
        let gate = VSCodeEyesBeginGate(lease: lease, scheduler: scheduler, usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: VSCodeNavigationCommand.releaseClickCapabilities)
        var admissions = 0
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { enabled in
                guard enabled else { return }
                admissions += 1
                if admissions == 1 { initial.fulfill() } else if admissions == 2 { recovered.fulfill() }
            }, targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in reads.increment(); return .success(proof) }, observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [initial], timeout: 3)
        lease.failedRenewals = 1
        scheduler.fire()
        XCTAssertFalse(gate.isEnabled, "The lease failure must still revoke admission immediately")
        XCTAssertNil(observer.atomicNavigationOwner)
        await fulfillment(of: [recovered], timeout: 3)
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        XCTAssertEqual(reads.value, 2, "Recovery reads fresh proof once; it never replays a refused physical press")
    }

    func testRejectedPressCanRequalifyAfterATransientFailureWithoutAnotherAppEvent() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-press-recovery-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let failed = expectation(description: "initial snapshot is incomplete")
        let recovered = expectation(description: "a fresh refused press requalifies the current hosts")
        let reads = ReceiptReadCounter()
        var allowed = true
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { allowed },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: VSCodeNavigationCommand.immediateEyesCapabilities)
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { allowed },
            onStatus: { if $0 { recovered.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in
                reads.increment()
                return reads.value == 1 ? .failure(.unqualified) : .success(proof)
            }, observeCode: { _, _, _ in {} }, diagnostic: {
                if $0 == "no complete running-host proof" { failed.fulfill() }
            })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [failed], timeout: 3)
        XCTAssertNil(observer.atomicNavigationOwner)
        allowed = false
        observer.requestNavigationReadiness()
        XCTAssertEqual(reads.value, 1, "A locked/session-denied press cannot start another read")
        allowed = true
        observer.requestNavigationReadiness()
        XCTAssertNil(observer.atomicNavigationOwner, "The rejected press does not inherit future proof or emit a delayed BEGIN")
        await fulfillment(of: [recovered], timeout: 3)
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        XCTAssertEqual(reads.value, 2)
        observer.stop()
        observer.requestNavigationReadiness()
        XCTAssertNil(observer.atomicNavigationOwner)
        XCTAssertEqual(reads.value, 2, "A stopped observer cannot recover admission")
    }

    func testRejectedPressRechecksAnExistingOwnerWithIncompleteNativeEvidence() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-incomplete-native-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let admitted = expectation(description: "receipt proof exists without complete native capture")
        let rechecked = expectation(description: "a rejected press requests another full read")
        let reads = ReceiptReadCounter()
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: VSCodeNavigationCommand.immediateEyesCapabilities)
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { admitted.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in
                reads.increment()
                if reads.value == 2 { rechecked.fulfill() }
                return .success(proof)
            }, observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [admitted], timeout: 3)
        XCTAssertNotNil(observer.atomicNavigationOwner)
        XCTAssertFalse(proof.hasCurrentNativeProcesses, "This is the second AppDelegate refusal, despite the existing atomic owner")
        observer.requestNavigationReadiness()
        await fulfillment(of: [rechecked], timeout: 3)
        XCTAssertEqual(reads.value, 2)
        XCTAssertFalse(proof.hasCurrentNativeProcesses, "A new read request itself grants no native proof or input")
    }

    func testRepeatedRejectedPressesCannotStarveOrDuplicateAnInFlightProofRead() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-press-busy-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let recovered = expectation(description: "the original read completes without being invalidated")
        let reads = ReceiptReadCounter(), releaseRead = DispatchSemaphore(value: 0)
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: VSCodeNavigationCommand.immediateEyesCapabilities)
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { recovered.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in
                reads.increment()
                guard releaseRead.wait(timeout: .now() + 3) == .success else { return .failure(.processUnavailable) }
                return .success(proof)
            }, observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        observer.start()
        for _ in 0..<20 { observer.requestNavigationReadiness() }
        releaseRead.signal()
        await fulfillment(of: [recovered], timeout: 3)
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        XCTAssertEqual(reads.value, 1, "Repeated physical downs must not cancel or queue another read")
    }

    func testRejectedReceiptRevokesEvenWhenTheKnownProcessesAreStillAlive() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-rejected-proof-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let admitted = expectation(description: "initial proof"), revoked = expectation(description: "rejected receipt revokes")
        let reads = ReceiptReadCounter()
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")], capabilities: ["continuous-eyes-review-v1"])
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { admitted.fulfill() } else { revoked.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in reads.increment(); return reads.value == 1 ? .success(proof) : .failure(.unqualified) },
            observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [admitted], timeout: 3)
        XCTAssertNil(observer.atomicNavigationOwner, "Missing atomic capability cannot bootstrap immediate Eyes")
        observer.refresh(); await fulfillment(of: [revoked], timeout: 3)
        XCTAssertFalse(gate.isEnabled)
        XCTAssertFalse(observer.supportsContinuousStagePreview)
    }

    func testContinuousReadinessKeepsWatchedProofDuringSoftRefresh() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-play-refresh-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let admitted = expectation(description: "current hosts are qualified")
        admitted.assertForOverFulfill = false
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: ["atomic-default-eyes-begin-v2", "continuous-eyes-review-v1"])
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { admitted.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in .success(proof) }, observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        observer.start()
        await fulfillment(of: [admitted], timeout: 3)
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        XCTAssertTrue(observer.supportsContinuousStagePreview)
        observer.refresh()
        XCTAssertEqual(observer.atomicNavigationOwner, proof, "A soft refresh retains exactly the watched owner")
        XCTAssertTrue(gate.isEnabled)
        XCTAssertTrue(observer.supportsContinuousStagePreview,
            "A routine refresh cannot swallow a click while the exact admitted processes remain watched")
    }

    func testSoftTargetAmbiguityAndHardInvalidationKeepOneMainWatchAndOneReadOwner() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let admitted = expectation(description: "initial qualified proof")
        let softRead = expectation(description: "soft proof started")
        let softDone = expectation(description: "ambiguous soft completion processed")
        let hardRead = expectation(description: "a later read started before invalidation")
        let unwantedRead = expectation(description: "no read requested by explicit invalidation")
        unwantedRead.isInverted = true
        let reads = ReceiptReadCounter(), resume = DispatchSemaphore(value: 0)
        let target = VSCodeEyesHostReceipts.Target(pid: 111, appURL: URL(fileURLWithPath: "/fixture/Code.app"))
        var current: VSCodeEyesHostReceipts.Target? = target
        var watched: [Int32] = []
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { pid, _, _ in watched.append(pid); return {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")], capabilities: ["atomic-default-eyes-begin-v2"])
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: dir, allowed: { true },
            onStatus: { if $0 && reads.value == 1 { admitted.fulfill() } }, targetProvider: { current },
            readProof: { _, _ in
                reads.increment()
                switch reads.value {
                case 2, 3:
                    (reads.value == 2 ? softRead : hardRead).fulfill()
                    guard resume.wait(timeout: .now() + 3) == .success else { return .failure(.unqualified) }
                case 4...: unwantedRead.fulfill()
                default: break
                }
                return .success(proof)
            }, observeCode: { pid, _, _ in watched.append(pid); return {} }, diagnostic: {
                if $0 == "ambiguous completion; retained identical watched proof" || $0 == "no complete running-host proof" {
                    softDone.fulfill()
                }
            })
        defer { observer.stop() }
        observer.start()
        await fulfillment(of: [admitted], timeout: 3)
        XCTAssertEqual(watched, [111, 222], "One owner per PID prevents duplicate hard revocations")
        observer.refresh()
        await fulfillment(of: [softRead], timeout: 3)
        current = nil
        resume.signal()
        await fulfillment(of: [softDone], timeout: 3)
        XCTAssertTrue(gate.isEnabled)
        XCTAssertNil(observer.atomicNavigationOwner, "Ambiguous foreground cannot authorize input")
        current = target
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        observer.refresh()
        await fulfillment(of: [hardRead], timeout: 3)
        observer.invalidate()
        resume.signal()
        await fulfillment(of: [unwantedRead], timeout: 0.25)
        XCTAssertFalse(gate.isEnabled)
        XCTAssertNil(observer.atomicNavigationOwner)
    }

    func testFailedSoftSnapshotKeepsProofButExplicitInvalidationCannotReuseIt() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-soft-proof-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let admitted = expectation(description: "initial proof"), retained = expectation(description: "failed soft snapshot retains proof")
        let revoked = expectation(description: "hard invalidation refuses failed snapshot")
        let reads = ReceiptReadCounter()
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")],
            capabilities: ["atomic-default-eyes-begin-v2", "continuous-eyes-review-v1", "continuous-eyes-review-click-v2"])
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { if $0 { admitted.fulfill() } },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in reads.increment(); return reads.value == 1 ? .success(proof) : .failure(.processUnavailable) },
            observeCode: { _, _, _ in {} }, diagnostic: {
                if $0 == "soft refresh incomplete; retained watched proof" { retained.fulfill() }
                if $0 == "no complete running-host proof" { revoked.fulfill() }
            })
        defer { observer.stop() }
        observer.start(); await fulfillment(of: [admitted], timeout: 3)
        XCTAssertTrue(observer.supportsContinuousStagePreviewClicks)
        observer.refresh(); await fulfillment(of: [retained], timeout: 3)
        XCTAssertTrue(observer.supportsContinuousStagePreviewClicks)
        observer.invalidate()
        XCTAssertNil(observer.atomicNavigationOwner, "Explicit invalidation cannot reuse an old hold owner")
        XCTAssertFalse(observer.supportsContinuousStagePreviewClicks)
        observer.refresh(); await fulfillment(of: [revoked], timeout: 3)
        XCTAssertFalse(gate.isEnabled)
        XCTAssertFalse(observer.supportsContinuousStagePreview)
    }

    func testReturningToWatchedCodeSkipsStatusButAnExitedHostOrRefusedPressNeedsIt() async throws {
        // A real parent and child exercise the same kernel and ps checks as
        // Command-Tab without opening Code, changing focus or sending input.
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-return-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                               attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: directory) }
        let editor = Process(), input = Pipe(), output = Pipe()
        editor.executableURL = URL(fileURLWithPath: "/bin/sh")
        editor.arguments = ["-c", "/bin/sh -c 'echo $$; read -t 20 line' <&0; exit 0"]
        editor.environment = ChildProcessEnvironment.minimal
        editor.standardInput = input
        editor.standardOutput = output
        try editor.run()
        defer { input.fileHandleForWriting.closeFile(); editor.waitUntilExit() }
        func childPID() throws -> Int32 {
            let value = String(decoding: output.fileHandleForReading.availableData, as: UTF8.self)
            return try XCTUnwrap(Int32(value.trimmingCharacters(in: .whitespacesAndNewlines)))
        }
        // /bin/sh can exec the system shell after Process.run returns.
        // Wait for the child's handshake before capturing either lifetime.
        let hostPID = try childPID()
        let code = try XCTUnwrap(VSCodeEyesHostProof.NativeProcess.read(editor.processIdentifier))
        let host = try XCTUnwrap(VSCodeEyesHostProof.NativeProcess.read(hostPID))
        let proof = VSCodeEyesHostProof(
            code: .init(pid: code.pid, startTime: "code", path: code.path),
            hosts: [.init(pid: host.pid, startTime: "host", path: host.path)],
            capabilities: ["atomic-default-eyes-begin-v2"],
            receiptSnapshot: try XCTUnwrap(VSCodeEyesHostReceipts.snapshot(directory)),
            nativeProcesses: [code, host], codeChildren: [host.pid])
        let gate = VSCodeEyesBeginGate(lease: ReceiptLease(), scheduler: ManualTickScheduler(),
            usesLegacyTap: { true }, allowed: { true }, validate: { _, _ in true }, watch: { _, _, _ in {} })
        let reads = ReceiptReadCounter(), target = VSCodeEyesHostReceipts.Target(pid: code.pid, appURL: URL(fileURLWithPath: "/fixture.app"))
        var completed: XCTestExpectation?
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { true },
            onStatus: { _ in }, targetProvider: { completed?.fulfill(); return target },
            readProof: { _, _ in
                reads.increment()
                return reads.value <= 2 ? .success(proof) : .failure(.unqualified)
            }, observeCode: { _, _, _ in {} })
        defer { observer.stop() }
        func check(_ action: () -> Void) async {
            let done = expectation(description: "worker returned to check the target")
            // One target lookup before the read and one when it completes,
            // even for multiple activations in the same run-loop turn.
            done.expectedFulfillmentCount = 2
            completed = done
            action()
            await fulfillment(of: [done], timeout: 4)
            completed = nil
        }
        await check { observer.start() }
        XCTAssertEqual(observer.atomicNavigationOwner, proof)
        for returns in [1, 2, 3] {
            await check {
                for _ in 0..<returns { observer.applicationChanged(pid: code.pid, activated: true) }
            }
            guard reads.value == 1 else {
                XCTFail("Returning to unchanged Code must not launch a status helper")
                return
            }
            XCTAssertEqual(observer.atomicNavigationOwner, proof)
        }
        await check { observer.requestNavigationReadiness() }
        XCTAssertEqual(reads.value, 2, "A refused press must still force discovery")
        input.fileHandleForWriting.write(Data("\n".utf8))
        editor.waitUntilExit()
        XCTAssertFalse(proof.hasCurrentNativeProcesses)
        await check { observer.applicationChanged(pid: code.pid, activated: true) }
        XCTAssertEqual(reads.value, 3)
        XCTAssertNil(observer.atomicNavigationOwner, "Exited processes must not retain readiness")
        XCTAssertFalse(gate.isEnabled)
    }

    func testStatusHelperLaunchAndTerminationDoNotInvalidateTheirOwnQuery() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-helper-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let lease = ReceiptLease(), admitted = expectation(description: "one query admits the real host")
        let counter = ReceiptReadCounter()
        var targetAvailable = true
        lease.onActivate = { admitted.fulfill() }
        let gate = VSCodeEyesBeginGate(lease: lease, scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { true },
            validate: { _, _ in true }, watch: { _, _, _ in {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"),
            hosts: [.init(pid: 222, startTime: "host", path: "host")])
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory,
            allowed: { true }, onStatus: { _ in }, targetProvider: {
                targetAvailable ? .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) : nil
            }, readProof: { _, _ in counter.increment(); return .success(proof) }, observeCode: { _, _, _ in {} })
        defer { lease.onActivate = nil; observer.stop() }
        observer.start()
        observer.applicationChanged(pid: 999, activated: false)
        observer.applicationChanged(pid: 999, activated: false)
        await fulfillment(of: [admitted], timeout: 3)
        XCTAssertTrue(gate.isEnabled)
        XCTAssertEqual(counter.value, 1, "Code's own status helper must not cause another status query")
        targetAvailable = false
        observer.applicationChanged(pid: 999, activated: true)
        XCTAssertFalse(gate.isEnabled, "Activating another main must revoke admission before discovering its hosts")
    }

    func testDirectoryEventsAndUnlockRestoreAdmissionWithoutAManualEnable() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-observer-\(UUID())")
        let directory = root.appendingPathComponent("BetterGit/active-hosts")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let marker = directory.appendingPathComponent("supported")
        let firstRead = expectation(description: "startup observes no qualifying receipt")
        firstRead.assertForOverFulfill = false
        let lease = ReceiptLease()
        var allowed = true
        var status: ((Bool) -> Void)?
        var callbacks: [Int32: @MainActor () -> Void] = [:]
        let gate = VSCodeEyesBeginGate(lease: lease, scheduler: ManualTickScheduler(), usesLegacyTap: { true }, allowed: { allowed },
            validate: { _, _ in true }, watch: { pid, _, changed in callbacks[pid] = changed; return {} })
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "code", path: "code"), hosts: [.init(pid: 222, startTime: "host", path: "host")])
        let observer = VSCodeEyesReceiptObserver(gate: gate, directory: directory, allowed: { allowed }, onStatus: { status?($0) },
            targetProvider: { .init(pid: 111, appURL: URL(fileURLWithPath: "/test/Code.app")) },
            readProof: { _, _ in
                guard FileManager.default.fileExists(atPath: marker.path) else { firstRead.fulfill(); return .failure(.unqualified) }
                return .success(proof)
            }, observeCode: { _, _, _ in {} })
        // Inspect the state that was reported, before another valid directory
        // event can revoke it while XCTest resumes. Found and fixed by GPT-6.1 Sol.
        func expectAdmission(_ description: String) -> XCTestExpectation {
            let admitted = expectation(description: description)
            admitted.assertForOverFulfill = false
            status = { enabled in
                guard enabled else { return }
                XCTAssertTrue(gate.isEnabled)
                admitted.fulfill()
            }
            return admitted
        }
        defer { observer.stop() }
        observer.start()
        await fulfillment(of: [firstRead], timeout: 3)
        let initial = expectAdmission("directory event enables qualified hosts")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data().write(to: marker, options: .atomic)
        await fulfillment(of: [initial], timeout: 3)
        let fork = expectAdmission("same supported hosts requalify after unrelated fork")
        callbacks[222]?()
        await fulfillment(of: [fork], timeout: 3)
        allowed = false; observer.invalidate()
        XCTAssertFalse(gate.isEnabled)
        let unlock = expectAdmission("unlock restores fresh proof")
        allowed = true; observer.refresh()
        await fulfillment(of: [unlock], timeout: 3)
        let replacement = expectation(description: "directory replacement revokes obsolete proof")
        replacement.assertForOverFulfill = false
        status = { enabled in
            if !enabled {
                XCTAssertFalse(gate.isEnabled)
                replacement.fulfill()
            }
        }
        try FileManager.default.moveItem(at: directory, to: root.appendingPathComponent("old-hosts"))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        await fulfillment(of: [replacement], timeout: 3)
        XCTAssertFalse(gate.isEnabled)
        let restored = expectAdmission("replacement directory is watched for a fresh receipt")
        try Data().write(to: marker, options: .atomic)
        await fulfillment(of: [restored], timeout: 3)
        let refreshed = expectation(description: "another fresh receipt requalifies the replacement directory")
        refreshed.assertForOverFulfill = false
        status = {
            if $0 {
                XCTAssertTrue(gate.isEnabled)
                refreshed.fulfill()
                observer.invalidate()
                XCTAssertFalse(gate.isEnabled)
            }
        }
        try Data().write(to: marker, options: .atomic)
        await fulfillment(of: [refreshed], timeout: 3)
        XCTAssertFalse(gate.isEnabled)
        status = nil
    }
}

private final class ReceiptLease: ColorProofLeaseControlling {
    var onActivate: (() -> Void)?
    var failedRenewals = 0
    func activate() throws { onActivate?() }
    func renew() throws {
        if failedRenewals > 0 {
            failedRenewals -= 1
            throw KarabinerModeBridgeError.commandLineTimedOut
        }
    }
    func deactivate() {}
}

private final class ReceiptReadCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    var value: Int { lock.lock(); defer { lock.unlock() }; return count }
    func increment() { lock.lock(); count += 1; lock.unlock() }
}
