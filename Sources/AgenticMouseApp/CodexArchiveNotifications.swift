import AppKit
import CodexNativeControls
import Foundation
import ScimitarKit
import UserNotifications
import os
import SQLite3

/// Model Bar owns confirmed pin and unpin banners for all inputs. Mouse still
/// sends the shortcut and independently watches for archives. Reuse Model
/// Bar’s visible names, silent sender and deep links. — GPT-6.3 Astra
@MainActor
final class CodexArchiveNotificationController: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private let inputAllowed: () -> Bool
    private let logger = Logger(subsystem: "com.ethansk.AgenticMouse", category: "codex-archive-notifications")
    private var source = CodexArchiveMonitor()
    private var timer: Timer?
    private var pollTask: Task<Void, Never>?
    private var generation = 0
    private var wasEnabled = false
    private var requestedAuthorization = false

    init(inputAllowed: @escaping () -> Bool) {
        self.inputAllowed = inputAllowed
        super.init()
    }

    func start() {
        stop()
        center.delegate = self
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
        timer?.tolerance = 0.1
        poll()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        reset()
    }

    func reset() {
        generation += 1
        pollTask?.cancel()
        pollTask = nil
        source = CodexArchiveMonitor()
        wasEnabled = false
    }

    private func poll() {
        guard inputAllowed() else {
            if wasEnabled { reset() }
            return
        }
        wasEnabled = true
        if CodexChatSender.executable() == nil && !requestedAuthorization {
            requestedAuthorization = true
            center.requestAuthorization(options: [.alert]) { [weak self] allowed, error in
                Task { @MainActor in
                    guard let self else { return }
                    self.logger.info("Notification permission granted: \(allowed); error: \(error != nil)")
                }
            }
        }
        guard pollTask == nil else { return }
        let expectedGeneration = generation
        let source = source
        pollTask = Task { [weak self] in
            let notices = await source.poll()
            guard let self, expectedGeneration == self.generation else { return }
            self.pollTask = nil
            guard self.inputAllowed(), !notices.isEmpty else { return }
            if let executable = CodexChatSender.executable() {
                for notice in notices {
                    do {
                        try CodexChatSender.send(notice, using: executable, environment: ChildProcessEnvironment.minimal)
                        self.logger.info("Codex-branded archive notification sender started")
                    } catch {
                        self.logger.error("Shared archive notification sender could not launch")
                    }
                }
                // Once attempted, never send the same event through a second
                // identity. That can duplicate an already-visible banner.
                return
            }
            // Read current settings so allowing notifications in System Settings
            // takes effect without restarting the mouse helper.
            let settings = await self.center.notificationSettings()
            guard expectedGeneration == self.generation, self.inputAllowed(),
                  settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            for notice in notices {
                let request = UNNotificationRequest(
                    identifier: "codex-archive-\(UUID().uuidString)", content: notice.content, trigger: nil
                )
                self.center.add(request) { [logger = self.logger] error in
                    if let error {
                        logger.error("Archive notification submission failed: \(error.localizedDescription, privacy: .public)")
                    } else {
                        logger.info("Archive notification submitted")
                    }
                }
            }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
           let value = response.notification.request.content.userInfo["codexTaskURL"] as? String,
           let url = URL(string: value), url.scheme == "codex", url.host == "threads",
           url.query == nil, url.fragment == nil,
           UUID(uuidString: String(url.path.dropFirst())) != nil {
            Task { @MainActor in NSWorkspace.shared.open(url) }
        }
        completionHandler()
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }
}

/// Keep the archive database read off the main input thread. Resetting
/// this actor drops the old account/session baseline and pending work.
actor CodexArchiveMonitor {
    private var archives: CodexArchiveNotificationSource

    init(codexDirectory: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")) {
        archives = CodexArchiveNotificationSource(codexDirectory: codexDirectory)
    }

    func poll() -> [CodexChatNotice] { archives.poll() }
}

/// Observe only known live tasks becoming archived. Startup, imported history,
/// deleted rows and unarchiving are silent; restoring never happens here.
struct CodexArchiveNotificationTracker {
    private var previous: [String: Bool]?

    mutating func changes(_ current: [String: Bool]) -> [String] {
        defer { previous = current }
        guard let previous else { return [] }
        return current.keys.filter { current[$0] == true && previous[$0] == false }.sorted()
    }
}

struct CodexArchiveNotificationSource {
    private let codexDirectory: URL
    private var tracker = CodexArchiveNotificationTracker()
    private var databaseInode: UInt64?

    init(codexDirectory: URL) { self.codexDirectory = codexDirectory }

    mutating func poll() -> [CodexChatNotice] {
        let path = codexDirectory.appendingPathComponent("state_5.sqlite").path
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
              let inode = attributes[.systemFileNumber] as? UInt64,
              let snapshot = Self.read(path) else { return [] }
        // Replacing/restoring the database establishes a new silent baseline.
        if databaseInode != inode { tracker = CodexArchiveNotificationTracker() }
        databaseInode = inode
        let names = CodexThreadNameReader(codexDirectory: codexDirectory)
        return tracker.changes(snapshot).compactMap { id in
            guard let name = names.name(for: id) else { return nil }
            return CodexChatNotice(threadID: id, action: .archived, chatName: name)
        }
    }

    /// Open read-only on each poll to see committed WAL changes. Do not use the
    /// main file mtime as a change detector: it stays unchanged until checkpoint.
    /// Any open/prepare/step/type failure is unknown, never an empty snapshot.
    private static func read(_ path: String) -> [String: Bool]? {
        var database: OpaquePointer?
        let status = sqlite3_open_v2(path, &database, SQLITE_OPEN_READONLY, nil)
        defer { if let database { sqlite3_close(database) } }
        guard status == SQLITE_OK, let database else { return nil }
        sqlite3_busy_timeout(database, 100)
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(database, "SELECT id, archived FROM threads", -1, &statement, nil) == SQLITE_OK else { return nil }
        var snapshot: [String: Bool] = [:]
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_DONE: return snapshot
            case SQLITE_ROW:
                guard sqlite3_column_type(statement, 0) == SQLITE_TEXT,
                      sqlite3_column_type(statement, 1) == SQLITE_INTEGER,
                      let rawID = sqlite3_column_text(statement, 0) else { return nil }
                let id = String(cString: rawID)
                let archived = sqlite3_column_int(statement, 1)
                guard !id.isEmpty, snapshot[id] == nil, archived == 0 || archived == 1 else { return nil }
                snapshot[id] = archived == 1
            default: return nil
            }
        }
    }
}
