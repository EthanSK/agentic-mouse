import Foundation
import ScimitarKit

/// Posting asks the Bridge to act. Only a matching, explicit refusal can
/// explain why playback did not change. Older Bridges stay silent. Nothing
/// here can operate a player, change a hold, or retry an action.
@MainActor
final class YouTubePlaybackRequests {
    enum Action: String {
        case togglePlayback, seekForward, seekBackward, speedBegin
    }

    private struct Attempt {
        let source: MouseSource
        let action: Action
        let issuedAt: Int
        let started: TimeInterval
    }

    static let rejected = Notification.Name("com.ethansk.agenticmouse.youtube.rejected")
    private static let keys = Set(["protocolVersion", "requestId", "issuedAt", "action", "reason"])
    private static let lifetime: TimeInterval = 2
    private let clock: MonotonicClock
    private let center: DistributedNotificationCenter?
    private let post: (Notification.Name, [String: Any]) -> Void
    private var observer: NSObjectProtocol?
    private var pending: [String: Attempt] = [:]
    private var feedback = BlockedActionFeedback()
    var onDisconnected: ((MouseSource) -> Void)?

    init(clock: MonotonicClock = SystemMonotonicClock(),
         center: DistributedNotificationCenter? = nil,
         post: @escaping (Notification.Name, [String: Any]) -> Void = { name, fields in
             DistributedNotificationCenter.default().postNotificationName(
                 name, object: nil, userInfo: fields, deliverImmediately: true)
         }) {
        self.clock = clock
        self.center = center
        self.post = post
        observer = center?.addObserver(forName: Self.rejected, object: nil, queue: .main) { [weak self] note in
            MainActor.assumeIsolated { self?.receive(note) }
        }
    }

    deinit {
        if let observer { center?.removeObserver(observer) }
    }

    /// Track at most one request per input source. A fresh tap replaces
    /// any delayed answer to an earlier tap. No timer runs at rest.
    func request(_ action: Action, from source: MouseSource?, holdToken: String? = nil) -> Bool {
        let name: Notification.Name
        let id = holdToken ?? UUID().uuidString
        let issuedAt = Int(Date().timeIntervalSince1970 * 1_000)
        var fields: [String: Any] = ["issuedAt": issuedAt]
        switch action {
        case .speedBegin:
            guard holdToken != nil else { return false }
            name = ChromeYouTubeSpeedHoldController.beginNotification
            fields[ChromeYouTubeSpeedHoldController.tokenKey] = id
        case .togglePlayback:
            name = YouTubeClickController.notification
            fields["videoAction"] = action.rawValue
        case .seekForward:
            name = ModeUtilityActionExecutor.youtubeSeekForwardFiveSecondsNotification
        case .seekBackward:
            name = ModeUtilityActionExecutor.youtubeSeekBackwardFiveSecondsNotification
        }
        if action != .speedBegin { fields["requestId"] = id }
        if let source, onDisconnected != nil {
            let now = clock.now
            pending = pending.filter { $0.value.source != source && now - $0.value.started < Self.lifetime }
            pending[id] = Attempt(source: source, action: action, issuedAt: issuedAt, started: now)
        }
        post(name, fields)
        return true
    }

    func receive(_ note: Notification) {
        guard note.name == Self.rejected, note.object == nil,
              let info = note.userInfo, info.count == Self.keys.count,
              Set(info.keys.compactMap { $0 as? String }) == Self.keys,
              Self.integer(info["protocolVersion"]) == 1,
              info["reason"] as? String == "bridgeDisconnected",
              let id = info["requestId"] as? String, id.utf8.count == 36,
              UUID(uuidString: id)?.uuidString == id, let attempt = pending[id],
              Self.integer(info["issuedAt"]) == attempt.issuedAt,
              info["action"] as? String == attempt.action.rawValue else { return }
        pending[id] = nil
        let now = clock.now
        guard (0..<Self.lifetime).contains(now - attempt.started),
              feedback.admit("bridgeDisconnected", recording: false, now: now) else { return }
        onDisconnected?(attempt.source)
    }

    func cancelAll() {
        pending.removeAll()
        feedback = BlockedActionFeedback()
    }

    private static func integer(_ raw: Any?) -> Int? {
        guard let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
              !["f", "d"].contains(String(cString: n.objCType)) else { return nil }
        return Int(n.stringValue)
    }
}
