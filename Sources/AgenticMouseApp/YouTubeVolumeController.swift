import AppKit
import CoreFoundation
import ScimitarKit

/// Sends each accepted ±5% wheel step once and waits for the actual player's
/// correlated result. Ordinary release keeps an already accepted step; a new
/// hold, context change or security teardown cannot replay it. — GPT-6.1 Sol
@MainActor
final class YouTubeVolumeController {
    struct Request: Equatable {
        let requestId: UUID
        let issuedAt: Int
        let action: YouTubeVolumeAction

        var userInfo: [String: Any] {
            ["protocolVersion": 1, "requestId": requestId.uuidString, "issuedAt": issuedAt]
        }
    }

    struct PlayerState: Equatable {
        let volumePercent: Double
        let muted: Bool
        let paused: Bool
    }

    enum Outcome: Equatable {
        case confirmed(PlayerState)
        case notSent(String)
        case unconfirmed(String)

        var wandFeedback: ModeHUDFeedback {
            switch self {
            case .confirmed(let player):
                let level = Int(player.volumePercent.rounded())
                let muted = player.muted ? " · Muted" : ""
                return .init(message: "YouTube Volume \(level)%\(muted)", tone: .informational)
            case .notSent:
                return .init(message: "Couldn’t change YouTube volume. Check the player and Agent Flow Bridge.", tone: .notConfirmed)
            case .unconfirmed:
                return .init(message: "YouTube Volume change not confirmed", tone: .notConfirmed)
            }
        }
    }

    struct InputContext: Equatable {
        let processIdentifier: pid_t
        let launchedAt: Date
        let inputCounters: [UInt32]

        static func current() -> Self? {
            guard let app = NSWorkspace.shared.frontmostApplication,
                  let launchedAt = app.launchDate else { return nil }
            return Self(processIdentifier: app.processIdentifier, launchedAt: launchedAt,
                inputCounters: [CGEventType.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
                    .map { CGEventSource.counterForEventType(.hidSystemState, eventType: $0) })
        }
    }

    var onCompletion: ((MouseSource, WheelChordStateMachine.Step, Outcome) -> Void)?
    var onDiagnostic: ((String) -> Void)?

    init(
        scheduler: TickScheduler = DispatchTickScheduler(),
        clock: MonotonicClock = SystemMonotonicClock(),
        wallTime: @escaping () -> TimeInterval = { Date().timeIntervalSince1970 },
        inputAllowed: @escaping (MouseSource) -> Bool = { _ in true },
        hasActiveVolumeHold: @escaping (MouseSource) -> Bool = { _ in false },
        inputContext: @escaping () -> InputContext? = InputContext.current,
        enqueue: @escaping (@escaping () -> Void) -> Void = { DispatchQueue.main.async(execute: $0) },
        post: @escaping @MainActor (Request) -> Bool = {
            ModeUtilityActionExecutor.postYouTubeVolumeNotification($0.action, userInfo: $0.userInfo)
        },
        notificationCenter: DistributedNotificationCenter? = .default()
    ) {
        self.scheduler = scheduler
        self.clock = clock
        self.wallTime = wallTime
        self.inputAllowed = inputAllowed
        self.hasActiveVolumeHold = hasActiveVolumeHold
        self.inputContext = inputContext
        self.enqueue = enqueue
        self.post = post
        self.notificationCenter = notificationCenter
        observer = notificationCenter?.addObserver(forName: Self.reply, object: nil, queue: .main) { [weak self] note in
            MainActor.assumeIsolated {
                guard note.object == nil else { return }
                self?.receive(note.userInfo)
            }
        }
    }

    func begin(source: MouseSource) {
        cancel(source: source)
        guard inputAllowed(source) else { return }
        generations[source] = UUID()
    }

    /// Ethan's outermost Home slider uses the player's ±5% steps. The
    /// first detent owns a new hold, even after a quick release. Keep the
    /// original input time so a stalled UI cannot queue old changes. — GPT-6.3 Astra
    func submitWand(_ step: WheelChordStateMachine.Step, inputTime: TimeInterval) -> Bool {
        guard step.source == .wand, step.detentCount > 0,
              let action = step.control.youtubeVolumeAction(for: step.direction) else { return false }
        if step.detentCount == 1 { begin(source: .wand) }
        return submit(action, step: step, inputTime: inputTime)
    }

    /// Capture freshness and ownership at the accepted wheel event, before
    /// leaving the Quartz callback. Release itself is not cancellation.
    /// Found and fixed the queued-release drop: GPT-6.1 Sol. — GPT-6.1 Sol
    @discardableResult
    func submit(_ action: YouTubeVolumeAction, step: WheelChordStateMachine.Step, inputTime: TimeInterval) -> Bool {
        let now = clock.now
        let age = now - inputTime
        let epoch = (wallTime() - age) * 1_000
        guard inputAllowed(step.source), let generation = generations[step.source],
              inputTime.isFinite, age >= 0, age < Self.maximumAge,
              epoch.isFinite, epoch >= 0, epoch < Double(Int.max),
              let context = inputContext(), pending.count < 64 else { return false }
        let request = Request(requestId: UUID(), issuedAt: Int(epoch.rounded(.down)), action: action)
        pending[request.requestId] = Pending(request: request, step: step, generation: generation,
            context: context, deadline: inputTime + Self.maximumAge)
        if !scheduler.isRunning {
            scheduler.start(interval: 0.05) { [weak self] in
                MainActor.assumeIsolated { self?.expire() }
            }
        }
        enqueue { [weak self] in self?.dispatch(request.requestId) }
        return true
    }

    func cancel(source: MouseSource) {
        generations[source] = nil
        pending = pending.filter { $0.value.step.source != source }
        stopTimerIfIdle()
    }

    func cancelAll() {
        generations.removeAll()
        pending.removeAll()
        scheduler.stop()
    }

    func receive(_ userInfo: [AnyHashable: Any]?) {
        guard let info = userInfo,
              Set(info.keys.compactMap { $0 as? String }).isSubset(of: Self.replyKeys),
              info.keys.allSatisfy({ $0 is String }),
              Self.number(info["protocolVersion"]) == 1,
              let rawID = info["requestId"] as? String, let id = UUID(uuidString: rawID),
              let entry = pending[id], entry.dispatched,
              Self.number(info["issuedAt"]) == Double(entry.request.issuedAt),
              Self.number(info["volumeDeltaPercent"]) == Double(entry.request.action.percentagePoints),
              let state = info["state"] as? String,
              let reason = info["reason"] as? String, reason.utf8.count <= 160,
              let capabilities = info["capabilities"] as? [String], capabilities.count <= 16,
              capabilities.allSatisfy({ $0.utf8.count <= 80 }),
              capabilities.contains(Self.receiptCapability) else { return }
        guard clock.now < entry.deadline else { expire(); return }
        guard inputAllowed(entry.step.source), generations[entry.step.source] == entry.generation else {
            cancel(source: entry.step.source)
            return
        }
        switch state {
        case "accepted":
            onDiagnostic?("YouTube volume accepted id=\(id) source=\(entry.step.source.displayName); player unconfirmed")
        case "confirmed":
            guard capabilities.contains(Self.playerCapability),
                  let volume = Self.number(info["volumePercent"]), (0...100).contains(volume),
                  let muted = Self.boolean(info["muted"]), let paused = Self.boolean(info["paused"]) else { return }
            finish(id, outcome: .confirmed(.init(volumePercent: volume, muted: muted, paused: paused)))
        case "rejected", "unavailable":
            finish(id, outcome: .notSent(reason))
        case "unconfirmed":
            finish(id, outcome: .unconfirmed(reason))
        default:
            return
        }
    }

    private struct Pending {
        let request: Request
        let step: WheelChordStateMachine.Step
        let generation: UUID
        let context: InputContext
        let deadline: TimeInterval
        var dispatched = false
    }

    private static let maximumAge: TimeInterval = 2
    static let reply = Notification.Name("com.ethansk.agenticmouse.youtube.volumeResult")
    static let receiptCapability = "youtubeVolumeReceiptsV1"
    static let playerCapability = "youtubePlayerVolumeV1"
    private static let replyKeys: Set<String> = ["protocolVersion", "requestId", "issuedAt",
        "volumeDeltaPercent", "state", "reason", "capabilities", "volumePercent", "muted", "paused"]
    private let scheduler: TickScheduler
    private let clock: MonotonicClock
    private let wallTime: () -> TimeInterval
    private let inputAllowed: (MouseSource) -> Bool
    private let hasActiveVolumeHold: (MouseSource) -> Bool
    private let inputContext: () -> InputContext?
    private let enqueue: (@escaping () -> Void) -> Void
    private let post: @MainActor (Request) -> Bool
    private let notificationCenter: DistributedNotificationCenter?
    private var observer: NSObjectProtocol?
    private var generations: [MouseSource: UUID] = [:]
    private var pending: [UUID: Pending] = [:]

    private func dispatch(_ id: UUID) {
        guard var entry = pending[id], !entry.dispatched else { return }
        // Preserve the old held-button route during unrelated typing. Only a
        // step surviving release needs the captured foreground/input comparison;
        // the original generation, session/mode and expiry still apply to both.
        // Found and fixed by GPT-6.1 Sol.
        guard inputAllowed(entry.step.source), generations[entry.step.source] == entry.generation,
              hasActiveVolumeHold(entry.step.source) || inputContext() == entry.context else {
            finish(id, outcome: .notSent("input-context-changed"))
            return
        }
        guard clock.now < entry.deadline else { expire(); return }
        // Set before posting: a synchronous injected receiver can answer immediately. — GPT-6.1 Sol
        entry.dispatched = true
        pending[id] = entry
        if !post(entry.request) { finish(id, outcome: .notSent("notification-failed")); return }
        onDiagnostic?("YouTube volume dispatched id=\(id) source=\(entry.step.source.displayName) delta=\(entry.request.action.percentagePoints)")
    }

    private func expire() {
        let expired = pending.filter { clock.now >= $0.value.deadline }.map(\.key)
        for id in expired {
            let dispatched = pending[id]?.dispatched == true
            finish(id, outcome: dispatched ? .unconfirmed("receipt-timeout") : .notSent("stale-request"))
        }
    }

    private func finish(_ id: UUID, outcome: Outcome) {
        guard let entry = pending.removeValue(forKey: id) else { return }
        stopTimerIfIdle()
        onDiagnostic?("YouTube volume result id=\(id) source=\(entry.step.source.displayName) outcome=\(outcome)")
        onCompletion?(entry.step.source, entry.step, outcome)
    }

    private func stopTimerIfIdle() {
        if pending.isEmpty { scheduler.stop() }
    }

    private static func number(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
              number.doubleValue.isFinite else { return nil }
        return number.doubleValue
    }

    private static func boolean(_ value: Any?) -> Bool? {
        guard let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else { return nil }
        return number.boolValue
    }

    deinit {
        if let observer { notificationCenter?.removeObserver(observer) }
    }
}
