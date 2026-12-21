import Foundation
import ScimitarKit

/// Ethan's three-hour check after a local install. The attended installer
/// creates a private file containing the build and start time. No file
/// means no trace. Removing it cancels the trace without a restart. — GPT-6.3 Astra
@MainActor
final class DevelopmentGestureTrace {
    enum Event: String { case started, nextWindow, spotifyUp, spotifyDown, scrollHorizontal, scrollVertical }
    enum Outcome: String { case ready, sent, rejected, failed }
    private let file: URL
    private let header: String
    private let expires: Date
    private var timer: Timer?
    private let recent = RecordingLogSink(limit: 128)

    static func installed() -> DevelopmentGestureTrace? {
        guard let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String,
              let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        return DevelopmentGestureTrace(file: cache.appendingPathComponent("com.ethan.agentic-mouse/gesture-check.txt"),
                                       build: build, now: Date())
    }

    init?(file: URL, build: String, now: Date) {
        guard let raw = Self.read(file), let line = raw.split(separator: "\n").first else { return nil }
        let parts = line.split(separator: " ")
        guard parts.count == 2, let start = TimeInterval(parts[1]), start.isFinite else { return nil }
        let deadline = Date(timeIntervalSince1970: start + 3 * 3600)
        guard parts[0] == build, now.timeIntervalSince1970 >= start, now < deadline else {
            try? FileManager.default.removeItem(at: file)
            return nil
        }
        self.file = file
        header = String(line)
        expires = deadline
        for row in raw.split(separator: "\n").dropFirst().suffix(127) {
            recent.write(level: .debug, category: "gesture", message: String(row))
        }
        let expiry = Timer(fire: deadline, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.expireIfNeeded() }
        }
        timer = expiry
        RunLoop.main.add(expiry, forMode: .common)
        record(.started, .ready, now: now)
    }

    private static func read(_ url: URL) -> String? {
        guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]),
              values.isRegularFile == true, values.isSymbolicLink != true, let size = values.fileSize,
              size <= 32_768 else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    func expireIfNeeded(now: Date = Date()) {
        guard timer != nil else { return }
        let current = Self.read(file)?.hasPrefix(header + "\n") == true
        guard now >= expires || !current else { return }
        timer?.invalidate()
        timer = nil
        recent.clear()
        if current { try? FileManager.default.removeItem(at: file) }
    }

    func record(_ event: Event, _ outcome: Outcome, source: MouseSource? = nil, now: Date = Date()) {
        expireIfNeeded(now: now)
        guard timer != nil else { return }
        let entry = "\(now.timeIntervalSince1970) \(source?.rawValue ?? "-") \(event.rawValue) \(outcome.rawValue)"
        recent.write(level: .debug, category: "gesture", message: entry)
        let output = ([header] + recent.entries.map(\.message)).joined(separator: "\n") + "\n"
        // Open only an existing file. Retain the installer's private permissions
        // and never recreate a trace that was cancelled between checks.
        guard let handle = try? FileHandle(forWritingTo: file) else { return }
        defer { try? handle.close() }
        let bytes = Data(output.utf8)
        do {
            try handle.write(contentsOf: bytes)
            try handle.truncate(atOffset: UInt64(bytes.count))
        } catch { return }
    }
}
