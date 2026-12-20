import AppKit
import Darwin
import ScimitarKit
import Security

/// Hey Mac resolves the spoken name. The running Agentic Mouse owns all
/// placement, including constrained windows and subsequent drag restoration.
struct VoiceSnapRequest: Codable {
    let id: UUID
    let pid: pid_t
    let bundle: String
    let launched: Int64
    let side: String
    let sent: Double

    var placement: WindowSnapDirection? { WindowSnapDirection(rawValue: side) }
    var fresh: Bool { isFresh(Date().timeIntervalSince1970) }
    func isFresh(_ now: Double) -> Bool { (0...2.5).contains(now - sent) }
    func matches(pid: pid_t, bundle: String?, launch: Date?) -> Bool {
        guard self.pid > 0, self.pid == pid, !self.bundle.isEmpty, bundle == self.bundle,
              let launch else { return false }
        return Int64((launch.timeIntervalSince1970 * 1000).rounded()) == launched
    }
    @MainActor func currentTarget() -> Bool {
        guard let app = NSRunningApplication(processIdentifier: pid), !app.isTerminated,
              !app.isHidden, app.activationPolicy == .regular else { return false }
        return matches(pid: app.processIdentifier, bundle: app.bundleIdentifier, launch: app.launchDate)
    }
}

final class VoiceSnapServer {
    private let queue = DispatchQueue(label: "AgenticMouse.voice-snap")
    private var source: DispatchSourceRead?
    private var seen = [UUID: Double]() // worker only
    private static let path = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/AgenticMouse/voice-snap-v1.sock")

    /// The instance lock is held from before startup through shutdown. Only
    /// retire a stale socket in our directory, never a link or another file.
    @MainActor func start(allowed: @escaping @MainActor () -> Bool) -> Bool {
        let url = Self.path
        let dir = url.deletingLastPathComponent()
        do { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]) }
        catch { return false }
        var st = stat()
        guard lstat(dir.path, &st) == 0, st.st_uid == geteuid(),
              st.st_mode & S_IFMT == S_IFDIR, st.st_mode & 0o022 == 0, source == nil else { return false }
        if lstat(url.path, &st) == 0 {
            guard st.st_uid == geteuid(), st.st_mode & S_IFMT == S_IFSOCK, unlink(url.path) == 0 else { return false }
        } else if errno != ENOENT { return false }
        var address = sockaddr_un()
        let path = Array(url.path.utf8) + [0]
        guard path.count <= MemoryLayout.size(ofValue: address.sun_path) else { return false }
        address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        address.sun_family = sa_family_t(AF_UNIX)
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: path) }
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return false }
        let bound = withUnsafePointer(to: &address) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard bound == 0, chmod(url.path, 0o600) == 0, fcntl(fd, F_SETFD, FD_CLOEXEC) == 0,
              fcntl(fd, F_SETFL, O_NONBLOCK) == 0, listen(fd, 4) == 0 else { close(fd); return false }
        let listener = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue)
        listener.setCancelHandler { close(fd) }
        listener.setEventHandler { [weak self] in
            guard let self else { return }
            let client = accept(fd, nil, nil)
            guard client >= 0 else { return }
            defer { close(client) }
            self.receive(client, allowed: allowed)
        }
        source = listener
        listener.resume()
        return true
    }

    @MainActor func stop() {
        guard let source else { return }
        source.cancel()
        self.source = nil
        unlink(Self.path.path)
    }

    private func trusted(_ fd: Int32) -> Bool {
        var uid: uid_t = 0, gid: gid_t = 0
        var token = audit_token_t(), size = socklen_t(MemoryLayout<audit_token_t>.size)
        guard getpeereid(fd, &uid, &gid) == 0, uid == geteuid(),
              getsockopt(fd, SOL_LOCAL, LOCAL_PEERTOKEN, &token, &size) == 0,
              size == MemoryLayout<audit_token_t>.size else { return false }
        let attributes = [kSecGuestAttributeAudit: withUnsafeBytes(of: &token) { Data($0) }] as CFDictionary
        let policy = "anchor apple generic and identifier \"com.ethansk.HeyChat\" and certificate leaf[subject.OU] = \"T34G959ZG8\""
        var requirement: SecRequirement?, code: SecCode?
        return SecRequirementCreateWithString(policy as CFString, [], &requirement) == errSecSuccess &&
            requirement != nil && SecCodeCopyGuestWithAttributes(nil, attributes, [], &code) == errSecSuccess &&
            code.map { SecCodeCheckValidity($0, SecCSFlags(rawValue: kSecCSStrictValidate), requirement) == errSecSuccess } == true
    }

    private func receive(_ client: Int32, allowed: @escaping @MainActor () -> Bool) {
        var flag: Int32 = 1
        var timeout = timeval(tv_sec: 1, tv_usec: 0)
        guard fcntl(client, F_SETFD, FD_CLOEXEC) == 0, fcntl(client, F_SETFL, 0) == 0,
              setsockopt(client, SOL_SOCKET, SO_NOSIGPIPE, &flag, 4) == 0,
              setsockopt(client, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size)) == 0,
              trusted(client) else { return }
        var bytes = [UInt8](repeating: 0, count: 1024)
        var length = 0
        while length < bytes.count {
            let n = bytes.withUnsafeMutableBytes { recv(client, $0.baseAddress!.advanced(by: length), $0.count - length, 0) }
            guard n > 0 else { return }
            length += n
            if bytes[length - 1] == 10 { break }
        }
        guard bytes[length - 1] == 10, let request = try? JSONDecoder().decode(VoiceSnapRequest.self, from: Data(bytes.prefix(length))),
              request.fresh else { return }
        seen = seen.filter { Date().timeIntervalSince1970 - $0.value <= 2.5 }
        guard seen.count < 64, seen[request.id] == nil else { return }
        seen[request.id] = request.sent
        let result = Reply()
        DispatchQueue.main.async {
            guard allowed(), request.fresh else { result.finish("blocked"); return }
            if request.side == "check" { result.finish(AXIsProcessTrusted() ? "ready" : "blocked"); return }
            guard request.placement != nil else { result.finish("invalid"); return }
            WindowSnapController.shared.snapNamed(request, allowed: allowed) { outcome in
                switch outcome {
                case .unchanged, .moved: result.finish("ok")
                case .constrained: result.finish("constrained")
                case .noWindow: result.finish("noWindow")
                case .failed, .cancelled, .traversed: result.finish("failed")
                }
            }
        }
        guard result.done.wait(timeout: .now() + 3) == .success else { return }
        let reply = Data("\(request.id.uuidString) \(result.value)\n".utf8)
        _ = reply.withUnsafeBytes { send(client, $0.baseAddress, $0.count, 0) }
    }

    private final class Reply {
        let done = DispatchSemaphore(value: 0)
        var value = ""
        func finish(_ value: String) { self.value = value; done.signal() }
    }
}
