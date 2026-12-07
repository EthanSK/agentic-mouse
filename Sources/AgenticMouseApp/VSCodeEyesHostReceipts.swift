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
    enum ReadFailure: Error, Equatable { case unqualified, processUnavailable }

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
                    diagnostic("incomplete native Code window/host set"); return .failure(.unqualified)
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
                guard let value = VSCodeEyesHostProof.NativeProcess.read(identity.pid), value.path == identity.path,
                      identity.pid == proof.code.pid || value.parent == proof.code.pid else { return nil }
                return value
            }
            if native.count == proof.hosts.count + 1 { proof.nativeProcesses = native }
            return .success(proof)
        } catch { diagnostic("receipt metadata read failed"); return .failure(.unqualified) }
    }
}

/// Only finite read-only CLI children run here, off AppKit. The deadline is an
/// upper bound on actual work, not padding between input events.
final class VSCodeEyesProcessReader {
    private let lock = NSLock()
    private var current: Process?

    func cancel() {
        lock.lock(); let process = current; lock.unlock()
        if let process, process.isRunning { process.terminate(); kill(process.processIdentifier, SIGKILL) }
    }

    func run(_ executable: URL, _ arguments: [String]) throws -> String {
        let process = Process(), pipe = Pipe()
        process.executableURL = executable; process.arguments = arguments
        // Code --status forwards its environment through macOS open. Keep
        // ambient credentials and other apps' launch settings out of that CLI.
        process.environment = ChildProcessEnvironment.minimal.merging(["VSCODE_CLI": "1"]) { _, value in value }
        process.standardOutput = pipe; process.standardError = FileHandle.nullDevice
        lock.lock(); current = process; lock.unlock()
        let deadline = DispatchWorkItem { [weak process] in
            if let process, process.isRunning { process.terminate(); kill(process.processIdentifier, SIGKILL) }
        }
        defer { deadline.cancel(); lock.lock(); current = nil; lock.unlock() }
        try process.run()
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 8, execute: deadline)
        var data = Data()
        while true {
            let next = pipe.fileHandleForReading.readData(ofLength: 4096)
            if next.isEmpty { break }
            data.append(next)
            if data.count > 256 * 1024 { cancel(); throw CocoaError(.fileReadTooLarge) }
        }
        process.waitUntilExit()
        guard process.terminationStatus == 0, let text = String(data: data, encoding: .utf8) else { throw CocoaError(.fileReadUnknown) }
        return text
    }
}
