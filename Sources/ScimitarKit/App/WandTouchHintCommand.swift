import CoreFoundation
import Foundation

/// Whether the wand HUD is waiting for a touch, sent by the Wand Receiver:
///
///     {"command":"agentic_mouse_wand_control","version":1,"phase":"touch","needed":true}
///
/// True while the HUD is open, a touch is what moves its selector, and nothing
/// is on the pad. Only the Receiver can see the pad, so this app never guesses.
/// Like `WandHUDAppearanceCommand`, it is a state and not a gesture: it has no
/// identity or sequence, and never reaches the code that holds buttons.
/// — Claude Opus 5.6
public struct WandTouchHintCommand: Equatable, Sendable {
    public let needed: Bool

    public init(needed: Bool) { self.needed = needed }

    /// Nil when the packet is something else, so the gesture decoder still
    /// sees it. A malformed touch packet throws instead of being guessed.
    ///
    /// Every movement packet passes through here too. Looking for the word
    /// first saves those a second JSON parse.
    public static func decodeIfPresent(_ data: Data) throws -> Self? {
        guard data.range(of: name) != nil,
              let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              value["command"] as? String == "agentic_mouse_wand_control",
              value["phase"] as? String == "touch" else { return nil }
        guard data.count <= 512, Set(value.keys) == ["command", "version", "phase", "needed"],
              let version = value["version"] as? NSNumber, CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.doubleValue == 1,
              // JSON 0 and 1 also read as Bool, so ask for a real true or false.
              let flag = value["needed"] as? NSNumber, CFGetTypeID(flag) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("touch") }
        return Self(needed: flag.boolValue)
    }

    private static let name = Data("\"touch\"".utf8)
}
