// Shared Wand wheel positions and the movements that select them. — GPT-6.3 Astra
import Foundation

// MARK: - Layout

/// Ethan's weapon-wheel wand HUD: one card in the centre and every other card
/// spaced evenly around it, so every card is the same distance from the
/// centre. The HUD draws from this layout and the wand selects from it, so
/// what is drawn is exactly what is hit.
///
/// Angles are measured clockwise from 12 o'clock in screen space (x right,
/// y down). The ring keeps the page's legend order clockwise and ends at
/// 12 o'clock. With twelve ring cards, which is Default without VS Code, each
/// numbered card (Corsair 1 to 10) therefore sits at its own clock hour.
/// Other counts, including odd ones, are spaced evenly the same way.
public struct WandRadialLayout: Equatable, Sendable {
    public let center: PhysicalCell?
    public let ring: [PhysicalCell]
    /// Ethan's outer layer: quick actions one step further out on the same
    /// wedge as their parent ring card. The ring keeps its count and angles,
    /// so outer cards never move an inner card. Ordered by parent, then
    /// clockwise within that parent's sector.
    public let outer: [WandOuterCard]

    public init(center: PhysicalCell?, ring: [PhysicalCell], outer: [WandOuterCard] = []) {
        self.center = center
        var seen: Set<PhysicalCell> = center.map { [$0] } ?? []
        let ring = ring.filter { seen.insert($0).inserted }
        self.ring = ring
        // An outer card needs its parent on this ring and its own unique cell.
        let kept = outer.filter { ring.contains($0.parent) && seen.insert($0.cell).inserted }
        self.outer = kept.enumerated().sorted { a, b in
            let pa = ring.firstIndex(of: a.element.parent)!, pb = ring.firstIndex(of: b.element.parent)!
            return pa != pb ? pa < pb : a.offset < b.offset
        }.map(\.element)
    }

    public static let empty = WandRadialLayout(center: nil, ring: [])

    public var isEmpty: Bool { center == nil && ring.isEmpty }

    /// Centre first, then the ring clockwise, then the outer layer.
    public var cells: [PhysicalCell] { (center.map { [$0] } ?? []) + ring + outer.map(\.cell) }

    public func contains(_ cell: PhysicalCell) -> Bool {
        center == cell || ring.contains(cell) || outer.contains { $0.cell == cell }
    }

    // MARK: Outer layer

    public func outerIndex(of cell: PhysicalCell) -> Int? { outer.firstIndex { $0.cell == cell } }

    /// Indices into `outer` of the cards beyond ring card `ringIndex`,
    /// clockwise; `layer` limits them to one reach (1, 2 or 3).
    public func outerIndices(ofRing ringIndex: Int, layer: Int? = nil) -> [Int] {
        guard ring.indices.contains(ringIndex) else { return [] }
        let parent = ring[ringIndex]
        return outer.indices.filter { outer[$0].parent == parent && (layer == nil || outer[$0].layer == layer) }
    }

    /// The parent sector's share a third-layer card spans. Its band reaches
    /// past the second layer, so it keeps to the sector's side nearer a
    /// diagonal, where the fixed square wheel frame has room for it.
    public static let thirdLayerSpan = 2.0 / 3.0

    /// Whether 3 or 9 o'clock runs through this ring card. The HUD keeps extra
    /// room at its two sides only, so a card there can use its whole sector on
    /// the third layer too, straight out from its parent.
    public func facesSideways(ring index: Int) -> Bool {
        abs(sin(angle(at: index))) >= cos(sectorWidth / 2) - 1e-9
    }

    /// The angular range outer cards of `layer` share beyond ring card `parent`.
    private func band(ofRing parent: Int, layer: Int) -> (start: Double, width: Double) {
        let start = angle(at: parent) - sectorWidth / 2
        guard layer > 1, !facesSideways(ring: parent) else { return (start, sectorWidth) }
        let width = sectorWidth * Self.thirdLayerSpan
        // Distance of each sector edge from its nearest diagonal (45° + k·90°).
        func offDiagonal(_ edge: Double) -> Double {
            let quarter = Double.pi / 2
            let phase = (edge - .pi / 4).truncatingRemainder(dividingBy: quarter)
            let value = phase < 0 ? phase + quarter : phase
            return min(value, quarter - value)
        }
        let towardEnd = offDiagonal(start + sectorWidth) <= offDiagonal(start)
        return (towardEnd ? start + sectorWidth - width : start, width)
    }

    /// The ring index of an outer card's parent.
    public func parentRingIndex(ofOuter index: Int) -> Int? {
        guard outer.indices.contains(index) else { return nil }
        return ring.firstIndex(of: outer[index].parent)
    }

    /// An outer card shares its parent's sector with the siblings on its own
    /// layer, split evenly (a third-layer card keeps `thirdLayerSpan` of it).
    public func outerHalfWidth(at index: Int) -> Double {
        guard let parent = parentRingIndex(ofOuter: index) else { return sectorWidth / 2 }
        let layer = outer[index].layer
        return band(ofRing: parent, layer: layer).width / Double(max(1, outerIndices(ofRing: parent, layer: layer).count)) / 2
    }

    /// Centre angle of outer card `index`, radians clockwise from 12 o'clock.
    public func outerAngle(at index: Int) -> Double {
        guard let parent = parentRingIndex(ofOuter: index) else { return 0 }
        let layer = outer[index].layer
        let siblings = outerIndices(ofRing: parent, layer: layer)
        let position = siblings.firstIndex(of: index) ?? 0
        let half = outerHalfWidth(at: index)
        return band(ofRing: parent, layer: layer).start + half * Double(2 * position + 1)
    }

    public func ringIndex(of cell: PhysicalCell) -> Int? { ring.firstIndex(of: cell) }

    /// Angular width of one ring card, in radians.
    public var sectorWidth: Double { 2 * .pi / Double(max(1, ring.count)) }

    /// Centre angle of ring card `index`, in radians clockwise from
    /// 12 o'clock, normalised to (0, 2π].
    public func angle(at index: Int) -> Double {
        Double(index + 1) * sectorWidth
    }

    /// Screen-space unit vector from the centre toward ring card `index`.
    public func direction(at index: Int) -> (x: Double, y: Double) {
        let theta = angle(at: index)
        return (sin(theta), -cos(theta))
    }

    /// Ring card whose sector contains `theta` (radians, clockwise from up).
    public func nearestIndex(toAngle theta: Double) -> Int? {
        guard !ring.isEmpty, theta.isFinite else { return nil }
        let turns = (theta / sectorWidth - 1).rounded()
        let count = ring.count
        return ((Int(turns) % count) + count) % count
    }

    /// Clockwise angle of a screen-space vector, in radians in [0, 2π).
    public static func angle(x: Double, y: Double) -> Double {
        let theta = atan2(x, -y)
        return theta < 0 ? theta + 2 * .pi : theta
    }

    /// Signed shortest angular difference `a - b`, in (-π, π].
    public static func angularDifference(_ a: Double, _ b: Double) -> Double {
        var value = (a - b).truncatingRemainder(dividingBy: 2 * .pi)
        if value <= -.pi { value += 2 * .pi }
        if value > .pi { value -= 2 * .pi }
        return value
    }
}

/// One wand-only quick action in Ethan's outer layer (2026-10-29): "per wedge
/// like a secondary, like quick version or related button if you just go out
/// one more layer but on the same wedge." Its parent is a semantic card, not
/// a ring position, so it stays with that card whatever the ring holds.
public struct WandOuterCard: Equatable, Sendable {
    /// Ethan: "we can actually have them be different heights depending on
    /// their utility". Height is radial thickness; width is the parent sector.
    public enum Height: Equatable, Sendable {
        case thin, large
    }

    public let cell: PhysicalCell
    public let parent: PhysicalCell
    public let height: Height
    /// 1: one reach beyond the ring. 2: one reach beyond the first layer on
    /// the same wedge (Ethan's "third layer wedge", 2026-10-30).
    public let layer: Int

    public init(cell: PhysicalCell, parent: PhysicalCell, height: Height, layer: Int = 1) {
        self.cell = cell
        self.parent = parent
        self.height = height
        self.layer = min(3, max(1, layer))
    }
}

/// The canonical outer-layer definitions. Only cards present in the page's
/// legend are drawn and selectable, so Review changes / Stage files appear
/// only while VS Code is frontmost (when the home legend carries them).
/// The physical mice have no outer layer.
public enum WandOuterLayer {
    public static let home: [WandOuterCard] = [
        // Reach past Space to select the whole field. Moving back in lets
        // the next press replace it with a space without changing pages.
        WandOuterCard(cell: .wandSelectAll, parent: .wandSpace, height: .thin),
        // Ethan wants Undo at the end of a full sweep so he can use it
        // without looking or stopping precisely on the nearer band. — GPT-6.3 Astra
        WandOuterCard(cell: .wandRedo, parent: .keysModeEntry, height: .thin),
        WandOuterCard(cell: .wandUndo, parent: .keysModeEntry, height: .thin, layer: 2),
        // Ethan wants a second reach for the related media action, not a
        // second button. Space now has the former Back slot in the ring.
        WandOuterCard(cell: .wandNextTrack, parent: .wandPlayPause, height: .thin),
        WandOuterCard(cell: .wandSpeed, parent: .youtubeScrubWheelControl, height: .thin),
        // Ethan: rewind is primary. Reach past 2× and Volume to play or pause.
        WandOuterCard(cell: .wandYouTubeVolume, parent: .youtubeScrubWheelControl, height: .thin, layer: 2),
        WandOuterCard(cell: .wandYouTubePlayPause, parent: .youtubeScrubWheelControl, height: .thin, layer: 3),
        // Ethan (2026-10-31): "Just move zoom to the second layer. We don't
        // need brightness." Only home's outer Utility branch changes;
        // Brightness remains available inside the Utility submenu.
        WandOuterCard(cell: .wandZoom, parent: .modePickerEntry, height: .thin),
        // Ethan: Stage files is the first reach past VS Code. A full sweep
        // along the same ray goes straight to Review changes.
        WandOuterCard(cell: .wandReviewFiles, parent: .frontmostAppModeSelector, height: .thin),
        // Give the longer title two lines so it stays readable at a distance.
        WandOuterCard(cell: .wandReviewChanges, parent: .frontmostAppModeSelector, height: .large, layer: 2),
    ]

    /// Select all stays in its existing Utility slot. Reach outward for
    /// Backspace, then Copy; Keys keeps its separate ordinary Backspace key.
    public static let utility: [WandOuterCard] = [
        WandOuterCard(cell: .wandBackspace, parent: .wandSelectAll, height: .thin),
        WandOuterCard(cell: .wandCopy, parent: .wandSelectAll, height: .thin, layer: 2),
    ]

    /// Chrome's own page already holds 2× on the ring, so play and pause sits
    /// directly beyond it. No empty level in between.
    public static let chrome: [WandOuterCard] = [
        WandOuterCard(cell: .wandYouTubePlayPause, parent: ChromeModeAction.holdYouTubeDoubleSpeed.cell, height: .thin),
    ]

    /// The outer layer a wand page carries; only cards in its legend are drawn.
    public static func cards(page: ModePickerPage, isHome: Bool, appTarget: AppSpecificTarget? = nil) -> [WandOuterCard] {
        if isHome { return home }
        switch page {
        case .modes: return utility
        case .appSpecific where appTarget == .chrome: return chrome
        default: return []
        }
    }
}

public extension WandRadialLayout {
    /// The one definition of each wand page's wheel.
    ///
    /// * Home puts Switch App in the centre, so a tap with no movement still
    ///   switches app. Every other home card, including Play/Pause and the
    ///   VS Code review cards when present, goes around it in legend order.
    /// * Child pages put their own exit in the centre: on an app page that is
    ///   cell 2, otherwise cell 10. A wand exit returns to the parent page.
    ///   App pages also map cell 10 to the same exit, so that duplicate is
    ///   left out of the ring rather than taking a second slot.
    /// * Unassigned Spare cards stay on the physical mouse grids but are left
    ///   out of the wand ring, so every wand slot does something.
    /// * Home adds the outer layer (`WandOuterLayer.home`) for the cards its
    ///   legend carries. Outer cards never enter the ring, so the twelve home
    ///   ring cards keep their clock positions whatever app is frontmost.
    static func wandMenu(
        legend: [ModeHUDLegendItem],
        page: ModePickerPage,
        isHome: Bool,
        appTarget: AppSpecificTarget? = nil
    ) -> WandRadialLayout {
        let center: PhysicalCell = isHome ? .switchApp : WandSelectionController.startCell(for: page)
        let duplicateExits: Set<PhysicalCell> = !isHome && (page == .appSpecific || page == .chromeWebsites)
            ? [.modeExit]
            : []
        let outer = WandOuterLayer.cards(page: page, isHome: isHome, appTarget: appTarget)
            .filter { card in legend.contains { $0.cell == card.cell } }
        return menu(legend: legend, center: center, omitting: duplicateExits, outer: outer,
                    order: WandRingOrder.order(page: page, isHome: isHome, appTarget: appTarget))
    }

    static func menu(
        legend: [ModeHUDLegendItem],
        center: PhysicalCell?,
        omitting omitted: Set<PhysicalCell> = [],
        outer: [WandOuterCard] = [],
        order: [PhysicalCell]? = nil
    ) -> WandRadialLayout {
        let centre = center.flatMap { cell in legend.contains { $0.cell == cell } ? cell : nil }
        // Outer membership belongs to this page. Select All still has a
        // normal ring slot (and its own outer cards) in Utility.
        let outerCells = Set(outer.map(\.cell))
        var ring = legend
            .filter { $0.cell != centre && !omitted.contains($0.cell) && !$0.isUnassignedSpare
                && !outerCells.contains($0.cell) }
            .map(\.cell)
        if let order {
            // The page's grouped order first; anything it does not name keeps
            // legend order after it, so a new card is never dropped.
            let rank = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
            ring = ring.enumerated().sorted { a, b in
                let ra = rank[a.element] ?? order.count + a.offset, rb = rank[b.element] ?? order.count + b.offset
                return ra < rb
            }.map(\.element)
        }
        return WandRadialLayout(center: centre, ring: ring, outer: outer)
    }

    /// Presentation fallback for a hand-built wand snapshot that carries no
    /// layout. The coordinator always supplies `wandMenu`; this only keeps a
    /// stray snapshot drawable. Home is recognised by its wand-only
    /// Play/Pause slot; anything else centres its universal exit.
    static func inferred(legend: [ModeHUDLegendItem]) -> WandRadialLayout {
        let isHome = legend.contains { $0.cell == .wandPlayPause }
        let outer = isHome ? WandOuterLayer.home.filter { card in legend.contains { $0.cell == card.cell } } : []
        return menu(legend: legend, center: isHome ? .switchApp : .modeExit, outer: outer,
                    order: isHome ? WandRingOrder.home : nil)
    }
}

/// Ethan's grouped wand wheels (2026-10-30): "back and forward should be next
/// to each other in the top level. And I think keys mode and utility mode
/// should be together, as well as app mode at the top ... do similar
/// arrangement in other submenus where it makes obvious sense"; and in Keys,
/// "up, down, left and right need to be near each other". This supersedes the
/// physical-grid order the wand wheel used to keep. Each list runs clockwise
/// from one sector past 12 o'clock, so its last card sits at 12. The physical
/// mice keep their own grids; this order is the wand wheel's only.
public enum WandRingOrder {
    private static func cells(_ raw: [Int]) -> [PhysicalCell] { raw.map { PhysicalCell(rawValue: $0)! } }

    /// Ethan has more clearance to move up than down. Keep frequent
    /// actions near noon, switching modes and Close near the bottom.
    /// Current App has a dedicated shortcut. On Home it sits immediately
    /// left of Utility. Copy/Paste is at noon ("make the copy paste thing be
    /// at the top of the HUD"), with New Codex Chat to its left.
    /// Ethan usually presses Enter after pasting, so Enter is immediately
    /// clockwise, followed by Space with Select All outside it.
    /// Draw to Text is straight left and Volume/Brightness below it.
    /// Keep one order for drawing and aiming. Outer shortcuts follow
    /// their parents, including Select All beyond Space and Zoom beyond Utility.
    public static let home: [PhysicalCell] = [
        PhysicalCell(rawValue: 7)!, .wandSpace, .youtubeScrubWheelControl, .modeExit,
        .keysModeEntry, .modePickerEntry, .frontmostAppModeSelector, .wandLevels,
        .wandHandwriting, .wandPlayPause, .wandCodexNewChat, .clipboardWheelControl
    ]

    /// The direction of a held stroke chooses the arrow, freeing three slots.
    public static let keys: [PhysicalCell] = [
        .wandArrows,
        KeysModeAction.pressBackspace.cell, KeysModeAction.insertSpace.cell, KeysModeAction.holdShift.cell,
        KeysModeAction.undo.cell, KeysModeAction.save.cell,
        .keypadModeSelector, .mediaTracksWheelControl,
    ]

    /// Like home: Keys, Choose App Specific and Extra Utilities at the top;
    /// display values (Zoom, Brightness) then desktop and windows (Mission /
    /// Desktop, Spaces, Magnet), then the one-press utilities.
    public static let utility: [PhysicalCell] = [
        .extraUtilitiesSelector, .zoomWheelControl, .brightnessWheelControl,
        .systemOverviewWheelControl, .spacesWheelControl, .magnetWheelControl,
        .wandSelectAll, .storedPassword, .wandQuitApp,
        .keysModeSelector, .appSpecificModeSelector,
    ]

    /// Ethan wants Cycle Speed where New Chat was and Open Side Chat
    /// where Voice Mode was. Swap just these two pairs on the Wand.
    /// Keep Pin and Chat selection opposite, and follow actions if a
    /// physical mouse button changes. — GPT-6.3 Astra
    public static let codex: [PhysicalCell] = [
        CodexMode.reasoningEffortWheelCell, CodexModeAction.newTask.cell,
        CodexModeAction.toggleVoiceMode.cell, CodexModeAction.pressEnter.cell,
        CodexMode.chatHistoryWheelCell, CodexModeAction.closeTab.cell,
        CodexModeAction.pasteVoiceCommand.cell, CodexModeAction.openSideChat.cell,
        CodexMode.responseSpeedWheelCell, CodexModeAction.togglePin.cell,
    ]

    public static func order(page: ModePickerPage, isHome: Bool, appTarget: AppSpecificTarget?) -> [PhysicalCell]? {
        if isHome { return home }
        switch page {
        case .keys: return keys
        case .modes: return utility
        case .appSpecific where appTarget == .codex: return codex
        default: return nil
        }
    }
}

public extension ModeHUDLegendItem {
    /// Every legend builder labels an unassigned control exactly "Spare".
    var isUnassignedSpare: Bool {
        destinationModeAccent == nil && actionTitle == "Spare"
    }
}

// MARK: - Navigation

/// How the wand steers its weapon wheel.
///
/// Wand rotation moves a virtual stick. The centre card is held until the
/// stick travels `reachDegrees` from the centre; the ring card it was aimed
/// at is then chosen. A ring card is held until the stick comes back
/// within `centerReturnDegrees`, so the band in between absorbs tremor at the
/// centre boundary. Around the ring, the stick must pass a sector edge by
/// `angularHysteresis` of a sector (at most `maximumHysteresisDegrees`)
/// before the neighbour takes over, so tremor on an edge never flickers.
/// Inside the band the ring still follows the stick, one card at a time and
/// with extra hysteresis that grows toward the centre, where the angle is
/// less reliable (see `WandRadialNavigator.bandHysteresis`).
/// The stick saturates at `maximumDegrees`: an over-long sweep never winds
/// up, and a reversal acts at once.
///
/// Outer layer (Ethan: "you have to go up twice to get there ... you don't
/// want to break your muscle memory"): on a ring card that has outer cards,
/// the stick may travel on to `outerReachDegrees` to choose the outer card in
/// that direction, and comes back to the ring card below
/// `outerReturnDegrees`. Ring cards without outer cards keep the ring's
/// `maximumDegrees` saturation, so ordinary aiming is unchanged.
public struct WandRadialTuning: Equatable, Sendable {
    public var reachDegrees: Double
    public var centerReturnDegrees: Double
    public var maximumDegrees: Double
    /// Where a hold that starts on a ring card begins, between reach and
    /// maximum, so a small first movement neither drops to the centre nor
    /// needs to unwind saturation.
    public var restingDegrees: Double
    public var angularHysteresis: Double
    public var maximumHysteresisDegrees: Double
    public var outerReachDegrees: Double
    public var outerReturnDegrees: Double
    public var outerMaximumDegrees: Double
    public var outerRestingDegrees: Double
    /// The third layer, one more reach beyond a first-layer card, with the
    /// same return band below it.
    public var thirdReachDegrees: Double
    public var thirdReturnDegrees: Double
    public var thirdMaximumDegrees: Double
    public var thirdRestingDegrees: Double

    // Continue the same spacing and return margin for the third outer reach.
    fileprivate var extraReach: Double { thirdReachDegrees - outerReachDegrees }

    public init(
        // Ethan (2026-10-31): "The sensitivity on the HUD between switching
        // things needs to be higher ... it's kind of hard sometimes to get the
        // full range." Every radius is about three quarters of its former
        // value (7/4/11/9, 16/13/19/17, 24/21/27/25 degrees), so each reach
        // and the travel around the ring need a quarter less wand rotation.
        // Bands, saturation and hysteresis keep their proportions, so a
        // reversal at the edge still acts at once and nothing winds up.
        reachDegrees: Double = 5.5,
        centerReturnDegrees: Double = 3,
        maximumDegrees: Double = 8.5,
        restingDegrees: Double = 7,
        angularHysteresis: Double = 0.22,
        maximumHysteresisDegrees: Double = 9,
        outerReachDegrees: Double = 12,
        outerReturnDegrees: Double = 10,
        outerMaximumDegrees: Double = 14.5,
        outerRestingDegrees: Double = 13,
        thirdReachDegrees: Double = 18,
        thirdReturnDegrees: Double = 16,
        thirdMaximumDegrees: Double = 20.5,
        thirdRestingDegrees: Double = 19
    ) {
        self.reachDegrees = reachDegrees
        self.centerReturnDegrees = centerReturnDegrees
        self.maximumDegrees = maximumDegrees
        self.restingDegrees = restingDegrees
        self.angularHysteresis = angularHysteresis
        self.maximumHysteresisDegrees = maximumHysteresisDegrees
        self.outerReachDegrees = outerReachDegrees
        self.outerReturnDegrees = outerReturnDegrees
        self.outerMaximumDegrees = outerMaximumDegrees
        self.outerRestingDegrees = outerRestingDegrees
        self.thirdReachDegrees = thirdReachDegrees
        self.thirdReturnDegrees = thirdReturnDegrees
        self.thirdMaximumDegrees = thirdMaximumDegrees
        self.thirdRestingDegrees = thirdRestingDegrees
    }

    /// Bounded copy: radii stay ordered and positive, and the angular band
    /// can never swallow a whole sector.
    var sanitized: WandRadialTuning {
        func bounded(_ value: Double, _ range: ClosedRange<Double>, _ fallback: Double) -> Double {
            value.isFinite ? min(range.upperBound, max(range.lowerBound, value)) : fallback
        }
        let reach = bounded(reachDegrees, 1...60, 5.5)
        let back = bounded(centerReturnDegrees, 0.25...(reach * 0.9), min(3, reach * 0.9))
        let maximum = bounded(maximumDegrees, (reach + 0.5)...120, max(8.5, reach + 0.5))
        let resting = bounded(restingDegrees, reach...maximum, (reach + maximum) / 2)
        // The outer band lies wholly beyond the ring's own saturation.
        let outerReach = bounded(outerReachDegrees, (maximum + 1)...180, max(12, maximum + 1))
        let outerBack = bounded(outerReturnDegrees, (maximum + 0.5)...(outerReach - 0.5), max(maximum + 0.5, outerReach - 3))
        let outerMaximum = bounded(outerMaximumDegrees, (outerReach + 0.5)...240, outerReach + 3)
        let outerResting = bounded(outerRestingDegrees, outerReach...outerMaximum, (outerReach + outerMaximum) / 2)
        // The third band lies wholly beyond the first layer's saturation.
        let thirdReach = bounded(thirdReachDegrees, (outerMaximum + 1)...200, max(18, outerMaximum + 1))
        let thirdBack = bounded(thirdReturnDegrees, (outerMaximum + 0.5)...(thirdReach - 0.5), max(outerMaximum + 0.5, thirdReach - 3))
        let thirdMaximum = bounded(thirdMaximumDegrees, (thirdReach + 0.5)...260, thirdReach + 3)
        let thirdResting = bounded(thirdRestingDegrees, thirdReach...thirdMaximum, (thirdReach + thirdMaximum) / 2)
        return WandRadialTuning(
            reachDegrees: reach,
            centerReturnDegrees: back,
            maximumDegrees: maximum,
            restingDegrees: resting,
            angularHysteresis: bounded(angularHysteresis, 0...0.45, 0.22),
            maximumHysteresisDegrees: bounded(maximumHysteresisDegrees, 0...30, 9),
            outerReachDegrees: outerReach,
            outerReturnDegrees: outerBack,
            outerMaximumDegrees: outerMaximum,
            outerRestingDegrees: outerResting,
            thirdReachDegrees: thirdReach,
            thirdReturnDegrees: thirdBack,
            thirdMaximumDegrees: thirdMaximum,
            thirdRestingDegrees: thirdResting
        )
    }
}

/// Pure weapon-wheel cursor over one `WandRadialLayout`.
public struct WandRadialNavigator: Equatable, Sendable {
    // Ethan wants to compare the original sticky first reach at the same
    // sensitivity. This affects only the first choice from the centre.
    public var nearestOnReach = true
    public let layout: WandRadialLayout
    public let tuning: WandRadialTuning
    /// Virtual stick, in degrees of wand rotation, screen axes.
    public private(set) var positionX: Double
    public private(set) var positionY: Double
    /// nil while the centre card is selected.
    public private(set) var ringIndex: Int?
    /// Index into `layout.outer` while an outer card beyond `ringIndex` is selected.
    public private(set) var outerIndex: Int?
    /// While the centre is selected: the ring card a reach would choose now.
    /// The centre outline leans only toward it, and the reach chooses exactly
    /// it, so what the outline shows is what the wand selects. It keeps the
    /// ring's edge hysteresis, so a stick near a boundary never flickers
    /// between two aims. A return to the centre keeps aiming at the card it
    /// left until the stick clearly points elsewhere.
    public private(set) var aimIndex: Int?

    /// Ethan (2026-11-01): "I'm in utility mode and then I like move it slowly
    /// over to the right. And then it jumps straight to keys mode instead of
    /// chrome mode. It just skips one." A sideways turn moves the stick in a
    /// straight line, so between two top cards it cuts inside the ring. The
    /// band used to freeze the card there and then jump straight to whichever
    /// sector the stick came out in. Inside the band the ring now follows
    /// one card at a time; the extra edge, in sectors, grows from nothing at
    /// the reach to this share at the return radius, where a small wobble
    /// swings the angle most. It stays below one and a half sectors with the
    /// ordinary edge, so slow motion always lands on the adjacent card.
    public static let bandHysteresis = 0.75

    /// Below this share of the return radius the angle is mostly tremor, so
    /// the centre's aim holds instead of following it.
    public static let aimFloor = 1.0 / 3.0

    public init?(
        layout: WandRadialLayout,
        start: PhysicalCell,
        tuning: WandRadialTuning = .init()
    ) {
        guard !layout.isEmpty else { return nil }
        self.layout = layout
        self.tuning = tuning.sanitized
        if let outer = layout.outerIndex(of: start), let parent = layout.parentRingIndex(ofOuter: outer) {
            ringIndex = parent
            outerIndex = outer
        } else if let index = layout.ringIndex(of: start) {
            ringIndex = index
        } else if layout.center != nil {
            ringIndex = nil
        } else {
            ringIndex = 0
        }
        let resting = Self.restingPosition(ringIndex: ringIndex, outerIndex: outerIndex, layout: layout, tuning: self.tuning)
        positionX = resting.x
        positionY = resting.y
    }

    /// Where the stick rests for a card: the centre, or along the card's
    /// direction at `restingDegrees`.
    public static func restingPosition(
        of cell: PhysicalCell,
        in layout: WandRadialLayout,
        tuning: WandRadialTuning = .init()
    ) -> (x: Double, y: Double) {
        let outer = layout.outerIndex(of: cell)
        let ring = outer.flatMap { layout.parentRingIndex(ofOuter: $0) } ?? layout.ringIndex(of: cell)
        return restingPosition(ringIndex: ring, outerIndex: outer, layout: layout, tuning: tuning.sanitized)
    }

    private static func restingPosition(
        ringIndex: Int?,
        outerIndex: Int? = nil,
        layout: WandRadialLayout,
        tuning: WandRadialTuning
    ) -> (x: Double, y: Double) {
        if let outerIndex {
            let theta = layout.outerAngle(at: outerIndex)
            let layer = layout.outer[outerIndex].layer
            let resting = layer == 1 ? tuning.outerRestingDegrees :
                tuning.thirdRestingDegrees + (layer == 3 ? tuning.extraReach : 0)
            return (sin(theta) * resting, -cos(theta) * resting)
        }
        guard let ringIndex else { return (0, 0) }
        let direction = layout.direction(at: ringIndex)
        return (direction.x * tuning.restingDegrees, direction.y * tuning.restingDegrees)
    }

    public var focusedCell: PhysicalCell {
        if let outerIndex { return layout.outer[outerIndex].cell }
        if let ringIndex { return layout.ring[ringIndex] }
        return layout.center ?? layout.ring[0]
    }

    /// The current ring card has outer cards, so the stick may travel on.
    private var ringHasOuter: Bool {
        guard let ringIndex else { return false }
        return !layout.outerIndices(ofRing: ringIndex).isEmpty
    }

    /// The current ring card has a third layer beyond its first.
    private var ringHasThird: Bool {
        guard let ringIndex else { return false }
        return !layout.outerIndices(ofRing: ringIndex, layer: 2).isEmpty
    }

    private var ringHasFourth: Bool {
        guard let ringIndex else { return false }
        return !layout.outerIndices(ofRing: ringIndex, layer: 3).isEmpty
    }

    private var saturation: Double {
        if ringHasFourth { return tuning.thirdMaximumDegrees + tuning.extraReach }
        return ringHasThird ? tuning.thirdMaximumDegrees : ringHasOuter ? tuning.outerMaximumDegrees : tuning.maximumDegrees
    }

    /// The widest band any card on this wheel allows.
    private var widestSaturation: Double {
        if layout.outer.contains(where: { $0.layer == 3 }) { return tuning.thirdMaximumDegrees + tuning.extraReach }
        if layout.outer.contains(where: { $0.layer > 1 }) { return tuning.thirdMaximumDegrees }
        return layout.outer.isEmpty ? tuning.maximumDegrees : tuning.outerMaximumDegrees
    }

    private var radius: Double { (positionX * positionX + positionY * positionY).squareRoot() }

    private var hysteresisRadians: Double {
        min(tuning.angularHysteresis * layout.sectorWidth, tuning.maximumHysteresisDegrees * .pi / 180)
    }

    /// How far from a ring card's centre the stick must point before the
    /// neighbour takes over: the sector edge plus hysteresis at the reach and
    /// beyond, widening through the band toward the return radius.
    private func switchingEdge(at length: Double) -> Double {
        let edge = layout.sectorWidth / 2 + hysteresisRadians
        guard length < tuning.reachDegrees else { return edge }
        let span = max(tuning.reachDegrees - tuning.centerReturnDegrees, 0.0001)
        let depth = max(0, min(1, (tuning.reachDegrees - length) / span))
        return edge + Self.bandHysteresis * layout.sectorWidth * depth
    }

    private func neighbour(of index: Int, clockwise: Bool) -> Int {
        let count = layout.ring.count
        return ((index + (clockwise ? 1 : -1)) % count + count) % count
    }

    /// Applies one bias-corrected angular delta. Returns true only when the
    /// selected card changed.
    @discardableResult
    public mutating func apply(deltaX: Double, deltaY: Double) -> Bool {
        guard deltaX.isFinite, deltaY.isFinite else { return false }
        // Repeated positions keep the stream alive; they are not another
        // movement. Never walk more neighbours using a previous burst after
        // Ethan has stopped the wand on the card he wants.
        guard deltaX != 0 || deltaY != 0 else { return false }
        positionX += deltaX
        positionY += deltaY
        // The widest band first, so the reach this sample made is judged
        // before the card's own saturation pulls the stick back.
        saturate(to: widestSaturation)
        let previous = focusedCell
        resolve()
        // A ring card without an outer band keeps the ring's saturation, so
        // ordinary aiming is exactly as before and never strands the stick out.
        saturate(to: saturation)
        return previous != focusedCell
    }

    private mutating func saturate(to limit: Double) {
        let length = radius
        if length > limit {
            let scale = limit / length
            positionX *= scale
            positionY *= scale
        }
    }

    private mutating func resolve() {
        let length = radius
        let theta = WandRadialLayout.angle(x: positionX, y: positionY)
        guard let current = ringIndex else {
            // On the centre: the stick aims at one ring card, and only a
            // deliberate reach chooses it.
            outerIndex = nil
            updateAim(theta: theta, length: length)
            if length >= tuning.reachDegrees, let choice = nearestOnReach
                ? layout.nearestIndex(toAngle: theta) : aimIndex {
                ringIndex = choice
                aimIndex = nil
                resolveOuter(length: length, theta: theta)
            }
            return
        }
        if layout.center != nil, length < tuning.centerReturnDegrees {
            // Keep aiming at the card just left: the outline returns along
            // its own direction instead of swinging toward stick noise.
            aimIndex = current
            ringIndex = nil
            outerIndex = nil
            return
        }
        let offset = WandRadialLayout.angularDifference(theta, layout.angle(at: current))
        guard length >= tuning.reachDegrees else {
            // Inside the band: never skip a card the stick swept past, and
            // without a centre never trust the angle right at the middle.
            outerIndex = nil
            if layout.ring.count > 1, layout.center != nil || length >= tuning.centerReturnDegrees,
               abs(offset) > switchingEdge(at: length) {
                ringIndex = neighbour(of: current, clockwise: offset > 0)
            }
            return
        }
        if abs(offset) > switchingEdge(at: length) {
            ringIndex = layout.nearestIndex(toAngle: theta)
            outerIndex = nil
        }
        resolveOuter(length: length, theta: theta)
    }

    /// The ring card the centre is aimed at. It changes only once the stick
    /// clearly points past that card's edge, so the aim never flickers on a
    /// boundary, and it holds through tremor right at the middle.
    private mutating func updateAim(theta: Double, length: Double) {
        guard !layout.ring.isEmpty, length >= tuning.centerReturnDegrees * Self.aimFloor else { return }
        // Keep the preview steady near the centre. Ease out this margin
        // over the last quarter of travel so the outline and the first
        // selection agree even after an off-axis start. — GPT-6.3 Astra
        let margin = nearestOnReach ? hysteresisRadians * min(1, max(0, 4 * (1 - length / tuning.reachDegrees))) : hysteresisRadians
        if let aimIndex,
           abs(WandRadialLayout.angularDifference(theta, layout.angle(at: aimIndex)))
            <= layout.sectorWidth / 2 + margin {
            return
        }
        aimIndex = layout.nearestIndex(toAngle: theta)
    }

    /// The outer band beyond the current ring card: a second deliberate reach
    /// outward chooses the sibling in that direction; coming back below the
    /// return radius drops to the ring card.
    private mutating func resolveOuter(length: Double, theta: Double) {
        guard let ringIndex else { outerIndex = nil; return }
        let first = layout.outerIndices(ofRing: ringIndex, layer: 1)
        let third = layout.outerIndices(ofRing: ringIndex, layer: 2)
        guard !first.isEmpty || !third.isEmpty else { outerIndex = nil; return }
        if let far = layout.outerIndices(ofRing: ringIndex, layer: 3).first {
            let threshold = outerIndex == far ? tuning.thirdReturnDegrees : tuning.thirdReachDegrees
            if length >= threshold + tuning.extraReach {
                outerIndex = far
                return
            }
            // A single inward move may cross more than one return boundary.
            if outerIndex == far { outerIndex = nearestOuter(third, theta: theta) }
        }
        // On the third layer: below its return radius, back to the first.
        var leavingThird = false
        if let current = outerIndex, third.contains(current) {
            if length >= tuning.thirdReturnDegrees {
                outerIndex = third.count > 1 ? switchSibling(current, in: third, theta: theta) : current
                return
            }
            outerIndex = nil
            leavingThird = true
        }
        var firstLayer: Int?
        if let current = outerIndex, first.contains(current) {
            if length >= tuning.outerReturnDegrees {
                firstLayer = first.count > 1 ? switchSibling(current, in: first, theta: theta) : current
            }
        } else if length >= (leavingThird ? tuning.outerReturnDegrees : tuning.outerReachDegrees) {
            firstLayer = nearestOuter(first, theta: theta)
        }
        outerIndex = firstLayer
        // A further deliberate reach from the first layer chooses the third.
        if firstLayer != nil || first.isEmpty, !third.isEmpty, length >= tuning.thirdReachDegrees {
            outerIndex = nearestOuter(third, theta: theta)
        }
    }

    /// The sibling in the stick's direction, once it passes a hysteresis band.
    private func switchSibling(_ current: Int, in siblings: [Int], theta: Double) -> Int? {
        let half = layout.outerHalfWidth(at: current)
        let band = min(tuning.angularHysteresis * half * 2, tuning.maximumHysteresisDegrees * .pi / 180)
        let offset = WandRadialLayout.angularDifference(theta, layout.outerAngle(at: current))
        return abs(offset) > half + band ? nearestOuter(siblings, theta: theta) : current
    }

    private func nearestOuter(_ siblings: [Int], theta: Double) -> Int? {
        siblings.min { a, b in
            abs(WandRadialLayout.angularDifference(theta, layout.outerAngle(at: a)))
                < abs(WandRadialLayout.angularDifference(theta, layout.outerAngle(at: b)))
        }
    }

    /// Screen-space pull toward the card that would come next, length ≤ 1.
    ///
    /// Ethan (2026-11-01): "make the animation of the liquid outline thing not
    /// let me do it in any direction, but rather towards an actual valid
    /// wedge so I can actually aim it while it's like midway through
    /// committing that movement." On the centre it leans only toward the
    /// aimed card (`aimIndex`), growing toward the reach, never between two
    /// cards. On a ring card it combines travel toward a neighbour (along the
    /// ring, ±1 at the switching edge) with travel back toward the centre
    /// (1 at the return radius) or out toward an outer card; each is damped
    /// by how close the other is to taking over (`guided`), so the outline
    /// leans toward the one card the wand is heading for. Just after any
    /// change it leans back toward the card that was left, exactly like the
    /// grid outline after a snap.
    public var pull: (x: Double, y: Double) {
        let length = radius
        guard let ringIndex else {
            guard let aimIndex, length > 0 else { return (0, 0) }
            let direction = layout.direction(at: aimIndex)
            let amount = min(1, length / tuning.reachDegrees)
            return (direction.x * amount, direction.y * amount)
        }
        if let outerIndex {
            // Along toward a sibling (or out of the parent sector), and back
            // toward the ring card at the outer return radius.
            let theta = layout.outerAngle(at: outerIndex)
            let direction = (x: sin(theta), y: -cos(theta))
            let tangent = (x: -direction.y, y: direction.x)
            let offset = WandRadialLayout.angularDifference(WandRadialLayout.angle(x: positionX, y: positionY), theta)
            let edge = layout.outerHalfWidth(at: outerIndex) + hysteresisRadians
            let along = max(-1, min(1, offset / max(edge, 0.0001)))
            let layer = layout.outer[outerIndex].layer
            let offsetOut = layer == 3 ? tuning.extraReach : 0
            let reach = layer == 1 ? tuning.outerReachDegrees : tuning.thirdReachDegrees + offsetOut
            let back = layer == 1 ? tuning.outerReturnDegrees : tuning.thirdReturnDegrees + offsetOut
            var inward = max(0, min(1, (reach - length) / (reach - back)))
            if layer == 2, ringHasFourth {
                inward -= max(0, min(1, (length - tuning.thirdMaximumDegrees)
                    / (tuning.thirdReachDegrees + tuning.extraReach - tuning.thirdMaximumDegrees)))
            } else if layer == 1, ringHasThird {
                // Past the first layer's saturation the outline leans out
                // toward the third card, so the third reach is visible.
                inward -= max(0, min(1, (length - tuning.outerMaximumDegrees)
                    / (tuning.thirdReachDegrees - tuning.outerMaximumDegrees)))
            }
            let lean = Self.guided(along: along, inward: inward)
            return Self.clampedUnit(
                x: tangent.x * lean.along - direction.x * lean.inward,
                y: tangent.y * lean.along - direction.y * lean.inward
            )
        }
        let direction = layout.direction(at: ringIndex)
        let tangent = (x: -direction.y, y: direction.x) // clockwise along the ring
        var along = 0.0
        if length > 0, layout.ring.count > 1 {
            let theta = WandRadialLayout.angle(x: positionX, y: positionY)
            let offset = WandRadialLayout.angularDifference(theta, layout.angle(at: ringIndex))
            // The band follows the ring too, so travel toward a neighbour is
            // measured against the same edge that switches to it there.
            along = max(-1, min(1, offset / switchingEdge(at: length)))
        }
        let span = tuning.reachDegrees - tuning.centerReturnDegrees
        var inward = layout.center == nil ? 0 : max(0, min(1, (tuning.reachDegrees - length) / span))
        if ringHasOuter {
            // Beyond the ring's ordinary saturation the outline leans out
            // toward the outer card, so the next reach is visible. With no
            // first-layer card (Utility, whose Zoom is a third-layer card),
            // that next reach is the third.
            let next = layout.outerIndices(ofRing: ringIndex, layer: 1).isEmpty
                ? tuning.thirdReachDegrees : tuning.outerReachDegrees
            inward -= max(0, min(1, (length - tuning.maximumDegrees) / (next - tuning.maximumDegrees)))
        }
        let lean = Self.guided(along: along, inward: inward)
        return Self.clampedUnit(
            x: tangent.x * lean.along - direction.x * lean.inward,
            y: tangent.y * lean.along - direction.y * lean.inward
        )
    }

    /// Leans toward the target that is closer to taking over. Each component
    /// is damped by how far the other has progressed, so a sideways sweep
    /// that also drifts inward reads as travel to the neighbour, a return to
    /// the centre reads as a return, and at the moment either switch happens
    /// the outline points only at the card it switches to. Both are
    /// continuous away from a simultaneous completed reach. Keep the stronger
    /// component's progress: multiplying both by the other's remaining reach
    /// made a diagonal approach shrink back to zero just before selection.
    static func guided(along: Double, inward: Double) -> (along: Double, inward: Double) {
        let towardNeighbour = min(1, abs(along)), towardInOrOut = min(1, abs(inward))
        let remaining = 1 - min(towardNeighbour, towardInOrOut)
        // At the exact shared boundary, show one valid radial destination;
        // neither an invisible outline nor division by zero is useful feedback.
        guard remaining > 1e-9 else { return (0, inward) }
        return (along * (1 - towardInOrOut) / remaining,
                inward * (1 - towardNeighbour) / remaining)
    }

    /// The outline plus, on the centre, the card it is aimed at, so the HUD
    /// can start the next outward morph from that card's direction.
    public var pointerFocus: ModeHUDPointerFocus {
        let value = pull
        let aim = ringIndex == nil ? aimIndex.map { layout.ring[$0] } : nil
        return ModeHUDPointerFocus(cell: focusedCell, pullX: value.x, pullY: value.y, aim: aim)
    }

    private static func clampedUnit(x: Double, y: Double) -> (x: Double, y: Double) {
        let length = (x * x + y * y).squareRoot()
        guard length > 1 else { return (x, y) }
        return (x / length, y / length)
    }
}
