// Owns only the mouse-held Play lease; Better Git owns every repeated navigation step. — GPT-6.1 Sol
import Foundation
import ScimitarKit

/// Ethan's wheel-click “Play” after choosing an Eyes direction. There is no
/// navigation timer here: renew the extension's bounded lease, and let its
/// existing keyboard-review engine perform each step. — GPT-6.1 Sol
@MainActor
final class VSCodeStagePreviewPlayController {
    enum Action: String, Equatable {
        case next, previous, renew, stop
    }

    struct Packet: Equatable {
        let action: Action
        let source: MouseSource
        let id: String
        let atMs: Int64
    }

    typealias Sender = (Packet, @escaping (Bool) -> Void) -> Void
    private let scheduler: TickScheduler
    private let allowed: (MouseSource) -> Bool
    private let canSend: () -> Bool
    private let supportsFreshClicks: () -> Bool
    private let send: Sender
    private let uptime: () -> TimeInterval
    private let wallMilliseconds: () -> Int64
    private let makeID: () -> String
    private var lastWheel: [MouseSource: VSCodeStagePreviewDirection] = [:]
    private var session: Packet?
    private var lastRenewalUptime: TimeInterval?

    init(scheduler: TickScheduler = DispatchTickScheduler(),
         allowed: @escaping (MouseSource) -> Bool,
         canSend: @escaping () -> Bool = { true },
         supportsFreshClicks: @escaping () -> Bool = { false },
         send: @escaping Sender,
         uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         wallMilliseconds: @escaping () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000) },
         makeID: @escaping () -> String = { UUID().uuidString.lowercased() }) {
        self.scheduler = scheduler; self.allowed = allowed; self.canSend = canSend; self.send = send
        self.supportsFreshClicks = supportsFreshClicks
        self.uptime = uptime; self.wallMilliseconds = wallMilliseconds; self.makeID = makeID
    }

    func recordPreviewWheel(source: MouseSource, direction: VSCodeStagePreviewDirection, inputTime: TimeInterval) {
        // The physical hold owns this direction, including during host-proof refresh.
        // Found by GPT-6.2 Sol; fixed by GPT-6.1 Sol.
        guard source != .wand, allowed(source) else { cancel(source: source); return }
        guard inputTime >= 0, inputTime <= uptime() else { return }
        lastWheel[source] = direction
    }

    func lastDirection(for source: MouseSource) -> VSCodeStagePreviewDirection? { lastWheel[source] }

    /// A v2 host treats each fresh click as an idempotent start or direction update;
    /// older hosts keep the original one-start behavior. Found by GPT-6.2 Sol;
    /// fixed by GPT-6.1 Sol. — GPT-6.1 Sol
    @discardableResult
    func pressWheel(source: MouseSource, inputTime: TimeInterval) -> Bool {
        guard source != .wand, allowed(source) else { cancel(source: source); return false }
        // A newer wheel event may reach the main queue before this real click.
        // Use the current held direction; only the click itself has a delivery
        // deadline. Found and fixed by GPT-6.1 Sol.
        guard canSend(), let direction = lastWheel[source] else { return false }
        if let session {
            guard session.source == source else { return false }
            if !supportsFreshClicks() { return true }
        }
        let age = uptime() - inputTime
        guard age >= 0, age < Self.leaseDuration else { return false }
        let id = makeID()
        guard UUID(uuidString: id)?.uuidString.lowercased() == id,
              id.split(separator: "-")[2].first == "4", id != session?.id else { return false }
        let packet = Packet(action: direction == .next ? .next : .previous, source: source,
                            id: id, atMs: wallMilliseconds() - Int64(age * 1000))
        guard packet.atMs > 0 else { return false }
        session = packet
        lastRenewalUptime = uptime()
        send(packet) { [weak self] success in
            guard let self, self.session?.id == packet.id else { return }
            if !success { self.cancel(source: source, preservingHeldDirection: true) }
        }
        guard session?.id == packet.id else { return false }
        scheduler.start(interval: Self.renewalInterval) { [weak self] in self?.renew() }
        return true
    }

    /// Proof loss stops the Play lease without ending a still-live physical hold.
    /// Found by GPT-6.2 Sol; fixed by GPT-6.1 Sol. — GPT-6.1 Sol
    func cancel(source: MouseSource, preservingHeldDirection: Bool = false) {
        if !preservingHeldDirection || !allowed(source) { lastWheel[source] = nil }
        guard let current = session, current.source == source else { return }
        session = nil; lastRenewalUptime = nil; scheduler.stop()
        send(Packet(action: .stop, source: source, id: current.id, atMs: wallMilliseconds())) { _ in }
    }

    func cancelAll() {
        lastWheel.removeAll()
        if let source = session?.source { cancel(source: source) }
    }

    private func renew() {
        guard let current = session else { return }
        let now = uptime()
        guard allowed(current.source) else { cancel(source: current.source); return }
        guard canSend() else { cancel(source: current.source, preservingHeldDirection: true); return }
        guard let previous = lastRenewalUptime,
              now >= previous, now - previous < Self.leaseDuration else {
            // A stalled sender cannot revive an expired Play session when it resumes. — GPT-6.1 Sol
            cancel(source: current.source, preservingHeldDirection: true); return
        }
        let atMs = wallMilliseconds()
        guard atMs > current.atMs else { cancel(source: current.source, preservingHeldDirection: true); return }
        let packet = Packet(action: .renew, source: current.source, id: current.id, atMs: atMs)
        session = packet; lastRenewalUptime = now
        send(packet) { [weak self] success in
            guard let self, self.session?.id == packet.id else { return }
            if !success { self.cancel(source: packet.source, preservingHeldDirection: true) }
        }
    }

    private static let renewalInterval: TimeInterval = 0.25
    private static let leaseDuration: TimeInterval = 0.75
}
