import XCTest
import ScimitarKit
@testable import ScimitarUI

/// The window must explain real runtime failures without calling a disconnected
/// second mouse a failure or reporting a locked session as ready.
final class AgenticMouseControlStateTests: XCTestCase {
    private func working() -> AgenticMouseControlSnapshot {
        var snapshot = AgenticMouseControlSnapshot()
        snapshot.setup.connection = .ready
        snapshot.setup.selectedProfile = "Default"
        snapshot.setup.rulesCurrent = true
        snapshot.sessionReady = true
        snapshot.accessibilityGranted = true
        snapshot.commandsReady = true
        snapshot.wheelReady = true
        snapshot.recovery = "enabled"
        snapshot.corsairConnected = true
        snapshot.corsairButtonTransportReady = true
        return snapshot
    }

    func testOneConnectedMouseIsWorking() {
        var snapshot = working()
        XCTAssertEqual(snapshot.health, .working)
        XCTAssertEqual(snapshot.summary, "Corsair connected")
        snapshot.corsairConnected = false
        snapshot.razerConnected = true
        XCTAssertEqual(snapshot.health, .working)
        XCTAssertEqual(snapshot.summary, "Razer connected")
        snapshot.razerConnected = false
        XCTAssertEqual(snapshot.health, .attention)
    }

    func testOptionalStayRecoveryDoesNotMakeWorkingMouseControlsUnavailable() {
        var snapshot = working()
        for state in ["Needs permission", "Open Stay", "Ready"] {
            snapshot.stayRecovery = state
            snapshot.hasStayRecoveryPermission = state == "Ready"
            XCTAssertEqual(snapshot.health, .working)
            XCTAssertNil(snapshot.issue)
        }
    }

    func testSessionGateAndPermissionTakePriority() {
        var snapshot = working()
        snapshot.accessibilityGranted = false
        snapshot.commandsReady = false
        XCTAssertEqual(snapshot.issue, "Accessibility is off")
        XCTAssertEqual(snapshot.health, .unavailable)
        snapshot.sessionReady = false
        XCTAssertEqual(snapshot.health, .paused)
    }

    func testSocketAndWheelFailuresCannotLookHealthy() {
        var snapshot = working()
        snapshot.commandsReady = false
        XCTAssertEqual(snapshot.issue, "Mouse commands unavailable")
        snapshot.commandsReady = true
        snapshot.wheelReady = false
        XCTAssertEqual(snapshot.issue, "Wheel actions unavailable")
        XCTAssertEqual(snapshot.health, .unavailable)
    }

    func testDisablingLaunchAtLoginDoesNotReportBrokenMouseControls() {
        var snapshot = working()
        snapshot.hasLaunchAtLogin = false
        snapshot.recovery = "off"
        XCTAssertFalse(snapshot.needsRecoveryAttention)
        XCTAssertEqual(snapshot.health, .working)
        XCTAssertNil(snapshot.issue)
    }

    func testRecoveryNeedsAttentionWithoutClaimingMouseIsDead() {
        var snapshot = working()
        snapshot.recovery = "requires approval"
        XCTAssertEqual(snapshot.health, .attention)
        XCTAssertTrue(snapshot.issue?.contains("requires approval") == true)
    }

    func testDisconnectedDriverOutranksHealthySocketAndSession() {
        var snapshot = working()
        snapshot.setup.connection = .driverDisconnected
        XCTAssertEqual(snapshot.health, .unavailable)
        XCTAssertEqual(snapshot.issue, "Karabiner driver is disconnected")
        snapshot.sessionReady = false
        XCTAssertEqual(snapshot.issue, "Karabiner driver is disconnected")
    }

    func testLeaseFailureIsNotReportedAsMovePointer() {
        var snapshot = working()
        snapshot.sessionReady = false
        snapshot.sessionLeaseFailed = true
        XCTAssertEqual(snapshot.health, .unavailable)
        XCTAssertEqual(snapshot.issue, "Karabiner command connection failed; retrying")
    }

    func testCorsairLightingDoesNotProveButtonTransport() {
        var snapshot = working()
        snapshot.icue = "Connected"
        snapshot.corsairButtonTransportReady = false
        snapshot.razerConnected = true
        XCTAssertEqual(snapshot.health, .attention)
        XCTAssertEqual(snapshot.issue, "Corsair buttons need iCUE Virtual Device")
    }

    @MainActor func testButtonCheckRequiresFreshSameSourceCommandAndShownHUD() {
        let state = AgenticMouseControlState()
        state.beginButtonTest(source: .razer, at: 50)
        state.recordButtonTest(source: .corsair, inputTime: 51, hudShown: true)
        state.recordButtonTest(source: .razer, inputTime: 49, hudShown: true)
        state.recordButtonTest(source: .razer, inputTime: 51, hudShown: false)
        XCTAssertNil(state.setupTestPassed)
        XCTAssertEqual(state.setupTestSource, .razer)
        state.recordButtonTest(source: .razer, inputTime: 52, hudShown: true)
        XCTAssertEqual(state.setupTestPassed, .razer)
        XCTAssertNil(state.setupTestSource)
    }
}
