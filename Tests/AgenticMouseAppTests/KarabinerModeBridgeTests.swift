import Darwin
import Foundation
import ScimitarKit
@testable import AgenticMouseApp
import XCTest

final class KarabinerModeBridgeTests: XCTestCase {
    private var temporaryDirectory: URL!

    override func setUpWithError() throws {
        // sockaddr_un.sun_path is only 104 bytes on macOS, so keep the
        // integration-test endpoint deliberately short.
        temporaryDirectory = URL(fileURLWithPath: "/tmp", isDirectory: true)
            .appendingPathComponent("am-\(getpid())-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try FileManager.default.createDirectory(
            at: temporaryDirectory,
            withIntermediateDirectories: true
        )
    }

    @MainActor
    func testRecordingInputChecksNeverSendOrRemoveTheSocket() throws {
        let path = temporaryDirectory.appendingPathComponent("r.sock").path
        XCTAssertEqual(KarabinerUserCommandReceiver.connectionError(at: path), ENOENT)
        let fd = try bindDatagramSocket(at: path)
        XCTAssertNil(KarabinerUserCommandReceiver.connectionError(at: path))
        var byte: UInt8 = 0
        XCTAssertEqual(recv(fd, &byte, 1, MSG_DONTWAIT), -1)
        XCTAssertEqual(errno, EAGAIN)
        close(fd)
        XCTAssertEqual(KarabinerUserCommandReceiver.connectionError(at: path), ECONNREFUSED)
        XCTAssertTrue(FileManager.default.fileExists(atPath: path))
        for source in ["corsair", "razer", "wand", "unknown"] {
            let data = Data(#"{"command":"agentic_mouse_check_recording_input","source":"\#(source)"}"#.utf8)
            XCTAssertEqual(RecordingInputNotice.matches(data), ["corsair", "razer"].contains(source))
        }
        XCTAssertNil(RecordingInputNotice.message(error: nil, running: true, launching: false))
        for age in [-1.0, 1, 31] {
            let message = RecordingInputNotice.message(error: ENOENT, running: false, launching: false, updateExitAge: age)
            XCTAssertEqual(message?.contains("update"), age == 1)
        }
        XCTAssertFalse(RecordingInputNotice.message(error: ECONNREFUSED, running: true, launching: true, updateExitAge: 1)!.contains("update"))
        XCTAssertTrue(RecordingInputNotice.message(error: ENOENT, running: false, launching: false)!.contains("Open Agent Flow"))
        XCTAssertTrue(RecordingInputNotice.message(error: ENOENT, running: true, launching: true)!.contains("starting"))
        XCTAssertTrue(RecordingInputNotice.message(error: ECONNREFUSED, running: true, launching: false)!.contains("keyboard"))
        XCTAssertTrue(RecordingInputNotice.message(error: EACCES, running: true, launching: false)!.contains("access"))
    }

    override func tearDownWithError() throws {
        if let temporaryDirectory {
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }
    }

    func testLeaseFindsKarabiner17CLIAndPrefersItOverLegacy() {
        let current = "/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
        XCTAssertEqual(KarabinerCLIModeLease.resolveCommandLinePath { _ in true }, current)
        XCTAssertEqual(KarabinerCLIModeLease.resolveCommandLinePath { $0 == current }, current)
    }

    func testLeaseRetainsLegacyLocationWhenModernCLIIsMissing() {
        let legacy = "/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"
        XCTAssertEqual(KarabinerCLIModeLease.resolveCommandLinePath { $0 == legacy }, legacy)
        XCTAssertEqual(KarabinerCLIModeLease.resolveCommandLinePath { _ in false }, legacy)
    }

    func testLeaseRechecksLocationAfterAnInPlaceUpgrade() {
        let current = "/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
        var installed = "/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"
        XCTAssertEqual(KarabinerCLIModeLease.resolveCommandLinePath { $0 == installed }, installed)
        installed = current
        XCTAssertEqual(KarabinerCLIModeLease.resolveCommandLinePath { $0 == installed }, current)
    }

    func testStalledCLIIsKilledAndReapedAtItsDeadline() throws {
        let helper = temporaryDirectory.appendingPathComponent("stalled-cli")
        let pidFile = temporaryDirectory.appendingPathComponent("child.pid")
        try "#!/bin/sh\ntrap '' TERM\nprintf '%s' \"$$\" > '\(pidFile.path)'\nexec /bin/sleep 30\n"
            .write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        let started = ProcessInfo.processInfo.systemUptime
        XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(
            executablePath: helper.path, variables: ["test": 1], timeout: 0.5,
            supportsAcknowledgedInput: false
        )) { error in
            guard case KarabinerModeBridgeError.commandLineTimedOut = error else {
                return XCTFail("Expected the stalled-child deadline, got \(error)")
            }
        }
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - started, 2)
        let pid = try XCTUnwrap(Int32(String(contentsOf: pidFile, encoding: .utf8)))
        XCTAssertEqual(kill(pid, 0), -1, "The test helper must be reaped, not orphaned")
        XCTAssertEqual(errno, ESRCH)
    }

    func testHealthyCLIReturnsBeforeDeadlineAndReportsFailures() throws {
        let started = ProcessInfo.processInfo.systemUptime
        try KarabinerCLIVariableUpdate.run(executablePath: "/usr/bin/true", variables: ["test": 1])
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - started, 0.8)
        XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(
            executablePath: "/usr/bin/false", variables: ["test": 1]
        )) { error in
            guard case KarabinerModeBridgeError.commandLineFailed(1) = error else {
                return XCTFail("Expected the real exit status, got \(error)")
            }
        }
    }

    func testAcknowledgedWriteSurvivesStalledTeardownAndReapsOnlyItsChild() throws {
        let helper = try makeAcknowledgementHelper("printf '%s\\n' \"$payload\"\nexec /bin/sleep 30\n")
        let started = ProcessInfo.processInfo.systemUptime
        // Use the production deadline. A busy Mac can spend 250 ms just
        // starting a fresh shell, before the teardown being tested. — GPT-6.3 Astra
        try KarabinerCLIVariableUpdate.run(executablePath: helper.path, variables: ["lease": 123],
                                           supportsAcknowledgedInput: true)
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - started, 2)
        let pid = try XCTUnwrap(Int32(String(contentsOf: temporaryDirectory.appendingPathComponent("ack-child.pid"), encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)))
        XCTAssertEqual(kill(pid, 0), -1)
        XCTAssertEqual(errno, ESRCH)
    }

    func testAcknowledgedWriteRejectsMissingWrongMalformedAndOversizedReplies() throws {
        let replies = [
            "exit 0\n",
            "printf '%s\\n' '{\"lease\":124}'\n",
            "printf '%s\\n' 'not-json'\n",
            "printf '%s' \"$payload\"\ni=0; while [ $i -lt 7000 ]; do printf 'xxxxxxxxxx'; i=$((i+1)); done\n"
        ]
        for reply in replies {
            let helper = try makeAcknowledgementHelper(reply)
            XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(
                executablePath: helper.path, variables: ["lease": 123], timeout: 0.5,
                supportsAcknowledgedInput: true
            ), reply)
        }
    }

    func testAcknowledgementCannotArriveAfterOriginalDeadline() throws {
        let helper = try makeAcknowledgementHelper("/bin/sleep 0.3\nprintf '%s\\n' \"$payload\"\n")
        XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(
            executablePath: helper.path, variables: ["lease": 123], timeout: 0.1,
            supportsAcknowledgedInput: true
        )) { error in
            guard case KarabinerModeBridgeError.commandLineTimedOut = error else {
                return XCTFail("Expected the original deadline, got \(error)")
            }
        }
    }

    func testAcknowledgementRequiresExactFiniteObjectAndOneFrame() throws {
        for reply in ["printf '%s\\n' '{\"lease\":123,\"other\":1}'\n",
                      "printf '%s\\n' '{\"lease\":true}'\n",
                      "printf '%s' \"$payload\"\n",
                      "printf '%s\\n%s\\n' \"$payload\" \"$payload\"\n"] {
            let helper = try makeAcknowledgementHelper(reply)
            XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(
                executablePath: helper.path, variables: ["lease": 123], timeout: 0.5,
                supportsAcknowledgedInput: true
            ), reply)
        }
    }

    func testCapabilityProbeSelectsAcknowledgedInputWithoutLegacyReplay() throws {
        let helper = try makeAcknowledgementHelper("printf '%s\\n' \"$payload\"\n")
        try KarabinerCLIVariableUpdate.run(executablePath: helper.path, variables: ["lease": 123])
        XCTAssertEqual(try String(contentsOf: helper.appendingPathExtension("calls"), encoding: .utf8),
                       "--help\n--set-variables-from-stdin\n")
        for reply in ["exit 0\n", "printf '%s\\n' '{\"lease\":124}'\n"] {
            let refused = try makeAcknowledgementHelper(reply)
            XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(executablePath: refused.path, variables: ["lease": 123]))
            XCTAssertEqual(try String(contentsOf: refused.appendingPathExtension("calls"), encoding: .utf8),
                           "--help\n--set-variables-from-stdin\n", "No uncertain write may be retried through legacy arguments")
        }
    }

    func testStalledCapabilityProbeCannotDispatchAVariableWrite() throws {
        let helper = temporaryDirectory.appendingPathComponent("stalled-probe")
        let calls = helper.appendingPathExtension("calls")
        try "#!/bin/sh\nprintf '%s\\n' \"$1\" >> '\(calls.path)'\nexec /bin/sleep 30\n"
            .write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        // Include cold process startup in the same budget the real probe gets. — GPT-6.3 Astra
        let started = ProcessInfo.processInfo.systemUptime
        XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(executablePath: helper.path,
            variables: ["lease": 123])) { error in
            guard case KarabinerModeBridgeError.commandLineTimedOut = error else {
                return XCTFail("Expected a bounded probe failure, got \(error)")
            }
        }
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - started, 2)
        XCTAssertEqual(try String(contentsOf: calls, encoding: .utf8), "--help\n")
    }

    func testEveryEarlyExitAcknowledgementIsDrained() throws {
        let helper = try makeAcknowledgementHelper("printf '%s\\n' \"$payload\"\n")
        for value: Int64 in 1...100 {
            try KarabinerCLIVariableUpdate.run(executablePath: helper.path, variables: ["lease": value],
                                               timeout: 1, supportsAcknowledgedInput: true)
        }
    }

    // Reuse one real pipe, including across a lock edge. Simulate a vendor
    // replacement without ever sending keys or changing a live mouse profile.
    func testStreamReusesOneChildAndReopensOnUpgrade() throws {
        let stream = KarabinerVariableStream()
        let pidFile = temporaryDirectory.appendingPathComponent("ack-child.pid")
        let helper = try makeAcknowledgementHelper("""
        while :; do
            printf '%s\\n' "$payload"
            IFS= read -r payload || exit
        done
        """)
        let calls = helper.appendingPathExtension("calls")
        for expiry in [Int64(1001), 1002, 0, 0, 1005] {
            try KarabinerCLIVariableUpdate.run(executablePath: helper.path,
                variables: ["lease": expiry], stream: stream)
        }
        XCTAssertEqual(try String(contentsOf: calls, encoding: .utf8), "--help\n--set-variables-from-stdin\n")
        let first = try XCTUnwrap(Int32(String(contentsOf: pidFile, encoding: .utf8)))
        XCTAssertEqual(kill(first, 0), 0)
        let original = try String(contentsOf: helper, encoding: .utf8)
        try (original + "\n# upgraded\n").write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        try KarabinerCLIVariableUpdate.run(executablePath: helper.path, variables: ["lease": 1006], stream: stream)
        XCTAssertEqual(kill(first, 0), -1)
        let second = try XCTUnwrap(Int32(String(contentsOf: pidFile, encoding: .utf8)))
        XCTAssertNotEqual(first, second)
        stream.close()
        XCTAssertEqual(kill(second, 0), -1)
        XCTAssertEqual(try String(contentsOf: calls, encoding: .utf8),
                       String(repeating: "--help\n--set-variables-from-stdin\n", count: 2))
    }

    func testStreamRejectsOldIdenticalRevokeOrStalledChildWithoutRetry() throws {
        for response in ["printf '%s\\n' \"$payload\"", "exec /bin/sleep 30", "exit 0"] {
            let stream = KarabinerVariableStream()
            let helper = try makeAcknowledgementHelper("""
            printf '%s\\n' "$payload"
            IFS= read -r newer
            \(response)
            """)
            func write() throws {
                try KarabinerCLIVariableUpdate.run(executablePath: helper.path, variables: ["lease": 0],
                                                   stream: stream, timeout: 0.5)
            }
            try write()
            let pidFile = temporaryDirectory.appendingPathComponent("ack-child.pid")
            let pid = try XCTUnwrap(Int32(String(contentsOf: pidFile, encoding: .utf8)))
            XCTAssertThrowsError(try write())
            XCTAssertEqual(kill(pid, 0), -1)
            let calls = helper.appendingPathExtension("calls")
            XCTAssertEqual(try String(contentsOf: calls, encoding: .utf8), "--help\n--set-variables-from-stdin\n")
            try write()
            XCTAssertEqual(try String(contentsOf: calls, encoding: .utf8),
                           "--help\n--set-variables-from-stdin\n--set-variables-from-stdin\n")
            stream.close()
        }
    }

    func testBrokenInputPipeCannotKillHostAndPartialReplyWorks() throws {
        let stream = KarabinerVariableStream()
        let helper = try makeAcknowledgementHelper("""
        exec 0<&-
        printf '%s' "$payload"
        /bin/sleep 0.02
        printf '\\n'
        exec /bin/sleep 30
        """)
        try KarabinerCLIVariableUpdate.run(executablePath: helper.path, variables: ["lease": 1], stream: stream)
        XCTAssertThrowsError(try KarabinerCLIVariableUpdate.run(
            executablePath: helper.path, variables: ["lease": 2], stream: stream))
        let pidFile = temporaryDirectory.appendingPathComponent("ack-child.pid")
        let pid = try XCTUnwrap(Int32(String(contentsOf: pidFile, encoding: .utf8)))
        XCTAssertEqual(kill(pid, 0), -1)
    }

    func testSessionEdgesClearAppMediaAndTabHoldsButHeartbeatsPreserveThem() throws {
        let activated = expectation(description: "fresh input after unlock")
        let renewed = expectation(description: "periodic renewal")
        let locked = expectation(description: "lock")
        let variable = "agentic_mouse_session_unlocked_expires_at"
        let lock = NSLock()
        var writes = [[String: Int64]]()
        let callbacks = [activated, renewed, locked]
        let lease = KarabinerCLIModeLease(leaseDuration: 3, variableName: variable, executablePath: { "/usr/bin/true" }) { _, values in
            let index = lock.withLock { writes.append(values); return writes.count - 1 }
            if index < callbacks.count { callbacks[index].fulfill() }
        }
        try lease.activate()
        wait(for: [activated], timeout: 3)
        try lease.renew()
        wait(for: [renewed], timeout: 3)
        lease.deactivate()
        wait(for: [locked], timeout: 3)
        let snapshots = lock.withLock { writes }
        guard snapshots.count == 3 else { return XCTFail("Expected exactly three writes") }
        for (index, values) in snapshots.enumerated() {
            let expiry = try XCTUnwrap(values[variable])
            XCTAssertEqual(expiry > 0, index != 2)
            var expected = [variable: expiry]
            if index != 1 {
                for source in ["corsair", "razer"] {
                    expected["agentic_mouse_\(source)_side_11_switch_app_pending"] = 0
                    expected["agentic_mouse_\(source)_wheel_play_pause_pending"] = 0
                    expected["agentic_mouse_\(source)_codex_close_tab_pending"] = 0
                }
            }
            XCTAssertEqual(values, expected)
        }
    }

    func testLockDuringAcknowledgedChildCannotReplayTheOldPositiveLease() throws {
        let helper = try makeAcknowledgementHelper("printf '%s\\n' \"$payload\"\nexec /bin/sleep 30\n")
        let started = expectation(description: "positive write started")
        let cleared = expectation(description: "zero written after cancellation")
        // The CLI can acknowledge before the test thread queues its renewals.
        // Hold only the first write callback open through deactivation so the
        // five renewals really are pending at lock. — GPT-6.3 Astra
        let locked = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var writes: [Int64] = []
        let lease = KarabinerCLIModeLease(leaseDuration: 3, executablePath: { helper.path }, updateVariables: { path, values in
            let expiry = try XCTUnwrap(values[KarabinerCLIModeLease.defaultVariableName])
            lock.withLock { writes.append(expiry) }
            if expiry > 0 { started.fulfill() }
            try KarabinerCLIVariableUpdate.run(executablePath: path, variables: values, timeout: 0.2,
                                               supportsAcknowledgedInput: true)
            if expiry > 0 {
                XCTAssertEqual(locked.wait(timeout: .now() + 3), .success)
            } else {
                cleared.fulfill()
            }
        })
        lease.onFailure = { error in XCTFail("A cancelled generation cannot report a new failure: \(error)") }
        try lease.activate()
        wait(for: [started], timeout: 1)
        for _ in 0..<5 { try lease.renew() }
        lease.deactivate()
        locked.signal()
        wait(for: [cleared], timeout: 2)
        let recorded = lock.withLock { writes }
        XCTAssertEqual(recorded.count, 2)
        XCTAssertGreaterThan(recorded[0], 0)
        XCTAssertEqual(recorded[1], 0, "Only zero may follow lock; queued positive writes are obsolete")
    }

    private func makeAcknowledgementHelper(_ reply: String) throws -> URL {
        let helper = temporaryDirectory.appendingPathComponent("ack-cli-\(UUID().uuidString)")
        let script = """
        #!/bin/sh
        printf '%s\\n' "$1" >> '\(helper.appendingPathExtension("calls").path)'
        if [ "$1" = '--help' ]; then printf '%s\\n' '--set-variables-from-stdin'; exit 0; fi
        if [ "$1" != '--set-variables-from-stdin' ] || [ "$2" != '--verbose' ]; then exit 91; fi
        printf '%s' "$$" > '\(temporaryDirectory.appendingPathComponent("ack-child.pid").path)'
        IFS= read -r payload
        \(reply)
        """
        try script.write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        return helper
    }

    func testLeaseDiscardsQueuedRenewalsAndCalculatesFreshExpiry() throws {
        let firstStarted = expectation(description: "first write started")
        let latestWritten = expectation(description: "latest write completed")
        let releaseFirst = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var writes: [Int64] = []
        let lease = KarabinerCLIModeLease(
            leaseDuration: 3, executablePath: { "/usr/bin/true" },
            updateVariables: { _, variables in
                let expiry = try XCTUnwrap(variables[KarabinerCLIModeLease.defaultVariableName])
                let index = lock.withLock { () -> Int in
                    writes.append(expiry)
                    return writes.count
                }
                if index == 1 {
                    firstStarted.fulfill()
                    _ = releaseFirst.wait(timeout: .now() + 3)
                } else {
                    latestWritten.fulfill()
                }
            }
        )
        try lease.activate()
        wait(for: [firstStarted], timeout: 1)
        for _ in 0..<100 { try lease.renew() }
        let releasedAt = Int64((Date().timeIntervalSince1970 * 1_000).rounded())
        releaseFirst.signal()
        wait(for: [latestWritten], timeout: 1)
        let snapshot = lock.withLock { writes }
        XCTAssertEqual(snapshot.count, 2, "Only the in-flight and latest write may run")
        XCTAssertGreaterThanOrEqual(snapshot.last ?? 0, releasedAt + 3_000)
    }

    func testDeactivateDropsQueuedUnlockWritesAndWritesZero() throws {
        let firstStarted = expectation(description: "first write started")
        let cleared = expectation(description: "lease cleared")
        let releaseFirst = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var writes: [Int64] = []
        let lease = KarabinerCLIModeLease(
            leaseDuration: 3, executablePath: { "/usr/bin/true" },
            updateVariables: { _, variables in
                let expiry = try XCTUnwrap(variables[KarabinerCLIModeLease.defaultVariableName])
                let index = lock.withLock { () -> Int in writes.append(expiry); return writes.count }
                if index == 1 {
                    firstStarted.fulfill()
                    _ = releaseFirst.wait(timeout: .now() + 3)
                } else {
                    XCTAssertEqual(expiry, 0)
                    cleared.fulfill()
                }
            }
        )
        try lease.activate()
        wait(for: [firstStarted], timeout: 1)
        for _ in 0..<100 { try lease.renew() }
        lease.deactivate()
        try lease.renew()
        releaseFirst.signal()
        wait(for: [cleared], timeout: 1)
        XCTAssertEqual(lock.withLock { writes.count }, 2)
    }

    func testReceiverDeliversDatagramAndRemovesOnlyItsOwnSocket() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("receiver.sock").path
        let payload = Data("{\"action\":\"enter\"}".utf8)
        let delivered = expectation(description: "user command delivered")
        let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)

        try receiver.start { data, _ in
            XCTAssertEqual(data, payload)
            delivered.fulfill()
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: socketPath))
        XCTAssertTrue(receiver.isHealthy)

        try send(payload + Data([0x0A]), to: socketPath)
        wait(for: [delivered], timeout: 1)

        receiver.stop()
        XCTAssertFalse(FileManager.default.fileExists(atPath: socketPath))
        XCTAssertFalse(FileManager.default.fileExists(atPath: socketPath + ".agentic-mouse.lock"))
    }

    func testIngressTimesSurviveAMainThreadStall() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("timing.sock").path
        let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)
        let delivered = expectation(description: "both queued phases delivered")
        delivered.expectedFulfillmentCount = 2
        var inputTimes: [TimeInterval] = []
        try receiver.start { _, inputTime in
            inputTimes.append(inputTime)
            XCTAssertGreaterThan(ProcessInfo.processInfo.systemUptime - inputTime, 0.35)
            delivered.fulfill()
        }
        defer { receiver.stop() }
        try send(Data("press".utf8), to: socketPath)
        usleep(40_000)
        try send(Data("release".utf8), to: socketPath)
        usleep(450_000) // Deliberately block test-thread delivery after the real receiver has captured both phases.
        wait(for: [delivered], timeout: 2)
        XCTAssertEqual(inputTimes.count, 2)
        if inputTimes.count == 2 {
            XCTAssertLessThan(inputTimes[1] - inputTimes[0], 0.2)
            XCTAssertGreaterThanOrEqual(inputTimes[1], inputTimes[0])
        }
    }

    @MainActor
    func testQueuedLongYouTubeHoldNeverBecomesARewind() throws {
        for source in MouseSource.allCases {
            let receiver = KarabinerUserCommandReceiver(
                socketPath: temporaryDirectory.appendingPathComponent("hold-\(source).sock").path
            )
            let monitor = ScrollWheelChordMonitor(
                inputAllowed: { true },
                log: Log(category: "youtube-hold-queue-test", sink: RecordingLogSink())
            )
            let hold = YouTubeScrubHoldController(
                scheduler: ManualTickScheduler(), inputAllowed: { true },
                beginSpeed: { _ in true }, endSpeed: { _ in }
            )
            monitor.onControlChange = { source, _, inputTime in
                hold.press(source: source, volumeModifierActive: false, inputTime: inputTime)
            }
            var rewinds = 0
            monitor.onRelease = { release, inputTime in
                if hold.release(source: release.source, inputTime: inputTime) { rewinds += 1 }
            }
            var inputTimes: [TimeInterval] = []
            let delivered = expectation(description: "queued YouTube phases")
            delivered.expectedFulfillmentCount = 2
            try receiver.start { data, inputTime in
                inputTimes.append(inputTime)
                monitor.handle(WheelChordCommand(
                    control: .youtubeScrub, source: source,
                    phase: data == Data("press".utf8) ? .press : .release
                ), inputTime: inputTime)
                delivered.fulfill()
            }
            defer { receiver.stop() }
            let path = temporaryDirectory.appendingPathComponent("hold-\(source).sock").path
            try send(Data("press".utf8), to: path)
            usleep(450_000)
            try send(Data("release".utf8), to: path)
            usleep(100_000) // Let the receiver capture release while main remains busy.
            wait(for: [delivered], timeout: 2)
            XCTAssertEqual(inputTimes.count, 2)
            if inputTimes.count == 2 {
                XCTAssertGreaterThan(inputTimes[1] - inputTimes[0], 0.35)
            }
            XCTAssertEqual(rewinds, 0, "A queued long hold must never dispatch the five-second rewind")
        }
    }

    func testReceiverDetectsAReplacedSocketAndNeverUnlinksTheReplacement() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("replaced.sock").path
        let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)
        try receiver.start { _, _ in }
        XCTAssertTrue(receiver.isHealthy)

        unlink(socketPath)
        let replacementFD = try bindDatagramSocket(at: socketPath)
        defer {
            close(replacementFD)
            unlink(socketPath)
        }

        XCTAssertFalse(receiver.isHealthy)
        receiver.stop()
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: socketPath),
            "stopping a stale receiver must not remove another process's replacement socket"
        )
    }

    func testReceiverNeverUnlinksForeignSocket() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("foreign.sock").path
        let foreignFD = try bindDatagramSocket(at: socketPath)
        defer {
            close(foreignFD)
            unlink(socketPath)
        }

        do {
            let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)
            XCTAssertThrowsError(try receiver.start { _, _ in }) { error in
                guard case KarabinerModeBridgeError.socketPathOccupied(let occupiedPath) = error else {
                    return XCTFail("unexpected error: \(error)")
                }
                XCTAssertEqual(occupiedPath, socketPath)
            }
        }

        XCTAssertTrue(FileManager.default.fileExists(atPath: socketPath))
        XCTAssertFalse(FileManager.default.fileExists(atPath: socketPath + ".agentic-mouse.lock"))
    }

    func testReceiverReclaimsOnlyTheExactCrashRecordedSocket() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("crash.sock").path
        let crashedFD = try bindDatagramSocket(at: socketPath)
        guard let identity = KarabinerUserCommandReceiver.socketIdentity(at: socketPath) else {
            return XCTFail("expected the bound socket identity")
        }
        try writeMarker(identity, socketPath: socketPath)
        close(crashedFD)

        let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)
        try receiver.start { _, _ in }
        XCTAssertTrue(receiver.isHealthy)
        XCTAssertNotEqual(
            KarabinerUserCommandReceiver.socketIdentity(at: socketPath),
            identity,
            "recovery must bind a new socket after reclaiming the exact crash artifact"
        )
        receiver.stop()
    }

    func testReceiverReclaimsRebootOrphanAfterDeviceNumberChanges() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("reboot.sock").path
        let crashedFD = try bindDatagramSocket(at: socketPath)
        guard let identity = KarabinerUserCommandReceiver.socketIdentity(at: socketPath) else {
            return XCTFail("expected the bound socket identity")
        }
        try writeMarker(.init(
            device: identity.device &+ 1,
            inode: identity.inode,
            user: identity.user,
            type: identity.type
        ), socketPath: socketPath)
        close(crashedFD)

        let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)
        try receiver.start { _, _ in }
        XCTAssertTrue(receiver.isHealthy)
        XCTAssertNotEqual(KarabinerUserCommandReceiver.socketIdentity(at: socketPath), identity)
        receiver.stop()
    }

    func testReceiverPreservesLiveSocketDespiteDeviceNumberMismatch() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("live.sock").path
        let liveFD = try bindDatagramSocket(at: socketPath)
        defer {
            close(liveFD)
            unlink(socketPath)
            unlink(socketPath + ".agentic-mouse.lock")
        }
        guard let identity = KarabinerUserCommandReceiver.socketIdentity(at: socketPath) else {
            return XCTFail("expected the bound socket identity")
        }
        try writeMarker(.init(
            device: identity.device &+ 1,
            inode: identity.inode,
            user: identity.user,
            type: identity.type
        ), socketPath: socketPath)

        let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)
        XCTAssertThrowsError(try receiver.start { _, _ in })
        XCTAssertEqual(KarabinerUserCommandReceiver.socketIdentity(at: socketPath), identity)
    }

    func testReceiverRefusesSocketThatDoesNotMatchTheCrashMarker() throws {
        let socketPath = temporaryDirectory.appendingPathComponent("mismatch.sock").path
        let foreignFD = try bindDatagramSocket(at: socketPath)
        defer {
            close(foreignFD)
            unlink(socketPath)
            unlink(socketPath + ".agentic-mouse.lock")
        }
        guard let identity = KarabinerUserCommandReceiver.socketIdentity(at: socketPath) else {
            return XCTFail("expected the foreign socket identity")
        }
        let staleIdentity = KarabinerUserCommandReceiver.SocketIdentity(
            device: identity.device,
            inode: identity.inode &+ 1,
            user: identity.user,
            type: identity.type
        )
        try writeMarker(staleIdentity, socketPath: socketPath)

        let receiver = KarabinerUserCommandReceiver(socketPath: socketPath)
        XCTAssertThrowsError(try receiver.start { _, _ in })
        XCTAssertEqual(KarabinerUserCommandReceiver.socketIdentity(at: socketPath), identity)
    }

    private func send(_ data: Data, to path: String) throws {
        let fd = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard fd >= 0 else { throw POSIXError(.EIO) }
        defer { close(fd) }

        var address = try socketAddress(path: path)
        let sent = data.withUnsafeBytes { bytes in
            withUnsafePointer(to: &address) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                    sendto(
                        fd,
                        bytes.baseAddress,
                        bytes.count,
                        0,
                        sockaddrPointer,
                        socklen_t(MemoryLayout<sockaddr_un>.size)
                    )
                }
            }
        }
        guard sent == data.count else { throw POSIXError(.EIO) }
    }

    private func writeMarker(
        _ identity: KarabinerUserCommandReceiver.SocketIdentity,
        socketPath: String
    ) throws {
        let value = "\(identity.device) \(identity.inode) \(identity.user) \(identity.type)\n"
        try value.write(
            toFile: socketPath + ".agentic-mouse.lock",
            atomically: false,
            encoding: .utf8
        )
    }

    private func bindDatagramSocket(at path: String) throws -> Int32 {
        let fd = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard fd >= 0 else { throw POSIXError(.EIO) }
        var address = try socketAddress(path: path)
        let result = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                Darwin.bind(fd, sockaddrPointer, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard result == 0 else {
            close(fd)
            throw POSIXError(.EIO)
        }
        return fd
    }

    private func socketAddress(path: String) throws -> sockaddr_un {
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let capacity = MemoryLayout.size(ofValue: address.sun_path)
        guard path.utf8CString.count <= capacity else { throw POSIXError(.ENAMETOOLONG) }
        path.withCString { source in
            withUnsafeMutablePointer(to: &address.sun_path) { pointer in
                pointer.withMemoryRebound(to: CChar.self, capacity: capacity) { destination in
                    strncpy(destination, source, capacity - 1)
                    destination[capacity - 1] = 0
                }
            }
        }
        return address
    }
}
