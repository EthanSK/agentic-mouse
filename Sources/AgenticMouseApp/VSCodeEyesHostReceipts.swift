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
            let ps = URL(fileURLWithPath: "/bin/ps")
            do {
                // Check every renderer even when Code's partial tree appears
                // internally complete: a lower-PID window AND host may be absent.
                guard let graph = parents(try run(ps, ["-axo", "pid=,ppid="])) else { return .failure(.unqualified) }
                let children = graph.compactMap { $0.value == target.pid ? $0.key : nil }
                guard !children.isEmpty, children.count <= 256 else { return .failure(.unqualified) }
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
            var receipts: [Receipt] = []
            for file in files where file.pathExtension == "json" {
                // Inspect/read the same descriptor: an atomic replacement or
                // symlink swap must not bypass ownership and bounded reads.
                let fd = open(file.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
                guard fd >= 0 else { continue }
                defer { close(fd) }
                var info = stat()
                guard fstat(fd, &info) == 0, info.st_uid == getuid(),
                      info.st_mode & mode_t(S_IFMT) == mode_t(S_IFREG),
                      info.st_mode & 0o777 == 0o600, info.st_size <= 8192 else { continue }
                let data = FileHandle(fileDescriptor: fd, closeOnDealloc: false).readData(ofLength: 8193)
                guard let receipt = Receipt.decode(data, filename: file.lastPathComponent) else { continue }
                receipts.append(receipt)
            }
            guard let proof = qualify(target: target, hosts: hosts, processes: identities, receipts: receipts) else {
                diagnostic("running host identity or capability receipt mismatch")
                return .failure(.unqualified)
            }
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
