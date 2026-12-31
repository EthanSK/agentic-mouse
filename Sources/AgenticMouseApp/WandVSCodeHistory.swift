import AppKit
import Foundation

/// A Wand sideways drag is not a physical wheel press. Receiver checks the editor
/// under the press. The extension checks text fit before navigating. Never infer
/// that from a missing scrollbar here or send a fallback key. — GPT-6
struct WandVSCodeHistoryRequest: Decodable {
    enum Direction: String, Decodable { case back, forward }
    let command: String
    let version: Int
    let direction: Direction
    let id: UUID
    let pid: pid_t
    let windowNumber: CGWindowID
    let sentAt: Int64
    let viewportWidth: Int
    let lineHeight: Int

    private static let name = "agentic_mouse_wand_history"
    private static let marker = Data(name.utf8)
    static func decode(_ data: Data) -> Self? {
        guard data.count <= 256, data.range(of: marker) != nil,
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              Set(object.keys) == ["command","version","direction","id","pid","windowNumber","sentAt","viewportWidth","lineHeight"],
              let request = try? JSONDecoder().decode(Self.self, from: data),
              request.command == name, request.version == 1,
              request.pid > 0, request.windowNumber > 0, request.sentAt > 0,
              (1...65_535).contains(request.viewportWidth), (6...160).contains(request.lineHeight),
              request.id.uuidString == object["id"] as? String,
              request.id.uuid.6 >> 4 == 4, request.id.uuid.8 >> 6 == 2 else { return nil }
        return request
    }
}

@MainActor
final class WandVSCodeHistory {
    private var used: [UUID: Int64] = [:]
    private var boundary: TimeInterval = 0
    private let wallTime: () -> Int64
    private let uptime: () -> TimeInterval
    private let frontWindow: (pid_t) -> CGWindowID?

    init(wallTime: @escaping () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1_000) },
         uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         frontWindow: @escaping (pid_t) -> CGWindowID? = { pid in
             guard let rows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                         kCGNullWindowID) as? [[String:Any]] else { return nil }
             return rows.first { $0[kCGWindowLayer as String] as? Int == 0
                 && $0[kCGWindowOwnerPID as String] as? pid_t == pid }?[kCGWindowNumber as String] as? CGWindowID
         }) {
        self.wallTime = wallTime
        self.uptime = uptime
        self.frontWindow = frontWindow
    }

    func contextDidChange() {
        boundary = uptime()
    }

    /// Consume the ID even on a refused attempt. A duplicate must never get a
    /// second chance after a hold ends or a target comes back into focus.
    func handle(_ request: WandVSCodeHistoryRequest, received: TimeInterval,
                allowed: () -> Bool, bridge: VSCodeCommandBridge,
                completion: @escaping VSCodeCommandBridge.Completion) {
        let now = wallTime()
        used = used.filter { $0.value >= now - 250 }
        guard request.sentAt >= now - 250, request.sentAt <= now,
              used.count < 64, used[request.id] == nil else { return }
        used[request.id] = request.sentAt
        guard received > boundary, received <= uptime(), uptime() - received <= 0.250,
              allowed(), frontWindow(request.pid) == request.windowNumber else { return }
        // Check the target again at the existing allow-listed URL boundary.
        // No physical wheel lease, waiting, synthetic key or second attempt.
        bridge.performWandHistory(request, admit: {
            let sent = self.wallTime()
            return sent >= request.sentAt && sent - request.sentAt <= 250
                && self.uptime() - received <= 0.250 && received > self.boundary && allowed()
        }, completion: completion)
    }
}
