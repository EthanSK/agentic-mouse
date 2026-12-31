import Foundation

/// "Back and forth, one, two, three". A single reach must still be able to
/// choose a wedge. The return earns the first command. After that each new
/// stroke earns one, even if the user never pauses between strokes.
public struct WandAppGestureRecognizer {
    public init() {}

    public mutating func move(to point: WandAngularOffset, at time: TimeInterval,
                              bindings: [WandGestureBinding]) -> WandGestureBinding? {
        guard time.isFinite, point.x.isFinite, point.y.isFinite else { reset(); return nil }
        defer { last = (point, time) }
        if let last, time < last.time || time - last.time > 0.22 ||
            hypot(point.x - last.point.x, point.y - last.point.y) > 32 {
            reset()
        }
        guard let start = origin else { origin = point; return nil }
        let x = point.x - start.x, y = point.y - start.y
        if let stroke = leg {
            let vector = stroke.binding.axis.vector
            let along = (x * vector.x + y * vector.y) * stroke.direction
            let cross = abs(y * vector.x - x * vector.y)
            let length = stroke.binding.length.degrees
            let travel = stroke.peak - along
            // A side excursion or a parked aim isn't part of a return.
            if time - stroke.peakTime > 0.58 || cross > max(length, abs(along) * 0.66) {
                leg = nil
                origin = point
            } else if along > stroke.peak {
                leg?.peak = along
                leg?.peakPoint = point
                if along > stroke.freshPeak + 0.5 {
                    leg?.freshPeak = along
                    leg?.peakTime = time
                }
            } else if travel >= length {
                let rx = point.x - stroke.peakPoint.x, ry = point.y - stroke.peakPoint.y
                guard abs(ry * vector.x - rx * vector.y) <= travel * 0.63 else {
                    leg = nil; origin = point; return nil
                }
                origin = stroke.peakPoint
                leg = Leg(stroke.binding, -stroke.direction, travel, point, time)
                return stroke.binding
            }
            return nil
        }
        let distance = hypot(x, y)
        guard distance >= WandStrokeLength.short.degrees else { return nil }
        // Choose the objectively nearest axis, including axes the user has
        // not assigned. A missing diagonal must not fire a horizontal action.
        let axis = WandGestureAxis.nearest(x: x, y: y)
        let vector = axis.vector
        let projection = x * vector.x + y * vector.y
        guard let match = bindings.first(where: { $0.enabled && $0.axis == axis }) else {
            if distance >= WandStrokeLength.normal.degrees { origin = point }
            return nil
        }
        if abs(projection) >= match.length.degrees {
            leg = Leg(match, projection.sign == .minus ? -1 : 1, abs(projection), point, time)
        }
        return nil
    }

    public mutating func reset() { self = .init() }

    private var last: (point: WandAngularOffset, time: TimeInterval)?
    private var origin: WandAngularOffset?
    private var leg: Leg?
    private struct Leg {
        let binding: WandGestureBinding
        let direction: Double
        var peak: Double
        var freshPeak: Double
        var peakPoint: WandAngularOffset
        var peakTime: TimeInterval

        init(_ binding: WandGestureBinding, _ direction: Double, _ peak: Double,
             _ point: WandAngularOffset, _ time: TimeInterval) {
            self.binding = binding
            self.direction = direction
            self.peak = peak
            self.freshPeak = peak
            self.peakPoint = point
            self.peakTime = time
        }
    }
}

public enum WandGestureAxis: String, Codable, CaseIterable, Sendable {
    case horizontal, vertical, rising, falling

    public var title: String {
        switch self {
        case .horizontal: return "Left and right"
        case .vertical: return "Up and down"
        case .rising: return "Bottom left to top right"
        case .falling: return "Top left to bottom right"
        }
    }

    // Wand angles have positive Y down, just like the editor's drawing pad.
    public var vector: WandAngularOffset {
        let unit = 1 / sqrt(2.0)
        switch self {
        case .horizontal: return .init(x: 1, y: 0)
        case .vertical: return .init(x: 0, y: 1)
        case .rising: return .init(x: unit, y: -unit)
        case .falling: return .init(x: unit, y: unit)
        }
    }

    static func nearest(x: Double, y: Double) -> Self {
        let slope = sqrt(2.0) - 1
        if abs(y) <= abs(x) * slope { return .horizontal }
        if abs(x) <= abs(y) * slope { return .vertical }
        return x * y < 0 ? .rising : .falling
    }
}

public enum WandStrokeLength: String, CaseIterable, Codable, Sendable {
    case short, normal, long
    public var degrees: Double {
        switch self {
        case .short: return WandSwipeDetector.swipeDegrees
        case .normal: return 1.8 * WandSwipeDetector.swipeDegrees
        case .long: return 3 * WandSwipeDetector.swipeDegrees
        }
    }
}

/// Resolve an action from the actual Current app controls. Only commands
/// with a complete, independent press are eligible, never holds, closing,
/// submitting text, staging files or general keyboard injection.
public struct WandGestureAction: Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let cell: PhysicalCell
    public var cyclesSpeed: Bool { id == Self.speed.id }
    public static let speed = Self(id: "codex.cycleSpeed",
        title: WheelChordControl.codexResponseSpeed.hudClickTitle!, cell: CodexMode.responseSpeedWheelCell)

    public static func actions(for app: AppSpecificTarget) -> [Self] {
        func action(_ name: String, _ title: String, _ cell: PhysicalCell) -> Self {
            .init(id: app.rawValue + "." + name, title: title, cell: cell)
        }
        switch app {
        case .codex:
            let choices: [CodexModeAction] = [.newTask, .openSideChat, .togglePin, .toggleVoiceMode]
            return [speed] + choices.map { action($0.rawValue, $0.title, $0.cell) }
        case .chrome:
            let choices: [ChromeModeAction] = [.newTab, .focusAddress, .findPage, .reopenClosedTab, .openDevTools]
            return choices.map { action($0.rawValue, $0.title, $0.cell) }
        case .claude:
            let choices: [ClaudeModeAction] = [.newChat, .toggleFastMode, .openSideChat]
            return choices.map { action($0.rawValue, $0.title, $0.cell) }
        case .terminal, .iTerm:
            let choices: [TerminalModeAction] = [.previousTab, .nextTab, .find, .newTab, .zoomOut, .zoomIn, .settings]
            return choices.map { action($0.rawValue, $0.title, $0.cell) }
        case .iPhoneMirroring:
            let choice = IPhoneMirroringModeAction.notifications
            return [action(choice.rawValue, choice.title, choice.cell)]
        case .vsCode:
            let choices: [VSCodeModeAction] = [.find, .toggleTerminal, .commandPalette, .peekDefinition]
            return choices.map { action($0.rawValue, $0.title, $0.cell) }
        default:
            // Safari deliberately shows New tab twice. The binding follows
            // the shortcut, independent of either card's screen position.
            var seen = Set<String>()
            return StandardAppMode.actions(for: app).compactMap {
                let closes = $0.modifiers.contains(.command) && [13, 12].contains($0.keyCode)
                guard !closes, $0.keyCode != 51, $0.keyCode != 117 else { return nil }
                let key = "key.\($0.keyCode).\($0.modifiers.rawValue)"
                guard seen.insert(key).inserted else { return nil }
                return action(key, $0.title, $0.cell)
            }
        }
    }
}

public struct WandGestureBinding: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var app: AppSpecificTarget
    public var axis: WandGestureAxis
    public var length: WandStrokeLength
    public var actionID: String
    public var enabled: Bool
    public var action: WandGestureAction? { WandGestureAction.actions(for: app).first { $0.id == actionID } }

    public init(app: AppSpecificTarget = .codex, axis: WandGestureAxis = .horizontal,
                length: WandStrokeLength = .normal, actionID: String = WandGestureAction.speed.id,
                enabled: Bool = true) {
        self.id = UUID()
        self.app = app
        self.axis = axis
        self.length = length
        self.actionID = actionID
        self.enabled = enabled
    }
    public func conflict(in items: [Self]) -> Self? {
        items.first { $0.id != id && $0.app == app && $0.axis == axis }
    }
}

public struct WandGestureLibrary: Equatable, Codable {
    public private(set) var items: [WandGestureBinding]
    public init(items: [WandGestureBinding] = [.init()]) { self.items = items }

    public var valid: Bool {
        Set(items.map(\.id)).count == items.count &&
            items.allSatisfy { $0.action != nil && $0.conflict(in: items) == nil }
    }

    public func enabled(in app: AppSpecificTarget) -> [WandGestureBinding] {
        items.filter { $0.enabled && $0.app == app }
    }

    public static func load(from defaults: UserDefaults) -> Self? {
        guard defaults.object(forKey: key) != nil else { return .init() }
        guard let data = defaults.data(forKey: key), data.count <= 65536,
              let library = try? JSONDecoder().decode(Self.self, from: data), library.valid else { return nil }
        return library
    }

    public func save(to defaults: UserDefaults) -> Bool {
        guard valid, let data = try? JSONEncoder().encode(self), data.count <= 65536 else { return false }
        defaults.set(data, forKey: Self.key)
        return Self.load(from: defaults) == self
    }
    private static let key = "wand.currentApp.gestures.v1"
}
