import AppKit
import ScimitarUI
import os

extension KeyboardScrollPreferences {
    func makeScrollKeys() -> ArrowScrollKeys { ArrowScrollKeys(bothCommands: !acceptsLeftCommand) }
}

/// Agentic Mouse owns keyboard scrolling in every app, including Codex and
/// Agent Flow. The foreground app controls exclusions, not the wheel destination. — GPT-6.3 Astra
@MainActor
final class KeyboardScrollController {
    private static let preference = "keyboardScroll.v1"
    private let defaults: UserDefaults
    private var session: Session?
    private let firstFrame: (Bool) -> Void
    private(set) var options: KeyboardScrollPreferences
    private(set) var unavailable = false
    var listening: Bool { session?.valid == true }

    init(defaults: UserDefaults = .standard, firstFrame: @escaping (Bool) -> Void = { _ in }) {
        self.firstFrame = firstFrame
        self.defaults = defaults
        options = defaults.data(forKey: Self.preference).flatMap {
            try? JSONDecoder().decode(KeyboardScrollPreferences.self, from: $0)
        } ?? KeyboardScrollPreferences()
    }

    func save(_ options: KeyboardScrollPreferences) {
        guard self.options != options, let data = try? JSONEncoder().encode(options) else { return }
        stop()
        defaults.set(data, forKey: Self.preference)
        self.options = options
    }

    func update(allowed: Bool) {
        guard allowed, let front = NSWorkspace.shared.frontmostApplication,
              options.allows(front.bundleIdentifier) else { stop(); return }
        if session?.pid == front.processIdentifier, session?.valid == true { return }
        stop()
        session = Session(pid: front.processIdentifier, options: options, firstFrame: firstFrame)
        unavailable = session?.valid != true
    }

    func stop() {
        session?.close()
        session = nil
        unavailable = false
    }

    // No Accessibility calls on the keyboard callback thread. An unresponsive app
    // must never stall ordinary typing or trigger key replay. — GPT-6.3 Astra
    private final class Session: @unchecked Sendable {
        let pid: pid_t
        private let options: KeyboardScrollPreferences
        private let live = OSAllocatedUnfairLock(initialState: true)
        private let loop = OSAllocatedUnfairLock<CFRunLoop?>(initialState: nil)
        private var tap: ArrowScrollTap?
        private var keys: ArrowScrollKeys
        private var pointer: PointerArrowScroll?
        private let log = Logger(subsystem: "com.ethan.agentic-mouse", category: "keyboard-scroll")
        private var firstWheel = false
        private var timer: Timer?
        private var generation: UInt64 = 0
        private var clicks: UInt32 = 0
        private var target: KeyboardScrollTarget?
        private var previous: KeyboardScrollTarget?
        private var checkedAt: TimeInterval = 0
        private var requestedAt: TimeInterval = 0
        private var hold = ArrowScrollHold()
        private var resumed = false
        private var resolving = false
        private let resolver = DispatchQueue(label: "AgenticMouse.scrollTarget", qos: .userInteractive)
        var valid: Bool { tap?.valid == true }

        private let firstFrame: (Bool) -> Void

        init(pid: pid_t, options: KeyboardScrollPreferences, firstFrame: @escaping (Bool) -> Void) {
            self.firstFrame = firstFrame
            self.pid = pid
            self.options = options
            keys = options.makeScrollKeys()
            if options.followsPointer {
                pointer = PointerArrowScroll(allowLeftVertical: options.acceptsLeftCommand,
                    speedSteps: options.speedSteps, accelerates: options.accelerate, firstFrame: firstFrame) { [weak self] in
                    guard let self, self.active else { return nil }
                    return self.pid
                }
            }
            tap = ArrowScrollTap { [weak self] type, event in
                autoreleasepool { self?.handle(type, event) ?? false }
            }
            guard tap != nil else { return }
            Thread.detachNewThread { [self] in
                Thread.current.name = "Agentic Mouse keyboard scrolling"
                let worker = CFRunLoopGetCurrent()!
                loop.withLock { $0 = worker }
                defer { loop.withLock { $0 = nil }; pointer?.stop(); finish() }
                guard let tap, live.withLock({ $0 }) else { return }
                CFRunLoopAddSource(worker, tap.source, .defaultMode)
                CFRunLoopRun()
            }
        }

        func close() {
            live.withLock { $0 = false }
            if let tap { CFMachPortInvalidate(tap.port) }
            if let worker = loop.withLock({ $0 }) { CFRunLoopStop(worker) }
        }

        private var active: Bool {
            live.withLock { $0 } && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
        }

        private var mousePresses: UInt32 {
            CGEventSource.counterForEventType(.combinedSessionState, eventType: .leftMouseDown)
                &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .rightMouseDown)
                &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: .otherMouseDown)
        }

        private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

        private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                _ = pointer?.handle(type, event)
                finish()
                keys = options.makeScrollKeys()
                if let tap, live.withLock({ $0 }) { CGEvent.tapEnable(tap: tap.port, enable: true) }
                return false
            }
            if let pointer { return pointer.handle(type, event) }
            let consumed = keys.handle(type, event) {
                guard active else { return nil }
                let count = mousePresses
                let continues = options.speedSteps && clicks == count && previous != nil
                clearTimer()
                clicks = count
                firstWheel = true
                checkedAt = now
                resolve()
                let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
                    autoreleasepool { self?.advance() }
                }
                self.timer = timer
                RunLoop.current.add(timer, forMode: .default)
                return .init(time: checkedAt, continuesTarget: continues, accelerates: options.accelerate)
            }
            if timer != nil, keys.motion.key == nil { finish() }
            return consumed
        }

        private func resolve() {
            guard !resolving else { return }
            resolving = true
            requestedAt = now
            let epoch = generation
            resolver.async { [weak self] in
                guard let self, self.active else { return }
                let result = KeyboardScrollTarget.resolve(pid: self.pid)
                guard let worker = self.loop.withLock({ $0 }) else { return }
                CFRunLoopPerformBlock(worker, CFRunLoopMode.defaultMode.rawValue) { [weak self] in
                    guard let self, epoch == self.generation else { return }
                    self.receive(result)
                }
                CFRunLoopWakeUp(worker)
            }
        }

        private func receive(_ fresh: KeyboardScrollTarget?) {
            resolving = false
            let time = now
            guard active, clicks == mousePresses else { finish(); return }
            if let bound = target {
                let proof = bound.proof(from: fresh, age: time - requestedAt)
                let wasPaused = hold.pausedAt != nil
                switch hold.check(proof, at: time, released: keys.motion.finishing) {
                case .stop:
                    log.info("Scroll stopped. Destination changed or key released.")
                    previous = nil
                    finish()
                case .pause:
                    if !wasPaused { log.info("Scroll paused. Destination unconfirmed.") }
                case .resume:
                    checkedAt = requestedAt
                    // A window-only first read may gain a confirmed web area.
                    // Bind to that element without moving the original point.
                    if bound.viewport == nil, let view = fresh?.viewport {
                        target?.viewport = view
                        previous = target
                    }
                    if wasPaused {
                        log.info("Scroll resumed. Original destination confirmed.")
                        resumed = true
                    }
                }
                return
            }
            guard let fresh, time - checkedAt < KeyboardScrollTarget.freshFor else {
                if firstWheel { log.info("Scroll stopped before first frame. Target unavailable or changed.") }
                previous = nil
                finish()
                return
            }
            if previous?.proof(from: fresh) != .same, keys.motion.tier != .normal, let key = keys.motion.key {
                let released = keys.motion.finishing
                keys.motion.begin(key: key, at: now, accelerates: options.accelerate)
                if released { keys.releaseMotion() }
            }
            checkedAt = requestedAt
            previous = fresh
            target = fresh
        }

        private func advance() {
            guard keys.motion.key != nil, active, clicks == mousePresses
            else { finish(); return }
            if !keys.motion.finishing && !keys.stillHeld() { keys.releaseMotion() }
            guard keys.motion.key != nil else { finish(); return }
            let time = now
            guard let target else {
                if time - checkedAt >= KeyboardScrollTarget.freshFor { previous = nil; finish() }
                return
            }
            if time - requestedAt >= 0.1 { resolve() }
            // Expire a slow sample, not the physical hold. No scrolling on
            // stale geometry, no distance accumulated while paused. — GPT-6.3 Astra
            if hold.pausedAt != nil || time - checkedAt >= KeyboardScrollTarget.freshFor {
                if hold.pausedAt == nil { log.info("Scroll paused. Slow destination check.") }
                if hold.check(.unavailable, at: time, released: keys.motion.finishing) == .stop { finish() }
                return
            }
            let delta = keys.motion.step(at: time, resuming: resumed)
            resumed = false
            if let delta {
                guard let wheel = ArrowScroll.wheel(delta, at: target.point, window: target.window,
                                                    bounds: target.bounds), active, clicks == mousePresses
                else { finish(); return }
                wheel.postToPid(pid)
                if firstWheel {
                    firstWheel = false
                    firstFrame(false)
                    log.info("Posted first scroll frame. Window fallback: \(target.region == target.bounds, privacy: .public)")
                }
            }
            if keys.motion.key == nil { finish() }
        }

        private func finish() {
            keys.motion = ArrowScroll()
            clearTimer()
        }

        private func clearTimer() {
            generation &+= 1
            timer?.invalidate()
            timer = nil
            resolving = false
            target = nil
            hold = ArrowScrollHold()
            resumed = false
        }
    }
}
