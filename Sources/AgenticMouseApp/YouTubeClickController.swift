import Foundation
import ScimitarKit

/// Plain releases rewind immediately; Ethan's same-mouse cell6 + wheel click toggles YouTube. — GPT-6.1 Sol
@MainActor
final class YouTubeClickController {
    enum Action: String { case rewind, togglePlayback }
    static let notification = Notification.Name("com.ethansk.agenticmouse.youtube.click")
    typealias Notifier = @MainActor (Action) -> Bool
    private struct Press {
        let started: TimeInterval
        var usedWheelClick = false
    }
    private var presses: [MouseSource: Press] = [:]
    private let inputAllowed: (MouseSource) -> Bool
    private let notify: Notifier
    var onAction: ((MouseSource, Action, Bool) -> Void)?

    init(inputAllowed: @escaping (MouseSource) -> Bool = { _ in true },
         notify: @escaping Notifier = YouTubeClickController.post) {
        self.inputAllowed = inputAllowed
        self.notify = notify
    }

    func press(source: MouseSource, time: TimeInterval) {
        guard inputAllowed(source), time.isFinite, presses[source] == nil else { return }
        presses[source] = Press(started: time)
    }

    @discardableResult
    func wheelClick(source: MouseSource) -> Bool {
        guard inputAllowed(source), source != .wand, var press = presses[source] else { return false }
        press.usedWheelClick = true
        presses[source] = press
        return emit(.togglePlayback, source: source)
    }

    func release(source: MouseSource, time: TimeInterval, isShortClick: Bool, didObserveWheelInput: Bool) {
        guard let press = presses.removeValue(forKey: source), !press.usedWheelClick,
              !didObserveWheelInput, isShortClick, time.isFinite, time >= press.started,
              time - press.started < YouTubeScrubHoldController.holdThreshold else { return }
        _ = emit(.rewind, source: source)
    }

    func cancel(source: MouseSource) { presses[source] = nil }
    func cancelAll() { presses.removeAll() }

    private func emit(_ action: Action, source: MouseSource) -> Bool {
        guard inputAllowed(source) else { return false }
        let sent = notify(action)
        onAction?(source, action, sent)
        return sent
    }

    private static func post(_ action: Action) -> Bool {
        let name = action == .rewind
            ? Notification.Name("com.ethansk.agenticmouse.youtube.seekBackwardFiveSeconds") : notification
        // Rewind stays on its original command. The toggle needs no timeline snapshot or compensating seek. — GPT-6.1 Sol
        let payload: [String: Any]? = action == .rewind ? nil : [
            "videoAction": action.rawValue, "requestId": UUID().uuidString,
            "issuedAt": Int(Date().timeIntervalSince1970 * 1_000)
        ]
        DistributedNotificationCenter.default().postNotificationName(name, object: nil,
            userInfo: payload, deliverImmediately: true)
        return true
    }
}
