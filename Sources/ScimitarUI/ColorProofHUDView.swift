import AppKit
import Combine
import CoreImage.CIFilterBuiltins
import ScimitarKit
import SwiftUI

final class ModeHUDViewModel: ObservableObject {
    @Published var isActive = false
    @Published var modeTitle = "Mouse map"
    @Published var source: MouseSource = .corsair
    @Published var selection: ModeHUDSelection?
    // Ethan saw the HUD and trail fall behind together. A lean within the
    // same wedge only moves its outline and times the next powder burst.
    // Keep the latest sample here so SwiftUI can draw it directly, without
    // asking every display to rebuild the wheel for every pull.
    final class Pointer: ObservableObject {
        @Published fileprivate(set) var focus: ModeHUDPointerFocus?
    }
    let pointer = Pointer()
    var pointerFocus: ModeHUDPointerFocus? {
        get { pointer.focus }
        set {
            guard newValue != pointer.focus else { return }
            if source == .wand, isActive { WandHUDTiming.active?.changed() }
            // A new card changes the lift, fan and motif. The physical
            // mice's grid still draws its own focus as part of the grid.
            if source != .wand || newValue?.cell != pointer.focus?.cell {
                objectWillChange.send()
            }
            pointer.focus = newValue
        }
    }
    @Published var wandReviewSelection: PhysicalCell?
    @Published var legend: [ModeHUDLegendItem] = []
    @Published var accent = ScimitarKit.RGBColor(red: 94, green: 210, blue: 255)
    @Published var isDefaultLegend = false
    @Published var outlineWidth: Double?
    @Published var lightingTargets: ModeLightingTargets = []
    @Published var footerTitle = ""
    @Published var footerHint: String?
    @Published var problem: String?
    @Published var feedback: ModeHUDFeedback?
    @Published var presentationStyle: ModeHUDPresentationStyle = .neutral
    @Published var previousAppIcons: [NSImage] = []
    @Published var appIcons: [PhysicalCell: NSImage] = [:]
    func wandCardContains(_ point: CGPoint) -> Bool {
        let layout = wandRadialLayout ?? .inferred(legend:legend)
        let radius = hypot(point.x, point.y)
        func visible(_ cell:PhysicalCell) -> Bool { legend.contains { $0.cell == cell } }
        if radius <= WandWheelMetrics.centerRadius {return layout.center.map(visible) ?? false}
        let wheel = WandWheelGeometry(layout:layout)
        if radius <= WandWheelMetrics.outerRadius {
            return layout.ring.indices.contains {wheel.wedge(at:$0).contains(point,margin:0) && visible(layout.ring[$0])}
        }
        let open = WandFanOut.openParent(focus:pointerFocus?.cell, isActive:isActive, in:layout)
        return layout.outer.indices.contains { i in
            let card = layout.outer[i]
            return wheel.fanOut(at:i).wedge(at:card.parent == open ? 1 : 0).contains(point,margin:0) && visible(card.cell)
        }
    }

    @Published var wandRadialLayout: WandRadialLayout?
    /// Set by the presenter from the Wand Receiver's switch, not by a snapshot,
    /// so changing page or closing the HUD never resets it.
    @Published var wandUsesNewColors = true
    @Published var wandTrailIntensity = 0
    @Published var smoothHUDSelection = false
    @Published var wandNatureTrail = false
    @Published var wandHUDBackgrounds = false
    @Published var calmHUDScenes = false
    // Ethan wants one way to stop decorative motion while keeping his settings.
    // This is only the Receiver's current instruction. The panel never saves it.
    @Published var hudAnimations = true
    // Ethan wants the quick fan and selection lift even with the trail off.
    @Published var hudTransitions: Bool?
    var movesHUD: Bool { hudTransitions ?? hudAnimations }
    var wandTrailEffects: Bool { hudAnimations && wandTrailIntensity > 0 }
    /// Continuous centre angle of the outlined ring card. It is unwrapped
    /// against the previous one so a move between the last and first card
    /// slides the short way round instead of unwinding the whole wheel. It is
    /// updated just before `pointerFocus`, whose publication redraws it.
    private(set) var wandFocusAngle: Double = 0
    /// Counts a clearly leaning outline coming back to rest on the same card,
    /// which happens when a movement ends or a fresh one begins. The outline
    /// glides for it; ordinary movement never changes it.
    private(set) var wandOutlineRests = 0
    /// The outline's latest move went straight between the centre and an outer
    /// card, without a stop on the ring.
    private(set) var wandOutlineIsFar = false
    /// Set by the presenter once the wand has been waiting for a touch.
    @Published var wandShowsTouchHint = false
    @Published var wandShowingFollowUps = false
    /// The app a tap of the opening press would switch to, drawn over home's
    /// centre card. It outlives a hide, because macOS is still fading that
    /// window out; the next opening replaces it.
    @Published var wandSwitchPreview: NSImage?
    private var appliedSnapshot: ModeHUDSnapshot?
    /// The centre's live pull has a radius even while its outline is still
    /// arriving. A changing preview during that inward motion must not rotate
    /// the incoming wedge end. Outward or sideways aiming may still re-aim it.
    private var wandCenterPullRadius: Double?
    let appVersion = AgenticMouseVersion.displayString()
    private let appIconProvider: ModeHUDAppIconProviding

    init(
        source: MouseSource,
        appIconProvider: ModeHUDAppIconProviding = WorkspaceModeHUDAppIconProvider()
    ) {
        self.source = source
        self.appIconProvider = appIconProvider
    }

    @discardableResult
    func apply(_ snapshot: ModeHUDSnapshot) -> Bool {
        if isActive == snapshot.isActive, problem == snapshot.problem,
           var previous = appliedSnapshot {
            previous.pointerFocus = snapshot.pointerFocus
            if previous == snapshot {
                appliedSnapshot = snapshot
                if pointerFocus != snapshot.pointerFocus {
                    updateWandFocusAngle(snapshot.pointerFocus, layout: snapshot.wandRadialLayout)
                    pointerFocus = snapshot.pointerFocus
                }
                return true
            }
        }
        if appliedSnapshot?.wandRadialLayout != snapshot.wandRadialLayout || !snapshot.isActive {
            wandCenterPullRadius = nil
        }
        appliedSnapshot = snapshot
        var resolvedIcons: [PhysicalCell: NSImage] = [:]
        for item in snapshot.legend {
            if let backdrop = item.appBackdrop,
               let icon = appIconProvider.icon(for: backdrop) {
                resolvedIcons[item.cell] = icon
            }
        }
        // Resolve once for this page, never while the pointer moves or an
        // icon animates. The hardware app switcher still uses macOS.
        let recent = snapshot.source == .wand && snapshot.isActive && snapshot.legend.contains { $0.cell == .switchApp }
            ? appIconProvider.recentIcons(excluding: snapshot.legend.first { $0.cell == .frontmostAppModeSelector }?.appBackdrop)
            : []
        // A page or content change is a cut, not a motion: the outline lands
        // on its new card in the same frame instead of springing across a
        // half-swapped grid while AppKit remeasures the panel. Only
        // focus-only updates above keep the outline's spring and liquid pull.
        //
        // The same open wand page changing a word or a selection moves no
        // card, so it isn't a cut. It used to stop an outline halfway home if
        // both arrived together.
        let samePage = isActive && snapshot.isActive && source == .wand && snapshot.source == .wand
            && snapshot.wandRadialLayout != nil && wandRadialLayout == snapshot.wandRadialLayout
            && modeTitle == snapshot.modeTitle
        var cut = Transaction()
        cut.disablesAnimations = !samePage
        updateWandFocusAngle(snapshot.pointerFocus, layout: snapshot.wandRadialLayout)
        withTransaction(cut) {
            isActive = snapshot.isActive
            modeTitle = snapshot.modeTitle
            source = snapshot.source
            selection = snapshot.selection
            pointerFocus = snapshot.pointerFocus
            wandReviewSelection = snapshot.wandReviewSelection
            legend = snapshot.legend
            accent = snapshot.accent
            isDefaultLegend = snapshot.isDefaultLegend
            outlineWidth = snapshot.outlineWidth
            lightingTargets = snapshot.lightingTargets
            footerTitle = snapshot.footerTitle
            footerHint = snapshot.footerHint
            problem = snapshot.problem
            presentationStyle = snapshot.presentationStyle
            appIcons = resolvedIcons
            previousAppIcons = recent
            wandRadialLayout = snapshot.wandRadialLayout
        }
        return false
    }

    private func updateWandFocusAngle(_ focus: ModeHUDPointerFocus?, layout: WandRadialLayout?) {
        guard source == .wand, let focus else { return }
        if let last = pointerFocus, last.cell == focus.cell, focus.pullX == 0, focus.pullY == 0,
           hypot(last.pullX, last.pullY) > 0.15 {
            wandOutlineRests += 1
        }
        let resolved = layout ?? .inferred(legend: legend)
        if let last = pointerFocus, last.cell != focus.cell {
            wandOutlineIsFar = (last.cell == resolved.center && resolved.outerIndex(of: focus.cell) != nil)
                || (focus.cell == resolved.center && resolved.outerIndex(of: last.cell) != nil)
        }
        let onCenter = focus.cell == resolved.center
        let radius = onCenter ? hypot(focus.pullX, focus.pullY) : nil
        defer { wandCenterPullRadius = radius }
        if onCenter {
            // Ethan: returning "down back to the center" must not visit a
            // different wedge first. The navigator may legitimately preview
            // another card as its angle changes near the middle. That does
            // not select it: keep the return's angle while the radius shrinks.
            // A fresh outward reach re-aims immediately, with no timer or
            // change to selection, gesture input, or pointer movement.
            let arrivingFromCard = pointerFocus.map { previous in
                resolved.ringIndex(of: previous.cell) != nil || resolved.outerIndex(of: previous.cell) != nil
            } ?? false
            if arrivingFromCard { return }
            if let radius, let previous = wandCenterPullRadius, radius < previous - 1e-9 { return }
        }
        let target: Double
        if let index = resolved.outerIndex(of: focus.cell) {
            target = resolved.outerAngle(at: index)
        } else if let index = resolved.ringIndex(of: focus.cell) {
            target = resolved.angle(at: index)
        } else if let aim = focus.aim, let index = resolved.ringIndex(of: aim) {
            // On an outward reach the wedge end follows the actual aimed
            // card, never the live pull's arbitrary angle. The inward return
            // above keeps its own angle; the next reach grows toward its card
            // instead of sweeping round from the last card (Ethan: "towards
            // an actual valid wedge"). The disc alone is drawn at rest here.
            target = resolved.angle(at: index)
        } else {
            // Ethan: entering the centre must not briefly go "up and then
            // down". Keep the incoming card's angle while its outline returns
            // to the disc. Re-aiming that in-flight wedge at the centre's live
            // pull bent the return path toward an unrelated card. The disc
            // still leans with pullX/pullY; it does not need a new wedge angle.
            return
        }
        let turns = ((wandFocusAngle - target) / (2 * .pi)).rounded()
        wandFocusAngle = target + turns * 2 * .pi
    }

    /// A quick repeat may reuse the same panel and model. Forget the
    /// last session's outline and snapshot so a later problem banner or the
    /// next open can never render or diff against a stale page.
    func resetAfterHide() {
        if source == .wand { WandHUDTiming.active?.hide() }
        appliedSnapshot = nil
        wandCenterPullRadius = nil
        isActive = false
        feedback = nil
        if wandShowsTouchHint { wandShowsTouchHint = false }
        if pointerFocus != nil { pointerFocus = nil }
    }
}

protocol ModeHUDAppIconProviding {
    func icon(for backdrop: ModeHUDAppBackdrop) -> NSImage?
    func recentIcons(excluding current: ModeHUDAppBackdrop?) -> [NSImage]
}

extension ModeHUDAppIconProviding {
    func recentIcons(excluding current: ModeHUDAppBackdrop?) -> [NSImage] { [] }
}

/// A short, Mac-local history for the three tiles under Switch App. Keep a
/// few spare entries in case one of the last two apps quits. Never infer
/// recency from the order of runningApplications, or store paths or titles.
struct WandRecentApplications {
    static let key = "wand.switchApp.recentBundleIDs"
    private(set) var identifiers: [String] = []
    /// Apps seen in front since launch. Saved entries keep their order, but
    /// apps used while Agentic Mouse was not running are missing from it.
    private var seenInFront: Set<String> = []

    init(saved: [String]) {
        for id in saved where !id.isEmpty && !identifiers.contains(id) {
            identifiers.append(id)
            if identifiers.count == 8 { break }
        }
    }

    mutating func record(_ id: String, running: Set<String>) -> Bool {
        guard !id.isEmpty, running.contains(id) else { return false }
        seenInFront.insert(id)
        let updated = [id] + identifiers.filter { $0 != id && running.contains($0) }.prefix(7)
        guard identifiers != updated else { return false }
        identifiers = updated
        return true
    }

    func previous(excluding current: String?, running: Set<String>) -> [String] {
        Array(identifiers.lazy.filter { $0 != current && running.contains($0) }.prefix(2))
    }

    /// The one app ⌘Tab would go to. An app that quit has left macOS's own
    /// list too, so the next one is right. Nil when this history does not
    /// agree with the app in front, or only remembers the next app from
    /// before launch, since either may be out of date.
    func switchTarget(front: String?, running: Set<String>) -> String? {
        guard let front, identifiers.first == front,
              let next = identifiers.dropFirst().first(where: { running.contains($0) }),
              seenInFront.contains(next) else { return nil }
        return next
    }
}

/// Resolves the real installed app icon without persisting artwork or copying
/// it into Agentic Mouse. The exact running-app path wins; configured manual
/// targets resolve their existing canonical bundle identifier through AppKit.
/// Resolves and samples installed app icons once per stable identity. Both the
/// icon and its representative accent stay in memory only, so repeated HUD
/// refreshes and focus changes do no file lookup or image analysis.
public final class WorkspaceModeHUDAppIconProvider: ModeHUDAppIconProviding {
    private var workspace: NSWorkspace?
    private var history = WandRecentApplications(saved: [])

    private func regularApps() -> [String: ModeHUDAppBackdrop] {
        var running: [String: ModeHUDAppBackdrop] = [:]
        for app in workspace?.runningApplications ?? [] {
            guard !app.isTerminated, app.activationPolicy == .regular,
                  app.processIdentifier != ProcessInfo.processInfo.processIdentifier,
                  let id = app.bundleIdentifier, running[id] == nil else { continue }
            running[id] = ModeHUDAppBackdrop(bundleIdentifier: id, applicationPath: app.bundleURL?.path)
        }
        return running
    }

    /// The app as the switcher knows it: running, ordinary, and not this one.
    private func switcherBackdrop(for app: NSRunningApplication?) -> ModeHUDAppBackdrop? {
        guard let app, !app.isTerminated, app.activationPolicy == .regular,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier,
              let id = app.bundleIdentifier else { return nil }
        return ModeHUDAppBackdrop(bundleIdentifier: id, applicationPath: app.bundleURL?.path)
    }

    public func rememberForSwitcher(_ app: NSRunningApplication?) {
        guard workspace != nil, let id = switcherBackdrop(for: app)?.bundleIdentifier else { return }
        switchIsSettling = false
        if history.record(id, running: Set(regularApps().keys)) {
            UserDefaults.standard.set(history.identifiers, forKey: WandRecentApplications.key)
        }
    }

    /// From sending a quick switch until macOS reports the next activation,
    /// the history still names the old front app, so its answer is backwards.
    private var switchIsSettling = false
    public func quickSwitchWasSent() { switchIsSettling = true }

    /// The icon of the app a quick switch goes to, or nil when that is not
    /// certain. It never falls through to a different app for want of an icon.
    func switchTargetIcon() -> NSImage? {
        guard !switchIsSettling, let front = switcherBackdrop(for: workspace?.frontmostApplication) else { return nil }
        return switchTargetIcon(in: history, front: front.bundleIdentifier, running: regularApps())
    }

    func switchTargetIcon(in history: WandRecentApplications, front: String?,
                          running: [String: ModeHUDAppBackdrop]) -> NSImage? {
        history.switchTarget(front: front, running: Set(running.keys))
            .flatMap { running[$0] }.flatMap { icon(for: $0) }
    }

    func recentIcons(excluding current: ModeHUDAppBackdrop?) -> [NSImage] {
        let running = regularApps()
        let front = current?.bundleIdentifier ?? workspace?.frontmostApplication?.bundleIdentifier
        return history.previous(excluding: front, running: Set(running.keys)).compactMap { id in
            running[id].flatMap { icon(for: $0) }
        }
    }

    private struct CachedStyle {
        let icon: NSImage
        let accent: ScimitarKit.RGBColor?
    }

    private let fileExists: (String) -> Bool
    private let applicationURLForBundleIdentifier: (String) -> URL?
    private let iconForFile: (String) -> NSImage
    private var cacheByApplicationPath: [String: CachedStyle] = [:]
    private var resolvedPathByIdentity: [ModeHUDAppBackdrop: String] = [:]

    public init(
        workspace: NSWorkspace = .shared,
        fileManager: FileManager = .default
    ) {
        self.workspace = workspace
        history = WandRecentApplications(saved: UserDefaults.standard.stringArray(forKey: WandRecentApplications.key) ?? [])
        fileExists = fileManager.fileExists(atPath:)
        applicationURLForBundleIdentifier = workspace.urlForApplication(withBundleIdentifier:)
        iconForFile = workspace.icon(forFile:)
    }

    init(
        fileExists: @escaping (String) -> Bool,
        applicationURLForBundleIdentifier: @escaping (String) -> URL?,
        iconForFile: @escaping (String) -> NSImage
    ) {
        self.fileExists = fileExists
        self.applicationURLForBundleIdentifier = applicationURLForBundleIdentifier
        self.iconForFile = iconForFile
    }

    func icon(for backdrop: ModeHUDAppBackdrop) -> NSImage? {
        style(for: backdrop)?.icon
    }

    /// Returns a vivid representative colour when the icon can be sampled.
    /// Callers retain their deterministic app accent when this returns nil.
    public func accent(for backdrop: ModeHUDAppBackdrop) -> ScimitarKit.RGBColor? {
        style(for: backdrop)?.accent
    }

    private func style(for backdrop: ModeHUDAppBackdrop) -> CachedStyle? {
        if let resolvedPath = resolvedPathByIdentity[backdrop],
           let cached = cacheByApplicationPath[resolvedPath] {
            return cached
        }

        let applicationPath: String?
        if let exactPath = backdrop.applicationPath,
           fileExists(exactPath) {
            applicationPath = exactPath
        } else if let bundleIdentifier = backdrop.bundleIdentifier {
            applicationPath = applicationURLForBundleIdentifier(bundleIdentifier)?.path
        } else {
            applicationPath = nil
        }
        guard let applicationPath else { return nil }
        resolvedPathByIdentity[backdrop] = applicationPath
        if let cached = cacheByApplicationPath[applicationPath] { return cached }

        let source = iconForFile(applicationPath)
        let icon = (source.copy() as? NSImage) ?? source
        icon.size = NSSize(width: 512, height: 512)
        let style = CachedStyle(
            icon: icon,
            accent: ModeHUDAppIconAccentExtractor.representativeAccent(from: source)
        )
        cacheByApplicationPath[applicationPath] = style
        return style
    }
}

/// Samples a tiny 32 × 32 raster, ignores transparent pixels, and chooses the
/// strongest populated chromatic cluster. This avoids the muddy brown/grey a
/// raw whole-icon average produces while remaining bounded to 1,024 pixels per
/// app and running only on a cache miss.
enum ModeHUDAppIconAccentExtractor {
    private struct BucketKey: Hashable {
        let hue: Int
        let saturation: Int
        let brightness: Int
    }

    private struct Bucket {
        var weight = 0.0
        var red = 0.0
        var green = 0.0
        var blue = 0.0

        mutating func add(_ color: NSColor, weight sampleWeight: Double) {
            weight += sampleWeight
            red += Double(color.redComponent) * sampleWeight
            green += Double(color.greenComponent) * sampleWeight
            blue += Double(color.blueComponent) * sampleWeight
        }
    }

    static func representativeAccent(from image: NSImage) -> ScimitarKit.RGBColor? {
        guard let raster = rasterize(image) else { return nil }
        var chromatic: [BucketKey: Bucket] = [:]
        var neutralWeight = 0.0
        var neutralLuminance = 0.0

        for y in 0..<raster.pixelsHigh {
            for x in 0..<raster.pixelsWide {
                guard let sampled = raster.colorAt(x: x, y: y)?
                    .usingColorSpace(.deviceRGB)
                else { continue }
                let alpha = Double(sampled.alphaComponent)
                guard alpha >= 0.18 else { continue }

                let red = Double(sampled.redComponent)
                let green = Double(sampled.greenComponent)
                let blue = Double(sampled.blueComponent)
                let maximum = max(red, green, blue)
                let minimum = min(red, green, blue)
                let saturation = maximum > 0 ? (maximum - minimum) / maximum : 0

                neutralWeight += alpha
                neutralLuminance += (0.2126 * red + 0.7152 * green + 0.0722 * blue) * alpha

                guard saturation >= 0.18, maximum >= 0.12 else { continue }
                let hue = hue(red: red, green: green, blue: blue, maximum: maximum, minimum: minimum)
                let key = BucketKey(
                    hue: min(23, Int(hue * 24)),
                    saturation: min(2, Int(saturation * 3)),
                    brightness: min(2, Int(maximum * 3))
                )
                let weight = alpha * (0.35 + 0.65 * saturation) * (0.65 + 0.35 * maximum)
                var bucket = chromatic[key, default: Bucket()]
                bucket.add(sampled, weight: weight)
                chromatic[key] = bucket
            }
        }

        if let winner = chromatic.values.max(by: { $0.weight < $1.weight }),
           winner.weight > 0 {
            let red = winner.red / winner.weight
            let green = winner.green / winner.weight
            let blue = winner.blue / winner.weight
            return normalizedAccent(red: red, green: green, blue: blue)
        }

        guard neutralWeight > 0 else { return nil }
        // Neutral icons still receive a legible grey identity rather than an
        // invisible near-black or blown-out white perimeter and mouse colour.
        let luminance = max(0.55, min(0.88, neutralLuminance / neutralWeight))
        return ScimitarKit.RGBColor(
            unitRed: luminance,
            unitGreen: luminance,
            unitBlue: luminance
        )
    }

    private static func rasterize(_ image: NSImage) -> NSBitmapImageRep? {
        let size = 32
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: size,
            pixelsHigh: size,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
        NSGraphicsContext.current = context
        NSColor.clear.setFill()
        NSRect(x: 0, y: 0, width: size, height: size).fill()
        image.draw(
            in: NSRect(x: 0, y: 0, width: size, height: size),
            from: .zero,
            operation: .copy,
            fraction: 1,
            respectFlipped: false,
            hints: [.interpolation: NSImageInterpolation.high]
        )
        context.flushGraphics()
        return bitmap
    }

    private static func normalizedAccent(
        red: Double,
        green: Double,
        blue: Double
    ) -> ScimitarKit.RGBColor {
        let maximum = max(red, green, blue)
        let minimum = min(red, green, blue)
        let saturation = maximum > 0 ? (maximum - minimum) / maximum : 0
        let hue = hue(red: red, green: green, blue: blue, maximum: maximum, minimum: minimum)
        return hsv(
            hue: hue,
            saturation: max(0.58, min(0.92, saturation * 1.08)),
            brightness: max(0.72, min(0.96, maximum))
        )
    }

    private static func hue(
        red: Double,
        green: Double,
        blue: Double,
        maximum: Double,
        minimum: Double
    ) -> Double {
        let delta = maximum - minimum
        guard delta > 0 else { return 0 }
        let raw: Double
        if maximum == red {
            raw = (green - blue) / delta
        } else if maximum == green {
            raw = 2 + (blue - red) / delta
        } else {
            raw = 4 + (red - green) / delta
        }
        let turns = raw / 6
        return turns < 0 ? turns + 1 : turns
    }

    private static func hsv(
        hue: Double,
        saturation: Double,
        brightness: Double
    ) -> ScimitarKit.RGBColor {
        let sectorValue = (hue - floor(hue)) * 6
        let sector = Int(floor(sectorValue)) % 6
        let fraction = sectorValue - floor(sectorValue)
        let p = brightness * (1 - saturation)
        let q = brightness * (1 - fraction * saturation)
        let t = brightness * (1 - (1 - fraction) * saturation)
        let rgb: (Double, Double, Double)
        switch sector {
        case 0: rgb = (brightness, t, p)
        case 1: rgb = (q, brightness, p)
        case 2: rgb = (p, brightness, t)
        case 3: rgb = (p, q, brightness)
        case 4: rgb = (t, p, brightness)
        default: rgb = (brightness, p, q)
        }
        return ScimitarKit.RGBColor(unitRed: rgb.0, unitGreen: rgb.1, unitBlue: rgb.2)
    }
}

enum ModeHUDPointerFocusMetrics {
    /// Drawn just outside the card inside the 9-point grid gutter, so the
    /// outline never changes card geometry, titles or printed labels.
    static let outset: CGFloat = 4
    static let lineWidth: CGFloat = 3.5
    static let armedDash: [CGFloat] = [9, 5]
}

/// Wand navigation cursor. Solid while moving; marching dashes once a
/// held-wheel card is armed for tilt adjustment; a coloured ratchet ring
/// while it is adjusted.
struct ModeHUDPointerFocusRing: View {
    let focus: ModeHUDPointerFocus
    var accent: Color = .white
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let adjustment = focus.adjustment {
            WandAdjustRing(adjustment: adjustment, accent: accent)
        } else {
            // Ticks only while armed dots are marching (`WandArmedOutlineStyle`).
            TimelineView(WandArmedOutlineStyle.schedule(for: focus, reduceMotion: reduceMotion)) { timeline in
                WandLiquidOutline(pullX: focus.pullX, pullY: focus.pullY)
                    .stroke(
                        LinearGradient(colors: [.white, .white.opacity(0.65), .white],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(
                            lineWidth: ModeHUDPointerFocusMetrics.lineWidth,
                            dash: focus.isArmed ? WandArmedOutlineStyle.dash : [],
                            dashPhase: focus.isArmed
                                ? WandArmedOutlineStyle.dashPhase(at: timeline.date, reduceMotion: reduceMotion)
                                : 0
                        )
                    )
            }
            .padding(-ModeHUDPointerFocusMetrics.outset)
            .shadow(color: Color.white.opacity(0.75), radius: 6)
            .allowsHitTesting(false)
        }
    }
}

enum ModeHUDAppBackdropMetrics {
    /// Preserve recognizable icon structure while still letting it behave as
    /// atmosphere behind the app-mode trigger label.
    static let scale: CGFloat = 1.14
    static let blurRadius: CGFloat = 8
}

struct ModeHUDView: View {
    @ObservedObject var model: ModeHUDViewModel
    /// ImageRenderer cannot render AppKit glass. In offscreen checks the
    /// Default panel stays clear and other materials use a neutral stand-in.
    var usesNativeGlass = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var wandOutline
    private let gridPadding: CGFloat = 27
    private let gridCardCornerRadius: CGFloat = 12

    private var displayAccent: Color {
        Color(model.presentationStyle.displayAccent(model.accent))
    }

    var body: some View {
        if model.source == .wand {
            wandBody
        } else {
            gridBody
        }
    }

    /// Ethan's circular wand HUD: its cards float over the desktop.
    /// His "square background" was the shared outer glass and perimeter;
    /// only the mouse grid retains that panel background. The same glass now
    /// shows through each wheel card alone (`WandWheelBacking`).
    private var wandBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let problem = model.problem, !problem.isEmpty {
                problemBanner(problem)
            }
            WandRadialWheel(model: model, reduceMotion: reduceMotion, usesNativeGlass: usesNativeGlass)
                // Retire active springs and Core Animation layers at the switch.
                // Keep the open panel, current focus, held input and hit geometry.
                .id(model.movesHUD)
                .transaction { if !model.movesHUD || reduceMotion { $0.disablesAnimations = true; $0.animation = nil } }
            wandFeedback
        }
        .padding(.vertical, WandWheelMetrics.panelPadding)
        .padding(.horizontal, WandWheelMetrics.panelPadding + WandWheelMetrics.sideRoom)
        .frame(width: WandWheelMetrics.panelWidth)
    }

    private var gridBody: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let problem = model.problem, !problem.isEmpty {
                problemBanner(problem)
            }

            grid
                .animation(reduceMotion ? nil : .interactiveSpring(response: 0.22, dampingFraction: 0.78),
                           value: model.pointerFocus?.cell)
                .animation(reduceMotion ? nil : .linear(duration: 0.03),
                           value: model.pointerFocus?.pullX)
                .animation(reduceMotion ? nil : .linear(duration: 0.03),
                           value: model.pointerFocus?.pullY)
            footer
        }
        .padding(gridPadding)
        .frame(width: extendedWandGrid ? extendedWandWidth : 705)
        .background(panelBackground)
    }

    private var displayRows: [[PhysicalCell]] {
        PhysicalCell.wandRows(source: model.source, legend: model.legend)
    }
    private var extendedWandGrid: Bool { displayRows.contains { $0.count > 4 } }
    private var extendedWandWidth: CGFloat {
        let columns=displayRows.map(\.count).max() ?? 4
        let reviewDivider=model.legend.contains { $0.cell == .wandReviewChanges } ? 14 : 0
        return CGFloat(columns * 156 + (columns - 1) * 9 + 54 + reviewDivider)
    }
    private var grid: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(Array(displayRows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 9) {
                    ForEach(row, id: \.self) { cell in
                        if cell == .wandReviewChanges {
                            Rectangle().fill(Color.white.opacity(0.35)).frame(width:1,height:64).padding(.horizontal,6)
                        }
                        legendCell(for: cell).frame(width: extendedWandGrid ? 156 : nil)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func legendCell(for cell: PhysicalCell) -> some View {
        if let item = model.legend.first(where: { $0.cell == cell }) {
            let selected = item.cell == model.selection?.cell
            let cardColors = ModeHUDCardColors(
                modeAccent: model.accent,
                actionAccent: item.accent,
                destinationModeAccent: item.destinationModeAccent,
                usesAppArtwork: item.appBackdrop != nil,
                presentationStyle: model.presentationStyle
            )
            let borderTreatment = ModeHUDCardBorderTreatment(
                isSelected: selected,
                isModeNavigation: item.destinationModeAccent != nil
            )
            let reviewSelected = model.wandReviewSelection == item.cell
            let fillColor = reviewSelected ? Color(item.accent) : (item.cell.wandReviewMode != nil ? Color(red:0.055,green:0.075,blue:0.10) : Color(cardColors.fill))
            let borderColor = Color(cardColors.border)
            let foregroundColor = reviewSelected ? Color.black : (item.cell.wandReviewMode != nil ? Color.white : Color(cardColors.foreground))
            let shape = RoundedRectangle(cornerRadius: gridCardCornerRadius, style: .continuous)
            let mouseHint = model.source.isPhysicalAdapter ? item.mouseHint : nil
            VStack(spacing: mouseHint == nil ? 4.5 : 2) {
                // Click part first, then the held part ending in its motion
                // arrow (see `ModeHUDGesture`). A long mixed title shrinks a
                // little rather than truncating either half.
                Text(item.displayTitle(on: model.source).uppercased())
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .lineLimit(2)
                    .minimumScaleFactor(ModeHUDLayoutMetrics.cardTitleMinimumScale)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(foregroundColor)
                if let mouseHint {
                    VStack(spacing: 0) {
                        ForEach(mouseHint.lines, id: \.self) { line in
                            Text(line)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(ModeHUDLayoutMetrics.cardTitleMinimumScale)
                                .foregroundStyle(foregroundColor)
                        }
                    }
                }
                Text(item.printedControlLabel(on: model.source).uppercased())
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(foregroundColor)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(
                "\(item.accessibilityDescription(on: model.source)), \(item.printedControlLabel(on: model.source))"
            ))
            // Leave room for “11 + wheel click → next window” at the native
            // card size without shrinking the small text. Found and fixed by GPT-6.3 Astra.
            .padding(.horizontal, ModeHUDLayoutMetrics.cardHorizontalContentInset / (mouseHint == nil ? 1 : 2))
            .frame(maxWidth: .infinity, minHeight: 66)
            .padding(.vertical, 12)
            .background(
                cardBackground(
                    shape: shape,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    borderTreatment: borderTreatment,
                    selected: selected,
                    usesStrongDestinationFill: item.cell.wandReviewMode != nil || cardColors.usesStrongDestinationFill,
                    appIcon: model.appIcons[item.cell]
                )
            )
            .overlay {
                if item.cell.wandReviewMode != nil {
                    shape.fill(Color(item.accent).opacity(0.12)).allowsHitTesting(false)
                    shape.strokeBorder(Color(item.accent).opacity(0.7),lineWidth:1.5).allowsHitTesting(false)
                }
                if model.wandReviewSelection == item.cell {
                    shape.strokeBorder(Color(item.accent),lineWidth:5)
                        .padding(-5).shadow(color:Color(item.accent).opacity(0.6),radius:6).allowsHitTesting(false)
                    Image(systemName:"lock.fill").font(.system(size:11,weight:.bold))
                        .foregroundStyle(Color(item.accent)).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topTrailing).padding(7)
                }
                if model.isActive, let focus = model.pointerFocus, focus.cell == item.cell {
                    ModeHUDPointerFocusRing(focus: focus, accent: Color(item.accent))
                        .matchedGeometryEffect(id: "wand-focus", in: wandOutline)
                }
            }
        }
    }

    /// Ethan, of the wand's mode, gesture and version line: "We don't need
    /// that floating there. That's ugly, mate." At rest this row is empty. It
    /// keeps its height so the wheel stays where it was, and where he dragged
    /// it, when a short result message comes and goes.
    private var wandFeedback: some View {
        let type = ModeHUDFooterType(source: .wand)
        return HStack(spacing: 9) {
            if let feedback = model.feedback {
                HStack(spacing: 9) { feedbackLine(feedback, type) }
                    .background { wandNotice(.notice(for: feedback.tone), ink: feedbackInk(feedback.tone), clip: .capsule, beats: 2)
                        // Drawn past the words, so the row keeps its layout.
                        .padding(.horizontal, -13).padding(.vertical, -7) }
            } else {
                Text(" ")
                    .font(.system(size: type.title, weight: .bold, design: .rounded))
                    .accessibilityHidden(true)
            }
            Spacer()
        }
    }

    /// The physical mice's footer. The wand has only `wandFeedback`.
    private var footer: some View {
        let type = ModeHUDFooterType(source: model.source)
        return HStack(spacing: 9) {
            if let feedback = model.feedback {
                feedbackLine(feedback, type)
            } else {
                Text(model.modeTitle.uppercased())
                    .font(.system(size: type.title, weight: .bold, design: .rounded))
                    .foregroundStyle(displayAccent)
            }

            Spacer()

            if model.legend.contains(where: { $0.gesture != nil }) {
                Text(ModeHUDCopy.gestureHint(for: model.source).uppercased())
                    .font(.system(size: type.hint, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Text("\(model.source.displayName.uppercased())  ·  \(model.appVersion.uppercased())")
                .font(.system(size: type.version, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private func feedbackLine(_ feedback: ModeHUDFeedback, _ type: ModeHUDFooterType) -> some View {
        Circle()
            .fill(feedbackColor(feedback.tone))
            .frame(width: type.dot, height: type.dot)
        Text(feedback.message.uppercased())
            .font(.system(size: type.feedback, weight: .bold, design: .rounded))
            .foregroundStyle(feedbackColor(feedback.tone))
            .lineLimit(1)
            .minimumScaleFactor(type.feedbackMinimumScale)
            .modifier(ModeHUDFooterLegibility(isOn: type.floatsOverDesktop))
    }

    /// The background of a message on the wand's HUD. Sent, confirmed, not
    /// confirmed and failed each have their own motif as well as their own
    /// colour. A dark plate keeps the coloured words readable on any desktop.
    /// The motif depends on the kind of message only, so a level that reports
    /// every step keeps one motion instead of restarting it. The mice never
    /// use this. — Claude Opus 5.6
    private func wandNotice(_ motif: WandMotif, ink: WandMotifInk, clip: WandMotifContent.Clip, beats: Int) -> some View {
        let radius: CGFloat
        if case .rounded(let value) = clip { radius = value } else { radius = 100 }
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        return ZStack {
            shape.fill(Color(red: 0.045, green: 0.06, blue: 0.09).opacity(0.86))
            shape.fill(ink.color.opacity(0.14))
            WandMotifBackdrop(content: .pill(motif, ink: ink, clip: clip, quiet: 0.4, beats: beats), live: usesNativeGlass && model.hudAnimations)
            shape.strokeBorder(ink.color.opacity(0.5), lineWidth: 1)
        }
    }

    private func feedbackColor(_ tone: ModeHUDFeedback.Tone) -> Color {
        let ink = feedbackInk(tone)
        return Color(red: ink.red, green: ink.green, blue: ink.blue)
    }

    private func feedbackInk(_ tone: ModeHUDFeedback.Tone) -> WandMotifInk {
        switch tone {
        case .confirmed:
            return WandMotifInk(red: 0.25, green: 0.95, blue: 0.55)
        case .informational:
            return WandMotifInk(red: 0.36, green: 0.78, blue: 1.0)
        case .notConfirmed:
            return WandMotifInk(red: 1.0, green: 0.68, blue: 0.22)
        }
    }

    @ViewBuilder
    private var panelBackground: some View {
        let radius = model.isDefaultLegend ? gridPadding + gridCardCornerRadius : gridPadding
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            if usesNativeGlass {
                if model.isDefaultLegend, #available(macOS 26.0, *) {
                    // The Dock-like Default panel uses one filled native surface.
                    // The former stroked path also refracted at its square inner corners.
                    Color.clear.glassEffect(.regular, in: shape)
                } else {
                    ModeHUDNativeGlassBackground(cornerRadius: radius).clipShape(shape)
                }
            } else if !model.isDefaultLegend {
                shape.fill(ModeHUDNativeGlass.offscreenStandIn)
            }

            if model.isDefaultLegend {
                shape.strokeBorder(displayAccent.opacity(0.28), lineWidth: 1)
            } else {
                shape.strokeBorder(
                    displayAccent.opacity(model.isActive ? 1 : 0.32),
                    lineWidth: model.outlineWidth ?? (model.presentationStyle == .boldOpaque ? 3 : 2.75)
                )
            }
        }
    }

    @ViewBuilder
    private func cardBackground(
        shape: RoundedRectangle,
        fillColor: Color,
        borderColor: Color,
        borderTreatment: ModeHUDCardBorderTreatment,
        selected: Bool,
        usesStrongDestinationFill: Bool,
        appIcon: NSImage?
    ) -> some View {
        ZStack {
            shape.fill(cardFill(
                fillColor,
                selected: selected,
                usesStrongDestinationFill: usesStrongDestinationFill,
                hasArtwork: appIcon != nil
            ))

            if let appIcon {
                GeometryReader { geometry in
                    Image(nsImage: appIcon)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFill()
                        .frame(
                            width: geometry.size.width,
                            height: geometry.size.height
                        )
                        .scaleEffect(ModeHUDAppBackdropMetrics.scale)
                        .saturation(1.35)
                        .contrast(1.08)
                        .blur(radius: ModeHUDAppBackdropMetrics.blurRadius, opaque: true)
                }
                .clipShape(shape)

                // Keep the real icon recognisable as atmosphere without
                // smearing away its identity or competing with the label.
                shape.fill(Color.black.opacity(0.28))
                shape.fill(fillColor.opacity(0.18))
            }

            if !model.isDefaultLegend {
                shape.strokeBorder(
                    borderColor.opacity(borderTreatment.opacity),
                    lineWidth: borderTreatment.lineWidth
                )
            }
        }
        .clipShape(shape)
    }

    private func cardFill(
        _ color: Color,
        selected: Bool,
        usesStrongDestinationFill: Bool,
        hasArtwork: Bool
    ) -> Color {
        switch model.presentationStyle {
        case .neutral:
            if usesStrongDestinationFill {
                return color
            }
            let idleOpacity = model.isDefaultLegend && !hasArtwork ? ModeHUDCardColors.defaultActionFillOpacity : 0.24
            return color.opacity(selected ? 0.58 : idleOpacity)
        case .boldOpaque:
            return color
        }
    }

    private func problemBanner(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 16.5, weight: .medium))
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 15)
            .padding(.vertical, 10.5)
            .background {
                if model.source == .wand {
                    wandNotice(.problem, ink: WandMotifInk(red: 1, green: 0.58, blue: 0.16), clip: .rounded(12), beats: 2)
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.orange.opacity(0.12))
                }
            }
    }
}

/// Uses macOS 26's real AppKit Liquid Glass for the outer panel only. The
/// action cards remain ordinary SwiftUI fills above it: calmer opaque action
/// tints preserve grouping, while mode-navigation cards keep full-strength
/// destination colours. Older macOS releases retain a native AppKit
/// visual-effect material as the compatibility path.
private struct ModeHUDNativeGlassBackground: NSViewRepresentable {
    let cornerRadius: CGFloat
    func makeNSView(context: Context) -> NSView {
        ModeHUDNativeGlass.makeEffectView(cornerRadius: cornerRadius)
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        ModeHUDNativeGlass.update(nsView, cornerRadius: cornerRadius)
    }
}

private extension Color {
    init(_ rgb: ScimitarKit.RGBColor) {
        self.init(
            red: Double(rgb.red) / 255.0,
            green: Double(rgb.green) / 255.0,
            blue: Double(rgb.blue) / 255.0,
            opacity: Double(rgb.alpha) / 255.0
        )
    }
}

/// Footer type sizes. The physical mice keep their desk-distance footer. The
/// wand shows only short result messages there, read from a lounging distance
/// (Ethan, 2026-10-30), so they are larger. A long one may shrink back to the
/// mice's size rather than truncate. The wand's `hint` and `version` are not
/// drawn.
struct ModeHUDFooterType: Equatable {
    let feedback: CGFloat
    let title: CGFloat
    let hint: CGFloat
    let version: CGFloat
    let dot: CGFloat
    let feedbackMinimumScale: CGFloat
    /// The wand footer has no panel behind it (only its cards have glass).
    let floatsOverDesktop: Bool

    init(source: MouseSource) {
        if source == .wand {
            feedback = 17; title = 17; hint = 14; version = 13; dot = 10
            feedbackMinimumScale = 12.5 / 17; floatsOverDesktop = true
        } else {
            feedback = 12.5; title = 13.5; hint = 10; version = 12; dot = 8
            feedbackMinimumScale = 1; floatsOverDesktop = false
        }
    }
}

/// Legible over any desktop, applied only to the wand's result messages,
/// which float without a panel. Card text sits on its own coloured glass, so
/// its light halo is enough there; a message carries a firmer dark edge
/// (stacked tight shadows) plus the same soft glow.
struct ModeHUDFooterLegibility: ViewModifier {
    let isOn: Bool
    func body(content: Content) -> some View {
        if isOn {
            content
                .shadow(color: .black.opacity(0.9), radius: 0.6)
                .shadow(color: .black.opacity(0.9), radius: 0.6)
                .shadow(color: .black.opacity(0.55), radius: 2.5)
        } else {
            content
        }
    }
}
