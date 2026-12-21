import CoreGraphics
import Foundation

/// One keyboard stream, even when Agent Flow has a nonactivating editor over Codex.
/// Never copy or repost a key. Only an admitted arrow and its repeats/up are consumed.
/// Found and fixed by GPT-6.3 Astra.
struct ArrowScrollKeys {
    static let rightCommand = CGEventFlags(rawValue: 0x10) // NX_DEVICERCMDKEYMASK
    private let bothCommands: Bool
    private let horizontal: Bool

    init(bothCommands: Bool = false, horizontal: Bool = false) {
        self.bothCommands = bothCommands
        self.horizontal = horizontal
    }

    // Left Command compatibility is vertical only. Never take over line navigation.
    private func needsBoth(_ key: CGKeyCode) -> Bool { bothCommands || ArrowScroll.isHorizontal(key) }

    private func matches(_ flags: CGEventFlags, key: CGKeyCode? = nil) -> Bool {
        ArrowScroll.matches(flags) && (!(key.map(needsBoth) ?? bothCommands) || flags.contains(Self.rightCommand))
    }

    // Ethan's remapped W/A/S/D holds report both Command flags even when macOS
    // reports key 54 up. Require a live Command key and use the flags for its sides.
    // With no side flags check each required key. Always check the live arrow.
    // Found and fixed by GPT-6.3 Astra.
    func stillHeld(flags: CGEventFlags = CGEventSource.flagsState(.hidSystemState),
                          isDown: (CGKeyCode) -> Bool = { CGEventSource.keyState(.hidSystemState, key: $0) }) -> Bool {
        guard let key = motion.key else { return false }
        return held(key, flags: flags, isDown: isDown)
    }

    private func held(_ key: CGKeyCode, alsoRequiring other: CGKeyCode? = nil, flags: CGEventFlags, isDown: (CGKeyCode) -> Bool) -> Bool {
        guard isDown(key) else { return false }
        let requireBoth = needsBoth(key) || other.map(needsBoth) == true
        if !flags.intersection([ArrowScroll.leftCommand, Self.rightCommand]).isEmpty {
            return ArrowScroll.matches(flags) && (!requireBoth || flags.contains(Self.rightCommand))
                && (isDown(55) || (flags.contains(Self.rightCommand) && isDown(54)))
        }
        return ArrowScroll.canHold(arrowDown: true, leftDown: isDown(55), flags: flags)
            && (!requireBoth || isDown(54))
    }

    static let mask = [CGEventType.keyDown, .keyUp, .flagsChanged]
        .reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }

    struct Start {
        let time: TimeInterval
        let continuesTarget: Bool
        let accelerates: Bool
        let speedSteps: Bool

        init(time: TimeInterval, continuesTarget: Bool, accelerates: Bool = true, speedSteps: Bool = true) {
            self.time = time
            self.continuesTarget = continuesTarget
            self.accelerates = accelerates
            self.speedSteps = speedSteps
        }
    }

    // Measure the gap after lifting the arrow, even after a long hold. Hardware
    // timestamps keep Accessibility latency and key repeat out of the rhythm. — GPT-6.3 Astra
    private struct Press {
        let key: CGKeyCode
        var tier: ArrowScroll.Tier
        var releasedAt: CGEventTimestamp?
    }
    private static let maxLiftNanoseconds: CGEventTimestamp = 450_000_000
    private var previous: Press?
    var canContinue: Bool { previous != nil }
    // A claimed arrow keeps its repeats and key-up even after another arrow wins.
    // Only a still-held perpendicular arrow can resume. Found and fixed by GPT-6.3 Astra.
    private var claimed = Set<CGKeyCode>()
    private var otherAxis: CGKeyCode?
    private var resumed = false
    private var accelerates = true
    var motion = ArrowScroll()

    // A HID release can arrive before the key-up callback. Save the reached
    // speed on either path, but only actual key-up starts the lift interval.
    mutating func releaseMotion() {
        if let key = motion.key, previous?.key == key { previous?.tier = motion.reachedTier }
        otherAxis = nil
        motion.release()
        if resumed && motion.finishing { motion = ArrowScroll() }
    }

    // A release may reach the frame timer before the event tap. Both paths give
    // the direction still held a fresh start without a re-press or speed boost.
    // Never turn a brief overlap into a stray 20-point tap. Found and fixed by GPT-6.3 Astra.
    mutating func endDirection(at time: TimeInterval, flags: CGEventFlags, isDown: (CGKeyCode) -> Bool) {
        guard let current = motion.key, !motion.finishing else { return }
        if let other = otherAxis, claimed.contains(other), previous?.key == current,
           held(other, alsoRequiring: current, flags: flags, isDown: isDown) {
            otherAxis = nil
            resumed = true
            previous = Press(key: other, tier: .normal)
            motion.begin(key: other, at: time, accelerates: accelerates)
        } else {
            releaseMotion()
        }
    }

    mutating func handle(_ type: CGEventType, _ event: CGEvent,
                         isDown: (CGKeyCode) -> Bool = { CGEventSource.keyState(.hidSystemState, key: $0) },
                         start: () -> Start?) -> Bool {
        switch type {
        case .flagsChanged:
            if !matches(event.flags, key: motion.key ?? previous?.key) {
                previous = nil
                otherAxis = nil
                if event.flags.intersection([.maskShift, .maskControl, .maskAlternate, .maskHelp]).isEmpty {
                    releaseMotion()
                } else {
                    motion = ArrowScroll()
                }
            }
        case .keyDown, .keyUp:
            if type == .keyDown && !matches(event.flags) { previous = nil }
            // The ordinary typing path needs no key code, text, focus check or system call.
            guard !claimed.isEmpty || motion.key != nil || (type == .keyDown && matches(event.flags))
            else { return false }
            let key = CGKeyCode(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
            if type == .keyUp {
                guard claimed.remove(key) != nil else { return false }
                if previous?.key == key { previous?.releasedAt = event.timestamp }
                if otherAxis == key { otherAxis = nil }
                if motion.key == key {
                    endDirection(at: ProcessInfo.processInfo.systemUptime, flags: event.flags, isDown: isDown)
                }
                return true
            }
            if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
                // The old arrow's repeat must never cancel the newer direction.
                // Found and fixed by GPT-6.3 Astra.
                if motion.key != key && claimed.contains(key) { return true }
                if motion.key != key || !matches(event.flags, key: key) {
                    previous = nil
                    motion = ArrowScroll()
                }
                return claimed.contains(key)
            }
            let active = motion.finishing ? nil : motion.key
            let alternate = otherAxis
            motion = ArrowScroll()
            claimed.remove(key)
            otherAxis = nil
            resumed = false
            guard ArrowScroll.direction(key) != nil, horizontal || !ArrowScroll.isHorizontal(key),
                  matches(event.flags, key: key),
                  let admitted = start() else { previous = nil; return false }
            if let active, admitted.continuesTarget, claimed.contains(active) {
                otherAxis = ArrowScroll.isHorizontal(active) == ArrowScroll.isHorizontal(key) ? alternate : active
            }
            accelerates = admitted.accelerates
            var tier: ArrowScroll.Tier = .normal
            if admitted.speedSteps, admitted.continuesTarget, let previous, previous.key == key,
               let lift = previous.releasedAt, event.timestamp >= lift,
               event.timestamp - lift <= Self.maxLiftNanoseconds {
                tier = previous.tier.next
            }
            previous = Press(key: key, tier: tier)
            claimed.insert(key)
            motion.begin(key: key, at: admitted.time, tier: tier, accelerates: admitted.accelerates)
            return true
        default:
            previous = nil
            claimed.removeAll()
            otherAxis = nil
            resumed = false
            motion = ArrowScroll()
        }
        return false
    }
}
