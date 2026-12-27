import Darwin
import Foundation
import ScimitarKit

enum KarabinerModeBridgeError: Error, CustomStringConvertible {
    case commandLineUnavailable
    case commandLineFailed(Int32)
    case commandLineTimedOut
    case commandLineAcknowledgementMissing
    case socketPathOccupied(String)
    case systemCall(String, Int32)

    var description: String {
        switch self {
        case .commandLineUnavailable:
            return "Karabiner command-line tool is unavailable"
        case .commandLineFailed(let status):
            return "Karabiner variable update failed with status \(status)"
        case .commandLineTimedOut:
            return "Karabiner variable update exceeded its execution deadline"
        case .commandLineAcknowledgementMissing:
            return "Karabiner did not acknowledge the exact variable update"
        case .socketPathOccupied(let path):
            return "another user-command receiver owns \(path)"
        case .systemCall(let name, let code):
            return "\(name) failed with errno \(code)"
        }
    }
}

/// Renews the absolute Karabiner expiry while the proof HUD is alive.
/// Spawning the CLI happens on a serialized background queue on a two-second
/// heartbeat, never per button press or on the AppKit main thread.
final class KarabinerCLIModeLease: SessionSecurityLease {
    static let defaultVariableName = "agentic_mouse_color_proof_expires_at"
    static var commandLinePath: String {
        resolveCommandLinePath(isExecutable: FileManager.default.isExecutableFile(atPath:))
    }

    /// Prefer Karabiner 17's app-bundled CLI, retaining support for 16 and earlier.
    /// A fresh lookup on each lease write also survives an in-place Karabiner update.
    /// Found by GPT-6.1 Sol; independently confirmed by coordinating agent (model unverified).
    /// Fixed by GPT-6.1 Sol. — GPT-6.1 Sol
    static func resolveCommandLinePath(isExecutable: (String) -> Bool) -> String {
        let currentPath = "/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
        let legacyPath = "/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"
        return isExecutable(currentPath) ? currentPath : legacyPath
    }

    private let leaseDurationMilliseconds: Int64
    private let variableName: String
    private let executablePath: () -> String
    private let updateVariables: (String, [String: Int64]) throws -> Void
    private let processQueue = DispatchQueue(label: "com.ethansk.agentic-mouse.karabiner-variable-writer")
    private let stateLock = NSLock()
    private var generation: UInt64 = 0
    private var active = false
    private var latestRequest: UInt64 = 0

    /// Delivered on the main queue only for the currently active generation.
    var onFailure: ((Error) -> Void)?

    init(
        leaseDuration: TimeInterval,
        variableName: String = KarabinerCLIModeLease.defaultVariableName,
        executablePath: @escaping () -> String = { KarabinerCLIModeLease.commandLinePath },
        updateVariables: @escaping (String, [String: Int64]) throws -> Void = {
            try KarabinerCLIVariableUpdate.run(executablePath: $0, variables: $1)
        }
    ) {
        leaseDurationMilliseconds = Int64(max(1, leaseDuration) * 1_000)
        self.variableName = variableName
        self.executablePath = executablePath
        self.updateVariables = updateVariables
    }

    func activate() throws {
        try beginActivation(whenWritten: nil)
    }

    func activate(whenWritten: @escaping @MainActor () -> Void) throws {
        try beginActivation(whenWritten: whenWritten)
    }

    private func beginActivation(whenWritten: (@MainActor () -> Void)?) throws {
        let token = stateLock.withLock {
            generation &+= 1
            active = true
            return generation
        }
        try enqueue(generation: token, reportsFailure: true, sessionEdge: true, whenWritten: whenWritten)
    }

    func renew() throws {
        let token = stateLock.withLock { generation }
        try enqueue(generation: token, reportsFailure: true)
    }

    func deactivate() {
        let token = stateLock.withLock {
            generation &+= 1
            active = false
            return generation
        }
        try? enqueue(generation: token, reportsFailure: false, sessionEdge: true)
    }

    private func nextExpiry() -> Int64 {
        Int64((Date().timeIntervalSince1970 * 1_000).rounded()) + leaseDurationMilliseconds
    }

    private func enqueue(
        generation: UInt64,
        reportsFailure: Bool,
        sessionEdge: Bool = false,
        whenWritten: (@MainActor () -> Void)? = nil
    ) throws {
        let commandLinePath = executablePath()
        guard FileManager.default.isExecutableFile(atPath: commandLinePath) else {
            throw KarabinerModeBridgeError.commandLineUnavailable
        }

        let request = stateLock.withLock { () -> UInt64? in
            guard self.generation == generation, active == reportsFailure else { return nil }
            latestRequest &+= 1
            return latestRequest
        }
        guard let request else { return }

        processQueue.async { [weak self] in
            guard let self else { return }
            // Never replay expired heartbeats or an old unlock after lock/activation changes.
            // Compute the expiry only when this latest write starts. Found and fixed by GPT-6.1 Sol.
            let current = self.stateLock.withLock {
                self.generation == generation && self.latestRequest == request
            }
            guard current else { return }
            do {
                let expiry = reportsFailure ? self.nextExpiry() : 0
                var values = [self.variableName: expiry]
                // Discard pending app switches, media clicks and tab chords across sessions.
                // Reset on both edges in case the previous clear never landed. Never on renew.
                if sessionEdge && self.variableName == SessionSecurityController.variableName {
                    for source in ["corsair", "razer"] {
                        values["agentic_mouse_\(source)_side_11_switch_app_pending"] = 0
                        values["agentic_mouse_\(source)_wheel_play_pause_pending"] = 0
                        values["agentic_mouse_\(source)_codex_close_tab_pending"] = 0
                    }
                }
                try self.updateVariables(commandLinePath, values)
                if let whenWritten {
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.stateLock.withLock({
                            self.active && self.generation == generation
                        }) else { return }
                        // The absolute expiry belongs to this write. A delayed main
                        // queue must not reopen mouse input using an expired lease.
                        guard Double(expiry) > Date().timeIntervalSince1970 * 1_000 else {
                            self.onFailure?(KarabinerModeBridgeError.commandLineTimedOut)
                            return
                        }
                        whenWritten()
                    }
                }
            } catch {
                guard reportsFailure else { return }
                let isCurrent = self.stateLock.withLock {
                    self.active && self.generation == generation
                }
                guard isCurrent else { return }
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    guard self.stateLock.withLock({ self.active && self.generation == generation }) else { return }
                    self.onFailure?(error)
                }
            }
        }
    }
}

/// Bounds each CLI child; cold capability discovery is a separate finite read.
/// Shared by mode/session and Floating Mouse leases. Found by GPT-6.1 Sol and the
/// coordinating agent (model unverified). Fixed by GPT-6.1 Sol. — GPT-6.1 Sol
enum KarabinerCLIVariableUpdate {
    static func run(
        executablePath: String,
        variables: [String: Int64],
        timeout: TimeInterval = 1,
        supportsAcknowledgedInput: Bool? = nil
    ) throws {
        let payload = try JSONSerialization.data(withJSONObject: variables, options: [.sortedKeys])
        let acknowledged = try supportsAcknowledgedInput ?? supportsAcknowledgements(
            executablePath: executablePath, timeout: timeout
        )
        let result = try runProcess(
            executablePath: executablePath,
            arguments: acknowledged
                ? ["--set-variables-from-stdin", "--verbose"]
                : ["--silent", "--set-variables", String(decoding: payload, as: UTF8.self)],
            input: acknowledged ? payload + Data([10]) : nil,
            expectedAcknowledgement: acknowledged ? payload + Data([10]) : nil,
            timeout: timeout
        )
        if acknowledged {
            // The vendor emits this object only after its daemon completed the write.
            // A stuck CLI destructor is not a failed lease: still reap that exact child.
            // Found by GPT-6.2 Astra; narrowed and fixed by GPT-6.1 Sol.
            guard result.acknowledged, !result.outputExceededLimit else {
                if result.timedOut { throw KarabinerModeBridgeError.commandLineTimedOut }
                throw KarabinerModeBridgeError.commandLineAcknowledgementMissing
            }
        } else {
            if result.timedOut { throw KarabinerModeBridgeError.commandLineTimedOut }
            guard result.status == 0 else {
                throw KarabinerModeBridgeError.commandLineFailed(result.status)
            }
        }
    }

    // Probe without writing anything; never replay an uncertain variable write on another route.
    // Cache by file identity so an in-place vendor update is discovered. — GPT-6.1 Sol
    private static func supportsAcknowledgements(executablePath: String, timeout: TimeInterval) throws -> Bool {
        let attributes = try FileManager.default.attributesOfItem(atPath: executablePath)
        let identity = "\(executablePath):\(attributes[.systemNumber] ?? ""):"
            + "\(attributes[.systemFileNumber] ?? ""):\(attributes[.size] ?? ""):"
            + "\(attributes[.modificationDate] ?? "")"
        if let cached = capabilityLock.withLock({ capabilities[identity] }) { return cached }
        let result = try runProcess(executablePath: executablePath, arguments: ["--help"], timeout: timeout)
        guard !result.timedOut else { throw KarabinerModeBridgeError.commandLineTimedOut }
        guard !result.outputExceededLimit, result.status == 0 || result.status == 1 else {
            throw KarabinerModeBridgeError.commandLineFailed(result.status)
        }
        let supported = String(decoding: result.output, as: UTF8.self).contains("--set-variables-from-stdin")
        capabilityLock.withLock { capabilities[identity] = supported }
        return supported
    }

    // Keep acknowledgement reads, child lifetime and output within the same original deadline.
    // Never read to EOF: the defect being repaired is a child that can stay alive at teardown.
    // — GPT-6.1 Sol
    private static func runProcess(
        executablePath: String,
        arguments: [String],
        input: Data? = nil,
        expectedAcknowledgement: Data? = nil,
        timeout: TimeInterval
    ) throws -> ProcessResult {
        let process = Process()
        process.environment = ChildProcessEnvironment.minimal
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let inputPipe = input.map { _ in Pipe() }
        if let input, let inputPipe {
            // A single atomic pipe-sized frame can be preloaded without waiting for a child.
            guard input.count <= Int(PIPE_BUF) else {
                throw KarabinerModeBridgeError.commandLineAcknowledgementMissing
            }
            try inputPipe.fileHandleForWriting.write(contentsOf: input)
            try inputPipe.fileHandleForWriting.close()
            process.standardInput = inputPipe
        } else {
            process.standardInput = FileHandle.nullDevice
        }
        let descriptor = output.fileHandleForReading.fileDescriptor
        let flags = fcntl(descriptor, F_GETFL)
        guard flags >= 0, fcntl(descriptor, F_SETFL, flags | O_NONBLOCK) == 0 else {
            throw KarabinerModeBridgeError.systemCall("configure CLI output", errno)
        }
        let exited = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in exited.signal() }
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        try process.run()
        try? output.fileHandleForWriting.close()
        try? inputPipe?.fileHandleForReading.close()
        var result = ProcessResult()
        var buffer = [UInt8](repeating: 0, count: 4096)
        var observedExit = false
        while true {
            var reachedEOF = false
            while true {
                let count = Darwin.read(descriptor, &buffer, buffer.count)
                if count > 0 {
                    guard result.output.count + count <= 65_536 else {
                        result.outputExceededLimit = true
                        break
                    }
                    result.output.append(contentsOf: buffer.prefix(count))
                    if ProcessInfo.processInfo.systemUptime <= deadline,
                       result.output == expectedAcknowledgement {
                        result.acknowledged = true
                    } else {
                        result.acknowledged = false
                    }
                } else if count == 0 {
                    reachedEOF = true
                    break
                } else if errno != EINTR {
                    break
                }
            }
            if result.outputExceededLimit || observedExit { break }
            if !process.isRunning {
                // ACK+exit can happen after EAGAIN. Drain once after observing exit;
                // the original deadline/cap still apply, with no EOF wait or replay.
                // Found by GPT-6.1 Sol and Claude Opus 5.5. Fixed by GPT-6.1 Sol.
                observedExit = true
                continue
            }
            let remaining = deadline - ProcessInfo.processInfo.systemUptime
            if remaining <= 0 { result.timedOut = true; break }
            if reachedEOF {
                result.timedOut = exited.wait(timeout: .now() + remaining) == .timedOut
                break
            }
            var event = pollfd(fd: descriptor, events: Int16(POLLIN | POLLHUP), revents: 0)
            let wait = poll(&event, 1, Int32(min(remaining * 1000, Double(Int32.max)).rounded(.up)))
            if wait < 0, errno != EINTR { break }
        }
        if process.isRunning {
            // Only this owned child is signalled; the vendor daemon/app are never touched.
            process.terminate()
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
        process.waitUntilExit()
        result.status = process.terminationStatus
        return result
    }

    private struct ProcessResult {
        var output = Data()
        var status: Int32 = 0
        var timedOut = false
        var acknowledged = false
        var outputExceededLimit = false
    }

    private static let capabilityLock = NSLock()
    private static var capabilities: [String: Bool] = [:]
}

/// Ethan's 11 + wheel click is already complete when Karabiner
/// sees the second press. Never reclassify it using delivery time. — GPT-6.3 Astra
struct NextWindowCommand: Decodable {
    let source: MouseSource
    private let command: String
    private let physicalCell: PhysicalCell
    private let closesChooser: Bool?

    private enum CodingKeys: String, CodingKey {
        case command, source
        case physicalCell = "physical_cell"
        case closesChooser = "closes_chooser"
    }

    /// While the app chooser is open, Command–grave moves its selection instead
    /// of the window. Give macOS a moment to close it. A click before the
    /// chooser opens has nothing to wait for. — Claude Opus 5.6
    var settle: TimeInterval { closesChooser == true ? 0.06 : 0 }

    static func decode(_ data: Data) -> Self? {
        guard let value = try? JSONDecoder().decode(Self.self, from: data),
              value.command == "agentic_mouse_next_window",
              value.physicalCell == .switchApp, value.source.isPhysicalAdapter else { return nil }
        return value
    }

    func action(inDefaultMode: Bool, inputAge: TimeInterval) -> ModeUtilityAction? {
        guard inDefaultMode, (0...0.5).contains(inputAge) else { return nil }
        return .cycleCurrentAppWindows
    }
}

/// Receives Karabiner 16 `send_user_command` payloads over its documented
/// UNIX datagram endpoint. A lock marker prevents this app from stealing a
/// socket owned by another user-command server; only its own stale crash socket
/// is reclaimed.
final class KarabinerUserCommandReceiver {
    typealias Handler = (Data, TimeInterval) -> Void

    static var defaultSocketPath: String {
        "/Library/Application Support/org.pqrs/tmp/user/\(geteuid())/user_command_receiver.sock"
    }

    private let socketPath: String
    private let queue = DispatchQueue(label: "com.ethansk.agentic-mouse.karabiner-user-command")
    private let queueKey = DispatchSpecificKey<Void>()
    private var socketFD: Int32 = -1
    private var lockFD: Int32 = -1
    private var source: DispatchSourceRead?
    private var boundIdentity: SocketIdentity?

    struct SocketIdentity: Equatable {
        let device: dev_t
        let inode: ino_t
        let user: uid_t
        let type: mode_t
    }

    init(socketPath: String = KarabinerUserCommandReceiver.defaultSocketPath) {
        self.socketPath = socketPath
        queue.setSpecific(key: queueKey, value: ())
    }

    deinit { stop() }

    func start(handler: @escaping Handler) throws {
        guard socketFD < 0 else { return }
        let lockPath = socketPath + ".agentic-mouse.lock"
        let lockExisted = FileManager.default.fileExists(atPath: lockPath)

        let openedLock = open(lockPath, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard openedLock >= 0 else {
            throw KarabinerModeBridgeError.systemCall("open lock", errno)
        }
        guard flock(openedLock, LOCK_EX | LOCK_NB) == 0 else {
            let code = errno
            close(openedLock)
            throw KarabinerModeBridgeError.systemCall("lock receiver", code)
        }
        _ = fchmod(openedLock, S_IRUSR | S_IWUSR)
        lockFD = openedLock

        if FileManager.default.fileExists(atPath: socketPath) {
            let recordedIdentity = Self.recordedSocketIdentity(from: openedLock)
            guard lockExisted,
                  let currentIdentity = Self.socketIdentity(at: socketPath),
                  let recordedIdentity,
                  (currentIdentity == recordedIdentity || Self.isRebootOrphan(
                      at: socketPath,
                      recorded: recordedIdentity,
                      current: currentIdentity
                  ))
            else {
                releaseLock(removeMarker: !lockExisted)
                throw KarabinerModeBridgeError.socketPathOccupied(socketPath)
            }
            unlink(socketPath)
        }

        do {
            socketFD = try Self.bindDatagramSocket(path: socketPath)
            _ = chmod(socketPath, S_IRUSR | S_IWUSR)
            guard let identity = Self.socketIdentity(at: socketPath) else {
                let code = errno == 0 ? ENOENT : errno
                close(socketFD)
                socketFD = -1
                unlink(socketPath)
                throw KarabinerModeBridgeError.systemCall("inspect bound socket", code)
            }
            boundIdentity = identity
            try Self.record(identity, in: openedLock)
            let existingFlags = fcntl(socketFD, F_GETFL)
            _ = fcntl(socketFD, F_SETFL, existingFlags | O_NONBLOCK)
        } catch {
            if socketFD >= 0 {
                close(socketFD)
                socketFD = -1
            }
            if let boundIdentity,
               Self.socketIdentity(at: socketPath) == boundIdentity {
                unlink(socketPath)
            }
            self.boundIdentity = nil
            releaseLock(removeMarker: true)
            throw error
        }

        let boundFD = socketFD
        let readSource = DispatchSource.makeReadSource(fileDescriptor: socketFD, queue: queue)
        readSource.setEventHandler { [weak self] in
            self?.receiveAvailable(from: boundFD, handler: handler)
        }
        readSource.setCancelHandler { close(boundFD) }
        readSource.resume()
        source = readSource
    }

    func stop() {
        let cleanup = { [self] in
            let ownedSocket = socketFD >= 0
            if let source {
                source.setEventHandler {}
                source.cancel()
                self.source = nil
            } else if socketFD >= 0 {
                close(socketFD)
            }
            socketFD = -1
            if ownedSocket,
               let boundIdentity,
               Self.socketIdentity(at: socketPath) == boundIdentity {
                unlink(socketPath)
            }
            boundIdentity = nil
            releaseLock(removeMarker: ownedSocket)
        }
        if DispatchQueue.getSpecific(key: queueKey) != nil {
            cleanup()
        } else {
            queue.sync(execute: cleanup)
        }
    }

    var isHealthy: Bool {
        let inspect = { [self] in
            guard socketFD >= 0, source != nil, let boundIdentity else { return false }
            return Self.socketIdentity(at: socketPath) == boundIdentity
        }
        if DispatchQueue.getSpecific(key: queueKey) != nil {
            return inspect()
        }
        return queue.sync(execute: inspect)
    }

    private func receiveAvailable(from fd: Int32, handler: @escaping Handler) {
        var buffer = [UInt8](repeating: 0, count: 32 * 1_024)
        while true {
            let count = recv(fd, &buffer, buffer.count, 0)
            if count > 0 {
                let inputTime = ProcessInfo.processInfo.systemUptime // A stalled UI thread must not inflate a mouse hold; timestamp ingress on the dedicated receive queue before dispatch. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
                var end = count
                if end > 0, buffer[end - 1] == 0x0A { end -= 1 }
                if end > 0, buffer[end - 1] == 0x0D { end -= 1 }
                guard end > 0 else { continue }
                let data = Data(buffer[0..<end])
                DispatchQueue.main.async { handler(data, inputTime) }
                continue
            }
            if count < 0, errno == EINTR { continue }
            if count < 0, errno == EAGAIN || errno == EWOULDBLOCK { return }
            return
        }
    }

    private func releaseLock(removeMarker: Bool) {
        guard lockFD >= 0 else { return }
        _ = flock(lockFD, LOCK_UN)
        close(lockFD)
        lockFD = -1
        if removeMarker { unlink(socketPath + ".agentic-mouse.lock") }
    }

    static func socketIdentity(at path: String) -> SocketIdentity? {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        return SocketIdentity(
            device: info.st_dev,
            inode: info.st_ino,
            user: info.st_uid,
            type: info.st_mode & S_IFMT
        )
    }

    private static func record(_ identity: SocketIdentity, in fileDescriptor: Int32) throws {
        let payload = "\(identity.device) \(identity.inode) \(identity.user) \(identity.type)\n"
        let data = Data(payload.utf8)
        guard ftruncate(fileDescriptor, 0) == 0,
              lseek(fileDescriptor, 0, SEEK_SET) == 0
        else {
            throw KarabinerModeBridgeError.systemCall("prepare receiver marker", errno)
        }
        let written = data.withUnsafeBytes { bytes in
            Darwin.write(fileDescriptor, bytes.baseAddress, bytes.count)
        }
        guard written == data.count else {
            throw KarabinerModeBridgeError.systemCall("write receiver marker", errno)
        }
        _ = fsync(fileDescriptor)
    }

    private static func recordedSocketIdentity(from fileDescriptor: Int32) -> SocketIdentity? {
        guard lseek(fileDescriptor, 0, SEEK_SET) == 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: 256)
        let count = Darwin.read(fileDescriptor, &bytes, bytes.count)
        guard count > 0,
              let value = String(bytes: bytes[0..<count], encoding: .utf8)
        else { return nil }
        let fields = value.split(whereSeparator: { $0 == " " || $0 == "\n" })
        guard fields.count == 4,
              let device = dev_t(fields[0]),
              let inode = ino_t(fields[1]),
              let user = uid_t(fields[2]),
              let type = mode_t(fields[3])
        else { return nil }
        return SocketIdentity(device: device, inode: inode, user: user, type: type)
    }

    /// The temporary socket can survive a reboot while macOS assigns its
    /// volume a new st_dev. Reclaim it only when the marker still identifies
    /// the same inode, owner and socket type, and a datagram connect proves
    /// that no process is listening. A live or ambiguous socket stays intact.
    private static func isRebootOrphan(
        at path: String,
        recorded: SocketIdentity,
        current: SocketIdentity
    ) -> Bool {
        guard recorded.device != current.device,
              recorded.inode == current.inode,
              recorded.user == current.user,
              current.user == geteuid(),
              recorded.type == S_IFSOCK,
              current.type == S_IFSOCK
        else { return false }

        guard connectionError(at: path) == ECONNREFUSED else { return false }
        return socketIdentity(at: path) == current
    }

    /// Connecting a datagram socket sends no command and never removes the endpoint.
    static func connectionError(at path: String) -> Int32? {
        let fd = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard fd >= 0 else { return errno }
        defer { close(fd) }

        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let capacity = MemoryLayout.size(ofValue: address.sun_path)
        guard path.utf8CString.count <= capacity else { return ENAMETOOLONG }
        path.withCString { source in
            withUnsafeMutablePointer(to: &address.sun_path) { pointer in
                pointer.withMemoryRebound(to: CChar.self, capacity: capacity) { destination in
                    strncpy(destination, source, capacity - 1)
                    destination[capacity - 1] = 0
                }
            }
        }
        let result = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                Darwin.connect(fd, sockaddrPointer, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        return result == 0 ? nil : errno
    }

    private static func bindDatagramSocket(path: String) throws -> Int32 {
        let fd = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard fd >= 0 else {
            throw KarabinerModeBridgeError.systemCall("socket", errno)
        }

        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let capacity = MemoryLayout.size(ofValue: address.sun_path)
        guard path.utf8CString.count <= capacity else {
            close(fd)
            throw KarabinerModeBridgeError.systemCall("socket path", ENAMETOOLONG)
        }
        path.withCString { source in
            withUnsafeMutablePointer(to: &address.sun_path) { pointer in
                pointer.withMemoryRebound(to: CChar.self, capacity: capacity) { destination in
                    strncpy(destination, source, capacity - 1)
                    destination[capacity - 1] = 0
                }
            }
        }

        let result = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                Darwin.bind(fd, sockaddrPointer, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard result == 0 else {
            let code = errno
            close(fd)
            throw KarabinerModeBridgeError.systemCall("bind", code)
        }
        return fd
    }
}
