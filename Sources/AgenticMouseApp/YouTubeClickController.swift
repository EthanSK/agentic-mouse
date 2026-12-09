import Foundation
import ScimitarKit

/// Ethan's second click held owns volume; a lone click uses the previously accepted click window. — GPT-6.1 Sol
@MainActor
final class YouTubeClickController {
    enum Action: String { case rewind, togglePlayback }
    static let notification = Notification.Name("com.ethansk.agenticmouse.youtube.click")
    typealias Notifier = @MainActor (Action) -> Bool
    private struct Press {
        let started: TimeInterval
        let isVolumeHold: Bool
        var usedWheelClick = false
    }
    private struct PendingClick {
        let releasedAt: TimeInterval
        let settlesAt: TimeInterval
    }
    private var presses: [MouseSource: Press] = [:]
    private var pending: [MouseSource: PendingClick] = [:]
    private let interval: TimeInterval
    private let clock: MonotonicClock
    private let scheduler: TickScheduler
    private let inputAllowed: (MouseSource) -> Bool
    private let notify: Notifier
    var onAction: ((MouseSource, Action, Bool) -> Void)?

    init(interval: TimeInterval = 0.3, clock: MonotonicClock = SystemMonotonicClock(),
         scheduler: TickScheduler = DispatchTickScheduler(),
         inputAllowed: @escaping (MouseSource) -> Bool = { _ in true },
         notify: @escaping Notifier = YouTubeClickController.post) {
        self.interval = max(0, min(interval, 0.3))
        self.clock = clock
        self.scheduler = scheduler
        self.inputAllowed = inputAllowed
        self.notify = notify
    }

    /// Nil means duplicate/refused input, so it cannot disarm an existing volume hold.
    @discardableResult
    func press(source: MouseSource, time: TimeInterval, canGroupClicks: Bool = true) -> Bool? {
        guard inputAllowed(source), time.isFinite, presses[source] == nil else { return nil }
        var isVolumeHold = false
        if let click = pending.removeValue(forKey: source) {
            let gap = time - click.releasedAt
            if source.isPhysicalAdapter, canGroupClicks, gap >= 0, gap <= interval {
                isVolumeHold = true
            } else if gap > interval {
                _ = emit(.rewind, source: source)
            }
        }
        presses[source] = Press(started: time, isVolumeHold: isVolumeHold)
        stopIfSettled()
        return isVolumeHold
    }

    @discardableResult
    func wheelClick(source: MouseSource) -> Bool {
        guard inputAllowed(source), source != .wand, var press = presses[source] else { return false }
        press.usedWheelClick = true
        presses[source] = press
        pending[source] = nil
        stopIfSettled()
        return emit(.togglePlayback, source: source)
    }

    func release(source: MouseSource, time: TimeInterval, isShortClick: Bool, didObserveWheelInput: Bool) {
        guard let press = presses.removeValue(forKey: source) else { return }
        guard inputAllowed(source), !press.isVolumeHold, !press.usedWheelClick,
              !didObserveWheelInput, isShortClick, time.isFinite, time >= press.started,
              time - press.started < YouTubeScrubHoldController.holdThreshold else {
            cancel(source: source)
            return
        }
        // The wand keeps its independent immediate click; only the physical
        // mice use the November29 min(system interval,300ms) decision window.
        guard source.isPhysicalAdapter else { _ = emit(.rewind, source: source); return }
        pending[source] = PendingClick(releasedAt: time, settlesAt: clock.now + interval)
        if !scheduler.isRunning {
            scheduler.start(interval: 0.01) { [weak self] in self?.tick() }
        }
    }

    func cancel(source: MouseSource) {
        presses[source] = nil
        pending[source] = nil
        stopIfSettled()
    }
    func cancelPendingClick(source: MouseSource) { pending[source] = nil; stopIfSettled() }
    func cancelAll() { presses.removeAll(); pending.removeAll(); scheduler.stop() }

    private func tick() {
        for source in Array(pending.keys) {
            guard inputAllowed(source) else { cancel(source: source); continue }
            guard presses[source] == nil, let click = pending[source], clock.now >= click.settlesAt else { continue }
            pending[source] = nil
            _ = emit(.rewind, source: source)
        }
        stopIfSettled()
    }

    private func stopIfSettled() { if pending.isEmpty { scheduler.stop() } }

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
