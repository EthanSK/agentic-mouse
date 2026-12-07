import AppKit
import ApplicationServices
import Darwin
import SQLite3

/// Ethan's "Organize Windows" recovery uses Stay's saved configuration as its
/// only layout source. No window frames, display identities or second layout
/// preference are copied into Agentic Mouse. User-requested, 2026-12-07. — GPT-6.1 Sol
struct StayLayoutProfile: Equatable, Sendable {
    struct Display: Equatable, Sendable {
        let row: Int64
        let vendor: UInt32
        let model: UInt32
        let serial: UInt32
        let bounds: CGRect
        var productName: String = ""

        var isKnownBuiltIn: Bool {
            vendor == 0x610 && serial == 0 && ["built-in retina display", "built-in display", "color lcd"]
                .contains(productName.lowercased())
        }
    }
    let row: Int64
    let name: String
    let displays: [Display]
}

struct StayLiveDisplay: Equatable, Sendable {
    let id: CGDirectDisplayID
    let vendor: UInt32
    let model: UInt32
    let serial: UInt32
    let bounds: CGRect
    let isBuiltIn: Bool
    let isMirrored: Bool
    var rotation: Double = 0
    var pixelWidth: Int = 0
    var pixelHeight: Int = 0
    var refreshRate: Double = 0
    var colorSpace: String?

    func repositioned(to bounds: CGRect) -> Self {
        .init(id: id, vendor: vendor, model: model, serial: serial, bounds: bounds,
              isBuiltIn: isBuiltIn, isMirrored: isMirrored, rotation: rotation,
              pixelWidth: pixelWidth, pixelHeight: pixelHeight, refreshRate: refreshRate, colorSpace: colorSpace)
    }
}

enum StayRecoveryPlan: Equatable {
    struct Pair: Equatable { let saved: StayLayoutProfile.Display; let live: StayLiveDisplay }
    case unchanged
    case activate([Pair])
    case unavailable

    static func make(profile: StayLayoutProfile, live: [StayLiveDisplay]) -> Self {
        guard !profile.name.isEmpty, (1...8).contains(profile.displays.count),
              profile.displays.count == live.count,
              Set(profile.displays.map(\.row)).count == profile.displays.count,
              Set(live.map(\.id)).count == live.count,
              live.allSatisfy({ $0.vendor > 0 && $0.model > 0 && !$0.isMirrored && valid($0.bounds) }),
              profile.displays.allSatisfy({ $0.row > 0 && $0.vendor > 0 && $0.model > 0 && valid($0.bounds) }),
              profile.displays.filter({ $0.bounds.origin == .zero }).count == 1 else { return .unavailable }
        var remaining = live
        var pairs: [Pair] = []
        var unmatched: [StayLayoutProfile.Display] = []
        for saved in profile.displays {
            let matches = remaining.indices.filter {
                let current = remaining[$0]
                return saved.vendor == current.vendor && saved.model == current.model
                    && saved.serial == current.serial && saved.bounds.size == current.bounds.size
            }
            if matches.count == 1 {
                pairs.append(.init(saved: saved, live: remaining.remove(at: matches[0])))
            } else if matches.isEmpty { unmatched.append(saved) }
            else { return .unavailable } // Identical external panels without unique serials are ambiguous.
        }
        if !unmatched.isEmpty {
            // Only the one remaining built-in Apple display may have a changed
            // model. An HDMI/capture adapter's different vendor/model is never
            // declared equivalent merely because its dimensions happen to fit.
            guard unmatched.count == 1, remaining.count == 1,
                  let saved = unmatched.first, let current = remaining.first,
                  current.isBuiltIn, saved.isKnownBuiltIn, current.vendor == 0x610,
                  saved.serial == current.serial, saved.bounds.size == current.bounds.size else { return .unavailable }
            pairs.append(.init(saved: saved, live: current))
            remaining.removeAll()
        }
        guard remaining.isEmpty else { return .unavailable }
        return pairs.allSatisfy { $0.saved.bounds == $0.live.bounds && $0.saved.model == $0.live.model }
            ? .unchanged : .activate(pairs)
    }

    private static func valid(_ frame: CGRect) -> Bool {
        [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
            && (320...32768).contains(frame.width) && (200...32768).contains(frame.height)
            && abs(frame.minX) <= 65536 && abs(frame.minY) <= 65536
    }
}

/// Read-only, bounded metadata inspection, like the existing Codex metadata
/// readers. Stay's private schema is eligibility evidence, never a write API.
/// Unknown schemas/data refuse recovery and preserve the ordinary shortcut. — GPT-6.1 Sol
struct StayLayoutMetadataReader {
    var url = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Stay/Stay.sqlite")

    enum Failure: Error { case unavailable }
    private final class Budget {
        let deadline = ProcessInfo.processInfo.systemUptime + 0.25
    }

    func read(name: String) throws -> StayLayoutProfile {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              (attributes[.ownerAccountID] as? NSNumber)?.uint32Value == getuid(),
              ((attributes[.size] as? NSNumber)?.uint64Value ?? .max) <= 32 * 1024 * 1024,
              url.resolvingSymlinksInPath().path == url.standardizedFileURL.path else { throw Failure.unavailable }
        var database: OpaquePointer?
        guard sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, nil) == SQLITE_OK,
              let database else { if let database { sqlite3_close(database) }; throw Failure.unavailable }
        defer { sqlite3_close(database) }
        sqlite3_busy_timeout(database, 50)
        let budget = Budget()
        sqlite3_progress_handler(database, 1000, { context in
            guard let context else { return 1 }
            let budget = Unmanaged<Budget>.fromOpaque(context).takeUnretainedValue()
            return ProcessInfo.processInfo.systemUptime >= budget.deadline ? 1 : 0
        }, Unmanaged.passUnretained(budget).toOpaque())
        defer { sqlite3_progress_handler(database, 0, nil, nil); withExtendedLifetime(budget) {} }
        guard sqlite3_exec(database, "PRAGMA query_only=ON; BEGIN", nil, nil, nil) == SQLITE_OK else { throw Failure.unavailable }
        defer { sqlite3_exec(database, "ROLLBACK", nil, nil, nil) }
        var query: OpaquePointer?
        guard sqlite3_prepare_v2(database, "SELECT Z_PK FROM ZWORKSPACE WHERE ZNAME = ? LIMIT 2", -1, &query, nil) == SQLITE_OK else { throw Failure.unavailable }
        defer { sqlite3_finalize(query) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(query, 1, name, -1, transient)
        guard sqlite3_step(query) == SQLITE_ROW else { throw Failure.unavailable }
        let row = sqlite3_column_int64(query, 0)
        guard row > 0, sqlite3_step(query) == SQLITE_DONE else { throw Failure.unavailable }
        var displayQuery: OpaquePointer?
        guard sqlite3_prepare_v2(database, "SELECT Z_PK,ZVENDORNUMBER,ZMODELNUMBER,ZSERIALNUMBER,ZDISPLAYBOUNDS,ZPRODUCTNAME FROM ZDISPLAY WHERE ZWORKSPACE = ? ORDER BY Z_PK LIMIT 9", -1, &displayQuery, nil) == SQLITE_OK else { throw Failure.unavailable }
        defer { sqlite3_finalize(displayQuery) }
        sqlite3_bind_int64(displayQuery, 1, row)
        func text(_ index: Int32) throws -> String {
            guard sqlite3_column_bytes(displayQuery, index) <= 256,
                  let value = sqlite3_column_text(displayQuery, index) else { throw Failure.unavailable }
            return String(cString: value)
        }
        var displays: [StayLayoutProfile.Display] = []
        var result = sqlite3_step(displayQuery)
        while result == SQLITE_ROW {
            guard let vendor = UInt32(try text(1)), let model = UInt32(try text(2)),
                  let serial = UInt32(try text(3)) else { throw Failure.unavailable }
            let boundsText = try text(4)
            guard let bounds = Self.bounds(boundsText) else { throw Failure.unavailable }
            displays.append(.init(row: sqlite3_column_int64(displayQuery, 0), vendor: vendor,
                                  model: model, serial: serial, bounds: bounds, productName: try text(5)))
            result = sqlite3_step(displayQuery)
        }
        guard result == SQLITE_DONE, (1...8).contains(displays.count) else { throw Failure.unavailable }
        return .init(row: row, name: name, displays: displays)
    }

    private static func bounds(_ text: String) -> CGRect? {
        let pattern = #"^\{\{\s*(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)\},\s*\{\s*(\d+(?:\.\d+)?),\s*(\d+(?:\.\d+)?)\}\}$"#
        guard let expression = try? NSRegularExpression(pattern: pattern),
              let match = expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        var values: [Double] = []
        for index in 1...4 {
            guard let range = Range(match.range(at: index), in: text),
                  let value = Double(text[range]), value.isFinite else { return nil }
            values.append(value)
        }
        guard values[2] > 0, values[3] > 0 else { return nil }
        return CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
    }
}
