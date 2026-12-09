import Foundation
import ScimitarKit

/// Ethan's ordinary clicks rewind immediately; long-then-short goes forward, and
/// holding that second press with the wheel owns volume. — GPT-6.1 Sol
@MainActor
final class YouTubeClickController {
    enum Action: String { case rewind, forward, togglePlayback }
    static let notification = Notification.Name("com.ethansk.agenticmouse.youtube.click")
    typealias Notifier = @MainActor (Action) -> Bool
    private struct Press {
        let started: TimeInterval
        let followsLongPress: Bool
        var canArmLongPress: Bool
        var usedWheelClick = false
    }
    private var presses: [MouseSource: Press] = [:]
    private var longReleases: [MouseSource: TimeInterval] = [:]
    private let interval: TimeInterval
    private let inputAllowed: (MouseSource) -> Bool
    private let notify: Notifier
    var onAction: ((MouseSource, Action, Bool) -> Void)?

    init(interval: TimeInterval = 0.3,
         inputAllowed: @escaping (MouseSource) -> Bool = { _ in true },
         notify: @escaping Notifier = YouTubeClickController.post) {
        self.interval = max(0, min(interval, 0.3))
        self.inputAllowed = inputAllowed
        self.notify = notify
    }

    /// Nil means duplicate/refused input, so it cannot disarm an existing volume hold. — GPT-6.1 Sol
    @discardableResult
    func press(source: MouseSource, time: TimeInterval, canArmLongPress: Bool = true) -> Bool? {
        guard inputAllowed(source), time.isFinite, presses[source] == nil else { return nil }
        let previous = longReleases.removeValue(forKey: source)
        let followsLongPress = source.isPhysicalAdapter && canArmLongPress
            && (previous.map { time >= $0 && time <= $0 + interval } ?? false)
        presses[source] = Press(started: time, followsLongPress: followsLongPress,
            canArmLongPress: source.isPhysicalAdapter && canArmLongPress && !followsLongPress)
        return followsLongPress
    }

    @discardableResult
    func wheelClick(source: MouseSource) -> Bool {
        guard inputAllowed(source), source.isPhysicalAdapter, var press = presses[source] else { return false }
        press.usedWheelClick = true
        press.canArmLongPress = false
        presses[source] = press
        longReleases[source] = nil
        return emit(.togglePlayback, source: source)
    }

    func release(source: MouseSource, time: TimeInterval, isShortClick: Bool, didObserveWheelInput: Bool) {
        guard let press = presses.removeValue(forKey: source) else { return }
        guard inputAllowed(source), !press.usedWheelClick, !didObserveWheelInput,
              time.isFinite, time >= press.started else {
            cancel(source: source)
            return
        }
        if time - press.started >= YouTubeScrubHoldController.holdThreshold {
            if press.canArmLongPress { longReleases[source] = time }
            return
        }
        guard isShortClick else { return }
        _ = emit(press.followsLongPress ? .forward : .rewind, source: source)
    }

    func cancel(source: MouseSource) {
        presses[source] = nil
        longReleases[source] = nil
    }

    /// Other held actions consume the first long press without undoing an accepted follow-up. — GPT-6.1 Sol
    func inhibitLongPressSequence(source: MouseSource) {
        longReleases[source] = nil
        if var press = presses[source] {
            press.canArmLongPress = false
            presses[source] = press
        }
    }

    func cancelAll() { presses.removeAll(); longReleases.removeAll() }

    private func emit(_ action: Action, source: MouseSource) -> Bool {
        guard inputAllowed(source) else { return false }
        let sent = notify(action)
        onAction?(source, action, sent)
        return sent
    }

    private static func post(_ action: Action) -> Bool {
        let name: Notification.Name
        let payload: [String: Any]?
        switch action {
        case .rewind:
            name = ModeUtilityActionExecutor.youtubeSeekBackwardFiveSecondsNotification
            payload = nil
        case .forward:
            name = ModeUtilityActionExecutor.youtubeSeekForwardFiveSecondsNotification
            payload = nil
        case .togglePlayback:
            name = notification
            payload = ["videoAction": action.rawValue, "requestId": UUID().uuidString,
                "issuedAt": Int(Date().timeIntervalSince1970 * 1_000)]
        }
        DistributedNotificationCenter.default().postNotificationName(name, object: nil,
            userInfo: payload, deliverImmediately: true)
        return true
    }
}
