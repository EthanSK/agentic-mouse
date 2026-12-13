import Foundation
import ScimitarKit

/// Ethan’s YouTube button (Corsair 6 / Razer 4) rewinds, holds or locks 2×. — GPT-6.3 Astra
@MainActor
final class YouTubeScrubHoldController {
    static let holdThreshold: TimeInterval = 0.35
    static let lockThreshold: TimeInterval = 3

    // A release can unlock only the request that was already locked at its
    // press. Overlapping presses on two mice must never unlock a later one. — GPT-6.3 Astra
    private final class SpeedLock {
        let source: MouseSource
        init(_ source: MouseSource) { self.source = source }
    }

    private struct Hold {
        let started: TimeInterval
        let inputStarted: TimeInterval
        let lockAtPress: SpeedLock?
        var hasAttemptedSpeed = false
        var speedEligible: Bool
        var hasSpeedRequest = false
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
        holds[source] = Hold(started: clock.now, inputStarted: inputTime ?? clock.now,
                             lockAtPress: lock, speedEligible: !volumeModifierActive && lock == nil)
        if volumeModifierActive { inhibitSpeed(source: source) }
        guard lock == nil, !volumeModifierActive else { return }
        if !scheduler.isRunning {
            scheduler.start(interval: 0.025) { [weak self] in self?.tick() }
        }
    }

    /// Scrubbing or the same-source volume modifier inhibits speed until release. — GPT-6.1 Sol
    func inhibitSpeed(source: MouseSource) {
        guard var hold = holds[source] else { return }
        hold.speedEligible = false
        let wasRequested = hold.hasSpeedRequest
        hold.hasSpeedRequest = false
        holds[source] = hold
        if wasRequested { endSpeed(source) }
        unlock(hold.lockAtPress)
        stopIfSettled()
    }

    /// Returns whether the ordinary click remains eligible; the wheel monitor also checks scroll use.
    func release(source: MouseSource, inputTime: TimeInterval? = nil) -> Bool {
        guard let hold = holds.removeValue(forKey: source) else { return false }
        defer { stopIfSettled() }
        let duration = (inputTime ?? clock.now) - hold.inputStarted
        guard inputAllowed(), duration.isFinite, duration >= 0 else {
            if hold.hasSpeedRequest { endSpeed(source) }
            unlock(hold.lockAtPress)
            return false
        }
        if duration >= Self.holdThreshold { unlock(hold.lockAtPress) }
        if hold.hasSpeedRequest {
            // Count from physical down. Keep the original browser request alive
            // so the next hold restores the exact rate from before the lock.
            if source.isPhysicalAdapter, duration >= Self.lockThreshold, speedLock == nil {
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
        if holds.removeValue(forKey: source)?.hasSpeedRequest == true { endSpeed(source) }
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
            guard var hold = holds[source], hold.speedEligible, !hold.hasAttemptedSpeed,
                  clock.now - hold.started >= Self.holdThreshold else { continue }
            hold.hasAttemptedSpeed = true
            hold.hasSpeedRequest = beginSpeed(source)
            holds[source] = hold
        }
        stopIfSettled()
    }

    private func stopIfSettled() {
        if !holds.values.contains(where: { $0.speedEligible && !$0.hasAttemptedSpeed }) {
            scheduler.stop()
        }
    }
}
