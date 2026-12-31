import Foundation
import Darwin

/// Same-user feedback lets the receiver suppress cursor output only while
/// Agentic Mouse actually owns a persistent wand HUD. Never trust a stale lease.
enum WandContextSender {
    struct Status: Equatable {
        let active: Bool
        var movableWindows: [Int] = []
        var releasedAdjustment: String?
        var appMode: String?
        var reviewMode: String?
        var reviewSelection: String?
        var screenshotActive = false
        var switchAppAdjusting = false
    }

    /// The receiver verifies our app on the same lane as live Bluetooth
    /// input. Don't send hundreds of identical replies a second while Ethan
    /// circles with the HUD open. The existing 250 ms watchdog still keeps
    /// the 800 ms lease fresh. Changes, exits and failed writes never wait.
    struct Heartbeat {
        private var last: Status?
        private var sentAt: TimeInterval = 0

        mutating func publish(_ status: Status, now: TimeInterval = ProcessInfo.processInfo.systemUptime,
                              deliver: (Status) -> Bool = { WandContextSender.send($0) }) {
            if status.active, status == last, now >= sentAt, now - sentAt < 0.2 { return }
            last = deliver(status) ? status : nil
            sentAt = now
        }
    }

    /// `switchAppAdjusting` is true only while home Switch App is in dotted
    /// mode with Command held by our key owner and a live unheld wand stream,
    /// so the receiver may continue it with circular winding.
    /// Older receivers ignore the extra key.
    // One release sends this request once. A context heartbeat never repeats it.
    @discardableResult
    static func send(_ status: Status, beginHandwriting: Bool = false) -> Bool {
        deliver([
                "version": 1, "active": status.active, "movableWindows": Array(status.movableWindows.prefix(8)),
                "releasedAdjustment": status.releasedAdjustment ?? "", "beginHandwriting": beginHandwriting,
                "appMode": status.appMode ?? "", "reviewMode": status.reviewMode ?? "",
                "reviewSelection": status.reviewSelection ?? "", "screenshotActive": status.screenshotActive,
                "switchAppAdjusting": status.active && status.switchAppAdjusting,
                "pid": getpid(), "sentAt": Date().timeIntervalSince1970
        ])
    }

    /// A distinct envelope makes these one-shot hints invisible to legacy
    /// receivers. No heartbeat, window update, or retry on a busy socket.
    static func highlight(id: String, sequence: Int) {
        _ = deliver(["version": 2, "highlight": id, "seq": sequence,
                     "pid": getpid(), "sentAt": Date().timeIntervalSince1970])
    }

    private static func deliver(_ packet: [String: Any]) -> Bool {
        let path=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/WandReceiver/context.sock").path
        var metadata=stat()
        guard lstat(path,&metadata)==0,metadata.st_uid==geteuid(),metadata.st_mode & S_IFMT == S_IFSOCK,
              metadata.st_mode & 0o077 == 0,
              let data = try? JSONSerialization.data(withJSONObject: packet) else { return false }
        let fd=socket(AF_UNIX,SOCK_DGRAM,0);guard fd>=0 else{return false};defer{close(fd)}
        _=fcntl(fd,F_SETFL,O_NONBLOCK)
        var address=sockaddr_un();address.sun_family=sa_family_t(AF_UNIX)
        let bytes=Array(path.utf8)+[0];guard bytes.count<=MemoryLayout.size(ofValue:address.sun_path) else{return false}
        withUnsafeMutableBytes(of:&address.sun_path){$0.copyBytes(from:bytes)}
        address.sun_len=UInt8(MemoryLayout<sockaddr_un>.size)
        return data.withUnsafeBytes {payload in
            withUnsafePointer(to:&address) {$0.withMemoryRebound(to:sockaddr.self,capacity:1) {
                sendto(fd,payload.baseAddress,data.count,0,$0,socklen_t(MemoryLayout<sockaddr_un>.size)) == data.count
            }}
        }
    }
}
