import CoreFoundation
import Foundation

/// Which colours the wand HUD uses, sent by the Wand Receiver:
///
///     {"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true}
///
/// The Receiver's Debug switch is the only saved setting. This app remembers
/// the last value while it runs, so the two can never keep different answers.
/// It travels on the wand's existing channel but is not a gesture: no
/// identity, no sequence, and it never reaches the code that holds buttons.
/// — Claude Opus 5.6
public struct WandHUDAppearanceCommand: Equatable, Sendable {
    public let newColors: Bool
    public let trailIntensity: Int
    public let movable: Bool

    // Receiver Settings owns HUD aim. A legacy Receiver still sends only
    // colours, which means the original one-to-one angular movement.
    public let aimPercent: Int
    public let keepFollowUpsOpen: Bool
    public let smoothHUDSelection: Bool
    public let natureTrail: Bool
    public let hudBackgrounds: Bool
    public let calmHUDScenes: Bool
    public let hudAnimations: Bool
    public let hudTransitions: Bool?
    public let nearestOnReach: Bool
    public init(newColors: Bool, aimPercent: Int = 100, keepFollowUpsOpen: Bool = false, trailIntensity: Int = 0, movable: Bool = true,
                smoothHUDSelection: Bool = false, natureTrail: Bool = false, nearestOnReach: Bool = true,
                calmHUDScenes: Bool = false, hudAnimations: Bool = true, hudBackgrounds: Bool? = nil, hudTransitions: Bool? = nil) {
        self.nearestOnReach = nearestOnReach
        self.natureTrail = natureTrail
        // Before Receiver 351, Realivy also chose Ethan’s Home pictures.
        self.hudBackgrounds = hudBackgrounds ?? natureTrail
        self.calmHUDScenes = calmHUDScenes
        self.hudAnimations = hudAnimations
        self.hudTransitions = hudTransitions
        self.smoothHUDSelection = smoothHUDSelection
        self.movable = movable
        self.trailIntensity = trailIntensity
        self.keepFollowUpsOpen = keepFollowUpsOpen
        self.newColors = newColors
        self.aimPercent = aimPercent
    }

    /// Nil when the packet is something else, so the gesture decoder still
    /// sees it. A malformed appearance packet throws instead of being guessed.
    public static func decodeIfPresent(_ data: Data) throws -> Self? {
        guard let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              value["command"] as? String == "agentic_mouse_wand_control",
              value["phase"] as? String == "appearance" else { return nil }
        guard data.count <= 512, Set(value.keys).isSubset(of: ["command", "version", "phase", "newColors", "aimPercent", "keepFollowUpsOpen", "trailIntensity", "movable", "smoothHUDSelection", "natureTrail", "nearestHUDSelection", "calmHUDScenes", "hudAnimations", "hudBackgrounds", "hudTransitions"]),
              let version = value["version"] as? NSNumber, CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.doubleValue == 1,
              // JSON 0 and 1 also read as Bool, so ask for a real true or false.
              let flag = value["newColors"] as? NSNumber, CFGetTypeID(flag) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("appearance") }
        guard let keep = (value["keepFollowUpsOpen"] ?? false) as? NSNumber,
              CFGetTypeID(keep) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("keepFollowUpsOpen") }
        // An older Receiver never asked for powder. Silence remains the
        // default until the current Wand reports its own trail preference.
        guard let strength = (value["trailIntensity"] ?? 0) as? NSNumber,
              CFGetTypeID(strength) != CFBooleanGetTypeID(),
              let level = Int(exactly: strength.doubleValue), (0...3).contains(level)
        else { throw WandSelectionCommandError.invalidField("trailIntensity") }
        guard let movable = (value["movable"] ?? true) as? NSNumber,
              CFGetTypeID(movable) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("movable") }
        guard let smooth = (value["smoothHUDSelection"] ?? false) as? NSNumber,
              CFGetTypeID(smooth) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("smoothHUDSelection") }
        guard let nature = (value["natureTrail"] ?? false) as? NSNumber,
              CFGetTypeID(nature) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("natureTrail") }
        let backgrounds = value["hudBackgrounds"] as? NSNumber
        if value["hudBackgrounds"] != nil {
            guard let backgrounds, CFGetTypeID(backgrounds) == CFBooleanGetTypeID()
            else { throw WandSelectionCommandError.invalidField("hudBackgrounds") }
        }
        // Older Receivers still show their original full landscapes.
        guard let calm = (value["calmHUDScenes"] ?? false) as? NSNumber,
              CFGetTypeID(calm) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("calmHUDScenes") }
        // Older Receivers have no master switch and keep their original motion.
        guard let animations = (value["hudAnimations"] ?? true) as? NSNumber,
              CFGetTypeID(animations) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("hudAnimations") }
        // With older Receivers, opening and highlighting still follow Power Mode.
        let transitions = value["hudTransitions"] as? NSNumber
        if value["hudTransitions"] != nil {
            guard let transitions, CFGetTypeID(transitions) == CFBooleanGetTypeID()
            else { throw WandSelectionCommandError.invalidField("hudTransitions") }
        }
        // Receivers before the separate aiming switch expect build 520 behaviour.
        guard let nearest = (value["nearestHUDSelection"] ?? true) as? NSNumber,
              CFGetTypeID(nearest) == CFBooleanGetTypeID()
        else { throw WandSelectionCommandError.invalidField("nearestHUDSelection") }
        let raw = value["aimPercent"] ?? 100
        guard let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
              let percent = Int(exactly: n.doubleValue), (50...200).contains(percent)
        else { throw WandSelectionCommandError.invalidField("aimPercent") }
        return Self(newColors: flag.boolValue, aimPercent: percent, keepFollowUpsOpen: keep.boolValue,
                    trailIntensity: level, movable: movable.boolValue, smoothHUDSelection: smooth.boolValue,
                    natureTrail: nature.boolValue, nearestOnReach: nearest.boolValue, calmHUDScenes: calm.boolValue,
                    hudAnimations: animations.boolValue, hudBackgrounds: backgrounds?.boolValue,
                    hudTransitions: transitions?.boolValue)
    }
}

/// Ethan (2026-12-23): "the color scheme could be improved, I think. Just have
/// Opus improve it where it thinks best."
///
/// The old wheel took each action's bright accent and halved it. Bright things
/// halve unevenly: yellow stayed glaring, blue sank almost to black, and every
/// card wore the page's own border on top. Here each card keeps its hue, but
/// all of them share one depth and a similar strength, so none shouts and white
/// words read the same on every card. Its edge is a lighter shade of itself.
///
/// Cards that open another page stay brighter with Ethan's lemon ink, so the
/// doors still stand out from the actions.
///
/// The mice, app artwork and the review pair keep their own colours.
/// — Claude Opus 5.6
public extension ModeHUDCardColors {
    static func wand(actionAccent: RGBColor, destinationModeAccent: RGBColor? = nil) -> ModeHUDCardColors {
        let source = RGBColor.Perceptual(destinationModeAccent ?? actionAccent)
        guard destinationModeAccent != nil else {
            let fill = source.with(lightness: 0.43, chromaUpTo: 0.115)
            return ModeHUDCardColors(border: source.with(lightness: 0.74, chromaUpTo: 0.13), fill: fill,
                                     foreground: .white, usesStrongDestinationFill: false)
        }
        // Lemon needs a deep enough card under it. Step down only as far as
        // this hue needs, so blue stays rich and yellow turns to bronze.
        var lightness = 0.56
        var fill = source.with(lightness: lightness, chromaUpTo: 0.17)
        while fill.contrast(with: lightNavigationText) < 4.6, lightness > 0.36 {
            lightness -= 0.01
            fill = source.with(lightness: lightness, chromaUpTo: 0.17)
        }
        return ModeHUDCardColors(border: source.with(lightness: 0.86, chromaUpTo: 0.11), fill: fill,
                                 foreground: lightNavigationText, usesStrongDestinationFill: true)
    }
}

public extension RGBColor {
    /// WCAG contrast with another opaque colour, from 1 to 21.
    func contrast(with other: RGBColor) -> Double {
        func luminance(_ color: RGBColor) -> Double {
            0.2126 * Perceptual.linear(color.red) + 0.7152 * Perceptual.linear(color.green)
                + 0.0722 * Perceptual.linear(color.blue)
        }
        let a = luminance(self), b = luminance(other)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// OKLCH: lightness as the eye judges it, strength and hue, so a yellow and
    /// a blue at one lightness really look equally deep.
    struct Perceptual: Equatable, Sendable {
        public let lightness: Double
        public let chroma: Double
        /// Radians.
        public let hue: Double

        public init(_ color: RGBColor) {
            let r = Self.linear(color.red), g = Self.linear(color.green), b = Self.linear(color.blue)
            let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
            let m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
            let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
            lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
            let x = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
            let y = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
            chroma = hypot(x, y)
            hue = atan2(y, x)
        }

        static func linear(_ channel: UInt8) -> Double {
            let value = Double(channel) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }

        /// This hue at another lightness. Its strength never grows, and it
        /// drops only as far as a screen can show, so the hue never shifts.
        func with(lightness target: Double, chromaUpTo limit: Double) -> RGBColor {
            var strength = min(chroma, limit)
            while strength > 0 {
                if let color = Self.color(target, strength, hue) { return color }
                strength -= 0.004
            }
            return Self.color(target, 0, hue) ?? .black
        }

        /// Nil when no screen colour matches.
        private static func color(_ lightness: Double, _ chroma: Double, _ hue: Double) -> RGBColor? {
            let x = chroma * cos(hue), y = chroma * sin(hue)
            let l = pow(lightness + 0.3963377774 * x + 0.2158037573 * y, 3)
            let m = pow(lightness - 0.1055613458 * x - 0.0638541728 * y, 3)
            let s = pow(lightness - 0.0894841775 * x - 1.2914855480 * y, 3)
            let channels = [
                4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
                -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
            ]
            guard channels.allSatisfy({ $0 > -0.0005 && $0 < 1.0005 }) else { return nil }
            let encoded = channels.map { value -> Double in
                let v = min(1, max(0, value))
                return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055
            }
            return RGBColor(unitRed: encoded[0], unitGreen: encoded[1], unitBlue: encoded[2])
        }
    }
}
