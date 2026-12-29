import Foundation

/// Ethan wants to compare the HUD with the trail while they are both busy.
/// All samples are taken on the main queue at real work boundaries. No
/// polling, raw input, screen IDs or app names. These are SwiftUI evaluations,
/// not GPU completion, display refresh or end-to-end input latency.
public final class WandHUDTiming {
    public private(set) static var active: WandHUDTiming?

    public static func installIfRequested(makeWriter: () -> (String) -> Void) {
        guard ProcessInfo.processInfo.environment["AGENTIC_WAND_TIMING"] == "1" else { return }
        active = WandHUDTiming(write: makeWriter())
    }

    private let write: (String) -> Void
    private let clock: () -> TimeInterval
    private var pending: DispatchWorkItem?
    private var window: Window?
    private var firstFocusChange: TimeInterval?
    private var visiblePanels = 0
    private var hasIvy = false
    private var hasSmoothOutline = false

    init(clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         write: @escaping (String) -> Void) {
        self.clock = clock
        self.write = write
    }

    private struct Window {
        let start: TimeInterval
        var commands = 0, changes = 0, wheels = 0, outlines = 0, panels = 0
        var ivy = false, smooth = false
        var queuePeak = 0.0, focusPeak = 0.0, wheelPeak = 0.0
        var slowQueue = 0, slowFocus = 0

        func summary(end: TimeInterval) -> String {
            func ms(_ value: TimeInterval) -> Int { Int((1000 * max(0, value)).rounded()) }
            return "HUD startMs=\(ms(start)) endMs=\(ms(end)) panels=\(panels) ivy=\(ivy) smooth=\(smooth)"
                + " commands=\(commands) queueAndDecodeMaxMs=\(ms(queuePeak)) queuedOver25=\(slowQueue)"
                + " changes=\(changes) outlines=\(outlines) focusWaitMaxMs=\(ms(focusPeak)) focusOver25=\(slowFocus)"
                + " wheels=\(wheels) wheelPrepMaxMs=\(ms(wheelPeak))"
        }
    }

    private func sample(_ record: (inout Window, TimeInterval) -> Void) {
        let now = clock()
        if window == nil {
            window = Window(start: now, panels: visiblePanels, ivy: hasIvy, smooth: hasSmoothOutline)
            // One trailing flush, even if movement stops without closing the HUD.
            let work = DispatchWorkItem { [weak self] in self?.flush() }
            pending = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
        }
        record(&window!, now)
    }

    /// The socket records ingress on its receive queue. This also includes
    /// command decoding before dispatch to the Wand controller.
    public func command(received: TimeInterval) {
        sample { bucket, now in
            let age = max(0, now - received)
            bucket.commands += 1
            bucket.queuePeak = max(bucket.queuePeak, age)
            if age > 0.025 { bucket.slowQueue += 1 }
        }
    }

    func changed() {
        sample { bucket, now in
            if firstFocusChange == nil { firstFocusChange = now }
            bucket.changes += 1
        }
    }

    func outlined() {
        sample { bucket, now in
            bucket.outlines += 1
            if let firstFocusChange {
                let delay = now - firstFocusChange
                bucket.focusPeak = max(bucket.focusPeak, delay)
                if delay > 0.025 { bucket.slowFocus += 1 }
                self.firstFocusChange = nil
            }
        }
    }

    func panelCount(_ count: Int) {
        visiblePanels = count
        sample { bucket, _ in bucket.panels = max(count, bucket.panels) }
    }

    func startWheel() -> TimeInterval { clock() }

    func wheel(since start: TimeInterval, ivy: Bool, smooth: Bool) {
        hasIvy = ivy
        hasSmoothOutline = smooth
        sample { bucket, now in
            bucket.wheels += 1
            bucket.ivy = bucket.ivy || ivy
            bucket.smooth = bucket.smooth || smooth
            bucket.wheelPeak = max(bucket.wheelPeak, now - start)
        }
    }

    func hide() {
        visiblePanels = 0
        hasIvy = false
        hasSmoothOutline = false
        firstFocusChange = nil
        flush()
    }

    private func flush() {
        pending?.cancel()
        pending = nil
        guard let finished = window else { return }
        window = nil
        write(finished.summary(end: clock()))
    }
}
