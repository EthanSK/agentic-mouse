import AppKit

/// Agentic Mouse feeds this from its single keyboard tap. All state, including
/// the timer, lives on that tap's run loop. Sample the current position only
/// for a wheel frame. Never hook mouse movement, click or move the pointer.
final class PointerArrowScroll {
    private var keys: ArrowScrollKeys
    private let speedSteps: Bool
    private let accelerates: Bool
    private let owner: () -> pid_t?
    private let firstFrame: (Bool) -> Void
    private var lastPostedKey: CGKeyCode?
    private var pid: pid_t?
    private var presses: UInt32 = 0
    private var timer: Timer?
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    init(allowLeftVertical: Bool = false, speedSteps: Bool, accelerates: Bool,
         firstFrame: @escaping (Bool) -> Void = { _ in }, owner: @escaping () -> pid_t?) {
        self.firstFrame = firstFrame
        keys = ArrowScrollKeys(bothCommands: !allowLeftVertical, horizontal: true)
        self.speedSteps = speedSteps
        self.accelerates = accelerates
        self.owner = owner
    }

    private var clicks: UInt32 {
        CGEventSource.counterForEventType(.combinedSessionState, eventType: .leftMouseDown)
            &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .rightMouseDown)
            &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .otherMouseDown)
    }

    func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let consumed = keys.handle(type, event) {
            guard let next = owner() else { return nil }
            let count = clicks
            let same = pid == next && count == presses
            pid = next
            presses = count
            lastPostedKey = nil
            timer?.invalidate()
            let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
                autoreleasepool { self?.advance() }
            }
            self.timer = timer
            RunLoop.current.add(timer, forMode: .default)
            return .init(time: now, continuesTarget: same, accelerates: accelerates, speedSteps: speedSteps)
        }
        if timer != nil && keys.motion.key == nil { stop() }
        return consumed
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        keys.motion = ArrowScroll()
        if !keys.canContinue { pid = nil }
    }

    private func advance() {
        guard keys.motion.key != nil, let pid, owner() == pid, clicks == presses else {
            self.pid = nil
            stop()
            return
        }
        let time = now
        if !keys.motion.finishing {
            let flags = CGEventSource.flagsState(.hidSystemState)
            let down: (CGKeyCode) -> Bool = { CGEventSource.keyState(.hidSystemState, key: $0) }
            if !keys.stillHeld(flags: flags, isDown: down) {
                keys.endDirection(at: time, flags: flags, isDown: down)
            }
        }
        if let key = keys.motion.key, let points = keys.motion.step(at: time) {
            guard let point = CGEvent(source: nil)?.location,
                  let wheel = ArrowScroll.pointerWheel(points, key: key, at: point),
                  owner() == pid, clicks == presses else {
                self.pid = nil
                stop()
                return
            }
            wheel.post(tap: .cgSessionEventTap)
            if lastPostedKey != key {
                lastPostedKey = key
                firstFrame(ArrowScroll.isHorizontal(key))
            }
        }
        if keys.motion.key == nil { stop() }
    }
}
