import AppKit
@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class SessionSecurityControllerTests: XCTestCase {
    func testScreenWakeRestoresOnlyAStillActiveSession() {
        let center = NotificationCenter()
        let observer = WorkspaceSessionActivityObserver(center: center)
        var activeCount = 0
        var resignedCount = 0
        var availableCount = 0
        observer.onSessionBecameActive = { activeCount += 1 }
        observer.onSessionResignedActive = { resignedCount += 1 }
        observer.onSessionMayBeAvailable = { availableCount += 1 }
        observer.start()

        center.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
        XCTAssertEqual(resignedCount, 1)
        center.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
        XCTAssertEqual(activeCount, 0)
        XCTAssertEqual(availableCount, 1)

        center.post(name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        center.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
        XCTAssertEqual(activeCount, 0, "screen wake must not unlock a resigned session")
        XCTAssertEqual(availableCount, 1)

        center.post(name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        XCTAssertEqual(activeCount, 1)
        observer.stop()
    }

    func testLaunchStartsClosedAndInactiveLaunchCannotBeConfirmedOpen() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            proof: proof
        )
        var lockdowns = 0
        controller.onLockdown = { lockdowns += 1 }

        controller.start()
        XCTAssertEqual(controller.state, .awaitingLaunchConfirmation)
        XCTAssertFalse(controller.isUnlocked)
        XCTAssertEqual(lease.deactivateCount, 1)

        observer.resign()
        controller.confirmActiveSessionAfterLaunch()

        XCTAssertEqual(controller.state, .locked)
        XCTAssertFalse(controller.isUnlocked)
        XCTAssertFalse(scheduler.isRunning)
        XCTAssertEqual(lockdowns, 1)
        XCTAssertEqual(lease.activateCount, 0)
        proof.emit()
        XCTAssertEqual(lease.activateCount, 0, "input proof after session resign must stay inert")
    }

    func testActiveSessionRenewsAndLockClearsImmediately() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            proof: proof
        )
        var unlocks = 0
        var lockdowns = 0
        controller.onUnlock = { unlocks += 1 }
        controller.onLockdown = { lockdowns += 1 }

        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        XCTAssertEqual(controller.state, .awaitingLaunchConfirmation)
        XCTAssertEqual(lease.activateCount, 0)
        proof.emit()
        XCTAssertTrue(controller.isUnlocked)
        XCTAssertEqual(lease.activateCount, 1)
        XCTAssertEqual(scheduler.interval, 1)
        XCTAssertEqual(unlocks, 1)

        scheduler.fire(times: 3)
        XCTAssertEqual(lease.renewCount, 3)

        observer.resign()
        XCTAssertFalse(controller.isUnlocked)
        XCTAssertFalse(scheduler.isRunning)
        XCTAssertEqual(lockdowns, 1)
        XCTAssertEqual(lease.deactivateCount, 2)

        observer.becomeActive()
        XCTAssertTrue(controller.isUnlocked)
        XCTAssertEqual(unlocks, 2)
        XCTAssertEqual(lease.activateCount, 2)
    }

    func testDisplayWakeRemainsLockedUntilUnlockedInputProofArrives() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            proof: proof
        )

        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()
        XCTAssertTrue(controller.isUnlocked)

        observer.resign()
        observer.mayBeAvailable()
        XCTAssertFalse(controller.isUnlocked)
        XCTAssertTrue(proof.isStarted)
        XCTAssertEqual(lease.activateCount, 1)

        proof.emit()
        XCTAssertTrue(controller.isUnlocked)
        XCTAssertEqual(lease.activateCount, 2)
    }

    func testStandaloneProcessMayReportItselfButNotAnEnclosingBundle() {
        let tool = URL(fileURLWithPath: "/tmp/example-helper", isDirectory: false)
        let app = URL(fileURLWithPath: "/Applications/Example.app", isDirectory: true)
        XCTAssertTrue(WorkspaceSessionActivityObserver.isStandalone(executable: tool, bundleURL: tool, policy: .regular))
        let sameFile = URL(fileURLWithPath: "/tmp/./example-helper", isDirectory: false)
        XCTAssertTrue(WorkspaceSessionActivityObserver.isStandalone(executable: tool, bundleURL: sameFile, policy: .regular))
        XCTAssertTrue(WorkspaceSessionActivityObserver.isStandalone(executable: tool, bundleURL: sameFile, policy: .accessory))
        XCTAssertFalse(WorkspaceSessionActivityObserver.isStandalone(executable: tool, bundleURL: sameFile, policy: .prohibited))
        XCTAssertTrue(WorkspaceSessionActivityObserver.isStandalone(executable: tool, bundleURL: nil, policy: .regular))
        XCTAssertFalse(WorkspaceSessionActivityObserver.isStandalone(executable: tool, bundleURL: app, policy: .regular))
        XCTAssertFalse(WorkspaceSessionActivityObserver.isStandalone(executable: app, bundleURL: app, policy: .regular))
        XCTAssertFalse(WorkspaceSessionActivityObserver.isStandalone(executable: nil, bundleURL: nil, policy: .regular))
    }

    func testBareForegroundToolNeitherTearsDownNorOpensTheMouseLease() {
        let center = NotificationCenter()
        let observer = WorkspaceSessionActivityObserver(center: center)
        var locks = 0
        var unlocks = 0
        var proofs = 0
        observer.onSessionResignedActive = { locks += 1 }
        observer.onSessionBecameActive = { unlocks += 1 }
        observer.onSessionMayBeAvailable = { proofs += 1 }
        observer.start()
        defer { observer.stop() }

        observer.handleActivatedBundleIdentifier(nil, activeBareTool: true)
        XCTAssertEqual(locks, 0)
        XCTAssertTrue(GlobalInputLaunchSessionUnlockProof.blocksSession(nil))
        XCTAssertTrue(GlobalInputLaunchSessionUnlockProof.blocksSession(""))
        center.post(name: NSWorkspace.didActivateApplicationNotification, object: nil)
        XCTAssertEqual(locks, 1, "An activation with no process must clear permission")
        for bundle in [nil, "", "com.apple.loginwindow", "com.apple.ScreenSaver.Engine", "com.apple.ScreenSaver"] {
            observer.handleActivatedBundleIdentifier(bundle)
            observer.handleActivatedBundleIdentifier(nil, activeBareTool: true)
        }
        XCTAssertEqual(locks, 6)
        XCTAssertEqual(proofs, 0)
        XCTAssertEqual(unlocks, 0)
        observer.handleActivatedBundleIdentifier("com.apple.finder")
        XCTAssertEqual(proofs, 1)
        XCTAssertEqual(unlocks, 0)
    }

    func testLoginWindowActivationLocksImmediatelyAndRequiresProofAfterLeaving() {
        let center = NotificationCenter()
        let observer = WorkspaceSessionActivityObserver(center: center)
        var resignedCount = 0
        var availableCount = 0
        observer.onSessionResignedActive = { resignedCount += 1 }
        observer.onSessionMayBeAvailable = { availableCount += 1 }
        observer.start()

        observer.handleActivatedBundleIdentifier("com.apple.loginwindow")
        XCTAssertEqual(resignedCount, 1)
        XCTAssertEqual(availableCount, 0)

        observer.handleActivatedBundleIdentifier("com.apple.dt.Xcode")
        XCTAssertEqual(availableCount, 1)
        observer.stop()
    }

    func testLeaseFailureFailsClosedAndDoesNotResumeItself() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            proof: proof
        )
        var lockdowns = 0
        controller.onLockdown = { lockdowns += 1 }

        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()
        lease.renewError = TestError.failed
        scheduler.fire()

        XCTAssertEqual(controller.state, .locked)
        XCTAssertTrue(controller.leaseFailed)
        XCTAssertFalse(scheduler.isRunning)
        XCTAssertEqual(lockdowns, 1)
        XCTAssertEqual(lease.deactivateCount, 2)
    }

    func testTimedOutKarabinerCLIFailsClosedThenRecovers() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(observer: observer, lease: lease, scheduler: scheduler, proof: proof)
        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()
        lease.renewError = KarabinerModeBridgeError.commandLineTimedOut
        scheduler.fire()
        XCTAssertEqual(controller.state, .locked)
        XCTAssertEqual(scheduler.interval, 1)
        lease.renewError = nil
        scheduler.fire()
        XCTAssertEqual(controller.state, .unlocked)
    }

    func testAcknowledgedTeardownPreservesBothHeldWheelDirectionsButRealFailureAndLockClearThem() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let helper = directory.appendingPathComponent("ack-cli")
        let missingACK = directory.appendingPathComponent("missing-ack")
        let stalledExit = directory.appendingPathComponent("stalled-exit")
        let script = """
        #!/bin/sh
        IFS= read -r payload
        if [ -e '\(missingACK.path)' ]; then exit 0; fi
        printf '%s\\n' "$payload"
        if [ -e '\(stalledExit.path)' ]; then exec /bin/sleep 30; fi
        """
        try script.write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        for source in MouseSource.allCases {
            for direction: Int64 in [-1, 1] {
                let observer = RecordingSessionObserver()
                let scheduler = ManualTickScheduler()
                let proof = RecordingLaunchSessionUnlockProof()
                let completions = NSLock()
                let initialWrite = expectation(description: "initial positive lease acknowledged")
                var nextPositiveCompletion: XCTestExpectation?
                var nextClearCompletion: XCTestExpectation?
                let lease = KarabinerCLIModeLease(leaseDuration: 3, executablePath: { helper.path }, updateVariables: { path, values in
                    let positive = values[KarabinerCLIModeLease.defaultVariableName, default: 0] > 0
                    let completion = completions.withLock { positive ? nextPositiveCompletion : nextClearCompletion }
                    try KarabinerCLIVariableUpdate.run(executablePath: path, variables: values,
                                                       supportsAcknowledgedInput: true)
                    completion?.fulfill()
                })
                let controller = makeController(observer: observer, lease: lease, scheduler: scheduler, proof: proof)
                let failedWrite = expectation(description: "queued missing ACK reaches real controller")
                lease.onFailure = { [weak controller] error in
                    controller?.handleLeaseFailure(error)
                    failedWrite.fulfill()
                }
                let wheel = WheelChordStateMachine()
                controller.onUnlock = { initialWrite.fulfill() }
                controller.onLockdown = { wheel.clearAll() }
                controller.start()
                controller.confirmActiveSessionAfterLaunch()
                proof.emit()
                wait(for: [initialWrite], timeout: 5)
                wheel.setActive(.vsCodeStageRange, for: source)

                let renewed = expectation(description: "ACK plus stalled child teardown completed")
                completions.withLock { nextPositiveCompletion = renewed }
                try Data().write(to: stalledExit)
                scheduler.fire()
                wait(for: [renewed], timeout: 5)
                try FileManager.default.removeItem(at: stalledExit)
                XCTAssertTrue(controller.isUnlocked)
                guard case .consume = wheel.route(verticalDelta: direction, isContinuous: false,
                                                   stagePreviewSource: source) else {
                    return XCTFail("Acknowledged write must preserve \(source)'s held wheel")
                }
                XCTAssertNotNil(wheel.release(.vsCodeStageRange, for: source))
                XCTAssertNil(wheel.release(.vsCodeStageRange, for: source), "Release is owned once")

                wheel.setActive(.vsCodeStageRange, for: source)
                completions.withLock { nextPositiveCompletion = nil }
                try Data().write(to: missingACK)
                scheduler.fire()
                wait(for: [failedWrite], timeout: 5)
                XCTAssertFalse(controller.isUnlocked)
                XCTAssertNil(wheel.activeControl(for: source))
                try FileManager.default.removeItem(at: missingACK)
                let recovered = expectation(description: "fresh recovery write completed")
                controller.onUnlock = { recovered.fulfill() }
                scheduler.fire()
                wait(for: [recovered], timeout: 5)
                XCTAssertTrue(controller.isUnlocked)
                XCTAssertNil(wheel.activeControl(for: source), "Recovery cannot resurrect a hold")
                wheel.setActive(.vsCodeStageRange, for: source)
                observer.resign()
                XCTAssertFalse(controller.isUnlocked)
                XCTAssertNil(wheel.activeControl(for: source))
                let unlocked = expectation(description: "fresh unlock write completed")
                controller.onUnlock = { unlocked.fulfill() }
                observer.becomeActive()
                wait(for: [unlocked], timeout: 5)
                XCTAssertNil(wheel.activeControl(for: source), "Unlock restores only the idle baseline")
                let cleared = expectation(description: "owned final zero write completed")
                completions.withLock { nextClearCompletion = cleared }
                controller.stop()
                wait(for: [cleared], timeout: 5)
            }
        }
    }

    func testQueuedActivationCannotUnlockOrResetBackoffBeforeConfirmedWrite() {
        let observer = RecordingSessionObserver()
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let permit = DispatchSemaphore(value: 0)
        let writes = (0..<3).map { expectation(description: "positive write \($0)") }
        let retired = expectation(description: "retired activation and subsequent zero write drained")
        var attempt = 0 // Only accessed on the lease's serial writer.
        let lease = KarabinerCLIModeLease(leaseDuration: 3, executablePath: { "/usr/bin/true" },
                                          updateVariables: { _, variables in
            guard variables.values.contains(where: { $0 > 0 }) else {
                if attempt == writes.count {
                    DispatchQueue.main.async { retired.fulfill() }
                }
                return
            }
            let n = attempt
            attempt += 1
            guard n < writes.count else { return XCTFail("Unexpected extra positive write") }
            writes[n].fulfill()
            guard permit.wait(timeout: .now() + 5) == .success else { throw TestError.failed }
            if n < 2 { throw KarabinerModeBridgeError.commandLineTimedOut }
        })
        let controller = makeController(observer: observer, lease: lease, scheduler: scheduler, proof: proof)
        let failures = (0..<2).map { expectation(description: "recovery scheduled after failure \($0)") }
        var failureCount = 0
        lease.onFailure = { error in
            controller.handleLeaseFailure(error)
            failures[failureCount].fulfill()
            failureCount += 1
        }
        var unlocks = 0
        controller.onUnlock = { unlocks += 1 }
        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()
        for n in 0..<2 {
            wait(for: [writes[n]], timeout: 3)
            XCTAssertFalse(controller.isUnlocked, "Queued work is not an acknowledged session lease")
            XCTAssertEqual(unlocks, 0)
            XCTAssertFalse(scheduler.isRunning, "A pending activation owns no repeating heartbeat")
            permit.signal()
            wait(for: [failures[n]], timeout: 3)
            XCTAssertEqual(scheduler.interval, [1.0, 2.0][n])
            scheduler.fire()
        }
        wait(for: [writes[2]], timeout: 3)
        observer.resign()
        permit.signal()
        wait(for: [retired], timeout: 3)
        // The callback for the retired activation must never admit this session.
        XCTAssertFalse(controller.isUnlocked)
        XCTAssertFalse(scheduler.isRunning)
        XCTAssertEqual(unlocks, 0)
    }

    func testExpiredConfirmedActivationRemainsClosed() {
        let observer = RecordingSessionObserver(), scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let lease = KarabinerCLIModeLease(leaseDuration: 1, executablePath: { "/usr/bin/true" },
                                          updateVariables: { _, values in
            // Simulate a completion delivered after the absolute written expiry.
            guard let expiry = values.values.first, expiry > 0 else { return }
            Thread.sleep(until: Date(timeIntervalSince1970: Double(expiry) / 1000 + 0.05))
        })
        let controller = makeController(observer: observer, lease: lease, scheduler: scheduler, proof: proof)
        let expired = expectation(description: "expired activation refused once")
        controller.onUnlock = { XCTFail("An expired positive write cannot unlock mouse commands") }
        lease.onFailure = { error in
            controller.handleLeaseFailure(error)
            expired.fulfill()
        }
        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()
        wait(for: [expired], timeout: 4)
        XCTAssertFalse(controller.isUnlocked)
        XCTAssertEqual(scheduler.interval, 1)
        controller.stop()
    }

    func testUnavailableKarabinerCLIRecoversWithoutAReopen() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        lease.activateError = KarabinerModeBridgeError.commandLineUnavailable
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            proof: proof
        )
        var unlocks = 0
        controller.onUnlock = { unlocks += 1 }

        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()

        XCTAssertEqual(controller.state, .locked)
        XCTAssertEqual(scheduler.interval, 1)
        XCTAssertEqual(unlocks, 0)

        lease.activateError = nil
        scheduler.fire()

        XCTAssertEqual(controller.state, .unlocked)
        XCTAssertEqual(scheduler.interval, 1, "successful recovery returns to the heartbeat")
        XCTAssertEqual(unlocks, 1)
        XCTAssertEqual(lease.activateCount, 2)
    }

    func testRecoverableFailuresBackOffWhileRemainingLocked() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        lease.activateError = KarabinerModeBridgeError.commandLineUnavailable
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            proof: proof
        )

        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()
        XCTAssertEqual(scheduler.interval, 1)

        scheduler.fire()
        XCTAssertEqual(controller.state, .locked)
        XCTAssertEqual(scheduler.interval, 2)

        scheduler.fire()
        XCTAssertEqual(controller.state, .locked)
        XCTAssertEqual(scheduler.interval, 5)
    }

    func testStopAlwaysClearsTheLease() {
        let observer = RecordingSessionObserver()
        let lease = RecordingSessionLease()
        let scheduler = ManualTickScheduler()
        let proof = RecordingLaunchSessionUnlockProof()
        let controller = makeController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            proof: proof
        )

        controller.start()
        controller.confirmActiveSessionAfterLaunch()
        proof.emit()
        controller.stop()

        XCTAssertEqual(controller.state, .locked)
        XCTAssertFalse(controller.isUnlocked)
        XCTAssertEqual(observer.stopCount, 1)
        XCTAssertEqual(lease.deactivateCount, 2)
    }

    private func makeController(
        observer: RecordingSessionObserver,
        lease: SessionSecurityLease,
        scheduler: ManualTickScheduler,
        proof: RecordingLaunchSessionUnlockProof
    ) -> SessionSecurityController {
        SessionSecurityController(
            observer: observer,
            lease: lease,
            scheduler: scheduler,
            launchUnlockProof: proof,
            log: Log(category: "session-security-test", sink: RecordingLogSink())
        )
    }
}

@MainActor
private final class RecordingLaunchSessionUnlockProof: LaunchSessionUnlockProofObserving {
    var onUnlockedInput: (() -> Void)?
    var canStart = true
    private(set) var isStarted = false
    private(set) var stopCount = 0

    func start() -> Bool {
        isStarted = canStart
        return canStart
    }

    func stop() {
        if isStarted { stopCount += 1 }
        isStarted = false
    }

    func emit() {
        guard isStarted else { return }
        onUnlockedInput?()
    }
}

@MainActor
private final class RecordingSessionObserver: SessionActivityObserving {
    var onSessionBecameActive: (() -> Void)?
    var onSessionResignedActive: (() -> Void)?
    var onSessionMayBeAvailable: (() -> Void)?
    private(set) var stopCount = 0

    func start() {}
    func stop() { stopCount += 1 }
    func becomeActive() { onSessionBecameActive?() }
    func resign() { onSessionResignedActive?() }
    func mayBeAvailable() { onSessionMayBeAvailable?() }
}

private final class RecordingSessionLease: SessionSecurityLease {
    private(set) var activateCount = 0
    private(set) var renewCount = 0
    private(set) var deactivateCount = 0
    var activateError: Error?
    var renewError: Error?

    func activate() throws {
        activateCount += 1
        if let activateError { throw activateError }
    }

    @MainActor
    func activate(whenWritten: @escaping @MainActor () -> Void) throws {
        try activate()
        whenWritten()
    }

    func renew() throws {
        renewCount += 1
        if let renewError { throw renewError }
    }

    func deactivate() { deactivateCount += 1 }
}

private enum TestError: Error {
    case failed
}
