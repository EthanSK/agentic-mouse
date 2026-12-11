import ServiceManagement
@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class LaunchAtLoginControllerTests: XCTestCase {
    func testLeavesCurrentEnabledSupervisorAloneAndMigratesLegacyMainApp() {
        let supervisor = RecordingAppService(status: .enabled)
        let legacy = RecordingAppService(status: .enabled)
        let store = RecordingSupervisorStore(revision: "1.0.100-106-/Applications")

        let result = makeController(supervisor, legacy, store)
            .ensureRegistered(revision: store.registeredRevision!, log: makeLog())

        XCTAssertEqual(result, "enabled")
        XCTAssertEqual(supervisor.registerCount, 0)
        XCTAssertEqual(supervisor.unregisterCount, 0)
        XCTAssertEqual(legacy.unregisterCount, 1)
    }

    func testRegistersMissingSupervisorAndThenRemovesLegacyRoute() {
        let supervisor = RecordingAppService(status: .notRegistered)
        supervisor.statusAfterRegister = .enabled
        let legacy = RecordingAppService(status: .enabled)
        let store = RecordingSupervisorStore()

        let result = makeController(supervisor, legacy, store)
            .ensureRegistered(revision: "revision", log: makeLog())

        XCTAssertEqual(result, "enabled")
        XCTAssertEqual(supervisor.registerCount, 1)
        XCTAssertEqual(legacy.unregisterCount, 1)
        XCTAssertEqual(store.registeredRevision, "revision")
    }

    func testRefreshWaitsForOldHelperToBeReapedBeforeRegisteringNewRevision() async {
        let supervisor = RecordingAppService(status: .enabled)
        supervisor.statusAfterUnregister = .notRegistered
        supervisor.statusAfterRegister = .enabled
        let legacy = RecordingAppService(status: .notRegistered)
        let store = RecordingSupervisorStore(revision: "old")
        var statuses: [String] = []

        let controller = makeController(supervisor, legacy, store)
        let result = controller.ensureRegistered(
            revision: "new",
            log: makeLog(),
            onStatusChange: { statuses.append($0) }
        )

        XCTAssertEqual(result, "refreshing")
        XCTAssertEqual(supervisor.asyncUnregisterCount, 1)
        XCTAssertEqual(supervisor.registerCount, 0)

        supervisor.completeAsyncUnregister()
        for _ in 0..<10 where statuses.isEmpty { await Task.yield() }
        XCTAssertEqual(supervisor.registerCount, 1)
        XCTAssertEqual(store.registeredRevision, "new")
        XCTAssertEqual(statuses, ["enabled"])
    }

    func testApprovalStateDoesNotRemoveWorkingLegacyLoginRoute() {
        let supervisor = RecordingAppService(status: .requiresApproval)
        let legacy = RecordingAppService(status: .enabled)
        let result = makeController(supervisor, legacy, RecordingSupervisorStore())
            .ensureRegistered(revision: "revision", log: makeLog())

        XCTAssertEqual(result, "requires approval")
        XCTAssertEqual(supervisor.registerCount, 0)
        XCTAssertEqual(legacy.unregisterCount, 0)
    }

    func testQuitWaitsForHelperAndPreservesNextLoginUntilItTakesOverAgain() async {
        let supervisor = RecordingAppService(status: .enabled)
        let legacy = RecordingAppService(status: .notRegistered)
        let store = RecordingSupervisorStore(revision: "revision")
        let controller = makeController(supervisor, legacy, store)
        var result: Result<Void, Error>?

        controller.disarm(.quit, log: makeLog()) { result = $0 }

        XCTAssertNil(result)
        XCTAssertEqual(supervisor.asyncUnregisterCount, 1)
        XCTAssertEqual(legacy.unregisterCount, 0)

        supervisor.completeAsyncUnregister()
        await Task.yield()
        guard case .success? = result else {
            return XCTFail("Quit should stop recovery for this session")
        }
        XCTAssertEqual(legacy.status, .enabled)
        XCTAssertEqual(supervisor.status, .notRegistered)
        XCTAssertTrue(store.hasLaunchAtLogin)
        XCTAssertNil(store.registeredRevision)
        let relaunched = makeController(supervisor, legacy, store)
        XCTAssertEqual(relaunched.ensureRegistered(revision: "revision", log: makeLog()), "enabled")
        XCTAssertEqual(supervisor.status, .enabled)
        XCTAssertEqual(legacy.status, .notRegistered)
    }

    func testIntentionalQuitFailureKeepsRevisionAndReportsFailure() async {
        let supervisor = RecordingAppService(status: .enabled)
        supervisor.asyncUnregisterError = TestError.failed
        let store = RecordingSupervisorStore(revision: "revision")
        let controller = makeController(
            supervisor,
            RecordingAppService(status: .notRegistered),
            store
        )
        var result: Result<Void, Error>?

        controller.disarm(.quit, log: makeLog()) { result = $0 }
        supervisor.completeAsyncUnregister()
        await Task.yield()

        guard case .failure? = result else {
            return XCTFail("Quit must be cancelled when supervision cannot be disarmed")
        }
        XCTAssertEqual(store.registeredRevision, "revision")
    }

    func testFailedOptOutRestoresSupervisorAndRetainsSetting() async {
        let supervisor = RecordingAppService(status: .enabled)
        supervisor.statusAfterUnregister = .notRegistered
        supervisor.statusAfterRegister = .requiresApproval
        let legacy = RecordingAppService(status: .enabled)
        legacy.unregisterError = TestError.failed
        let store = RecordingSupervisorStore(revision: "revision")
        let controller = makeController(supervisor, legacy, store)
        var result: Result<Void, Error>?

        controller.disarm(.turnOff, log: makeLog()) { result = $0 }
        supervisor.completeAsyncUnregister()
        await Task.yield()

        guard case .failure? = result else {
            return XCTFail("Turning off must fail if the login route is still enabled")
        }
        XCTAssertEqual(supervisor.registerCount, 1)
        XCTAssertEqual(supervisor.status, .requiresApproval)
        XCTAssertTrue(store.hasLaunchAtLogin)
    }

    func testDefaultOnAndExplicitOptOutSurviveFreshStores() throws {
        let suite = "login-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsSupervisorRegistrationStore(defaults: defaults)
        XCTAssertTrue(store.hasLaunchAtLogin)
        store.hasLaunchAtLogin = false
        XCTAssertFalse(UserDefaultsSupervisorRegistrationStore(defaults: defaults).hasLaunchAtLogin)
    }

    func testOptOutDisablesBothRoutesAndManualStartRespectsItUntilTurnedOn() async {
        let helper = RecordingAppService(status: .enabled)
        let login = RecordingAppService(status: .enabled)
        let store = RecordingSupervisorStore(revision: "old")
        let controller = makeController(helper, login, store)
        var results: [String] = []
        controller.setLaunchAtLogin(false, revision: "old", log: makeLog()) { results.append($0) }
        XCTAssertTrue(controller.isChanging)
        XCTAssertTrue(store.hasLaunchAtLogin)
        helper.completeAsyncUnregister()
        for _ in 0..<20 where results.isEmpty { await Task.yield() }
        XCTAssertEqual(results, ["off"])
        XCTAssertFalse(store.hasLaunchAtLogin)
        XCTAssertEqual(login.status, .notRegistered)
        XCTAssertEqual(helper.status, .notRegistered)
        let next = makeController(helper, login, store)
        XCTAssertEqual(next.ensureRegistered(revision: "new", log: makeLog()), "off")
        XCTAssertEqual(helper.registerCount, 0)
        next.setLaunchAtLogin(true, revision: "new", log: makeLog()) { results.append($0) }
        XCTAssertEqual(results, ["off", "enabled"])
        XCTAssertTrue(store.hasLaunchAtLogin)
        XCTAssertEqual(helper.registerCount, 1)
    }

    func testQuitCannotBypassMacOSDenialOrLoseLoginOnFailedHandoff() {
        let helper = RecordingAppService(status: .requiresApproval)
        let login = RecordingAppService(status: .notRegistered)
        let controller = makeController(helper, login, RecordingSupervisorStore())
        controller.disarm(.quit, log: makeLog()) { result in
            if case .failure = result { XCTFail("Already disabled") }
        }
        XCTAssertEqual(login.registerCount, 0)
        XCTAssertEqual(helper.asyncUnregisterCount, 0)
        XCTAssertEqual(controller.currentStatus(previous: "enabled"), "requires approval")
        helper.status = .enabled
        login.registerError = TestError.failed
        var failed = false
        controller.disarm(.quit, log: makeLog()) { if case .failure = $0 { failed = true } }
        XCTAssertTrue(failed)
        XCTAssertEqual(helper.asyncUnregisterCount, 0)
        XCTAssertEqual(helper.status, .enabled)
        XCTAssertFalse(controller.isChanging)
    }

    func testLossOfNextLoginDuringDisarmCancelsQuitAndRestoresHelper() async {
        let helper = RecordingAppService(status: .enabled)
        let login = RecordingAppService(status: .notRegistered)
        let controller = makeController(helper, login, RecordingSupervisorStore())
        var failed = false
        controller.disarm(.quit, log: makeLog()) { if case .failure = $0 { failed = true } }
        XCTAssertEqual(login.status, .enabled)
        login.status = .notRegistered
        helper.completeAsyncUnregister()
        for _ in 0..<20 where controller.isChanging { await Task.yield() }
        XCTAssertTrue(failed)
        XCTAssertEqual(helper.status, .enabled)
    }

    func testDisarmDuringRevisionChangeCannotRaceWithReRegistration() async {
        let helper = RecordingAppService(status: .enabled)
        let login = RecordingAppService(status: .notRegistered)
        let store = RecordingSupervisorStore(revision: "old")
        let controller = makeController(helper, login, store)
        XCTAssertEqual(controller.ensureRegistered(revision: "new", log: makeLog()), "refreshing")
        var failed = false
        controller.disarm(.update, log: makeLog()) { if case .failure = $0 { failed = true } }
        XCTAssertTrue(failed)
        XCTAssertEqual(helper.asyncUnregisterCount, 1)
        helper.completeAsyncUnregister()
        for _ in 0..<20 where controller.isChanging { await Task.yield() }
        XCTAssertEqual(store.registeredRevision, "new")
        XCTAssertEqual(helper.status, .enabled)
    }

    private func makeController(
        _ supervisor: RecordingAppService,
        _ legacy: RecordingAppService,
        _ store: RecordingSupervisorStore
    ) -> LaunchAtLoginController {
        LaunchAtLoginController(
            supervisorService: supervisor,
            nextLoginService: legacy,
            store: store
        )
    }

    private func makeLog() -> Log {
        Log(category: "runtime-supervisor-test", sink: RecordingLogSink())
    }
}

private final class RecordingAppService: AppServiceControlling {
    var status: SMAppService.Status
    var statusAfterRegister: SMAppService.Status?
    var statusAfterUnregister: SMAppService.Status?
    var registerError: Error?
    var unregisterError: Error?
    var asyncUnregisterError: Error?
    private(set) var registerCount = 0
    private(set) var unregisterCount = 0
    private(set) var asyncUnregisterCount = 0
    private var asyncUnregisterCompletions: [@Sendable (Error?) -> Void] = []

    init(status: SMAppService.Status) {
        self.status = status
    }

    func register() throws {
        registerCount += 1
        if let registerError { throw registerError }
        status = statusAfterRegister ?? .enabled
    }

    func unregister() throws {
        unregisterCount += 1
        if let unregisterError { throw unregisterError }
        status = statusAfterUnregister ?? .notRegistered
    }

    func unregister(completionHandler: @escaping @Sendable (Error?) -> Void) {
        asyncUnregisterCount += 1
        asyncUnregisterCompletions.append(completionHandler)
    }

    func completeAsyncUnregister() {
        let error = asyncUnregisterError
        if error == nil { status = statusAfterUnregister ?? .notRegistered }
        asyncUnregisterCompletions.removeFirst()(error)
    }
}

private final class RecordingSupervisorStore: SupervisorRegistrationStoring {
    var hasLaunchAtLogin = true
    var registeredRevision: String?

    init(revision: String? = nil) {
        registeredRevision = revision
    }
}

private enum TestError: Error {
    case failed
}
