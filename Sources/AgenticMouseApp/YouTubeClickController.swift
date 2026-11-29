import Foundation
import ScimitarKit

/// Ethan's quick double-click toggles YouTube; three or more clicks keep every five-second rewind. — GPT-6.1 Sol
@MainActor
final class YouTubeClickController {
    enum Action: String { case rewind, togglePlayback }
    static let notification = Notification.Name("com.ethansk.agenticmouse.youtube.click")
    typealias Notifier = @MainActor (Action) -> Bool
    private struct Press {
        let started: TimeInterval
        var canGroupClicks: Bool
    }
    private struct Burst {
        var count: Int
        var lastRelease: TimeInterval
        var settlesAt: TimeInterval
    }
    private var presses: [MouseSource: Press] = [:]
    private var bursts: [MouseSource: Burst] = [:]
    private let interval: TimeInterval
    private let longPressThreshold: TimeInterval
    private let clock: MonotonicClock
    private let scheduler: TickScheduler
    private let inputAllowed: (MouseSource) -> Bool
    private let notify: Notifier
    var onAction: ((MouseSource, Action, Bool) -> Void)?

    init(interval: TimeInterval, longPressThreshold: TimeInterval = YouTubeScrubHoldController.holdThreshold,
         clock: MonotonicClock = SystemMonotonicClock(), scheduler: TickScheduler = DispatchTickScheduler(),
         inputAllowed: @escaping (MouseSource) -> Bool = { _ in true },
         notify: @escaping Notifier = YouTubeClickController.post) {
        self.interval = interval
        self.longPressThreshold = longPressThreshold
        self.clock = clock
        self.scheduler = scheduler
        self.inputAllowed = inputAllowed
        self.notify = notify
    }

    func press(source: MouseSource, time: TimeInterval, canGroupClicks: Bool = true) {
        guard inputAllowed(source), time.isFinite, presses[source] == nil else { return }
        if let burst = bursts[source] {
            if !canGroupClicks || time < burst.lastRelease { bursts[source] = nil }
            else if time - burst.lastRelease > interval { settle(source: source) }
        }
        presses[source] = Press(started: time, canGroupClicks: canGroupClicks)
        stopIfSettled()
    }

    func release(source: MouseSource, time: TimeInterval, isShortClick: Bool,
                 didObserveWheelInput: Bool) {
        guard let press = presses.removeValue(forKey: source) else { return }
        guard inputAllowed(source), !didObserveWheelInput, time.isFinite, time >= press.started,
              time - press.started < longPressThreshold, isShortClick else {
            cancel(source: source)
            return
        }
        guard press.canGroupClicks else {
            emit(.rewind, source: source)
            return
        }
        let previousCount = bursts[source]?.count ?? 0
        bursts[source] = Burst(count: min(previousCount + 1, 3), lastRelease: time,
                               settlesAt: clock.now + interval)
        // Wait before the double toggle: a third click must still be able to turn the whole
        // run into ordinary jumps. At three, flush all three; every later click jumps once. — GPT-6.1 Sol
        if previousCount == 2 {
            for _ in 0..<3 { emit(.rewind, source: source) }
        } else if previousCount == 3 {
            emit(.rewind, source: source)
        }
        if !scheduler.isRunning {
            scheduler.start(interval: 0.01) { [weak self] in self?.tick() }
        }
    }

    func cancel(source: MouseSource) {
        presses[source] = nil
        bursts[source] = nil
        stopIfSettled()
    }
    func inhibitClickSequence(source: MouseSource) {
        bursts[source] = nil
        stopIfSettled()
        guard var press = presses[source] else { return }
        press.canGroupClicks = false
        presses[source] = press
        stopIfSettled()
    }
    func cancelAll() {
        presses.removeAll()
        bursts.removeAll()
        scheduler.stop()
    }

    private func tick() {
        for source in Array(bursts.keys) {
            guard inputAllowed(source) else { cancel(source: source); continue }
            guard presses[source] == nil, let burst = bursts[source], clock.now >= burst.settlesAt else { continue }
            settle(source: source)
        }
        stopIfSettled()
    }

    private func settle(source: MouseSource) {
        guard let burst = bursts.removeValue(forKey: source) else { return }
        if burst.count == 1 { emit(.rewind, source: source) }
        else if burst.count == 2 { emit(.togglePlayback, source: source) }
    }

    private func emit(_ action: Action, source: MouseSource) {
        guard inputAllowed(source) else { return }
        let sent = notify(action)
        onAction?(source, action, sent)
    }

    private func stopIfSettled() {
        if bursts.isEmpty { scheduler.stop() }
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
