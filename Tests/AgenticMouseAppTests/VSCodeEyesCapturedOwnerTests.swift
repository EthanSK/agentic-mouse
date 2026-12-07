// Verifies captured non-Git cleanup using only private receipt/child fixtures.
import Darwin
import Foundation
import ScimitarKit
import XCTest
@testable import AgenticMouseApp

final class VSCodeEyesCapturedOwnerTests: XCTestCase {
    func testOptionalLegacyBeginCapturesAvailableStrictCleanupWithoutRequiringIt() {
        let proof = VSCodeEyesHostProof(code: .init(pid: 111, startTime: "original", path: "Code"),
            hosts: [.init(pid: 222, startTime: "original", path: "Plugin")],
            capabilities: VSCodeNavigationCommand.immediateEyesCapabilities)
        let owners = VSCodeEyesHostProof.captureOwners(startsInEyes: false, applicationPID: 111, available: proof)
        XCTAssertNil(owners.input, "Legacy admission still does not require modern BEGIN proof")
        XCTAssertEqual(owners.cleanup, proof, "Available strict cleanup ownership is independent of BEGIN variant")
        let missing = VSCodeEyesHostProof.captureOwners(startsInEyes: false, applicationPID: 111, available: nil)
        XCTAssertNil(missing.input); XCTAssertNil(missing.cleanup)
        let replacement = VSCodeEyesHostProof.captureOwners(startsInEyes: false, applicationPID: 333, available: proof)
        XCTAssertNil(replacement.input); XCTAssertNil(replacement.cleanup)
    }

    private func withOwner(_ body: (URL, URL, Process, VSCodeEyesHostProof) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("eyes-captured-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                               attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: directory) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sleep")
        process.arguments = ["30"]
        process.environment = ChildProcessEnvironment.minimal
        try process.run()
        defer { if process.isRunning { process.terminate() }; process.waitUntilExit() }
        let code = try XCTUnwrap(VSCodeEyesHostProof.NativeProcess.read(getpid()))
        let host = try XCTUnwrap(VSCodeEyesHostProof.NativeProcess.read(process.processIdentifier))
        let file = directory.appendingPathComponent("\(host.pid)-\(UUID()).json")
        try Data("fixture activation and capabilities".utf8).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        let snapshot = try XCTUnwrap(VSCodeEyesHostReceipts.snapshot(directory))
        let proof = VSCodeEyesHostProof(
            code: .init(pid: code.pid, startTime: "fixture", path: code.path),
            hosts: [.init(pid: host.pid, startTime: "fixture", path: host.path)],
            capabilities: [VSCodeNavigationCommand.immediateEyesCancelCapability],
            receiptSnapshot: snapshot, nativeProcesses: [code, host], codeChildren: [host.pid])
        try body(directory, file, process, proof)
    }

    func testSameOriginalProcessAndActivationCanOnlyRequalifyTheCapturedProof() throws {
        try withOwner { directory, _, child, proof in
            XCTAssertTrue(proof.canCancelCapturedHold(in: directory))
            var calls = 0
            let run: (URL, [String]) throws -> String = { executable, arguments in
                calls += 1
                XCTAssertEqual(executable.path, "/bin/ps")
                XCTAssertEqual(arguments, ["-axo", "pid=,ppid="])
                return "\(getpid()) 1\n\(child.processIdentifier) \(getpid())"
            }
            XCTAssertEqual(VSCodeEyesHostReceipts.unchangedProof(proof,
                target: .init(pid: getpid(), appURL: URL(fileURLWithPath: "/fixture.app")),
                directory: directory, run: run), proof)
            XCTAssertEqual(calls, 1, "An unchanged receipt event does not run Code --status")
            XCTAssertNil(VSCodeEyesHostReceipts.unchangedProof(proof,
                target: .init(pid: getpid(), appURL: URL(fileURLWithPath: "/fixture.app")),
                directory: directory, run: { _, _ in "\(getpid()) 1\n\(child.processIdentifier) \(getpid())\n99 \(getpid())" }),
                "A new unqualified child cannot inherit the unchanged-receipt shortcut")
        }
    }

    func testReceiptBytesIdentityCapabilitiesAndKernelLifetimeRemainHardBoundaries() throws {
        try withOwner { directory, file, _, proof in
            var unsupported = proof
            unsupported.capabilities = []
            XCTAssertFalse(unsupported.canCancelCapturedHold(in: directory))
            var replaced = proof
            let host = try XCTUnwrap(proof.nativeProcesses.last)
            replaced.nativeProcesses[1] = .init(pid: host.pid, parent: host.parent,
                seconds: host.seconds, microseconds: host.microseconds + 1, path: host.path)
            XCTAssertFalse(replaced.canCancelCapturedHold(in: directory))
            try Data("different activation or capability".utf8).write(to: file)
            XCTAssertFalse(proof.canCancelCapturedHold(in: directory), "Same live PIDs cannot qualify a replaced activation")
        }
        try withOwner { directory, file, child, proof in
            let bytes = try Data(contentsOf: file)
            try bytes.write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            XCTAssertFalse(proof.canCancelCapturedHold(in: directory), "Atomic identity change remains hard invalidation, even with identical bytes")
            child.terminate(); child.waitUntilExit()
            XCTAssertFalse(proof.hasCurrentNativeProcesses)
        }
    }

    func testSnapshotRejectsUnsafeDirectoryAndTracksTheCompleteRelevantSet() throws {
        try withOwner { directory, _, _, proof in
            let other = directory.appendingPathComponent("another.json")
            try Data("another activation".utf8).write(to: other)
            XCTAssertFalse(proof.canCancelCapturedHold(in: directory))
            try FileManager.default.removeItem(at: other)
            XCTAssertTrue(proof.canCancelCapturedHold(in: directory))
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
            XCTAssertNil(VSCodeEyesHostReceipts.snapshot(directory))
            XCTAssertFalse(proof.canCancelCapturedHold(in: directory))
        }
    }
}
