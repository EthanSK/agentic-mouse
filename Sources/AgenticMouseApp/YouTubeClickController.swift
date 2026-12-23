import Foundation
import AppKit
import ScimitarKit

/// Ethan's ordinary clicks rewind on release without waiting. An unused long
/// press makes a quick same-mouse follow-up eligible for volume on scrolling.
/// Every unused hold keeps ordinary 2× and can arm its own follow-up. — GPT-6.1 Sol
@MainActor
final class YouTubeClickController {
    enum Action: String { case rewind, togglePlayback }
    static let notification = Notification.Name("com.ethansk.agenticmouse.youtube.click")
    typealias Notifier = @MainActor (Action) -> Bool
    private struct Press {
        let started: TimeInterval
        var canArmLongPress: Bool
        var usedWheelClick = false
    }
    private var presses: [MouseSource: Press] = [:]
    private var longReleases: [MouseSource: TimeInterval] = [:]
    private let inputAllowed: (MouseSource) -> Bool
    private let volumeFollowupInterval: () -> TimeInterval
    private let notify: Notifier
    var onAction: ((MouseSource, Action, Bool) -> Void)?

    init(inputAllowed: @escaping (MouseSource) -> Bool = { _ in true },
         volumeFollowupInterval: @escaping () -> TimeInterval = { NSEvent.doubleClickInterval },
         notify: @escaping Notifier = YouTubeClickController.post) {
        self.inputAllowed = inputAllowed
        self.volumeFollowupInterval = volumeFollowupInterval
        self.notify = notify
    }

    /// Nil means duplicate/refused input, so it cannot disarm an existing volume hold. — GPT-6.1 Sol
    @discardableResult
    func press(source: MouseSource, time: TimeInterval, canArmLongPress: Bool = true) -> Bool? {
        guard inputAllowed(source), time.isFinite, presses[source] == nil else { return nil }
        let previous = longReleases.removeValue(forKey: source)
        // Ethan: the release-to-next-press gap should be like double-click speed.
        // Only classify on this press: ordinary rewind never waits for a timer. — GPT-6.1 Sol
        let interval = volumeFollowupInterval()
        let followsLongPress = source.isPhysicalAdapter && canArmLongPress
            && interval.isFinite && interval > 0
            && (previous.map { time >= $0 && time - $0 <= interval } ?? false)
        presses[source] = Press(started: time,
            canArmLongPress: source.isPhysicalAdapter && canArmLongPress)
        return followsLongPress
    }

    @discardableResult
    func wheelClick(source: MouseSource, time: TimeInterval, speed: YouTubeScrubHoldController) -> Bool {
        guard inputAllowed(source), source.isPhysicalAdapter, var press = presses[source] else { return false }
        let action = speed.wheelClick(source: source, inputTime: time)
        guard action != .ignore else { return false }
        press.usedWheelClick = true
        press.canArmLongPress = false
        presses[source] = press
        longReleases[source] = nil
        return action == .lock || emit(.togglePlayback, source: source)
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
        // A short follow-up is still an ordinary rewind; Ethan removed forward.
        // A wheel-free long follow-up is still an ordinary hold. — GPT-6.1 Sol
        _ = emit(.rewind, source: source)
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

    /// The wand has a card for this, so it needs no held button. It sends the
    /// same request to the same YouTube tab as the mouse wheel click, and never
    /// touches the 2× hold. — Claude Opus 5.6
    @discardableResult
    func togglePlayback(source: MouseSource) -> Bool { emit(.togglePlayback, source: source) }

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
