import Foundation
import ScimitarKit

/// Ethan’s YouTube button (Corsair 6 / Razer 4) rewinds, holds or locks 2×. — GPT-6.3 Astra
@MainActor
final class YouTubeScrubHoldController {
    static let holdThreshold: TimeInterval = 0.35
    enum WheelClick { case lock, togglePlayback, ignore }

    // A release can unlock only the request that was already locked at its
    // press. Overlapping presses on two mice must never unlock a later one. — GPT-6.3 Astra
    private final class SpeedLock {
        let source: MouseSource
        init(_ source: MouseSource) { self.source = source }
    }

    private struct Hold {
        var waitingSince: TimeInterval?
        let inputStarted: TimeInterval
        let lockAtPress: SpeedLock?
        var hasAttemptedSpeed = false
        var canResumeAfterSeek = true
        var speedRequestedAt: TimeInterval?
        var keepSpeed = false
    }

    private let clock: MonotonicClock
    private let scheduler: TickScheduler
    private let inputAllowed: () -> Bool
    private let beginSpeed: (MouseSource) -> Bool
    private let endSpeed: (MouseSource) -> Void
    private let onLock: (MouseSource) -> Void
    private var holds: [MouseSource: Hold] = [:]
    private var speedLock: SpeedLock?

    init(
        clock: MonotonicClock = SystemMonotonicClock(),
        scheduler: TickScheduler = DispatchTickScheduler(),
        inputAllowed: @escaping () -> Bool,
        beginSpeed: @escaping (MouseSource) -> Bool,
        endSpeed: @escaping (MouseSource) -> Void,
        onLock: @escaping (MouseSource) -> Void = { _ in }
    ) {
        self.clock = clock
        self.scheduler = scheduler
        self.inputAllowed = inputAllowed
        self.beginSpeed = beginSpeed
        self.endSpeed = endSpeed
        self.onLock = onLock
    }

    func press(source: MouseSource, volumeModifierActive: Bool, inputTime: TimeInterval? = nil) {
        guard inputAllowed(), holds[source] == nil else { return }
        let lock = source.isPhysicalAdapter ? speedLock : nil
        holds[source] = Hold(waitingSince: lock == nil ? clock.now : nil,
                             inputStarted: inputTime ?? clock.now, lockAtPress: lock)
        if volumeModifierActive { inhibitSpeed(source: source) }
        guard lock == nil, !volumeModifierActive else { return }
        startIfNeeded()
    }

    private func startIfNeeded() {
        if !scheduler.isRunning {
            scheduler.start(interval: 0.025) { [weak self] in self?.tick() }
        }
    }

    /// Ethan's wheel click locks an existing 2× hold. A quick chord still plays/pauses.
    /// Compare arrival times so a queued early click can't lock a later boost. — GPT-6.3 Astra
    func wheelClick(source: MouseSource, inputTime: TimeInterval) -> WheelClick {
        guard inputAllowed(), source.isPhysicalAdapter, var hold = holds[source],
              inputTime.isFinite, inputTime >= hold.inputStarted else { return .ignore }

        let afterBoost = hold.speedRequestedAt.map { inputTime >= $0 } ?? false
        let alreadyLocked = hold.lockAtPress != nil && speedLock === hold.lockAtPress
        if afterBoost || (alreadyLocked && inputTime - hold.inputStarted >= Self.holdThreshold) {
            hold.keepSpeed = true
            holds[source] = hold
            return .lock
        }
        inhibitSpeed(source: source)
        return .togglePlayback
    }

    /// Ethan: "stop scrolling" while still holding Corsair 6 / Razer 4 returns to 2×.
    /// Only a seek resets the hold threshold. Volume, Play/Pause and ambiguous
    /// input stay inhibited until release, even if another detent follows.
    func inhibitSpeed(source: MouseSource, resumingAfterSeek: Bool = false) {
        guard var hold = holds[source] else { return }
        if !resumingAfterSeek || !source.isPhysicalAdapter { hold.canResumeAfterSeek = false }
        hold.waitingSince = hold.canResumeAfterSeek ? clock.now : nil
        let wasRequested = hold.speedRequestedAt != nil
        hold.speedRequestedAt = nil
        hold.keepSpeed = false
        holds[source] = hold
        if wasRequested { endSpeed(source) }
        unlock(hold.lockAtPress)
        if hold.waitingSince != nil { startIfNeeded() } else { stopIfSettled() }
    }

    /// Returns whether the ordinary click remains eligible; the wheel monitor also checks scroll use.
    func release(source: MouseSource, inputTime: TimeInterval? = nil) -> Bool {
        guard let hold = holds.removeValue(forKey: source) else { return false }
        defer { stopIfSettled() }
        let duration = (inputTime ?? clock.now) - hold.inputStarted
        guard inputAllowed(), duration.isFinite, duration >= 0 else {
            if hold.speedRequestedAt != nil { endSpeed(source) }
            unlock(hold.lockAtPress)
            return false
        }
        if duration >= Self.holdThreshold && !hold.keepSpeed { unlock(hold.lockAtPress) }
        if hold.speedRequestedAt != nil {
            // Retain the original request, including its exact pre-boost rate.
            if hold.keepSpeed, speedLock == nil {
                speedLock = SpeedLock(source)
                onLock(source)
            } else {
                endSpeed(source)
            }
        }
        // Use receive-queue timestamps: main-thread backlog can compress a long press/release
        // into one turn. Once speed was requested, release must never become a rewind.
        return !hold.hasAttemptedSpeed && duration < Self.holdThreshold
    }

    func cancel(source: MouseSource, preserveLock: Bool = false) {
        if holds.removeValue(forKey: source)?.speedRequestedAt != nil { endSpeed(source) }
        if !preserveLock, speedLock?.source == source { unlock(speedLock) }
        stopIfSettled()
    }

    private func unlock(_ lock: SpeedLock?) {
        guard let lock, speedLock === lock else { return }
        speedLock = nil
        endSpeed(lock.source)
    }

    private func tick() {
        guard inputAllowed() else {
            for source in Array(holds.keys) { cancel(source: source) }
            unlock(speedLock)
            return
        }
        for source in Array(holds.keys) {
            guard var hold = holds[source], let since = hold.waitingSince,
                  clock.now - since >= Self.holdThreshold else { continue }
            hold.waitingSince = nil
            hold.hasAttemptedSpeed = true
            // beginSpeed also renders the HUD. A click can arrive while that work finishes.
            let requestedAt = clock.now
            if beginSpeed(source) { hold.speedRequestedAt = requestedAt }
            else { hold.canResumeAfterSeek = false }
            holds[source] = hold
        }
        stopIfSettled()
    }

    private func stopIfSettled() {
        if !holds.values.contains(where: { $0.waitingSince != nil }) {
            scheduler.stop()
        }
    }
}
