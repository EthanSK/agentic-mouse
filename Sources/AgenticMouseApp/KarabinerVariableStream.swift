import Darwin
import Foundation
import ScimitarKit

/// One supported Karabiner stdin stream for Ethan's "expensive renewal mechanism".
/// The app alone renews the leases. The child has no timer and cannot extend one
/// if the app dies. All exchanges run on the same serial queue. — GPT-6.3 Astra
final class KarabinerVariableStream {
    static let queue = DispatchQueue(label: "com.ethansk.agentic-mouse.karabiner-variable-writer")
    static let shared = KarabinerVariableStream()

    private var connection: Connection?
    private var sequence: Int64 = 0

    // Give the final revoke a bounded opportunity to finish. On abrupt exit
    // macOS closes stdin and Karabiner still enforces the original expiry.
    static func finish() {
        let finished = DispatchSemaphore(value: 0)
        queue.async {
            shared.close()
            finished.signal()
        }
        _ = finished.wait(timeout: .now() + 0.35)
    }

    func close() { connection = nil }

    func send(path: String, identity: String, variables: [String: Int64], timeout: TimeInterval) throws {
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        // Two identical revocations must never be able to accept each other's
        // reply. One fixed, inert variable, never referenced by a mapping.
        sequence &+= 1
        var tagged = variables
        tagged["agentic_mouse_write_sequence"] = sequence
        var frame = try JSONSerialization.data(withJSONObject: tagged, options: [.sortedKeys])
        frame.append(10)
        guard frame.count <= Int(PIPE_BUF) else {
            throw KarabinerModeBridgeError.commandLineAcknowledgementMissing
        }
        do {
            if connection?.identity != identity || connection?.process.isRunning != true {
                close()
                connection = try Connection(path: path, identity: identity)
            }
            guard let connection else { throw KarabinerModeBridgeError.commandLineUnavailable }
            try connection.exchange(frame, deadline: deadline)
        } catch {
            // Do not replay a possibly delivered write. Only a fresh request
            // may create the next pipe, after the old child has been reaped.
            close()
            throw error
        }
    }

    private final class Connection {
        let identity: String
        let process = Process()
        let input = Pipe()
        let output = Pipe()

        init(path: String, identity: String) throws {
            self.identity = identity
            process.environment = ChildProcessEnvironment.minimal
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = ["--set-variables-from-stdin", "--verbose"]
            process.standardInput = input
            process.standardOutput = output
            process.standardError = FileHandle.nullDevice
            let writer = input.fileHandleForWriting.fileDescriptor
            guard fcntl(writer, F_SETNOSIGPIPE, 1) == 0 else {
                throw KarabinerModeBridgeError.systemCall("configure CLI input", errno)
            }
            for fd in [writer, output.fileHandleForReading.fileDescriptor] {
                let flags = fcntl(fd, F_GETFL)
                guard flags >= 0, fcntl(fd, F_SETFL, flags | O_NONBLOCK) == 0 else {
                    throw KarabinerModeBridgeError.systemCall("configure CLI pipe", errno)
                }
            }
            do { try process.run() }
            catch { throw KarabinerModeBridgeError.commandLineUnavailable }
            try? input.fileHandleForReading.close()
            try? output.fileHandleForWriting.close()
        }

        deinit {
            try? input.fileHandleForWriting.close()
            try? output.fileHandleForReading.close()
            guard process.processIdentifier > 0 else { return }
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            process.waitUntilExit()
        }

        func exchange(_ frame: Data, deadline: TimeInterval) throws {
            let reader = output.fileHandleForReading.fileDescriptor
            var event = pollfd(fd: reader, events: Int16(POLLIN), revents: 0)
            let missing = KarabinerModeBridgeError.commandLineAcknowledgementMissing
            guard poll(&event, 1, 0) == 0 else { throw missing }
            guard ProcessInfo.processInfo.systemUptime < deadline else {
                throw KarabinerModeBridgeError.commandLineTimedOut
            }
            // One atomic nonblocking write. A dead reader returns EPIPE, never SIGPIPE.
            let count = frame.withUnsafeBytes {
                Darwin.write(input.fileHandleForWriting.fileDescriptor, $0.baseAddress, $0.count)
            }
            guard count == frame.count else { throw missing }
            var reply = Data()
            var bytes = [UInt8](repeating: 0, count: frame.count + 1)
            while true {
                let remaining = deadline - ProcessInfo.processInfo.systemUptime
                guard remaining > 0 else { throw KarabinerModeBridgeError.commandLineTimedOut }
                let wait = poll(&event, 1, Int32(min(remaining * 1_000, Double(Int32.max)).rounded(.up)))
                if wait == 0 || (wait < 0 && errno == EINTR) { continue }
                guard wait > 0 else { throw missing }
                let n = Darwin.read(reader, &bytes, bytes.count)
                if n < 0 && (errno == EINTR || errno == EAGAIN) { continue }
                guard n > 0 else { throw missing }
                reply.append(contentsOf: bytes.prefix(n))
                guard frame.starts(with: reply) else { throw missing }
                if reply.count == frame.count {
                    guard ProcessInfo.processInfo.systemUptime <= deadline else {
                        throw KarabinerModeBridgeError.commandLineTimedOut
                    }
                    return
                }
            }
        }
    }
}
