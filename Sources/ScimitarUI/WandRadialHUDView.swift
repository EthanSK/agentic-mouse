import AppKit
import ScimitarKit
import SwiftUI

/// Ethan's weapon-wheel wand HUD: the centre card with every other card
/// spaced evenly around it. Card colours, borders, artwork, review styling
/// and copy are the same as the grid's; only the arrangement differs. The
/// physical mouse HUDs never use this view.
struct WandRadialWheel: View {
    @ObservedObject var model: ModeHUDViewModel
    let reduceMotion: Bool
    /// Live HUDs show native glass through each card; offscreen renders use
    /// the shared neutral stand-in, like `ModeHUDView`.
    var usesNativeGlass = true
    var homeScenes: WandHomeScenes? = nil
    /// Offscreen previews can supply the still canopy without attaching
    /// an AppKit view or starting the ladybirds.
    var canopyPreview: CGImage? = nil
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    private var geometry: WandWheelGeometry {
        WandWheelGeometry(layout: model.wandRadialLayout ?? .inferred(legend: model.legend))
    }

    /// The drawn cards as separate pieces of glass, posed like the cards.
    private func glassCards(center: Bool, ring: [Int], outer: [Int], lifted: WandWheelGeometry.Slot?, open: PhysicalCell?,
                            in geometry: WandWheelGeometry) -> [WandGlassCard] {
        func card(_ id: Int, _ slot: WandWheelGeometry.Slot, _ wedge: WandWedge?, _ frame: CGRect) -> WandGlassCard {
            WandGlassCard(id: id, wedge: wedge, frame: frame,
                          pose: WandCardLift.pose(for: slot, lifted: lifted == slot, in: geometry))
        }
        let first = 1 + geometry.layout.ring.count
        var cards: [WandGlassCard] = center ? [card(0, .center, nil, geometry.centerBounds)] : []
        cards += ring.map { card(1 + $0, .ring($0), geometry.wedge(at: $0), geometry.bounds(at: $0)) }
        for index in outer {
            var piece = card(first + index, .outer(index), geometry.outerWedge(at: index), geometry.fanBounds(at: index))
            piece.fan = geometry.fanOut(at: index)
            piece.isOpen = geometry.layout.outer[index].parent == open
            cards.append(piece)
        }
        return cards
    }

    var body: some View {
        let start = WandHUDTiming.active?.startWheel()
        let geometry = geometry
        let reduceMotion = self.reduceMotion || !model.movesHUD
        let plan = WandWheelPlan.plan(
            for: geometry,
            cards: Dictionary(model.legend.map {
                ($0.cell, Self.entry(for: $0, in: geometry.layout))
            }, uniquingKeysWith: { first, _ in first }),
            locked: model.wandReviewSelection
        )
        let landscapes = model.isActive && model.wandHUDBackgrounds && contrast != .increased
            && !reduceTransparency && geometry.layout.center == .switchApp
            ? (homeScenes ?? WandHomeScenes.installed) : nil
        let drawsCenter = plan.center != nil && (geometry.layout.center.map { item(for: $0) != nil } ?? false)
        let drawnRing = geometry.layout.ring.indices.filter { item(for: geometry.layout.ring[$0]) != nil && $0 < plan.ring.count }
        let drawnOuter = geometry.layout.outer.indices.filter { item(for: geometry.layout.outer[$0].cell) != nil }
        let lifted = model.movesHUD ? model.pointerFocus.flatMap { geometry.slot(for: $0.cell) } : nil
        let open = WandFanOut.openParent(focus: model.pointerFocus?.cell, isActive: model.isActive, in: geometry.layout)
        let glass = WandCardGlass.isOn(native: usesNativeGlass, reduceTransparency: reduceTransparency,
                                       increasedContrast: contrast == .increased)
        let showsIvy = (usesNativeGlass || canopyPreview != nil) && model.isActive && model.wandNatureTrail
            && !geometry.layout.ring.isEmpty && contrast != .increased
        defer {
            if let start {
                WandHUDTiming.active?.wheel(since: start, ivy: showsIvy, smooth: model.hudAnimations && model.smoothHUDSelection && !reduceMotion)
            }
        }
        return ZStack {
            if showsIvy {
                Group {
                    if let canopyPreview, !usesNativeGlass {
                        Image(decorative: canopyPreview, scale: 2).resizable()
                    } else {
                        WandHUDIvy(reduceMotion: reduceMotion, count: geometry.layout.ring.count)
                            .equatable()
                            .id(geometry.layout.ring.count)
                    }
                }
                .frame(width: geometry.size, height: geometry.size)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .zIndex(1.5)
            }
            // Exactly the cards drawn below, so no gutter or corner is backed.
            if glass, #available(macOS 26.0, *) {
                WandLiquidGlassCards(cards: glassCards(center: drawsCenter, ring: drawnRing, outer: drawnOuter,
                                                       lifted: lifted, open: open, in: geometry),
                                     size: geometry.size, reduceMotion: reduceMotion)
                    .equatable()
            } else {
                WandFanBacking(
                    silhouette: WandWheelSilhouette(geometry: geometry, includesCenter: drawsCenter, ringIndices: drawnRing,
                                                    outerIndices: drawnOuter, lifted: lifted),
                    openness: geometry.layout.outer.map { $0.parent == open ? 1 : 0 },
                    size: geometry.size,
                    usesNativeGlass: usesNativeGlass,
                    reduceMotion: reduceMotion
                )
                // One spring moves every group here. Straight from one group to
                // another it follows the one opening; the solid cards on top
                // cover the other's slightly earlier fold.
                .animation(WandFanOut.animation(opening: open != nil, reduceMotion: reduceMotion), value: open)
            }
            if let center = geometry.layout.center, let item = item(for: center), let card = plan.center {
                WandRadialCard(look: WandCardLook(model, cell: item.cell), item: item,
                               shape: .disc(WandCenterDiscShape(radius: WandWheelMetrics.centerRadius)),
                               text: card.text, wheelCenter: geometry.center, artworkFrame: geometry.centerBounds,
                               reduceMotion: reduceMotion, liveMotif: usesNativeGlass && model.hudAnimations, isGlass: glass,
                               header: center == .switchApp ? Self.versionLabel(model.appVersion) : nil,
                               landscape: landscapes?.scene(for: center, in: geometry.layout, calm: model.calmHUDScenes))
                    .wandCardLift(WandCardLift.pose(for: .center, lifted: lifted == .center, in: geometry),
                                  reduceMotion: reduceMotion)
                    .zIndex(lifted == .center ? 1 : 0)
            }
            ForEach(Array(geometry.layout.ring.enumerated()), id: \.element) { index, cell in
                if let item = item(for: cell), index < plan.ring.count {
                    WandRadialCard(look: WandCardLook(model, cell: item.cell), item: item,
                                   shape: .wedge(WandWedgeShape(wedge: geometry.wedge(at: index))),
                                   text: plan.ring[index].text, wheelCenter: geometry.center,
                                   artworkFrame: geometry.bounds(at: index),
                                   reduceMotion: reduceMotion, liveMotif: usesNativeGlass && model.hudAnimations, isGlass: glass,
                                   landscape: landscapes?.scene(for: cell, in: geometry.layout, calm: model.calmHUDScenes))
                        .wandCardLift(WandCardLift.pose(for: .ring(index), lifted: lifted == .ring(index), in: geometry),
                                      reduceMotion: reduceMotion)
                        .zIndex(lifted == .ring(index) ? 1 : 0)
                }
            }
            // Ethan's outer layer: thinner cards beyond their parent, folded
            // into its slim strip until the wand is there.
            ForEach(drawnOuter, id: \.self) { index in
                let card = geometry.layout.outer[index]
                if let item = item(for: card.cell) {
                    WandFanCard(look: WandCardLook(model, cell: item.cell), item: item, fan: geometry.fanOut(at: index), isOpen: card.parent == open,
                                picture: Self.entry(for: item, in: geometry.layout).icons,
                                text: index < plan.outer.count ? plan.outer[index].text : nil,
                                wheelCenter: geometry.center, artworkFrame: geometry.outerBounds(at: index),
                                reduceMotion: reduceMotion, liveMotif: usesNativeGlass && model.hudAnimations, isGlass: glass)
                        .animation(WandFanOut.animation(opening: card.parent == open, reduceMotion: reduceMotion), value: card.parent == open)
                        .wandCardLift(WandCardLift.pose(for: .outer(index), lifted: lifted == .outer(index), in: geometry),
                                      reduceMotion: reduceMotion)
                        // Leaves grow over the large card edges, never
                        // across a folded button's only identifying icon.
                        .zIndex(showsIvy ? (lifted == .outer(index) ? 1.8 : 1.6)
                                        : (lifted == .outer(index) ? 1 : 0))
                }
            }
            WandRadialFocusLayer(model: model, pointer: model.pointer, geometry: geometry, plan: plan,
                                 reduceMotion: reduceMotion, live: usesNativeGlass,
                                 drawnOuter: drawnOuter, openParent: open)
                .zIndex(2)
        }
        .frame(width: geometry.size, height: geometry.size)
    }

    private func item(for cell: PhysicalCell) -> ModeHUDLegendItem? {
        model.legend.first { $0.cell == cell }
    }

    /// Ethan (2026-10-30): the home centre's Switch App says "in tiny text
    /// underneath it ... double click to close", since clicks keep the HUD
    /// open. Every page's centre carries it, so the open HUD itself owns the
    /// way out (also while Keys repeats keys, which once needed a separate
    /// floating "Double-click to exit" capsule).
    ///
    /// Every other card is a picture and its words. Ethan: "I don't like
    /// these icons ... They're too like symboly. I want to use like proper
    /// icons. Are there like macOS native icons we can use?" The authored
    /// title mixes three things a reader has to decode: a shortcut ("⌘A"), the
    /// words, and motion arrows ("↕"). Only the words stay as text. The
    /// picture is a filled macOS symbol or the app's real icon, and the motion
    /// is a macOS arrow beside it, so an adjustable card still says which way
    /// the wand moves. Both are measured in the same plan as the words, and
    /// VoiceOver keeps the full description. — Claude Opus 5.6
    static func entry(for item: ModeHUDLegendItem, in layout: WandRadialLayout) -> WandWheelPlan.Entry {
        if let hint = caption(for: item.cell, in: layout) {
            return .init(title: item.displayTitle(on: .wand), label: hint, labelStyle: .caption,
                         reservesArrows: item.gesture?.isAvailable(on: .wand) == true)
        }
        // The wheel asks for every card on each wand movement.
        if let known = entries[item] { return known }
        let entry = picturedEntry(for: item)
        if entries.count > 256 { entries.removeAll() }
        entries[item] = entry
        return entry
    }

    private static var entries: [ModeHUDLegendItem: WandWheelPlan.Entry] = [:]

    private static func picturedEntry(for item: ModeHUDLegendItem) -> WandWheelPlan.Entry {
        var words = item.displayTitle(on: .wand).split(separator: " ").map(String.init)
        // "⌘S Save" and "⌫ Backspace" name their key first.
        if words.count > 1, let first = words[0].first, "⌘⇧⌥⌃⌫␣⇥↑↓←→".contains(first) { words.removeFirst() }
        let motions = words.compactMap { motion(of: $0) }
        var title = words.filter { motion(of: $0) == nil }.joined(separator: " ")
        let name = title
        switch item.cell {
        case .wandNextTrack:
            title = "Next"
            words = [title]
        case .wandYouTubePlayPause:
            // Its wedge already says YouTube.
            title = "Play/Pause"
            words = [title]
        case .wandYouTubeVolume:
            title = "Volume"
            words = [title, "↕"]
        case .wandLevels where motions.count == 2:
            // Each picture carries its own direction, so the words can be a
            // plain phrase.
            title = "Volume & Brightness"
        default: break
        }

        var icons: [WandCardIcon] = []
        if item.appBackdrop != nil {
            icons = [WandCardIcon(symbol: "app.fill", style: .app, motion: motions.first)]
        } else if item.cell == .wandLevels, motions.count == 2 {
            icons = [WandCardIcon(symbol: "speaker.wave.2.fill", motion: motions[0]),
                     WandCardIcon(symbol: "sun.max.fill", motion: motions[1])]
        } else if let symbol = titleSymbols[name.lowercased()] ?? motifSymbols[WandMotif.card(for: item)] {
            icons = [WandCardIcon(symbol: symbol, motion: motions.first)]
        }
        // An older macOS without a symbol keeps the words, never a hole.
        if !icons.allSatisfy({ NSImage(systemSymbolName: $0.symbol, accessibilityDescription: nil) != nil }) { icons = [] }
        let wordsOnly = words.joined(separator: " ")
        return .init(title: icons.isEmpty ? wordsOnly : title, label: "",
                     reservesArrows: item.cell == .wandYouTubeVolume || item.gesture?.isAvailable(on: .wand) == true,
                     icons: icons, wordsOnly: wordsOnly)
    }

    private static func motion(of word: String) -> ModeHUDGesture.Motion? {
        let all: [ModeHUDGesture.Motion] = [.upDown, .leftRight, .up, .down]
        return all.first { $0.glyph == word }
    }

    /// Cards whose picture is more exact than their motif's, by the words
    /// they show. SF Symbols come with macOS, match its weight and optical
    /// sizes, and need no licence or bundled files. A second library such as
    /// Material would sit beside them in a different drawing style.
    private static let titleSymbols: [String: String] = [
        // Ethan wants the native Space and Return marks on their own, with no keycap.
        "enter": "return", "return": "return", "space": "space", "hold shift": "shift.fill", "tab": "arrow.right.to.line",
        // Home and Utility.
        "play/pause": "playpause.fill", "youtube play/pause": "playpause.fill", "youtube −5s": "gobackward.5", "2×": "forward.fill",
        "next track": "forward.end.fill", "previous track": "backward.end.fill",
        "seek backward": "backward.fill", "seek forward": "forward.fill", "hold 2× speed": "forward.fill",
        "draw to text": "hand.draw.fill", "copy": "doc.on.doc.fill", "screenshot": "camera.viewfinder",
        "utility modes": "wrench.and.screwdriver.fill", "extra utilities": "ellipsis.circle.fill",
        "choose app specific": "square.grid.2x2.fill", "keypad": "square.grid.3x3.fill",
        "app exposé": "macwindow.on.rectangle", "width": "arrow.left.and.right",
        "height": "arrow.up.and.down",
        // Chats, tabs and history.
        "open side chat": "sidebar.right", "chats selection": "bubble.left.and.bubble.right.fill",
        "tab history": "clock.arrow.circlepath", "cursor history": "clock.arrow.circlepath",
        "new tab": "plus", "new window": "plus", "new page": "plus",
        "close tab": "xmark", "close current tab": "xmark", "close window": "xmark",
        "close pane": "xmark", "minimise": "minus",
        // Web and app pages.
        "open website": "globe", "youtube": "play.rectangle.fill", "x": "globe", "facebook": "globe",
        "github": "globe", "linkedin": "globe", "home": "house.fill", "reload": "arrow.clockwise",
        "force reload": "arrow.clockwise", "reload current tab": "arrow.clockwise", "redo": "arrow.uturn.forward",
        "rotate left": "rotate.left.fill", "rotate right": "rotate.right.fill", "archive": "archivebox.fill",
        "open devtools": "hammer.fill", "dictation": "mic.fill", "speak to claude": "mic.fill",
        "flag / unflag": "flag.fill", "get info": "info.circle.fill", "help": "questionmark.circle.fill",
        "shuffle": "shuffle", "repeat": "repeat", "full screen": "arrow.up.left.and.arrow.down.right",
    ]

    /// The picture for everything else. `WandMotif` already decides what each
    /// card on every page is about, so its icon and the animation behind it
    /// always tell the same story, and a new card gets both at once.
    private static let motifSymbols: [WandMotif: String] = [
        .dial: "gearshape.fill", .equalizer: "music.note", .rewind: "arrow.left.circle.fill",
        .advance: "arrow.right.circle.fill", .speed: "bolt.fill", .volume: "speaker.wave.2.fill",
        .brightness: "sun.max.fill", .marquee: "square.dashed.inset.filled", .clipboard: "doc.on.clipboard",
        .create: "plus.bubble.fill", .close: "xmark.circle.fill", .keys: "keyboard.fill",
        .apps: "square.grid.2x2.fill", .zoom: "plus.magnifyingglass", .undo: "arrow.uturn.backward",
        .review: "eye.fill", .stage: "tray.and.arrow.down.fill", .arrows: "dpad.fill",
        .backspace: "delete.left.fill", .shift: "arrow.up", .shiftDown: "arrow.down",
        .save: "square.and.arrow.down.fill", .panels: "rectangle.split.3x1.fill",
        .overview: "rectangle.3.group.fill", .snap: "rectangle.split.2x1.fill", .voice: "waveform",
        .spark: "sparkles", .search: "magnifyingglass", .pin: "pin.fill", .terminal: "terminal.fill",
        .steps: "chart.bar.fill", .profile: "person.crop.circle.fill", .notifications: "bell.fill",
        // `secure` keeps only its words: a lock would say what "PP" holds.
        // `pulse` is an action nobody has described yet, so it gets no guess.
    ]

    /// Every macOS symbol the wheel can draw, so one test can prove they exist.
    static let symbols: [String: String] = {
        var all = titleSymbols
        for (motif, symbol) in motifSymbols { all["motif \(motif.rawValue)"] = symbol }
        for motion in [ModeHUDGesture.Motion.upDown, .leftRight, .up, .down] {
            all["motion \(motion.rawValue)"] = WandCardIcon.symbol(for: motion)
        }
        all["app"] = "app.fill"
        return all
    }()

    /// Two home titles describe their moves only with arrows, which VoiceOver
    /// reads as the arrows themselves.
    static func spokenTitle(for item: ModeHUDLegendItem, on source: MouseSource) -> String {
        if item.cell == .wandLevels {
            return "Volume and Brightness. Hold and tilt up or down for Volume, left or right for Brightness"
        }
        if source == .wand, item.cell == .wandYouTubeVolume {
            return "YouTube Volume. Hold and tilt up for louder or down for quieter in steps of 5%"
        }
        if source == .wand, item.cell == .youtubeScrubWheelControl, item.gesture == nil, item.actionTitle.hasSuffix(" ↔") {
            return "YouTube. Click to rewind 5 seconds. Hold and tilt left or right to move through the video in 5-second steps"
        }
        return item.accessibilityDescription(on: source)
    }

    static func caption(for cell: PhysicalCell, in layout: WandRadialLayout) -> String? {
        layout.center == cell ? ModeHUDCopy.wandDoubleClickCloseHint : nil
    }

    /// Ethan: "just above switch app ... wand V and then the version number".
    /// Read the same installed-bundle identity as the mice's footer, never a saved
    /// version that can become stale after another app update.
    static func versionLabel(_ version: String) -> String {
        version.hasPrefix("v") ? "wand V\(version.dropFirst())" : "wand \(version)"
    }
}

/// Ethan: "replace the middle switch app big circle thing with a big icon of
/// the app as big as possible, but it should cover it and get cut out, masked
/// by the circle." Only the centre card's face changes: its border, outline,
/// lift and selection area stay the card's own. — Claude Opus 5.6
private struct WandSwitchPreviewFace: View {
    let icon: NSImage
    let shape: WandCardShape
    let frame: CGRect
    /// macOS draws an app's tile on 824 of its icon's 1024 points. Growing the
    /// image past that margin lets the tile, not the empty edge, fill the
    /// circle; the tile's rounded corners fall outside it.
    private static let iconScale: CGFloat = 1.27

    var body: some View {
        ZStack {
            // Behind icons that have transparent parts.
            shape.fill(Color(red: 0.045, green: 0.06, blue: 0.09))
            Image(nsImage: icon)
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: frame.width * Self.iconScale, height: frame.height * Self.iconScale)
                .position(x: frame.midX, y: frame.midY)
                .clipShape(shape)
        }
    }
}

/// Opus 5.6 design: the inner arc grows towards the centre's stay-open
/// affordance. It neither moves the label nor adds another hit target.
private struct WandFollowUpArc: Shape {
    let wedge: WandWedge
    var length: CGFloat
    var animatableData: CGFloat {
        get { length }
        set { length = newValue }
    }
    func path(in rect: CGRect) -> Path {
        let radius = wedge.inner + 4
        let mid = wedge.centerAngle - Double.pi / 2
        let half = Double(length / (2 * radius))
        var arc = Path()
        arc.addArc(center: .init(x: rect.midX, y: rect.midY), radius: radius,
                   startAngle: .radians(mid - half), endAngle: .radians(mid + half), clockwise: false)
        return arc
    }
}

/// The highlight and powder follow every sample. A card only needs the
/// visible state for that card. In particular, leaning within one wedge
/// shouldn't rebuild the titles, glass fills or motifs on the whole wheel.
struct WandCardLook: Equatable {
    let source: MouseSource
    let presentationStyle: ModeHUDPresentationStyle
    let accent: ScimitarKit.RGBColor
    let wandUsesNewColors: Bool
    let selected: Bool
    let reviewSelected: Bool
    let hovered: Bool
    let wandShowingFollowUps: Bool
    let wandShowsTouchHint: Bool
    let icon: NSImage?
    let frontmostIcon: NSImage?
    let previousAppIcons: [NSImage]
    /// Home's centre only. The same cell is an ordinary card on other pages.
    let switchPreview: NSImage?

    init(_ model: ModeHUDViewModel, cell: PhysicalCell) {
        source = model.source
        presentationStyle = model.presentationStyle
        accent = model.accent
        wandUsesNewColors = model.wandUsesNewColors
        selected = model.selection?.cell == cell
        reviewSelected = model.wandReviewSelection == cell
        hovered = model.movesHUD && model.isActive && model.pointerFocus?.cell == cell
        wandShowingFollowUps = model.wandShowingFollowUps
        wandShowsTouchHint = model.wandShowsTouchHint
        icon = model.appIcons[cell]
        frontmostIcon = model.appIcons[.frontmostAppModeSelector]
        previousAppIcons = model.previousAppIcons
        switchPreview = cell == .switchApp && model.wandRadialLayout?.center == cell ? model.wandSwitchPreview : nil
    }
}

/// A wheel card's shape: the centre disc or one ring wedge.
enum WandCardShape: InsettableShape {
    case disc(WandCenterDiscShape)
    case wedge(WandWedgeShape)

    func path(in rect: CGRect) -> Path {
        switch self {
        case .disc(let shape): return shape.path(in: rect)
        case .wedge(let shape): return shape.path(in: rect)
        }
    }

    func inset(by amount: CGFloat) -> WandCardShape {
        switch self {
        case .disc(let shape): return .disc(shape.inset(by: amount))
        case .wedge(let shape): return .wedge(shape.inset(by: amount))
        }
    }
}

/// The wand's card colours, old or new. The wheel asks for every card on each
/// wand movement and there are only a few dozen answers, so each is kept.
enum WandCardPalette {
    private struct Key: Hashable {
        let action: ScimitarKit.RGBColor
        let destination: ScimitarKit.RGBColor?
    }
    private static var cache: [Key: ModeHUDCardColors] = [:]

    static func colors(for item: ModeHUDLegendItem, modeAccent: ScimitarKit.RGBColor, style: ModeHUDPresentationStyle,
                       usesNewColors: Bool) -> ModeHUDCardColors {
        // An app's card is its own artwork. Neither scheme repaints that.
        guard usesNewColors, item.appBackdrop == nil else {
            return ModeHUDCardColors(modeAccent: modeAccent, actionAccent: item.accent,
                                     destinationModeAccent: item.destinationModeAccent,
                                     usesAppArtwork: item.appBackdrop != nil, presentationStyle: style)
        }
        let key = Key(action: item.accent, destination: item.destinationModeAccent)
        if let known = cache[key] { return known }
        let colors = ModeHUDCardColors.wand(actionAccent: item.accent, destinationModeAccent: item.destinationModeAccent)
        if cache.count > 256 { cache.removeAll() }
        cache[key] = colors
        return colors
    }
}

/// An outer action on its way between a piece of its parent's strip and its
/// own card. SwiftUI hands it each step of the one spring, and the card, its
/// picture and its words all follow that number.
private struct WandFanCard: View, Animatable {
    let look: WandCardLook
    let item: ModeHUDLegendItem
    let fan: WandFanOut
    let picture: [WandCardIcon]
    let text: WandCardText?
    let wheelCenter: CGPoint
    let artworkFrame: CGRect
    let reduceMotion: Bool
    let liveMotif: Bool
    let isGlass: Bool
    var animatableData: Double

    init(look: WandCardLook, item: ModeHUDLegendItem, fan: WandFanOut, isOpen: Bool, picture: [WandCardIcon],
         text: WandCardText?, wheelCenter: CGPoint, artworkFrame: CGRect, reduceMotion: Bool, liveMotif: Bool, isGlass: Bool) {
        self.look = look
        self.item = item
        self.fan = fan
        // A closed piece shows what the action is. How to move the wand for it
        // waits for the open card.
        self.picture = picture.map { WandCardIcon(symbol: $0.symbol, style: $0.style) }
        self.text = text
        self.wheelCenter = wheelCenter
        self.artworkFrame = artworkFrame
        self.reduceMotion = reduceMotion
        self.liveMotif = liveMotif
        self.isGlass = isGlass
        animatableData = isOpen ? 1 : 0
    }

    var body: some View {
        let wedge = fan.wedge(at: animatableData)
        WandRadialCard(look: look, item: item, shape: .wedge(WandWedgeShape(wedge: wedge)), text: text,
                       wheelCenter: wheelCenter, artworkFrame: artworkFrame, reduceMotion: reduceMotion,
                       liveMotif: liveMotif, isGlass: isGlass,
                       folding: WandCardFolding(openness: animatableData, wedge: wedge, card: fan.card, picture: picture))
    }
}

/// One moment of an outer card's journey.
private struct WandCardFolding {
    let openness: Double
    /// As drawn now, and as it will be when open.
    let wedge: WandWedge
    let card: WandWedge
    let picture: [WandCardIcon]
}

private struct WandRadialCard: View {
    let look: WandCardLook
    let item: ModeHUDLegendItem
    let shape: WandCardShape
    /// Planned whole-word lines, relative to the wheel centre.
    let text: WandCardText?
    let wheelCenter: CGPoint
    /// The card's own bounds, which its app artwork fills edge to edge.
    let artworkFrame: CGRect
    let reduceMotion: Bool
    /// Offscreen renders draw the motif's finished picture instead of layers.
    let liveMotif: Bool
    /// Native glass shows through this card. False keeps the solid card.
    var isGlass = false
    var header: String? = nil
    var landscape: CGImage? = nil
    /// Only outer cards fold away. Every other card is always itself.
    var folding: WandCardFolding? = nil

    /// Home used the mouse map's faint tiles while every other page used full
    /// ones. The new colours give all of the wand's pages one look.
    private var style: ModeHUDPresentationStyle { look.wandUsesNewColors ? .boldOpaque : look.presentationStyle }

    var body: some View {
        let selected = look.selected
        let colors = WandCardPalette.colors(for: item, modeAccent: look.accent, style: style,
                                            usesNewColors: look.wandUsesNewColors)
        let border = ModeHUDCardBorderTreatment(isSelected: selected, isModeNavigation: item.destinationModeAccent != nil)
        let isReview = item.cell.wandReviewMode != nil
        let reviewSelected = look.reviewSelected
        let fill = reviewSelected ? Color(wheel: item.accent)
            : (isReview ? Color(red: 0.055, green: 0.075, blue: 0.10) : Color(wheel: colors.fill))
        let scene = isReview || look.switchPreview != nil ? nil : landscape
        let foreground = scene != nil && colors.foreground.relativeLuminance < 0.5 ? Color.white
            : reviewSelected ? Color.black : (isReview ? Color.white : Color(wheel: colors.foreground))
        let foregroundIsDark = reviewSelected || (scene == nil && !isReview && colors.foreground.relativeLuminance < 0.5)

        // The locked review card stays solid: it is the one that must stand out.
        let glass = isGlass && !reviewSelected && style == .boldOpaque
        let icon = look.icon
        // An app's picture sits just inside the glass edge, as if under it.
        let picture = glass ? shape.inset(by: WandCardGlass.pictureInset) : shape
        // A full-strength border would cover the glass edge. The selected
        // card keeps its own.
        let edge = glass && !selected

        ZStack {
            if glass {
                if icon == nil {
                    WandGlassFill(shape: shape, color: fill, isStrong: isReview || colors.usesStrongDestinationFill)
                } else {
                    shape.fill(fill.opacity(WandCardGlass.action.rim))
                }
            } else {
                shape.fill(cardFill(fill, selected: selected, strong: isReview || colors.usesStrongDestinationFill))
            }
            if let scene {
                Image(decorative: scene, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: artworkFrame.width, height: artworkFrame.height)
                    .position(x: artworkFrame.midX, y: artworkFrame.midY)
                    .clipShape(picture)
                    .accessibilityHidden(true)
                // Ethan wants each scene's own light and colour. Keep
                // contrast local to the lettering and its arrow. The app
                // icon stays sharp beside the title without tinting the photo.
            }
            if let icon, scene == nil {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: artworkFrame.width * ModeHUDAppBackdropMetrics.scale,
                           height: artworkFrame.height * ModeHUDAppBackdropMetrics.scale)
                    .position(x: artworkFrame.midX, y: artworkFrame.midY)
                    .saturation(1.35)
                    .contrast(1.08)
                    .blur(radius: ModeHUDAppBackdropMetrics.blurRadius)
                    .clipShape(picture)
                    .opacity(glass ? WandCardGlass.action.middle : 1)
                picture.fill(Color.black.opacity(0.28))
                picture.fill(fill.opacity(0.18))
            }
            if isReview {
                shape.fill(Color(wheel: item.accent).opacity(0.12))
                shape.strokeBorder(Color(wheel: item.accent).opacity(0.7), lineWidth: 1.5)
            }
            if let app = look.switchPreview {
                WandSwitchPreviewFace(icon: app, shape: shape, frame: artworkFrame)
            } else {
                motif(ink: WandMotifInk(fill: reviewSelected || isReview ? item.accent : colors.fill, foregroundIsDark: foregroundIsDark))
                    .opacity(scene != nil ? 0.6 : (folding.map { WandFanOut.labelOpacity(at: $0.openness) } ?? 1))
            }
            shape.strokeBorder(Color(wheel: colors.border).opacity(border.opacity * (edge ? 0.7 : 1)),
                               lineWidth: border.lineWidth * (edge ? 0.6 : 1))
            if reviewSelected {
                shape.strokeBorder(Color(wheel: item.accent), lineWidth: 5)
                    .shadow(color: Color(wheel: item.accent).opacity(0.6), radius: 6)
            }
            if item.cell.wandAwaitsNextAction, case .wedge(let sector) = shape {
                let visible = look.wandShowingFollowUps
                WandFollowUpArc(wedge: sector.wedge, length: reduceMotion ? 18 : (!visible ? 32 : selected ? 24 : 12))
                    .stroke(foreground, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .opacity(visible ? (selected ? 1 : 0.4) : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: selected)
                    .animation(visible ? nil : .easeOut(duration: reduceMotion ? 0.08 : 0.18), value: visible)
                    .accessibilityHidden(true)
            }
            label(foreground: foreground, reviewSelected: reviewSelected, foregroundIsDark: foregroundIsDark)
        }
        .allowsHitTesting(false)
    }

    /// Ethan: "when we hover over an item, it does like a cool core animation
    /// for its background that is like an abstract representation of its
    /// function." Every page and both ways of opening the HUD draw this card,
    /// so one place covers them all.
    ///
    /// The motif exists only while the wand outlines this card. Moving to
    /// another card starts that card's motif; aiming within one card changes
    /// nothing here, so it plays through instead of restarting. It sits above
    /// the fill and app artwork and below the border, words and arrows, and it
    /// rides inside the card's own lift.
    private func motif(ink: WandMotifInk) -> some View {
        let hovered = look.hovered
        // Built once for the open card and faded in as it arrives. Following
        // the fan would rebuild its layers on every frame.
        let resting = folding.map { WandCardShape.wedge(WandWedgeShape(wedge: $0.card)) } ?? shape
        return ZStack {
            if hovered {
                WandMotifBackdrop(content: .card(.card(for: item), shape: resting, frame: artworkFrame, wheelCenter: wheelCenter,
                                                 textRotation: CGFloat(text?.rotation ?? 0), ink: ink,
                                                 // Already loaded for the app's own card, so nothing is looked up.
                                                 appIcon: look.frontmostIcon,
                                                 previousAppIcons: look.previousAppIcons), live: liveMotif)
                    .frame(width: artworkFrame.width, height: artworkFrame.height)
                    .position(x: artworkFrame.midX, y: artworkFrame.midY)
                    .transition(.opacity)
            }
        }
        // Only the hand-over between cards fades. The motif's own motion is
        // Core Animation's, and the lift keeps its existing spring.
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: hovered)
    }

    /// Each title line is drawn as planned: whole words, the authored
    /// capitalization (easier to read than capitals at this size), and room
    /// already checked against the card's real shape. The icons, caption or
    /// printed label take the place the plan gave them.
    @ViewBuilder
    private func label(foreground: Color, reviewSelected: Bool, foregroundIsDark: Bool) -> some View {
        if let text {
            ZStack {
                // Hidden, not removed, so VoiceOver still reads the card.
                words(text, foreground: foreground, reviewSelected: reviewSelected, foregroundIsDark: foregroundIsDark)
                    .opacity(look.switchPreview != nil ? 0 : folding.map { WandFanOut.labelOpacity(at: $0.openness) } ?? 1)
                if let folding {
                    foldedPicture(folding, text: text, foreground: foreground, foregroundIsDark: foregroundIsDark)
                        .opacity(WandFanOut.pictureOpacity(at: folding.openness))
                }
            }
            // Outside the fades, so VoiceOver reads a folded action in full.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(spokenLabel(text)))
        }
    }

    private func spokenLabel(_ text: WandCardText) -> String {
        var parts: [String] = []
        if let header, !header.isEmpty { parts.append(header) }
        parts.append(WandRadialWheel.spokenTitle(for: item, on: look.source))
        // The way out stays spoken while the touch hint covers it.
        if text.labelStyle == .caption, text.label.text == ModeHUDCopy.wandDoubleClickCloseHint { parts.append(text.label.text) }
        if look.wandShowingFollowUps && item.cell.wandAwaitsNextAction { parts.append("Keeps the HUD open") }
        if showsTouchHint { parts.append(ModeHUDCopy.wandTouchHint) }
        return parts.filter { !$0.isEmpty }.joined(separator: ". ")
    }

    /// The folded piece's own picture, upright and small. As the card fans out
    /// it grows and turns toward the place the open card's picture will take.
    private func foldedPicture(_ folding: WandCardFolding, text: WandCardText, foreground: Color, foregroundIsDark: Bool) -> some View {
        let amount = CGFloat(WandFanOut.ramp(folding.openness, from: 0.1, to: 0.75))
        let hasPicture = text.labelStyle == .symbol
        let from = WandWheelGeometry.bandMiddle(of: folding.wedge)
        let to = hasPicture ? text.drawn(text.label.center) : WandWheelGeometry.bandMiddle(of: folding.card)
        let grown = hasPicture ? text.iconHeight / WandFanOut.pictureHeight : 1
        return Group {
            if folding.picture.isEmpty {
                // An older macOS without the symbol still names the action.
                Text(text.lines.map(\.text).joined(separator: " "))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 72)
            } else {
                WandCardIconRow(icons: folding.picture, height: WandFanOut.pictureHeight, appIcon: look.icon)
            }
        }
        .foregroundStyle(foreground)
        .modifier(WandCardTextHalo(foregroundIsDark: foregroundIsDark, landscape: landscape != nil))
        .scaleEffect(1 + (grown - 1) * amount)
        .rotationEffect(.radians(text.rotation * Double(amount)))
        .position(x: wheelCenter.x + from.x + (to.x - from.x) * amount,
                  y: wheelCenter.y + from.y + (to.y - from.y) * amount)
    }

    private func words(_ text: WandCardText, foreground: Color, reviewSelected: Bool, foregroundIsDark: Bool) -> some View {
        ZStack {
            if let header, let firstLine = text.lines.first {
                // Keep the build label above the title without moving
                // Switch App or changing the centre's selection area.
                let y = firstLine.center.y - text.lineHeight / 2 - 15
                let room = WandCardRoom(shape: .disc(radius: WandWheelMetrics.centerRadius))
                    .width(column: 0, top: y - 10, bottom: y + 10)
                Text(header)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: room)
                    .foregroundStyle(foreground.opacity(0.85))
                    .modifier(WandCardTextHalo(foregroundIsDark: foregroundIsDark, landscape: landscape != nil))
                    .position(x: wheelCenter.x, y: wheelCenter.y + y)
            }
            if reviewSelected, let lock = text.lock {
                Image(systemName: "lock.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(foreground)
                    .modifier(WandCardTextHalo(foregroundIsDark: foregroundIsDark, landscape: landscape != nil))
                    .rotationEffect(.radians(text.rotation))
                    .position(drawn(lock, in: text))
            }
            ForEach(Array(text.lines.enumerated()), id: \.offset) { _, line in
                Text(line.text)
                    .font(.system(size: text.titleSize, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(foreground)
                    .modifier(WandCardTextHalo(foregroundIsDark: foregroundIsDark, landscape: landscape != nil))
                    .rotationEffect(.radians(text.rotation))
                    .position(drawn(line.center, in: text))
            }
            Group {
                if text.labelStyle == .symbol {
                    WandCardIconRow(icons: text.icons, height: text.iconHeight, appIcon: look.icon,
                                    upright: item.cell == .wandYouTubeVolume ? .radians(-text.rotation) : .zero)
                } else {
                    Text(text.label.text)
                        .font(text.labelStyle == .caption
                              ? .system(size: WandCardTypography.captionSize, weight: .medium, design: .rounded)
                              : .system(size: WandCardTypography.labelSize, weight: .medium, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(text.labelStyle == .caption ? 1 : WandCardTypography.labelMinimumScale)
                }
            }
            .frame(width: text.label.room)
            .foregroundStyle(foreground.opacity(text.labelStyle == .caption ? 0.82 : 1))
            .modifier(WandCardTextHalo(foregroundIsDark: foregroundIsDark, landscape: landscape != nil))
            .opacity(showsTouchHint ? 0 : 1)
            .rotationEffect(.radians(text.rotation))
            .position(drawn(text.label.center, in: text))
            if showsTouchHint {
                // Ethan wants this noticeable but not in his face: it borrows
                // the caption's place, so nothing on the card moves.
                WandTouchHintLabel(darkInk: foregroundIsDark ? foreground : nil)
                    .frame(maxWidth: text.label.room)
                    .position(drawn(text.label.center, in: text))
                    .transition(.opacity)
            }
        }
        // It arrives gently and leaves promptly once he does something.
        .animation(reduceMotion ? nil : .easeOut(duration: showsTouchHint ? 0.3 : 0.12), value: showsTouchHint)
    }

    /// Only the centre has the caption this replaces.
    private var showsTouchHint: Bool { look.wandShowsTouchHint && text?.labelStyle == .caption }

    /// A planned point as drawn in the wheel frame, including any tilt.
    private func drawn(_ point: CGPoint, in text: WandCardText) -> CGPoint {
        let turned = text.drawn(point)
        return CGPoint(x: wheelCenter.x + turned.x, y: wheelCenter.y + turned.y)
    }

    private func cardFill(_ color: Color, selected: Bool, strong: Bool) -> Color {
        switch style {
        case .neutral:
            return strong ? color : color.opacity(selected ? 0.58 : 0.24)
        case .boldOpaque:
            return color
        }
    }
}

// MARK: - Icons

/// A card's pictures, exactly as wide and tall as the plan measured them.
///
/// Solid shapes in the card's own ink: from the sofa a filled picture is
/// recognised before a thin outline, and one ink keeps its contrast on every
/// card colour. SF Symbols are set by point size, never stretched to a box,
/// so a wide keyboard and a narrow pin keep the same line weight.
private struct WandCardIconRow: View {
    let icons: [WandCardIcon]
    let height: CGFloat
    let appIcon: NSImage?
    var upright: Angle = .zero

    var body: some View {
        HStack(spacing: height * WandCardIcon.rowGap) {
            ForEach(Array(icons.enumerated()), id: \.offset) { _, icon in
                HStack(spacing: height * WandCardIcon.motionGap) {
                    picture(icon)
                        .rotationEffect(upright)
                        .frame(width: WandCardIcon.boxWidth(height: height), height: height)
                    if let motion = icon.motion {
                        // Smaller than its picture: it says how to move, once
                        // the picture has said what moves.
                        Image(systemName: WandCardIcon.symbol(for: motion))
                            .font(.system(size: height * WandCardIcon.motionScale, weight: .heavy))
                            .rotationEffect(upright)
                            .frame(width: icon.motionWidth(height: height), height: height)
                    }
                }
            }
        }
        .fixedSize()
    }

    @ViewBuilder
    private func picture(_ icon: WandCardIcon) -> some View {
        if icon.style == .app, let appIcon {
            // The crisp icon over its own blurred artwork. macOS app icons
            // carry a clear margin, so grow the image until the art itself is
            // as tall as the other pictures.
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: height * 1.22, height: height * 1.22)
        } else {
            Image(systemName: icon.symbol)
                .font(.system(size: height * 0.86, weight: .semibold))
        }
    }
}

// MARK: - Focus outline

private struct WandRadialFocusLayer: View {
    @ObservedObject var model: ModeHUDViewModel
    @ObservedObject var pointer: ModeHUDViewModel.Pointer
    let geometry: WandWheelGeometry
    /// The drawn titles, so adjustment arrows can keep clear of them.
    let plan: WandWheelPlan
    let reduceMotion: Bool
    let live: Bool
    let drawnOuter: [Int]
    let openParent: PhysicalCell?

    var body: some View {
        let _ = WandHUDTiming.active?.outlined()
        ZStack {
            if model.isActive, let focus = pointer.focus, let slot = geometry.slot(for: focus.cell) {
                // One outline view for every card, so a move between the
                // centre and the ring morphs instead of fading. The timeline
                // is always present (arming never swaps the outline's
                // identity) but it ticks only while an armed card marches.
                TimelineView(WandArmedOutlineStyle.schedule(for: focus, reduceMotion: reduceMotion)) { timeline in
                    WandRadialFocusOutline(
                        focus: focus,
                        smooth: model.hudAnimations && model.smoothHUDSelection,
                        glow: model.hudAnimations,
                        rests: model.wandOutlineRests,
                        isFar: model.wandOutlineIsFar,
                        onCenter: slot == .center,
                        wedge: geometry.focusWedge(for: slot, angle: model.wandFocusAngle),
                        accent: Color(wheel: accent(for: focus.cell)),
                        reduceMotion: reduceMotion,
                        arrows: arrowPairs(for: focus, slot: slot),
                        armedDashPhase: WandArmedOutlineStyle.dashPhase(at: timeline.date, reduceMotion: reduceMotion)
                    )
                }
                // Rides with the lifted card it outlines, on its own angle
                // so a slide round the ring carries the lift with it.
                .wandCardLift(WandCardLift.pose(for: slot, lifted: model.movesHUD, in: geometry, angle: model.wandFocusAngle),
                              reduceMotion: reduceMotion)
            }
            // The same lean times the powder's speed. Keep it above the
            // outline but out of offscreen images and Reduce Motion.
            if live, model.wandTrailEffects, !reduceMotion {
                WandPowder(cell: model.isActive ? pointer.focus?.cell : nil,
                           lean: pointer.focus.map { hypot($0.pullX, $0.pullY) } ?? 0,
                           geometry: geometry, plan: plan, drawnOuter: drawnOuter, openParent: openParent,
                           tint: accent(for: pointer.focus?.cell), level: model.wandTrailIntensity)
                    .frame(width: geometry.size, height: geometry.size)
                    .accessibilityHidden(true)
                    .zIndex(1)
            }
        }
        .allowsHitTesting(false)
    }

    private func arrowPairs(for focus: ModeHUDPointerFocus, slot: WandWheelGeometry.Slot) -> [WandAdjustArrowPlacement.Points] {
        guard let adjustment = focus.adjustment else { return [] }
        return WandAdjustArrowPlacement.axes(for: focus.cell, horizontal: adjustment.isHorizontal).compactMap {
            WandAdjustArrowPlacement.points(for: slot, horizontal: $0, in: geometry, avoiding: plan.text(for: slot))
        }
    }

    private func accent(for cell: PhysicalCell?) -> ScimitarKit.RGBColor {
        model.legend.first { $0.cell == cell }?.accent ?? model.accent
    }
}

/// Animation choices for the wheel cursor, pure so reduce motion stays testable.
enum WandRadialFocusStyle {
    /// Card-to-card travel, including the centre-to-ring morph.
    ///
    /// A quick flick can go straight between an outer card and the centre,
    /// about twice as far. In the same time that is only a few widely spaced
    /// frames, which Ethan saw as "it just like jumps instead of transitions".
    /// Only the outline takes a little longer; the choice itself is instant.
    static func slideAnimation(reduceMotion: Bool, far: Bool = false) -> Animation? {
        guard far, !reduceMotion else { return WandCardLift.animation(reduceMotion: reduceMotion) }
        return .interactiveSpring(response: farResponse, dampingFraction: WandCardLift.damping, blendDuration: 0)
    }

    static let farResponse = 0.32
}

/// Ethan’s “jelly selector” can preview another wedge while the centre
/// stays selected. Retarget the same spring on either change so a reversal
/// starts from the displayed pose. Leave live pull out of the trigger:
/// small changes in reach must not restart the spring on every packet.
///
/// `rests` is the exception. When a movement ends, a leaning outline goes
/// straight back to rest on the same card. That is one big step, not a live
/// packet, so it glides too instead of snapping. — Claude Opus 5.6
private struct WandNavigationTarget: Equatable {
    let cell: PhysicalCell
    let aim: PhysicalCell?
    let rests: Int
}

extension View {
    func wandNavigationMotion(focus: ModeHUDPointerFocus, rests: Int = 0, far: Bool = false, reduceMotion: Bool) -> some View {
        animation(WandRadialFocusStyle.slideAnimation(reduceMotion: reduceMotion, far: far),
                  value: WandNavigationTarget(cell: focus.cell, aim: focus.aim, rests: rests))
    }
}

/// Ethan’s “Smooth HUD selection” is visual only. Interpolate the outline’s
/// live stretch independently of the card-to-card spring. A new sample can
/// retarget the stretch without speeding up a longer in-flight card change.
/// No timer, sample buffer, or smoothed value goes back to the navigator.
struct WandLivePull<Content: View>: View {
    let focus: ModeHUDPointerFocus
    let smooth: Bool
    let reduceMotion: Bool
    let content: (Double, Double) -> Content

    var body: some View {
        let active = smooth && !reduceMotion
        let pull = CGPoint(x: focus.pullX, y: focus.pullY)
        InterpolatedPull(point: pull, content: content)
            .animation(active ? Self.spring : nil, value: active ? pull : .zero)
    }

    private static var spring: Animation {
        .interactiveSpring(response: 0.075, dampingFraction: 1, blendDuration: 0)
    }

    private struct InterpolatedPull: View, Animatable {
        var point: CGPoint
        let content: (Double, Double) -> Content

        var animatableData: CGPoint.AnimatableData {
            get { point.animatableData }
            set { point.animatableData = newValue }
        }

        var body: some View {
            content(point.x, point.y)
                // End the short spring here. The actual target, selection
                // spring, page cuts and armed feedback keep their own timing.
                .transaction { $0.animation = nil }
        }
    }
}

/// Solid while moving, marching dashes when a wheel card is armed, and a
/// coloured ratchet while that card is being adjusted, matching the grid
/// outline's meaning in the wheel's own shapes.
private struct WandRadialFocusOutline: View {
    let focus: ModeHUDPointerFocus
    let smooth: Bool
    let glow: Bool
    /// How many times a leaning outline has come to rest in place.
    let rests: Int
    /// This move is straight between the centre and an outer card.
    let isFar: Bool
    let onCenter: Bool
    let wedge: WandWedge
    let accent: Color
    let reduceMotion: Bool
    /// Where the locked adjustment's two arrows sit, in the wheel frame: one
    /// pair for each axis the card can use.
    var arrows: [WandAdjustArrowPlacement.Points] = []
    let armedDashPhase: CGFloat

    var body: some View {
        if let adjustment = focus.adjustment {
            adjustmentRing(adjustment)
        } else {
            WandLivePull(focus: focus, smooth: smooth, reduceMotion: reduceMotion) { x, y in
                morph(pullX: x, pullY: y)
                    .stroke(navigationGradient, style: navigationStyle)
                    .wandNavigationMotion(focus: focus, rests: rests, far: isFar, reduceMotion: reduceMotion)
            }
            .shadow(color: glow ? Color.white.opacity(0.75) : .clear, radius: glow ? 6 : 0)
        }
    }

    private func morph(pullX: Double, pullY: Double) -> WandLiquidMorphOutline {
        WandLiquidMorphOutline(
            progress: onCenter ? 0 : 1,
            angle: wedge.centerAngle,
            pullX: pullX,
            pullY: pullY,
            wedge: wedge.expanded(by: WandWheelMetrics.focusOutset),
            discRadius: WandWheelMetrics.centerRadius + WandWheelMetrics.focusOutset
        )
    }

    private var navigationStyle: StrokeStyle {
        StrokeStyle(
            lineWidth: ModeHUDPointerFocusMetrics.lineWidth,
            lineJoin: .round,
            dash: focus.isArmed ? WandArmedOutlineStyle.dash : [],
            dashPhase: focus.isArmed ? armedDashPhase : 0
        )
    }

    private var navigationGradient: LinearGradient {
        LinearGradient(colors: [.white, .white.opacity(0.65), .white], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private func ratchetStyle(_ adjustment: ModeHUDWheelAdjustment) -> StrokeStyle {
        StrokeStyle(
            lineWidth: WandAdjustRingStyle.lineWidth,
            lineCap: .round,
            dash: WandAdjustRingStyle.dash,
            dashPhase: WandAdjustRingStyle.dashPhase(netSteps: adjustment.netSteps)
        )
    }

    @ViewBuilder
    private var restOutline: some View {
        if onCenter {
            WandCenterDiscShape(radius: WandWheelMetrics.centerRadius + WandWheelMetrics.focusOutset).stroke(accent, lineWidth: 2)
        } else {
            WandWedgeShape(wedge: wedge.expanded(by: WandWheelMetrics.focusOutset)).stroke(accent, lineWidth: 2)
        }
    }

    private var slotCenter: UnitPoint {
        guard !onCenter else { return .center }
        let direction = WandWedge.radial(wedge.centerAngle)
        let radius = (wedge.inner + wedge.outer) / 2
        let size = WandWheelMetrics.wheelSize
        return UnitPoint(x: 0.5 + direction.x * radius / size, y: 0.5 + direction.y * radius / size)
    }

    /// Ethan: "we should have like an arrow above and below that gets filled
    /// ... more bright as you're closer, or every time it registers a tick ...
    /// rather than have the same like liquid outline animation, which is
    /// confusing because it looks like it's going to move but it's actually
    /// latched on." The locked outline stays still at the card; only its
    /// ratchet dashes notch per tick, and the arrows carry direction. How they
    /// move is `WandAdjustArrowFlow`.
    private func adjustmentRing(_ adjustment: ModeHUDWheelAdjustment) -> some View {
        let gradient = LinearGradient(colors: [accent, .white, accent], startPoint: .top, endPoint: .bottom)
        return ZStack {
            if adjustment.isHeld {
                // Listening: the HUD button is held and wand motion adjusts this card.
                morph(pullX: 0, pullY: 0)
                    .fill(accent.opacity(WandAdjustListeningStyle.fillOpacity))
                    .shadow(color: glow ? accent.opacity(0.9) : .clear, radius: glow ? WandAdjustListeningStyle.glowRadius : 0)
                    .transition(.opacity)
            }
            morph(pullX: 0, pullY: 0)
                .stroke(gradient, style: ratchetStyle(adjustment))
                .animation(WandAdjustRingStyle.notchAnimation(reduceMotion: reduceMotion), value: adjustment.netSteps)
                .shadow(color: glow ? accent.opacity(adjustment.isHeld ? 0.9 : 0.5) : .clear,
                        radius: glow ? (adjustment.isHeld ? 9 : 4) : 0)
            if focus.cell == .wandYouTubeVolume, adjustment.isHeld, let pair = arrows.first {
                // Ethan's up/down knob follows the hand, like the two chevrons.
                // Only the player's reply can tell us its actual volume.
                let flow = WandAdjustArrowFlow.arrows(for: adjustment)
                let travel = reduceMotion ? 0 : flow.positive.travel - flow.negative.travel
                let middle = (pair.negative.y + pair.positive.y) / 2
                let radius = max(0, (pair.positive.y - pair.negative.y) / 2 - 38)
                let x = pair.negative.x + (wedge.outer - wedge.inner) / 2 - 1
                ZStack {
                    Capsule().fill(.black.opacity(0.55)).frame(width: 6, height: 2 * radius + 8)
                    Capsule().fill(.white.opacity(0.65)).frame(width: 2, height: 2 * radius)
                    Circle().fill(.white).frame(width: 11, height: 11)
                        .shadow(color: .black.opacity(0.8), radius: 2)
                        .offset(y: radius * CGFloat(travel))
                }
                .position(x: x, y: middle)
                .accessibilityHidden(true)
            }
            ForEach(arrows, id: \.horizontal) { pair in
                // Where a card has two axes, one pair fades into the other
                // instead of hopping across the card.
                WandAdjustArrows(adjustment: adjustment, points: pair, reduceMotion: reduceMotion)
                    .opacity(pair.horizontal == adjustment.isHorizontal ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: WandAdjustArrowFlow.settle), value: adjustment.isHorizontal)
            }
        }
    }
}

/// Ethan: "a special like glow or something of the background or outline to
/// indicate it's being held, like it's listening".
enum WandAdjustListeningStyle {
    static let fillOpacity = 0.22
    static let glowRadius: CGFloat = 16
    /// Arrows on a selected card waiting for a hold stay dim.
    static let waitingArrowOpacity = 0.25
}

/// Where a locked card's arrows go: on the control's own axis, either side
/// of its title, as far apart as fits inside the card and never on top of a
/// title row. Ethan reads the wheel from a lounging distance, so an arrow
/// that overprints a letter ("H^rizontal") costs both. The pair centres on
/// the title first; where the title fills the card along that axis, the pair
/// slides across it (toward the roomier rim on a wedge) to clear the text.
enum WandAdjustArrowPlacement {
    struct Points: Equatable {
        /// The up or left arrow, then the down or right arrow, in the wheel frame.
        let negative: CGPoint
        let positive: CGPoint
        let horizontal: Bool
    }
    static let maximumOffset: CGFloat = 92
    static let minimumOffset: CGFloat = 18
    static let margin: CGFloat = 12
    /// Chevron glyph size.
    static let glyphSize: CGFloat = 20
    /// Distance an arrow's centre keeps from every title row.
    static let textClearance: CGFloat = 14
    /// Farthest the pair slides across its axis to clear a title.
    static let maximumShift: CGFloat = 96

    static func points(for slot: WandWheelGeometry.Slot, horizontal: Bool, in geometry: WandWheelGeometry,
                       avoiding text: WandCardText? = nil) -> Points? {
        let middle: CGPoint
        let inside: (CGPoint) -> Bool
        switch slot {
        case .center:
            middle = .zero
            let radius = WandWheelMetrics.centerRadius - margin
            inside = { hypot($0.x, $0.y) <= radius }
        case .ring(let index):
            let wedge = geometry.wedge(at: index)
            middle = geometry.textCenter(for: wedge)
            inside = { wedge.contains($0, margin: margin) }
        case .outer(let index):
            let wedge = geometry.outerWedge(at: index)
            middle = WandWheelGeometry.bandMiddle(of: wedge)
            inside = { wedge.contains($0, margin: margin / 2) }
        }
        let axis = horizontal ? CGPoint(x: 1, y: 0) : CGPoint(x: 0, y: 1)
        let across = CGPoint(x: axis.y, y: axis.x)
        let titles = text.map(drawnRows) ?? []
        // The card's picture is as important to keep clear as its words. A
        // tight card that cannot clear both still never covers the words.
        var rows = titles + (text.flatMap(iconRow).map { [$0] } ?? [])
        func clear(_ point: CGPoint) -> Bool { rows.allSatisfy { $0.distance(to: point) >= textClearance } }
        func widest(around centre: CGPoint, needsClearance: Bool) -> Points? {
            var offset = maximumOffset
            while offset >= minimumOffset {
                let a = CGPoint(x: centre.x - axis.x * offset, y: centre.y - axis.y * offset)
                let b = CGPoint(x: centre.x + axis.x * offset, y: centre.y + axis.y * offset)
                if inside(a) && inside(b) && (!needsClearance || (clear(a) && clear(b))) {
                    let c = geometry.center
                    return Points(negative: CGPoint(x: c.x + a.x, y: c.y + a.y),
                                  positive: CGPoint(x: c.x + b.x, y: c.y + b.y), horizontal: horizontal)
                }
                offset -= 2
            }
            return nil
        }
        guard !rows.isEmpty else { return widest(around: middle, needsClearance: false) }
        if case .outer(let index) = slot {
            // A thin band has no room above and below its title: the pair
            // sits at the band's two ends, in the room its fit reserved,
            // ordered along the control's axis (the upper end is up).
            let wedge = geometry.outerWedge(at: index)
            let radius = (wedge.inner + wedge.outer) / 2
            // The chevron's centre, a clearance short of the reserved room.
            let inset = (WandCardRoom.outerSideMargin + WandCardRoom.outerArrowRoom - textClearance - 1 + wedge.halfGap) / radius
            let ends = [-1.0, 1.0].map { sign -> CGPoint in
                let angle = wedge.centerAngle + sign * (wedge.halfWidth - Double(inset))
                let direction = WandWedge.radial(angle)
                return CGPoint(x: direction.x * radius, y: direction.y * radius)
            }
            let key = { (p: CGPoint) in horizontal ? p.x : p.y }
            let ordered = ends.sorted { key($0) < key($1) }
            let c = geometry.center
            return Points(negative: CGPoint(x: c.x + ordered[0].x, y: c.y + ordered[0].y),
                          positive: CGPoint(x: c.x + ordered[1].x, y: c.y + ordered[1].y), horizontal: horizontal)
        }
        let key = "\(geometry.layout.cells.map(\.rawValue))#\(slot)#\(horizontal)#"
            + rows.map { String(format: "%.1f,%.1f,%.1f,%.1f", $0.centre.x, $0.centre.y, $0.halfWidth, $0.halfHeight) }.joined(separator: ";")
        if let known = cache[key] { return known }
        // Centred on the title, then sliding across the axis in either
        // direction, nearest first. Where the title fills the card across
        // too (a long single row near the rim), the pair may sit off the
        // title's middle, nearest first. The first clear pair wins.
        var shifts: [CGPoint] = []
        var shift: CGFloat = 0
        while shift <= maximumShift {
            for sign in (shift == 0 ? [CGFloat(1)] : [1, -1]) { shifts.append(CGPoint(x: 0, y: shift * sign)) }
            shift += 4
        }
        var grid: [CGPoint] = []
        for along in stride(from: -maximumShift, through: maximumShift, by: 8) {
            for acrossShift in stride(from: -maximumShift, through: maximumShift, by: 8) where along != 0 {
                grid.append(CGPoint(x: along, y: acrossShift))
            }
        }
        grid.sort { hypot($0.x, $0.y) < hypot($1.x, $1.y) }
        func search() -> Points? {
            let sum = rows.map(\.centre).reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
            let start = CGPoint(x: sum.x / CGFloat(rows.count), y: sum.y / CGFloat(rows.count))
            for (index, offset) in (shifts + grid).enumerated() {
                let centre = CGPoint(x: start.x + axis.x * offset.x + across.x * offset.y,
                                     y: start.y + axis.y * offset.x + across.y * offset.y)
                // Off-centre pairs must still read as a pair, not two stray chevrons.
                if let points = widest(around: centre, needsClearance: true),
                   index < shifts.count || hypot(points.positive.x - points.negative.x, points.positive.y - points.negative.y) >= 2 * pairedOffset {
                    return points
                }
            }
            return nil
        }
        var found = search()
        if found == nil, !titles.isEmpty, titles.count < rows.count {
            rows = titles
            found = search()
        }
        let result = found ?? widest(around: middle, needsClearance: false)
        if cache.count > 64 { cache.removeAll() }
        cache[key] = result
        return result
    }

    /// Half the spacing an off-centre pair needs.
    static let pairedOffset: CGFloat = 24
    private static var cache: [String: Points?] = [:]

    /// A title row as drawn: its measured box turned by the card's tilt.
    struct Row {
        let centre: CGPoint
        let halfWidth: CGFloat
        let halfHeight: CGFloat
        let rotation: Double

        /// Distance from `point` to the row's box (zero inside it).
        func distance(to point: CGPoint) -> CGFloat {
            let c = CGFloat(cos(-rotation)), s = CGFloat(sin(-rotation))
            let dx = point.x - centre.x, dy = point.y - centre.y
            let x = abs(dx * c - dy * s) - halfWidth, y = abs(dx * s + dy * c) - halfHeight
            return hypot(max(0, x), max(0, y))
        }
    }

    /// Every visible title row, in wheel-centred coordinates.
    static func drawnRows(_ text: WandCardText) -> [Row] {
        // Glyph ink sits inside the line box; the box's leading is enough margin.
        text.lines.filter { $0.measured > 0 }.map { line in
            Row(centre: text.drawn(line.center), halfWidth: line.measured / 2,
                halfHeight: text.titleSize * 0.5, rotation: text.rotation)
        }
    }

    /// The card's icons as one box, nil on a card without any.
    static func iconRow(_ text: WandCardText) -> Row? {
        guard text.labelStyle == .symbol, text.label.measured > 0 else { return nil }
        return Row(centre: text.drawn(text.label.center), halfWidth: text.label.measured / 2,
                   halfHeight: text.iconHeight / 2, rotation: text.rotation)
    }

    /// Volume and Brightness share a card, and so do the four arrow keys. Only
    /// those can change axis under the wand; every other card has its own.
    static func axes(for cell: PhysicalCell, horizontal: Bool) -> [Bool] {
        cell == .wandLevels || cell == .wandArrows ? [false, true] : [horizontal]
    }
}

/// How the two arrows look at each moment of an adjustment.
///
/// Ethan (2026-12-24): "I don't like the arrow animation when I scroll up and
/// down". Three things fought each other on every step. The arrow dropped from
/// full to dim, an enlarged copy flashed over it, and the opposite arrow lit
/// up. That last one was misleading: a step leaves some travel behind it, and
/// the leftover was drawn as movement the other way.
///
/// Now the arrow simply follows the hand. It slides outward as the next step
/// nears while another follows it in, and the new one lands in place exactly
/// when the step is sent. The picture just before a step and just after it are
/// the same, so any speed reads as one steady flow and nothing flashes. It is
/// drawn straight from each movement, so it adds no delay and no timer.
/// — Claude Opus 5.6
enum WandAdjustArrowFlow {
    struct Arrow: Equatable {
        /// 0 is waiting, 1 is the way the wand is going.
        var light: Double = 0
        /// How far the next step has come in this direction, 0...1.
        var travel: Double = 0
    }

    struct Glyph: Equatable {
        /// Outward from the arrow's resting place, in points.
        let offset: CGFloat
        let opacity: Double
        let scale: CGFloat
    }

    /// Small enough to stay on the card, and off its words while visible.
    static let slide: CGFloat = 8
    /// A landed arrow is this much larger, so each step has a soft beat.
    static let landing: CGFloat = 0.1
    /// Fades on taking hold, letting go or changing axis. Never on movement.
    static let settle: TimeInterval = 0.18

    /// The share of `pull` that still points backwards right after a step.
    static let leftover: Double = {
        let hysteresis = WandAdjustDetentTracker().hysteresis
        return (0.5 - hysteresis) / (0.5 + hysteresis)
    }()

    static func arrows(for adjustment: ModeHUDWheelAdjustment) -> (negative: Arrow, positive: Arrow) {
        guard adjustment.isHeld else { return (Arrow(), Arrow()) }
        guard let wentNegative = adjustment.lastStepWasUp else {
            func first(_ toward: Double) -> Arrow { Arrow(light: WandFanOut.ramp(toward, from: 0, to: 1), travel: max(0, toward)) }
            return (first(-adjustment.pull), first(adjustment.pull))
        }
        let ahead = wentNegative ? -adjustment.pull : adjustment.pull
        // Only travel beyond the leftover is really turning back.
        let back = max(0, (-ahead - leftover) / (1 - leftover))
        let turned = WandFanOut.ramp(back, from: 0, to: 1)
        let last = Arrow(light: 1 - turned, travel: max(0, ahead)), other = Arrow(light: turned, travel: back)
        return wentNegative ? (last, other) : (other, last)
    }

    /// The arrow leaving and the one taking its place. Under Reduce Motion the
    /// arrow stays put and only its brightness says which way.
    static func glyphs(_ arrow: Arrow, isHeld: Bool, increasedContrast: Bool, reduceMotion: Bool) -> [Glyph] {
        let dim = isHeld ? (increasedContrast ? 0.5 : 0.3)
            : (increasedContrast ? 0.45 : WandAdjustListeningStyle.waitingArrowOpacity)
        let level = dim + (1 - dim) * arrow.light
        let travel = reduceMotion ? 0 : min(1, max(0, arrow.travel))
        // Shared so that the pair keeps one steady brightness as it hands over.
        let turn = WandFanOut.ramp(travel, from: 0, to: 1) * .pi / 2
        let landed = 1 - 4 * travel * (1 - travel)
        let scale = reduceMotion ? 1 : 1 + landing * CGFloat(arrow.light * landed)
        return [Glyph(offset: slide * CGFloat(travel), opacity: level * cos(turn), scale: scale),
                Glyph(offset: slide * CGFloat(travel - 1), opacity: level * sin(turn), scale: scale)]
    }
}

/// The two chevrons on the locked control's own axis.
private struct WandAdjustArrows: View {
    let adjustment: ModeHUDWheelAdjustment
    let points: WandAdjustArrowPlacement.Points
    let reduceMotion: Bool
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let arrows = WandAdjustArrowFlow.arrows(for: adjustment)
        ZStack {
            flow(arrows.negative, positive: false)
            flow(arrows.positive, positive: true)
        }
        .animation(reduceMotion ? nil : .easeOut(duration: WandAdjustArrowFlow.settle), value: adjustment.isHeld)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func flow(_ arrow: WandAdjustArrowFlow.Arrow, positive: Bool) -> some View {
        let glyphs = WandAdjustArrowFlow.glyphs(arrow, isHeld: adjustment.isHeld, increasedContrast: contrast == .increased,
                                                reduceMotion: reduceMotion)
        return ZStack {
            ForEach(glyphs.indices, id: \.self) { index in
                let shift = glyphs[index].offset * (positive ? 1 : -1)
                // Move and grow around the glyph before placing it. Scaling
                // after .position once threw off-centre arrows across the card.
                glyph(positive: positive)
                    .scaleEffect(glyphs[index].scale)
                    .opacity(glyphs[index].opacity)
                    .offset(x: points.horizontal ? shift : 0, y: points.horizontal ? 0 : shift)
            }
        }
        .position(positive ? points.positive : points.negative)
    }

    private func glyph(positive: Bool) -> some View {
        let name = points.horizontal ? (positive ? "chevron.right" : "chevron.left") : (positive ? "chevron.down" : "chevron.up")
        return Image(systemName: name)
            .font(.system(size: WandAdjustArrowPlacement.glyphSize, weight: .heavy))
            .foregroundStyle(Color.white)
            .modifier(WandCardTextHalo(foregroundIsDark: false))
    }
}

// MARK: - Powder

/// Ethan: "a different like effect, not like the trail sparks but something else. Like just
/// like subtle like powdery sparkly things that come out and like respect the momentum which
/// we select that item and where we came from."
///
/// Choosing a card knocks fine powder in its own colour off the edges it lands with. The powder
/// keeps going the way the outline was travelling, further after a quick flick, and a little
/// hangs along the way it came. While the card stays outlined, a few glints catch its rim.
///
/// It only draws. Aiming inside one card changes nothing here, so a wand sample costs a
/// timestamp and a comparison. Every path is checked against the drawn words and pictures
/// before it starts, and Core Animation moves it, so there is no timer and no SwiftUI layout.
/// — Claude Opus 5.6
private struct WandPowder: NSViewRepresentable {
    let cell: PhysicalCell?
    /// How far the wand is towards the next card, 0 to 1. Its timing gives the flick's speed.
    let lean: Double
    let geometry: WandWheelGeometry
    /// The drawn titles and pictures, so powder can keep clear of them.
    let plan: WandWheelPlan
    let drawnOuter: [Int]
    let openParent: PhysicalCell?
    let tint: ScimitarKit.RGBColor
    /// 1 is subtle, 2 normal and 3 strong.
    let level: Int

    func makeNSView(context: Context) -> WandPowderView { WandPowderView(frame: .zero) }
    func updateNSView(_ nsView: WandPowderView, context: Context) { nsView.show(self) }
    static func dismantleNSView(_ nsView: WandPowderView, coordinator: ()) { nsView.clear() }
}

private final class WandPowderView: NSView {
    /// A point on the outlined card's rim and the way out from it, in the wheel frame.
    private struct Rim {
        let point: CGPoint
        let out: CGPoint
    }

    private static let mostMotes = 72
    private static let glintCount = 6
    /// Long enough for any real visit. A HUD left open must not keep the display busy for ever.
    private static let glintTime: CFTimeInterval = 40
    private static let dust = [0.8, 1.15, 1.55].map { radius in
        CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
    }
    private static let stars = [2.8, 3.9, 5.2].map { WandPowderView.star(CGFloat($0)) }
    /// Below this much lean the wand is resting on its card, not leaving it.
    private static let calm = 0.35

    /// Flipped to SwiftUI's y-down space, like the card motifs.
    private let stage = CALayer()
    private var motes: [CAShapeLayer] = [], freeAt: [CFTimeInterval] = []
    /// Two sets of glints, so one card's can fade while the next card's arrive.
    private var veils: [CALayer] = [], glints: [[CAShapeLayer]] = [], veil = 0
    private var scene: WandPowder?
    private var origin: WandWheelGeometry.Slot?
    /// When he landed here, when he last set off, and how long the whole trip took at that speed.
    private var arrivedAt: CFTimeInterval = 0, leftAt: CFTimeInterval = 0, trip: CFTimeInterval = 1
    private var waiting = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.addSublayer(stage)
        for _ in 0..<2 {
            let layer = CALayer()
            layer.opacity = 0
            stage.addSublayer(layer)
            veils.append(layer)
            glints.append((0..<Self.glintCount).map { _ in
                let glint = CAShapeLayer()
                glint.opacity = 0
                layer.addSublayer(glint)
                return glint
            })
        }
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { clear() } else { waiting = scene?.cell != nil; needsLayout = true }
    }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsLayout = true
    }
    override func layout() {
        super.layout()
        place()
        // An animation added outside a window would start late or never.
        if waiting, window != nil { play() }
    }

    func show(_ next: WandPowder) {
        let last = scene, now = CACurrentMediaTime()
        scene = next
        // He was still resting until this sample. Time spent reading a card is not a slow flick.
        if let last, last.cell != nil, last.lean < Self.calm { leftAt = now }
        guard let cell = next.cell else {
            waiting = false
            if last?.cell != nil { fade(veils[veil]) }
            return
        }
        // A new page is a cut, so nothing travelled there from the old one.
        let samePage = last?.geometry.layout == next.geometry.layout
        if samePage, last?.cell == cell { return }
        origin = samePage ? last?.cell.flatMap { next.geometry.slot(for: $0) } : nil
        // From rest, the timed part is about a third of the way between two middles.
        // A sweep that never rested here crossed the whole card.
        trip = leftAt > arrivedAt ? (now - leftAt) * 3 : now - arrivedAt
        arrivedAt = now
        waiting = true
        if window != nil, stage.bounds.width > 0 { play() } else { needsLayout = true }
    }

    func clear() {
        waiting = false
        for mote in motes { mote.removeAllAnimations() }
        for index in freeAt.indices { freeAt[index] = 0 }
        for (layer, set) in zip(veils, glints) {
            layer.removeAllAnimations()
            layer.opacity = 0
            set.forEach { $0.removeAllAnimations() }
        }
    }

    private func place() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        stage.bounds = CGRect(origin: .zero, size: bounds.size)
        stage.position = CGPoint(x: bounds.midX, y: bounds.midY)
        stage.transform = CATransform3DMakeScale(1, -1, 1)
        let scale = sharpness
        for each in motes + glints.joined() where each.contentsScale != scale { each.contentsScale = scale }
        CATransaction.commit()
    }
    /// Includes the HUD's own size setting.
    private var sharpness: CGFloat { max(1, convertToBacking(NSSize(width: 1, height: 1)).width) }

    // MARK: One arrival

    private func play() {
        waiting = false
        guard let scene, let cell = scene.cell, let slot = scene.geometry.slot(for: cell) else { return }
        let geometry = scene.geometry, centre = geometry.center
        let rim = Self.rim(of: slot, in: geometry), rows = Self.rows(scene, lifted: slot)
        guard !rim.isEmpty else { return }
        let area = CGRect(x: 0, y: 0, width: geometry.size, height: geometry.size).insetBy(dx: 4, dy: 4)
        func clear(_ point: CGPoint) -> Bool {
            guard area.contains(point) else { return false }
            let p = CGPoint(x: point.x - centre.x, y: point.y - centre.y)
            for row in rows {
                // Most rows are nowhere near, whatever their tilt.
                let near: CGFloat = row.halfWidth + row.halfHeight + 11
                if abs(row.centre.x - p.x) > near || abs(row.centre.y - p.y) > near { continue }
                if row.distance(to: p) < 11 { return false }
            }
            return true
        }

        let here = Self.middle(of: slot, in: geometry)
        var travel = CGPoint.zero, distance: CGFloat = 0, start = here
        if let origin, origin != slot {
            start = Self.middle(of: origin, in: geometry)
            distance = hypot(here.x - start.x, here.y - start.y)
            if distance > 1 { travel = CGPoint(x: (here.x - start.x) / distance, y: (here.y - start.y) / distance) }
        }
        let moved = distance > 1
        // How quickly he came decides how far the powder carries.
        let speed: CGFloat = distance / CGFloat(max(trip, 0.1))
        let drive: CGFloat = moved ? 0.35 + 0.65 * min(1, max(0, (speed - 150) / 1050)) : 0
        let gain: CGFloat = scene.level <= 1 ? 0.6 : (scene.level == 2 ? 1 : 1.5)
        let colours = [0.2, 0.5, 0.82].map { Self.colour(scene.tint, white: $0) }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let now = stage.convertTime(CACurrentMediaTime(), from: nil)

        let count = Int((moved ? 11 + 11 * drive : 8) * gain)
        for _ in 0..<count {
            // A few tries each. Where a title leaves no room, there is simply less powder.
            for _ in 0..<5 {
                guard let spot = rim.randomElement() else { break }
                let facing = spot.out.x * travel.x + spot.out.y * travel.y
                if moved, facing < -0.25 { continue }
                let ahead: CGFloat = 0.6 + 0.4 * max(0, facing)
                let carry: CGFloat = (8 + 34 * drive) * CGFloat.random(in: 0.4...1) * ahead
                let puff = CGFloat.random(in: 4...12), fall = CGFloat.random(in: 1...5)
                let dx: CGFloat = travel.x * carry + spot.out.x * puff
                let dy: CGFloat = travel.y * carry + spot.out.y * puff + fall
                let end = CGPoint(x: spot.point.x + dx, y: spot.point.y + dy)
                guard clear(spot.point), clear(Self.mix(spot.point, end, 0.5)), clear(end) else { continue }
                // The side facing him lands first, and the far side a moment later.
                let wait = 0.03 + 0.05 * Double(1 + facing)
                launch(from: spot.point, to: end, at: now + wait, now: now,
                       span: Double.random(in: 0.42...0.85), star: Double.random(in: 0...1) < 0.3,
                       colour: colours.randomElement() ?? colours[0], peak: CGFloat.random(in: 0.55...0.95))
                break
            }
        }
        // The rest hangs along the way he came, close to the line he took.
        guard moved else { twinkle(rim, colours, now, gain, clear); return }
        for _ in 0..<Int((3 + 6 * drive) * gain) {
            let t = CGFloat.random(in: 0.2...0.85), width: CGFloat = min(26, 8 + distance * 0.08)
            let aside: CGFloat = CGFloat.random(in: -1...1) * width, on = Self.mix(start, here, t)
            let a = CGPoint(x: on.x - travel.y * aside, y: on.y + travel.x * aside)
            let carry: CGFloat = (5 + 20 * drive) * CGFloat.random(in: 0.5...1)
            let b = CGPoint(x: a.x + travel.x * carry, y: a.y + travel.y * carry + CGFloat.random(in: 2...6))
            guard clear(a), clear(b) else { continue }
            launch(from: a, to: b, at: now + 0.09 * Double(t), now: now, span: Double.random(in: 0.35...0.65), star: false,
                   colour: colours.randomElement() ?? colours[0], peak: CGFloat.random(in: 0.4...0.75))
        }
        twinkle(rim, colours, now, gain, clear)
    }

    private func launch(from a: CGPoint, to b: CGPoint, at start: CFTimeInterval, now: CFTimeInterval, span: CFTimeInterval,
                        star: Bool, colour: CGColor, peak: CGFloat) {
        // Only a mote that has finished is used again, so none ever vanishes mid-air.
        let mote: CAShapeLayer
        if let index = freeAt.firstIndex(where: { $0 <= now }) {
            mote = motes[index]
            freeAt[index] = start + span
        } else {
            guard motes.count < Self.mostMotes else { return }
            mote = CAShapeLayer()
            mote.contentsScale = sharpness
            mote.opacity = 0
            stage.addSublayer(mote)
            motes.append(mote)
            freeAt.append(start + span)
        }
        mote.path = (star ? Self.stars : Self.dust).randomElement()
        mote.fillColor = colour
        mote.position = b
        // A quick start and a long settle: thrown, then hanging in the air.
        let move = CABasicAnimation(keyPath: "position")
        move.fromValue = NSValue(point: a)
        move.toValue = NSValue(point: b)
        move.duration = span
        move.timingFunction = CAMediaTimingFunction(controlPoints: 0.1, 0.72, 0.3, 1)
        let group = CAAnimationGroup()
        group.animations = [move, Self.frames("opacity", [0, peak, peak * 0.6, 0], [0, 0.12, 0.55, 1], span),
                            Self.frames("transform.scale", [0.4, 1, 0.75, 0.2], [0, 0.18, 0.6, 1], span)]
        group.duration = span
        group.beginTime = start
        group.fillMode = .backwards
        mote.add(group, forKey: "powder")
    }

    // MARK: While it stays

    private func twinkle(_ rim: [Rim], _ colours: [CGColor], _ now: CFTimeInterval, _ gain: CGFloat, _ clear: (CGPoint) -> Bool) {
        fade(veils[veil])
        veil = 1 - veil
        let layer = veils[veil], set = glints[veil]
        layer.removeAllAnimations()
        layer.opacity = 1
        let stretch = max(1, rim.count / set.count)
        for (index, glint) in set.enumerated() {
            glint.removeAllAnimations()
            // One for each stretch of the rim, so they never gather in one corner.
            let spot = rim[(index * stretch + Int.random(in: 0..<stretch)) % rim.count]
            let drift = CGPoint(x: spot.point.x + spot.out.x * 5, y: spot.point.y + spot.out.y * 5 - 2)
            guard clear(spot.point), clear(drift) else { continue }
            let period = Double.random(in: 2.4...3.6), start = now + 0.4 + Double(index) * 0.36
            glint.path = (index % 2 == 0 ? Self.stars : Self.dust).randomElement()
            glint.fillColor = colours[1 + index % 2]
            glint.position = drift
            let move = CABasicAnimation(keyPath: "position")
            move.fromValue = NSValue(point: spot.point)
            move.toValue = NSValue(point: drift)
            move.duration = period
            let peak = min(0.9, 0.62 * gain)
            let group = CAAnimationGroup()
            group.animations = [move, Self.frames("opacity", [0, 0, peak, 0, 0], [0, 0.2, 0.4, 0.66, 1], period),
                                Self.frames("transform.scale", [0.2, 0.2, 1, 0.3, 0.2], [0, 0.2, 0.4, 0.66, 1], period)]
            group.duration = period
            group.repeatCount = Float((Self.glintTime / period).rounded())
            group.beginTime = start
            group.fillMode = .backwards
            glint.add(group, forKey: "glint")
        }
    }
    private func fade(_ layer: CALayer) {
        guard layer.opacity > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock {
            // Still hidden, so nobody has reused it: stop work that no longer shows.
            guard layer.opacity == 0 else { return }
            layer.sublayers?.forEach { $0.removeAllAnimations() }
        }
        let leave = CABasicAnimation(keyPath: "opacity")
        leave.fromValue = layer.presentation()?.opacity ?? layer.opacity
        leave.toValue = 0
        leave.duration = 0.2
        layer.opacity = 0
        layer.add(leave, forKey: "leave")
        CATransaction.commit()
    }

    // MARK: Where things are

    private static func middle(of slot: WandWheelGeometry.Slot, in geometry: WandWheelGeometry) -> CGPoint {
        let offset: CGPoint
        switch slot {
        case .center: offset = .zero
        case .ring(let index): offset = WandWheelGeometry.bandMiddle(of: geometry.wedge(at: index))
        case .outer(let index): offset = WandWheelGeometry.bandMiddle(of: geometry.outerWedge(at: index))
        }
        return CGPoint(x: geometry.center.x + offset.x, y: geometry.center.y + offset.y)
    }
    /// The lifted card's outline, where the powder is knocked loose.
    private static func rim(of slot: WandWheelGeometry.Slot, in geometry: WandWheelGeometry) -> [Rim] {
        let points: [CGPoint], outset = WandWheelMetrics.focusOutset
        switch slot {
        case .center:
            let radius = WandWheelMetrics.centerRadius + outset
            points = (0..<96).map { step in
                let ray = WandWedge.radial(Double(step) * .pi / 48)
                return CGPoint(x: ray.x * radius, y: ray.y * radius)
            }
        case .ring(let index): points = geometry.wedge(at: index).expanded(by: outset).outline(step: 7)
        case .outer(let index): points = geometry.outerWedge(at: index).expanded(by: outset).outline(step: 7)
        }
        let lift = WandCardLift.transform(WandCardLift.pose(for: slot, lifted: true, in: geometry), size: geometry.size)
        let centre = geometry.center
        return points.indices.compactMap { index in
            // The outline runs clockwise on screen, so out is always to its left.
            let a = points[index], b = points[(index + 1) % points.count]
            let dx = b.x - a.x, dy = b.y - a.y, length = hypot(dx, dy)
            guard length > 0.01 else { return nil }
            return Rim(point: CGPoint(x: a.x + centre.x, y: a.y + centre.y).applying(lift), out: CGPoint(x: dy / length, y: -dx / length))
        }
    }
    /// Every word and picture on the wheel, relative to its centre, as the lifted card settles.
    private static func rows(_ scene: WandPowder, lifted: WandWheelGeometry.Slot) -> [WandAdjustArrowPlacement.Row] {
        typealias Row = WandAdjustArrowPlacement.Row
        let layout = scene.geometry.layout, middle = scene.geometry.center
        let pose = WandCardLift.pose(for: lifted, lifted: true, in: scene.geometry)
        let lift = WandCardLift.transform(pose, size: scene.geometry.size)
        var slots: [WandWheelGeometry.Slot] = [.center]
        for index in layout.ring.indices { slots.append(.ring(index)) }
        var rows: [Row] = []
        for index in scene.drawnOuter {
            if layout.outer[index].parent == scene.openParent {
                slots.append(.outer(index))
            } else {
                // A folded action still shows its small picture.
                let piece = WandWheelGeometry.bandMiddle(of: scene.geometry.fanOut(at: index).strip)
                rows.append(Row(centre: piece, halfWidth: 14, halfHeight: 12, rotation: 0))
            }
        }
        for slot in slots {
            guard let text = scene.plan.text(for: slot) else { continue }
            var card = WandAdjustArrowPlacement.drawnRows(text)
            if let icons = WandAdjustArrowPlacement.iconRow(text) {
                card.append(icons)
            } else if text.label.measured > 0 {
                card.append(Row(centre: text.drawn(text.label.center), halfWidth: text.label.measured / 2, halfHeight: 11, rotation: text.rotation))
            }
            if slot == .center, let first = text.lines.first {
                // The version sits just above the centre's title.
                let y = first.center.y - text.lineHeight / 2 - 15
                card.append(Row(centre: CGPoint(x: 0, y: y), halfWidth: 48, halfHeight: 10, rotation: 0))
            }
            guard slot == lifted else { rows += card; continue }
            for row in card {
                let at = CGPoint(x: row.centre.x + middle.x, y: row.centre.y + middle.y).applying(lift)
                rows.append(Row(centre: CGPoint(x: at.x - middle.x, y: at.y - middle.y), halfWidth: row.halfWidth * pose.scale,
                                halfHeight: row.halfHeight * pose.scale, rotation: row.rotation))
            }
        }
        return rows
    }

    private static func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
    private static func colour(_ tint: ScimitarKit.RGBColor, white: Double) -> CGColor {
        func channel(_ value: UInt8) -> CGFloat {
            let base = Double(value) / 255
            return CGFloat(base + (1 - base) * white)
        }
        return CGColor(srgbRed: channel(tint.red), green: channel(tint.green), blue: channel(tint.blue), alpha: 1)
    }
    private static func frames(_ key: String, _ values: [CGFloat], _ times: [Double], _ span: CFTimeInterval) -> CAKeyframeAnimation {
        let motion = CAKeyframeAnimation(keyPath: key)
        motion.values = values
        motion.keyTimes = times.map { NSNumber(value: $0) }
        motion.duration = span
        return motion
    }
    /// A four-point glint with hollow sides.
    private nonisolated static func star(_ radius: CGFloat) -> CGPath {
        let path = CGMutablePath(), waist = radius * 0.13
        let tips = [CGPoint(x: 0, y: -radius), CGPoint(x: radius, y: 0), CGPoint(x: 0, y: radius), CGPoint(x: -radius, y: 0)]
        let hollows = [CGPoint(x: waist, y: -waist), CGPoint(x: waist, y: waist), CGPoint(x: -waist, y: waist), CGPoint(x: -waist, y: -waist)]
        path.move(to: tips[0])
        for index in 0..<4 { path.addQuadCurve(to: tips[(index + 1) % 4], control: hollows[index]) }
        path.closeSubpath()
        return path
    }
}

/// A sent detent's pulse, grown about its own card rather than the wheel.
private struct WandRadialRipple: ViewModifier {
    let phase: CGFloat
    let offset: CGFloat
    let anchor: UnitPoint

    func body(content: Content) -> some View {
        content
            .scaleEffect(1 + WandAdjustRingStyle.rippleGrowth * phase, anchor: anchor)
            .offset(y: offset * phase)
            .opacity(Double(1 - phase))
    }
}

extension Color {
    init(wheel rgb: ScimitarKit.RGBColor) {
        self.init(
            red: Double(rgb.red) / 255.0,
            green: Double(rgb.green) / 255.0,
            blue: Double(rgb.blue) / 255.0,
            opacity: Double(rgb.alpha) / 255.0
        )
    }
}
