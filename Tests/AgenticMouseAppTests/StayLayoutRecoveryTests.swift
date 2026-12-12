import AppKit
import SQLite3
import XCTest
@testable import AgenticMouseApp

final class StayLayoutRecoveryTests: XCTestCase {
    // Anonymized version of the HDMI incident: two known external displays,
    // one Apple built-in with an equivalent model, and a transient alien EDID. — GPT-6.1 Sol
    private func profile() -> StayLayoutProfile {
        .init(row: 1, name: "Fixture layout", displays: [
            .init(row: 1, vendor: 0x1234, model: 10, serial: 100, bounds: .init(x: 0, y: 0, width: 1600, height: 900)),
            .init(row: 2, vendor: 0x610, model: 1001, serial: 0, bounds: .init(x: -1440, y: 0, width: 1440, height: 900), productName: "Built-in Retina Display"),
            .init(row: 3, vendor: 0x5678, model: 20, serial: 200, bounds: .init(x: 1600, y: -400, width: 1200, height: 900))
        ])
    }
    private func live(_ profile: StayLayoutProfile, alias: Bool = false, drift: Bool = false) -> [StayLiveDisplay] {
        profile.displays.map { saved in
            .init(id: UInt32(saved.row), vendor: saved.vendor, model: alias && saved.row == 2 ? 1003 : saved.model,
                  serial: saved.serial, bounds: saved.row == 3 && drift ? saved.bounds.offsetBy(dx: 0, dy: 80) : saved.bounds,
                  isBuiltIn: saved.row == 2, isMirrored: false)
        }
    }

    func testKnownBuiltInIdentityAndGeometryDriftUseUniqueKnownExternalContext() {
        let saved = profile()
        XCTAssertEqual(StayRecoveryPlan.make(profile: saved, live: live(saved)), .unchanged)
        for alias in [false, true] { for drift in [false, true] where alias || drift {
            guard case .activate(let pairs) = StayRecoveryPlan.make(profile: saved, live: live(saved, alias: alias, drift: drift))
            else { return XCTFail("Known identity/geometry should qualify") }
            XCTAssertEqual(pairs.count, 3)
            XCTAssertEqual(Set(pairs.map { $0.saved.row }), [1, 2, 3])
        } }
    }

    func testUnknownHDMIIdentityWrongResolutionMirrorAndAmbiguousPanelsRefuseRecovery() {
        let saved = profile(), original = live(profile(), alias: true)
        func replace(_ value: StayLiveDisplay, vendor: UInt32? = nil, model: UInt32? = nil,
                     bounds: CGRect? = nil, mirror: Bool = false) -> StayLiveDisplay {
            .init(id: value.id, vendor: vendor ?? value.vendor, model: model ?? value.model,
                  serial: value.serial, bounds: bounds ?? value.bounds, isBuiltIn: value.isBuiltIn, isMirrored: mirror)
        }
        for bad in [replace(original[0], vendor: 0x9999, model: 1),
                    replace(original[0], bounds: .init(x: 0, y: 0, width: 1920, height: 1080)),
                    replace(original[0], mirror: true)] {
            XCTAssertEqual(StayRecoveryPlan.make(profile: saved, live: [bad] + original.dropFirst()), .unavailable)
        }
        XCTAssertEqual(StayRecoveryPlan.make(profile: saved, live: Array(original.dropLast())), .unavailable)
        let duplicate = StayLayoutProfile(row: 1, name: saved.name, displays: [saved.displays[0], saved.displays[0]])
        XCTAssertEqual(StayRecoveryPlan.make(profile: duplicate, live: [original[0], original[0]]), .unavailable)
        var appleExternal = saved.displays[1]
        appleExternal.productName = "Unidentified external Apple panel"
        let unknownApple = StayLayoutProfile(row: 1, name: saved.name,
            displays: [saved.displays[0], appleExternal, saved.displays[2]])
        XCTAssertEqual(StayRecoveryPlan.make(profile: unknownApple, live: original), .unavailable)
    }

    private final class Fixture: @unchecked Sendable {
        let lock = NSRecursiveLock()
        var profile: StayLayoutProfile
        var live: [StayLiveDisplay]
        var owner = StayLayoutRecoveryController.Owner(pid: 101, parent: 1, seconds: 1, microseconds: 2, path: "/fixture/Stay")
        var permitted = true, allowed = true, activationSucceeds = true, restoreSucceeds = true
        var throwsAfterDispatch = false, changesOwner = false, changesProfile = false, cancels = false
        var revokesPermission = false, changesMode = false, updatesBuiltInModel = false
        var calls: [String] = []
        var running = true
        var launchSucceeds = true
        var cancelOnLaunch = false
        init(profile: StayLayoutProfile, live: [StayLiveDisplay]) { self.profile = profile; self.live = live }
        func read<T>(_ body: (Fixture) throws -> T) rethrows -> T { lock.lock(); defer { lock.unlock() }; return try body(self) }
        var operations: StayLayoutRecoveryController.Operations {
            .init(owner: { self.read { $0.running ? $0.owner : nil } }, openIfNeeded: {
                self.read {
                    $0.calls.append("open")
                    $0.running = $0.launchSucceeds
                    if $0.cancelOnLaunch { $0.allowed = false }
                    return $0.running ? $0.owner : nil
                }
            }, profile: { self.read { $0.profile } },
                  displays: { self.read { $0.live } }, permission: { _, _ in self.read { $0.permitted ? .ready : .permission } },
                  activate: { _, _ in try self.activate() }, restore: { _ in self.read { $0.calls.append("restore"); return $0.restoreSucceeds } })
        }
        func activate() throws -> Bool {
            try read { state in
                state.calls.append("activate")
                if state.throwsAfterDispatch { throw NSError(domain: "fixture-timeout", code: -1712) }
                if state.changesOwner { state.owner = .init(pid: 101, parent: 1, seconds: 2, microseconds: 2, path: "/fixture/Stay") }
                if state.changesProfile { state.profile = .init(row: 2, name: state.profile.name, displays: state.profile.displays) }
                if state.cancels { state.allowed = false }
                if state.revokesPermission { state.permitted = false }
                if state.activationSucceeds {
                    state.live = state.live.map { current in
                        let saved = state.profile.displays.first { UInt32($0.row) == current.id }!
                        return current.repositioned(to: saved.bounds)
                    }
                }
                if state.changesMode { state.live[0].refreshRate = 60 }
                if state.updatesBuiltInModel {
                    state.profile = .init(row: state.profile.row, name: state.profile.name,
                        displays: state.profile.displays.map { saved in
                            .init(row: saved.row, vendor: saved.vendor,
                                  model: saved.row == 2 ? 1003 : saved.model, serial: saved.serial,
                                  bounds: saved.bounds, productName: saved.productName)
                        })
                }
                return state.activationSucceeds
            }
        }
    }

    func testClosedStayOpensOnceAndRunningStayKeepsTheOrdinaryShortcut() async {
        let f = Fixture(profile: profile(), live: live(profile()))
        f.running = false
        let client = StayLayoutRecoveryController(operations: f.operations)
        let status = await client.authorization()
        XCTAssertEqual(status, .unavailable)
        XCTAssertTrue(f.calls.isEmpty)
        for _ in 0..<2 {
            let result = await client.recover { true }
            guard case .shortcutOnly = result else { return XCTFail("Expected one ordinary shortcut") }
            XCTAssertEqual(f.calls, ["open"])
        }
    }

    func testClosedStayNeverRestoresAfterLaunchFailureOrCancellation() async {
        for launchSucceeds in [false, true] {
            let f = Fixture(profile: profile(), live: live(profile(), drift: true))
            f.running = false
            f.launchSucceeds = launchSucceeds
            f.cancelOnLaunch = launchSucceeds
            let result = await StayLayoutRecoveryController(operations: f.operations).recover { f.read { $0.allowed } }
            guard case .notConfirmed = result else { return XCTFail("No late shortcut or restore") }
            XCTAssertEqual(f.calls, ["open"])
        }
    }

    func testClosedStayStillRunsOneNativeRecoveryOnDrift() async {
        let f = Fixture(profile: profile(), live: live(profile(), drift: true))
        f.running = false
        let result = await StayLayoutRecoveryController(operations: f.operations).recover { true }
        XCTAssertEqual(result, .requested)
        XCTAssertEqual(f.calls, ["open", "activate", "restore"])
    }

    func testRecoveryUsesSupportedActivationThenRestoreWithoutAnyStoreOrReplay() async {
        let f = Fixture(profile: profile(), live: live(profile(), alias: true, drift: true))
        let client = StayLayoutRecoveryController(operations: f.operations)
        let result = await client.recover { f.read { $0.allowed } }
        XCTAssertEqual(result, .requested)
        XCTAssertEqual(f.calls, ["activate", "restore"])
    }

    func testNativeBuiltInRebindingPreservesSavedLayoutAndDoesNotCreateASecondCopy() async {
        let f = Fixture(profile: profile(), live: live(profile(), alias: true))
        f.updatesBuiltInModel = true
        let result = await StayLayoutRecoveryController(operations: f.operations).recover { true }
        XCTAssertEqual(result, .requested)
        XCTAssertEqual(f.calls, ["activate", "restore"])
    }

    func testAlreadyMatchingAndPreDispatchPermissionRefusalRetainOnlyTheOriginalShortcut() async {
        for matching in [true, false] {
            let f = Fixture(profile: profile(), live: live(profile(), alias: !matching))
            f.permitted = false
            let result = await StayLayoutRecoveryController(operations: f.operations).recover { true }
            guard case .shortcutOnly = result else { return XCTFail("Only pre-dispatch shortcut fallback is allowed") }
            XCTAssertTrue(f.calls.isEmpty)
        }
    }

    func testFalseTimeoutChangedOwnerProfileOrSessionNeverFallBackOrSendASecondCommand() async {
        for boundary in 0..<8 {
            let f = Fixture(profile: profile(), live: live(profile(), alias: true, drift: true))
            switch boundary {
            case 0: f.activationSucceeds = false
            case 1: f.throwsAfterDispatch = true
            case 2: f.changesOwner = true
            case 3: f.changesProfile = true
            case 4: f.cancels = true
            case 5: f.allowed = false
            case 6: f.revokesPermission = true
            default: f.changesMode = true
            }
            let result = await StayLayoutRecoveryController(operations: f.operations).recover { f.read { $0.allowed } }
            guard case .notConfirmed = result else { return XCTFail("No uncertain operation may fall back") }
            XCTAssertEqual(f.calls, boundary == 5 ? [] : ["activate"])
        }
    }

    func testDefiniteRestoreRefusalIsNotFollowedByHotkeyOrReplay() async {
        let f = Fixture(profile: profile(), live: live(profile(), drift: true))
        f.restoreSucceeds = false
        let result = await StayLayoutRecoveryController(operations: f.operations).recover { true }
        XCTAssertEqual(result, .notConfirmed("Stay declined Restore Windows"))
        XCTAssertEqual(f.calls, ["activate", "restore"])
    }
}
