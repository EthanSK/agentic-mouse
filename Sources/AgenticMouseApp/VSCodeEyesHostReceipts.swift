// Read Better Git's per-activation receipts, then prove them against the running
// Code host set. Files are capability evidence, never installed-version guesses.
import AppKit
import Darwin
import Foundation
import ScimitarKit

struct VSCodeEyesHostProof: Equatable {
    struct ProcessIdentity: Equatable {
        let pid: Int32
        let startTime: String
        let path: String
    }
    let code: ProcessIdentity
    let hosts: [ProcessIdentity]
    var capabilities: Set<String> = []
    var receiptSnapshot: VSCodeEyesHostReceipts.Snapshot?
    var nativeProcesses: [NativeProcess] = []
    var codeChildren: Set<Int32> = []

    static func captureOwners(startsInEyes: Bool, applicationPID: Int32,
                              available: Self?) -> (input: Self?, cleanup: Self?) {
        let input = startsInEyes && available?.code.pid == applicationPID ? available : nil
        // Compatible current hosts may clean up a legacy BEGIN too. Capturing
        // this optional proof does not become a new legacy input requirement.
        // Found by GPT-6.1 Sol (Better Git owner); fixed by GPT-6.1 Sol.
        let cleanup = available?.code.pid == applicationPID ? available : nil
        return (input, cleanup)
    }

    /// Seconds+microseconds and exact executable/parent bind cleanup to the
    /// original kernel processes, independently of a revoked capability gate.
    struct NativeProcess: Equatable {
        let pid: Int32
        let parent: Int32
        let seconds: UInt64
        let microseconds: UInt64
        let path: String

        static func read(_ pid: Int32) -> Self? {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            guard pid > 1, proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size,
                  info.pbi_pid == UInt32(pid), info.pbi_start_tvsec > 0 else { return nil }
            var path = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
            guard proc_pidpath(pid, &path, UInt32(path.count)) > 0 else { return nil }
            return .init(pid: pid, parent: Int32(info.pbi_ppid), seconds: info.pbi_start_tvsec,
                         microseconds: info.pbi_start_tvusec, path: String(cString: path))
        }
    }

    var hasCurrentNativeProcesses: Bool {
        let identities = [code] + hosts
        return nativeProcesses.count == identities.count && !hosts.isEmpty
            && zip(nativeProcesses, identities).allSatisfy { captured, identity in
                captured.pid == identity.pid && captured.path == identity.path
                    && (captured.pid == code.pid || captured.parent == code.pid)
                    && NativeProcess.read(captured.pid) == captured
            }
    }

    /// Only the explicit non-Git cancel may use this evidence. Ordinary hold
    /// actions still require the currently admitted full all-host proof.
    func canCancelCapturedHold(in directory: URL = VSCodeEyesHostReceipts.directory) -> Bool {
        guard capabilities.contains(VSCodeNavigationCommand.immediateEyesCancelCapability),
              let receiptSnapshot, hasCurrentNativeProcesses else { return false }
        return VSCodeEyesHostReceipts.snapshot(directory) == receiptSnapshot && hasCurrentNativeProcesses
    }
}

enum VSCodeEyesHostReceipts {
    enum ReadFailure: Error, Equatable { case unqualified, processUnavailable, incompleteNativeSet }

    struct Target {
        let pid: Int32
        let appURL: URL
    }
    struct Receipt: Decodable {
        let schemaVersion: Int
        let extensionVersion: String
        let capabilities: [String]
        let activationId: String
        let hostPid: Int32
        let hostStartTime: String
        let codePid: Int32
        let codeStartTime: String

        static func decode(_ data: Data, filename: String) -> Self? {
            guard data.count <= 8192, let value = try? JSONDecoder().decode(Self.self, from: data),
                  value.schemaVersion == 1, value.hostPid > 1, value.codePid > 1,
                  value.hostPid != value.codePid, UUID(uuidString: value.activationId) != nil,
                  filename.lowercased() == "\(value.hostPid)-\(value.activationId).json".lowercased(),
                  value.capabilities.count <= 32,
                  value.capabilities.contains("atomic-default-eyes-begin-v2") else { return nil }
            let parts = value.extensionVersion.split(separator: ".", omittingEmptySubsequences: false)
            let version = parts.compactMap { Int($0) }
            guard parts.count == 3, version.count == 3, version.allSatisfy({ $0 >= 0 }),
                  !version.lexicographicallyPrecedes([1, 3, 2]),
                  normalize(value.hostStartTime).count <= 64, !normalize(value.hostStartTime).isEmpty,
                  normalize(value.codeStartTime).count <= 64, !normalize(value.codeStartTime).isEmpty else { return nil }
            return value
        }
    }

    struct FileStamp: Equatable {
        let device: dev_t
        let inode: ino_t
        let owner: uid_t
        let mode: mode_t
        let size: off_t
        let modifiedSeconds: Int
        let modifiedNanoseconds: Int
        let changedSeconds: Int
        let changedNanoseconds: Int

        init(_ value: stat) {
            device = value.st_dev; inode = value.st_ino; owner = value.st_uid
            mode = value.st_mode; size = value.st_size
            modifiedSeconds = value.st_mtimespec.tv_sec; modifiedNanoseconds = value.st_mtimespec.tv_nsec
            changedSeconds = value.st_ctimespec.tv_sec; changedNanoseconds = value.st_ctimespec.tv_nsec
        }
        static func read(_ path: String) -> Self? {
            var value = stat()
            return lstat(path, &value) == 0 ? Self(value) : nil
        }
    }

    struct Snapshot: Equatable {
        struct Entry: Equatable { let stamp: FileStamp; let data: Data? }
        let directoryDevice: dev_t
        let directoryInode: ino_t
        let entries: [String: Entry]
        var receipts: [Receipt] {
            entries.compactMap { name, entry in entry.data.flatMap { Receipt.decode($0, filename: name) } }
        }
    }

    /// One bounded, descriptor-checked snapshot of the complete JSON set.
    /// At most512 entries×8192 bytes; no subprocess, input or private editor text.
    /// Unsafe/stale files remain in identity evidence but never qualify a host.
    static func snapshot(_ directory: URL) -> Snapshot? {
        guard let before = FileStamp.read(directory.path), before.owner == getuid(),
              before.mode & mode_t(S_IFMT) == mode_t(S_IFDIR), before.mode & 0o777 == 0o700,
              let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil),
              files.count <= 512 else { return nil }
        var entries: [String: Snapshot.Entry] = [:]
        for file in files where file.pathExtension == "json" {
            guard let stamp = FileStamp.read(file.path) else { return nil }
            var data: Data?
            if stamp.owner == getuid(), stamp.mode & mode_t(S_IFMT) == mode_t(S_IFREG),
               stamp.mode & 0o777 == 0o600, stamp.size >= 0, stamp.size <= 8192 {
                let fd = open(file.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
                guard fd >= 0 else { return nil }
                defer { close(fd) }
                var info = stat()
                guard fstat(fd, &info) == 0, FileStamp(info) == stamp else { return nil }
                let bytes = FileHandle(fileDescriptor: fd, closeOnDealloc: false).readData(ofLength: 8193)
                guard bytes.count == Int(stamp.size), fstat(fd, &info) == 0,
                      FileStamp(info) == stamp else { return nil }
                data = bytes
            }
            guard FileStamp.read(file.path) == stamp else { return nil }
            entries[file.lastPathComponent] = .init(stamp: stamp, data: data)
        }
        guard FileStamp.read(directory.path) == before else { return nil }
        return .init(directoryDevice: before.device, directoryInode: before.inode, entries: entries)
    }

    /// A duplicate directory event may requalify the same proof without Code's
    /// expensive status helper, only when ALL receipt bytes/identities, children
    /// and original process lifetimes are unchanged. Unknown/change stays closed.
    static func unchangedProof(_ proof: VSCodeEyesHostProof, target: Target, directory: URL,
                               run: (URL, [String]) throws -> String) -> VSCodeEyesHostProof? {
        guard proof.code.pid == target.pid, let previous = proof.receiptSnapshot,
              proof.hasCurrentNativeProcesses, snapshot(directory) == previous,
              let graph = try? parents(run(URL(fileURLWithPath: "/bin/ps"), ["-axo", "pid=,ppid="])),
              Set(graph.compactMap { $0.value == target.pid ? $0.key : nil }) == proof.codeChildren,
              proof.hasCurrentNativeProcesses, snapshot(directory) == previous else { return nil }
        return proof
    }

    static let directory = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/BetterGit/active-hosts", isDirectory: true)

    static func normalize(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    static func processes(_ text: String) -> [Int32: VSCodeEyesHostProof.ProcessIdentity] {
        var result: [Int32: VSCodeEyesHostProof.ProcessIdentity] = [:]
        for line in text.split(separator: "\n") {
            let fields = line.split(maxSplits: 6, whereSeparator: { $0.isWhitespace })
            guard fields.count == 7, let pid = Int32(fields[0]), pid > 1 else { continue }
            // ps pads this final column even though splitting has reached its
            // limit. Remove only its leading padding; preserve spaces in paths.
            let path = String(fields[6].drop(while: { $0.isWhitespace }))
            result[pid] = .init(pid: pid, startTime: fields[1...5].joined(separator: " "), path: path)
        }
        return result
    }

    static func parents(_ text: String) -> [Int32: Int32]? {
        var result: [Int32: Int32] = [:]
        for line in text.split(separator: "\n") {
            let fields = line.split(whereSeparator: { $0.isWhitespace })
            guard fields.count == 2, let pid = Int32(fields[0]), pid >= 0,
                  let parent = Int32(fields[1]), parent >= 0,
                  result.updateValue(parent, forKey: pid) == nil else { return nil }
        }
        return result.isEmpty ? nil : result
    }

    /// Code's Unix diagnostic tree drops children that sort before their parent
    /// after PID wrap. Recover only missing hosts: every native renderer must
    /// still have its exact reported window, and every host still needs a receipt.
    /// Found independently by GPT-6.1 Sol and GPT-6.2 Sol; fixed by GPT-6.1 Sol.
    static func nativeHostPIDs(target: Target, status: String, parents: [Int32: Int32],
                               processes: [Int32: VSCodeEyesHostProof.ProcessIdentity]) -> [Int32]? {
        func rows(_ role: String) -> [(Int32, String)] {
            let regex = try! NSRegularExpression(pattern: "(?m)^.*?\\s(\\d+)\\s+\(role) \\[(\\d+)\\]")
            return regex.matches(in: status, range: NSRange(status.startIndex..., in: status)).compactMap {
                guard let pidRange = Range($0.range(at: 1), in: status),
                      let pid = Int32(status[pidRange]), pid > 1,
                      let windowRange = Range($0.range(at: 2), in: status) else { return nil }
                return (pid, String(status[windowRange]))
            }
        }
        let children = Set(parents.compactMap { $0.value == target.pid ? $0.key : nil })
        guard parents[target.pid] != nil, !children.isEmpty, children.count <= 256,
              Set(processes.keys) == children.union([target.pid]) else { return nil }
        func native(_ role: String) -> Set<Int32> {
            let path = target.appURL.path + "/Contents/Frameworks/Code Helper (\(role)).app/Contents/MacOS/Code Helper (\(role))"
            return children.filter { processes[$0]?.path == path }
        }
        let renderers = native("Renderer"), hosts = native("Plugin")
        let windows = rows("window"), reportedHosts = rows("extension-host")
        let windowIDs = Set(windows.map(\.1))
        guard !renderers.isEmpty, renderers.count <= 64, hosts.count == renderers.count,
              Set(windows.map(\.0)) == renderers, windows.count == renderers.count,
              windowIDs.count == windows.count,
              Set(reportedHosts.map(\.0)).count == reportedHosts.count,
              Set(reportedHosts.map(\.1)).count == reportedHosts.count,
              Set(reportedHosts.map(\.0)).isSubset(of: hosts),
              Set(reportedHosts.map(\.1)).isSubset(of: windowIDs) else { return nil }
        return hosts.sorted()
    }

    static func qualify(target: Target, hosts: [Int32], processes: [Int32: VSCodeEyesHostProof.ProcessIdentity], receipts: [Receipt]) -> VSCodeEyesHostProof? {
        guard !hosts.isEmpty, hosts.count <= 64, Set(hosts).count == hosts.count,
              let code = processes[target.pid], code.path == target.appURL.appendingPathComponent("Contents/MacOS/Code").path else { return nil }
        var qualified: [VSCodeEyesHostProof.ProcessIdentity] = []
        var capabilities: Set<String>?
        for pid in hosts.sorted() {
            guard let host = processes[pid], pid != code.pid,
                  host.path.hasPrefix(target.appURL.path + "/Contents/Frameworks/"),
                  receipts.contains(where: {
                      $0.hostPid == pid && $0.codePid == code.pid
                          && normalize($0.hostStartTime) == host.startTime
                          && normalize($0.codeStartTime) == code.startTime
                  }) else { return nil }
            let matching = receipts.filter {
                $0.hostPid == pid && $0.codePid == code.pid
                    && normalize($0.hostStartTime) == host.startTime
                    && normalize($0.codeStartTime) == code.startTime
            }
            // A new Play action needs support in every proven window, independently of ordinary Eyes. — GPT-6.1 Sol
            let hostCapabilities = matching.map { Set($0.capabilities) }.reduce(Set(matching[0].capabilities)) { $0.intersection($1) }
            capabilities = capabilities.map { $0.intersection(hostCapabilities) } ?? hostCapabilities
            qualified.append(host)
        }
        return .init(code: code, hosts: qualified, capabilities: capabilities ?? [])
    }

    /// Called only on the consumer's serial worker. Reject incomplete host sets
    /// and stale PID reuse rather than guessing which window currently matters.
    static func read(target: Target, directory: URL, run: (URL, [String]) throws -> String,
                     nativeProcess: (Int32) -> VSCodeEyesHostProof.NativeProcess? = VSCodeEyesHostProof.NativeProcess.read,
                     diagnostic: (String) -> Void = { _ in }) -> Result<VSCodeEyesHostProof, ReadFailure> {
        do {
            let manager = FileManager.default
            let attributes = try manager.attributesOfItem(atPath: directory.path)
            guard attributes[.type] as? FileAttributeType == .typeDirectory,
                  attributes[.ownerAccountID] as? Int == Int(getuid()),
                  (attributes[.posixPermissions] as? Int ?? 0) & 0o777 == 0o700 else { diagnostic("unsafe receipt directory"); return .failure(.unqualified) }
            let files = try manager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            guard files.count <= 512 else { diagnostic("receipt directory exceeds bound"); return .failure(.unqualified) }
            let status: String
            do { status = try run(target.appURL.appendingPathComponent("Contents/Resources/app/bin/code"), ["--status"]) }
            catch { diagnostic("finite Code status read failed"); return .failure(.processUnavailable) }
            let identities: [Int32: VSCodeEyesHostProof.ProcessIdentity]
            let hosts: [Int32]
            let codeChildren: Set<Int32>
            let ps = URL(fileURLWithPath: "/bin/ps")
            do {
                // Check every renderer even when Code's partial tree appears
                // internally complete: a lower-PID window AND host may be absent.
                guard let graph = parents(try run(ps, ["-axo", "pid=,ppid="])) else { return .failure(.unqualified) }
                let children = graph.compactMap { $0.value == target.pid ? $0.key : nil }
                guard !children.isEmpty, children.count <= 256 else { return .failure(.unqualified) }
                codeChildren = Set(children)
                let pids = ([target.pid] + children.sorted()).map(String.init).joined(separator: ",")
                identities = processes(try run(ps, ["-p", pids, "-o", "pid=,lstart=,comm="]))
                guard let native = nativeHostPIDs(target: target, status: status, parents: graph, processes: identities),
                      let rechecked = parents(try run(ps, ["-axo", "pid=,ppid="])),
                      rechecked.filter({ $0.key == target.pid || $0.value == target.pid })
                        == graph.filter({ $0.key == target.pid || $0.value == target.pid }) else {
                    diagnostic("incomplete native Code window/host set"); return .failure(.incompleteNativeSet)
                }
                hosts = native
            } catch { diagnostic("finite process identity read failed"); return .failure(.processUnavailable) }
            guard let snapshot = snapshot(directory),
                  var proof = qualify(target: target, hosts: hosts, processes: identities, receipts: snapshot.receipts) else {
                diagnostic("running host identity or capability receipt mismatch")
                return .failure(.unqualified)
            }
            proof.receiptSnapshot = snapshot
            proof.codeChildren = codeChildren
            let native = ([proof.code] + proof.hosts).compactMap { identity -> VSCodeEyesHostProof.NativeProcess? in
                guard let value = nativeProcess(identity.pid), value.pid == identity.pid, value.path == identity.path,
                      identity.pid == proof.code.pid || value.parent == proof.code.pid else { return nil }
                return value
            }
            // Partial native evidence cannot admit the global Eyes route when
            // every actual physical press would refuse it. Found by Gemini 4 Neon. Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
            guard native.count == proof.hosts.count + 1 else {
                diagnostic("incomplete native Code lifetime capture")
                return .failure(.incompleteNativeSet)
            }
            proof.nativeProcesses = native
            return .success(proof)
        } catch { diagnostic("receipt metadata read failed"); return .failure(.unqualified) }
    }
}

/// Only finite read-only CLI children run here, off AppKit. The deadline is an
/// upper bound on actual work, not padding between input events.
final class VSCodeEyesProcessReader {
    private let lock = NSLock()
    private var cancelSignal: FileHandle?
    private var generation: UInt64 = 0
    private let timeout: TimeInterval

    init(timeout: TimeInterval = 8) {
        self.timeout = timeout
    }

    func cancel() {
        lock.withLock {
            generation &+= 1
            try? cancelSignal?.close()
            cancelSignal = nil
        }
    }

    /// Cancellation between two status/ps children also retires the rest of that
    /// proof. A new snapshot alone gets a fresh runner. Found by Gemini 4 Neon.
    /// Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
    func scopedRun() -> (URL, [String]) throws -> String {
        let token = lock.withLock { generation }
        return { [self] executable, arguments in try run(executable, arguments, token: token) }
    }

    func run(_ executable: URL, _ arguments: [String]) throws -> String {
        try scopedRun()(executable, arguments)
    }

    private func run(_ executable: URL, _ arguments: [String], token: UInt64) throws -> String {
        let output = Pipe(), cancelled = Pipe(), exited = Pipe()
        let fd = output.fileHandleForReading.fileDescriptor
        let flags = fcntl(fd, F_GETFL)
        guard flags >= 0, fcntl(fd, F_SETFL, flags | O_NONBLOCK) == 0 else { throw CocoaError(.fileReadUnknown) }

        let signal = cancelled.fileHandleForWriting
        try lock.withLock {
            guard token == generation else { throw CancellationError() }
            cancelSignal = signal
        }
        defer { lock.withLock { if cancelSignal === signal { cancelSignal = nil } } }
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        let pid = try spawn(executable, arguments, stdout: output.fileHandleForWriting.fileDescriptor)
        var childReaped = false
        defer {
            // Keep ownership of the waitable child until cleanup. Its PID cannot
            // be reused between the timeout decision and this single signal.
            if !childReaped {
                var status: Int32 = 0
                var result: pid_t
                repeat { result = waitpid(pid, &status, WNOHANG) } while result < 0 && errno == EINTR
                if result == 0 {
                    kill(pid, SIGKILL)
                    repeat { result = waitpid(pid, &status, 0) } while result < 0 && errno == EINTR
                }
            }
        }
        guard lock.withLock({ token == generation }) else { throw CancellationError() }
        DispatchQueue.global(qos: .utility).async { [writer = exited.fileHandleForWriting] in
            var info = siginfo_t()
            // Observe exit without reaping: only the reader may release this PID.
            while waitid(P_PID, UInt32(pid), &info, WEXITED | WNOWAIT) < 0 && errno == EINTR {}
            try? writer.close()
        }
        try output.fileHandleForWriting.close()

        // Parent exit does not imply EOF: a CLI descendant can still own stdout.
        // Wait for complete output AND the owned child within one deadline; an
        // invalidation wakes this same wait immediately. Found by GPT-6.2 Astra. Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
        var events = [fd, exited.fileHandleForReading.fileDescriptor, cancelled.fileHandleForReading.fileDescriptor]
            .map { pollfd(fd: $0, events: Int16(POLLIN | POLLHUP), revents: 0) }
        var data = Data(), buffer = [UInt8](repeating: 0, count: 4096)
        while events[0].fd >= 0 || events[1].fd >= 0 {
            let remaining = deadline - ProcessInfo.processInfo.systemUptime
            guard remaining > 0 else { throw CocoaError(.fileReadUnknown) }
            let count = poll(&events, nfds_t(events.count), Int32(ceil(remaining * 1000)))
            if count < 0, errno == EINTR { continue }
            guard count > 0, events[2].revents == 0, ProcessInfo.processInfo.systemUptime < deadline else {
                throw CocoaError(.fileReadUnknown)
            }
            if events[1].revents != 0 { events[1].fd = -1 }
            if events[0].revents != 0 {
                let n = Darwin.read(fd, &buffer, buffer.count)
                if n == 0 { events[0].fd = -1 }
                else if n > 0 {
                    guard data.count + n <= 256 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                    data.append(contentsOf: buffer.prefix(n))
                } else if errno != EAGAIN && errno != EINTR { throw CocoaError(.fileReadUnknown) }
            }
        }
        var status: Int32 = 0
        var result: pid_t
        repeat { result = waitpid(pid, &status, WNOHANG) } while result < 0 && errno == EINTR
        childReaped = result == pid
        guard childReaped, status == 0, let text = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadUnknown)
        }
        guard lock.withLock({ token == generation }) else { throw CancellationError() }
        return text
    }

    private func spawn(_ executable: URL, _ arguments: [String], stdout: Int32) throws -> pid_t {
        // Code --status forwards its environment. Pass only the existing limited
        // environment and its own standard streams; inherit no unrelated handles.
        let environment = ChildProcessEnvironment.minimal.merging(["VSCODE_CLI": "1"]) { _, value in value }
        var argv = ([executable.path] + arguments).map { strdup($0) }
        var envp = environment.map { strdup("\($0.key)=\($0.value)") }
        defer { argv.forEach { free($0) }; envp.forEach { free($0) } }
        guard !argv.contains(nil), !envp.contains(nil) else { throw POSIXError(.ENOMEM) }
        argv.append(nil); envp.append(nil)
        func checked(_ value: Int32) throws {
            if value != 0 { throw NSError(domain: NSPOSIXErrorDomain, code: Int(value)) }
        }
        var files: posix_spawn_file_actions_t?
        try checked(posix_spawn_file_actions_init(&files))
        defer { posix_spawn_file_actions_destroy(&files) }
        var attributes: posix_spawnattr_t?
        try checked(posix_spawnattr_init(&attributes))
        defer { posix_spawnattr_destroy(&attributes) }
        try checked(posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_CLOEXEC_DEFAULT)))
        try checked(posix_spawn_file_actions_addopen(&files, STDIN_FILENO, "/dev/null", O_RDWR, 0))
        try checked(posix_spawn_file_actions_adddup2(&files, STDIN_FILENO, STDERR_FILENO))
        try checked(posix_spawn_file_actions_adddup2(&files, stdout, STDOUT_FILENO))
        var pid: pid_t = -1
        try checked(posix_spawn(&pid, executable.path, &files, &attributes, &argv, &envp))
        return pid
    }
}
