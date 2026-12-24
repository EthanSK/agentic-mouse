import Foundation
import ScimitarKit
import SwiftUI

/// Decides when the centre says to touch the pad.
///
/// Ethan (2026-12-24): "if you're not touching and it's expecting you to be
/// touching the touchpad in order to move the HUD selector around ... it should
/// only appear after like a second or two ... if you haven't done anything".
/// But "it shouldn't be too like annoying in your face. Like you probably might
/// want it just open like that for a reason".
///
/// So it waits, shows once, and leaves by itself. It comes back only after
/// something else has happened. It never delays or blocks input: all it owns is
/// the words, with one pending work item at most and none while a touch isn't
/// needed. — Claude Opus 5.6
final class WandTouchHint {
    /// Quiet time before the words appear.
    static let wait: TimeInterval = 1.5
    /// How long they stay if still nothing happens.
    static let stay: TimeInterval = 5

    private let now: () -> TimeInterval
    private let later: (TimeInterval, DispatchWorkItem) -> Void
    /// Whether the centre is free to show the words right now.
    private let canShow: () -> Bool
    private let show: (Bool) -> Void
    private var isNeeded = false
    private var isShowing = false
    private var quietSince: TimeInterval = 0
    private var next: DispatchWorkItem?

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         later: @escaping (TimeInterval, DispatchWorkItem) -> Void = { DispatchQueue.main.asyncAfter(deadline: .now() + $0, execute: $1) },
         canShow: @escaping () -> Bool, show: @escaping (Bool) -> Void) {
        self.now = now
        self.later = later
        self.canShow = canShow
        self.show = show
    }

    deinit { next?.cancel() }

    /// The Receiver's answer. A touch makes it false, which clears at once.
    func setNeeded(_ needed: Bool) {
        guard needed != isNeeded else { return }
        isNeeded = needed
        if needed { somethingHappened() } else { clear() }
    }

    /// Any wand action, or the HUD opening. This can run for every movement
    /// packet, so it only notes the time while a wait is already running.
    func somethingHappened() {
        guard isNeeded else { return }
        quietSince = now()
        if isShowing { clear() }
        if next == nil { waitForQuiet(Self.wait) }
    }

    func clear() {
        next?.cancel()
        next = nil
        guard isShowing else { return }
        isShowing = false
        show(false)
    }

    private func waitForQuiet(_ delay: TimeInterval) {
        schedule(delay) { [weak self] in
            guard let self, self.isNeeded else { return }
            let left = Self.wait - (self.now() - self.quietSince)
            if left > 0.01 { self.waitForQuiet(left); return }
            guard self.canShow() else { return }
            self.isShowing = true
            self.show(true)
            self.schedule(Self.stay) { [weak self] in self?.clear() }
        }
    }

    private func schedule(_ delay: TimeInterval, _ work: @escaping () -> Void) {
        next?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.next = nil
            work()
        }
        next = item
        later(delay, item)
    }
}

/// The words themselves, in the place of the centre's quieter caption. Bright
/// cyan, like the wand's own light while it is being touched, so the two mean
/// the same thing.
struct WandTouchHintLabel: View {
    /// The card's ink when its words are dark, where cyan would vanish.
    let darkInk: Color?

    static let size: CGFloat = 16
    static let symbol = "hand.point.up.left.fill"
    static let ink = Color(red: 0.55, green: 0.94, blue: 1)

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: Self.symbol)
            Text(ModeHUDCopy.wandTouchHint)
        }
        .font(.system(size: Self.size, weight: .bold, design: .rounded))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .foregroundStyle(darkInk ?? Self.ink)
        .modifier(WandCardTextHalo(foregroundIsDark: darkInk != nil))
    }
}
