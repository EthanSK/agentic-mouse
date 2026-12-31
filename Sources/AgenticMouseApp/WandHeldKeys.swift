import CoreGraphics
import Foundation
import ScimitarKit

/// Owns only the native held keys requested by a wand card. The enclosing
/// coordinator releases them on exit, disconnect, lock and sleep.
final class WandHeldKeys {
    typealias Event = SyntheticKeyboardChordPoster.Event
    private let post: ([Event]) -> Bool
    private var held: PhysicalCell?
    private var lastSwitchTime = -Double.infinity
    private var releaseEvents: [Event] = []

    /// The receiver's Switch App loop may run only after our native key owner
    /// accepted Command-down, never merely because the HUD intended to adjust.
    var hasHeldKey: Bool { held != nil }
    var isSwitchAppHeld: Bool { held == .switchApp }

    init(post: @escaping ([Event]) -> Bool = { SyntheticKeyboardChordPoster.shared.post($0) }) {
        self.post = post
    }

    @discardableResult
    func handle(page: ModePickerPage, home: Bool, cell: PhysicalCell, phase: ModePickerCommand.Phase) -> Bool {
        let down: [Event]
        let up: [Event]
        switch (home, page, cell.rawValue) {
        case (true, _, 11):
            // Tab is a stroke; Command remains down so the switcher stays up.
            down = [.modifier(keyCode:55,flags:.maskCommand,at:0),
                    .key(keyCode:48,flags:.maskCommand,isDown:true,at:0.006),
                    .key(keyCode:48,flags:.maskCommand,isDown:false,at:0.026)]
            up = [.modifier(keyCode:55,flags:[],at:0)]
        case (false, .keys, 2):
            down = [.modifier(keyCode:56,flags:.maskShift,at:0)]
            up = [.modifier(keyCode:56,flags:[],at:0)]
        default:return false
        }
        if phase == .release {
            if held == cell { release() }
        } else if held != cell {
            release()
            if post(down) { held=cell;releaseEvents=up }
        }
        return true
    }

    @discardableResult
    func switchAppStep(_ direction:WheelChordDirection) -> Bool {
        guard held == .switchApp else {return false}
        let reverse = direction == .up
        let flags:CGEventFlags = reverse ? [.maskCommand,.maskShift] : .maskCommand
        var events:[Event] = []
        if reverse {events.append(.modifier(keyCode:56,flags:flags,at:0))}
        events.append(.key(keyCode:48,flags:flags,isDown:true,at:0.006))
        events.append(.key(keyCode:48,flags:flags,isDown:false,at:0.026))
        if reverse {events.append(.modifier(keyCode:56,flags:.maskCommand,at:0.032))}
        return post(events)
    }

    /// Ethan wants two closed HUD taps to go back two apps, and so on.
    /// Make a single native switch. Never leave Command down between taps.
    @discardableResult
    func switchApps(_ request: WandAppSwitch, now: TimeInterval, frontmost: pid_t?) -> Bool {
        guard (0...0.15).contains(now - request.sent), request.sent > lastSwitchTime else { return false }
        lastSwitchTime = request.sent
        guard held == nil, request.origin == frontmost else { return false }
        var events: [Event] = [.modifier(keyCode: 55, flags: .maskCommand, at: 0)]
        // The poster prepares the complete batch before posting any key.
        // Give the events distinct timestamps without a key dwell between steps.
        for _ in 0..<request.steps {
            events.append(.key(keyCode: 48, flags: .maskCommand, isDown: true, at: Double(events.count) / 10_000))
            events.append(.key(keyCode: 48, flags: .maskCommand, isDown: false, at: Double(events.count) / 10_000))
        }
        events.append(.modifier(keyCode: 55, flags: [], at: Double(events.count) / 10_000))
        return post(events)
    }

    func release() {
        guard held != nil else {return}
        _ = post(releaseEvents)
        held=nil;releaseEvents=[]
    }
}

/// Only a closed HUD tap run can request this one-shot action. A separate
/// packet cannot be mistaken for opening or choosing a card by older builds.
struct WandAppSwitch {
    let steps: Int
    let origin: pid_t
    let sent: TimeInterval

    init?(_ data: Data) {
        guard data.count <= 256,
              let packet = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              packet.count == 5,
              packet["command"] as? String == "agentic_mouse_wand_switch",
              let version = packet["version"] as? NSNumber, CFGetTypeID(version) != CFBooleanGetTypeID(), version == 1,
              let count = packet["steps"] as? Int, (2...64).contains(count),
              let pid = packet["origin"] as? pid_t, pid > 1,
              let time = packet["sent"] as? NSNumber, CFGetTypeID(time) != CFBooleanGetTypeID(),
              time.doubleValue.isFinite, time.doubleValue > 0 else { return nil }
        steps = count
        origin = pid
        sent = time.doubleValue
    }
}
