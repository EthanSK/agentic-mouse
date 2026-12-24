import CoreGraphics
import Foundation
import ScimitarKit

/// One drawn piece of a motif, in motif units: the card's or pill's middle is
/// (0, 0), y points down, and 1 is half the pill's height or about half a card.
///
/// The path, opacity and place are the finished picture. `entrance` arrives at
/// that picture once; `life` leaves it and returns to it on every beat. So a
/// motif can stop after any whole number of beats, or never move at all under
/// Reduce Motion, and still be complete.
struct WandMotifMark {
    enum Entrance: Equatable {
        case fade
        /// The stroke draws itself.
        case draw
        case slide(CGFloat, CGFloat)
        case grow(CGFloat)
    }

    enum Life: Equatable {
        case still
        /// Flows out this way, then re-enters from the opposite side.
        case stream(CGFloat, CGFloat)
        /// Moves one whole period of a repeating pattern.
        case scroll(CGFloat, CGFloat)
        case sway(CGFloat, CGFloat)
        /// Rests, steps across, rests there, then steps back.
        case hop(CGFloat, CGFloat)
        /// Changes size in step with a `hop`, so what it lands on can grow.
        case trade(CGFloat)
        /// Grows (or, below 1, shrinks) away and is born again.
        case ripple(CGFloat)
        case breathe(CGFloat)
        /// Grows upward from its pivot, like an equaliser bar.
        case stretch(CGFloat)
        /// A turn that ends looking the same: a full turn, or one symmetry step.
        case turn(CGFloat)
        case rock(CGFloat)
        case glow(Float)
        /// Dashes travel this many of their own periods.
        case march(Int)
    }

    let path: CGPath
    let pivot: CGPoint
    /// Nil fills the path.
    let width: CGFloat?
    let opacity: Float
    let dash: [CGFloat]
    let entrance: Entrance
    let life: Life
    let delay: Double
    /// How many beats one cycle of `life` takes.
    let beats: Double
    /// The front app's real icon is drawn here when macOS has supplied it.
    /// The plain shape stands in otherwise.
    var showsAppIcon = false

    func moved(by x: CGFloat) -> WandMotifMark {
        WandMotifMark(path: path, pivot: CGPoint(x: pivot.x + x, y: pivot.y), width: width, opacity: opacity,
                      dash: dash, entrance: entrance, life: life, delay: delay, beats: beats, showsAppIcon: showsAppIcon)
    }
}

/// Ethan: each notification's background "can be specific to its function and
/// purpose and like look cool, like a cool pattern", and hovering a HUD item
/// should play "an abstract representation of its function".
///
/// This is the picture book: which motif a card or notice uses, and its marks.
/// It knows nothing about layers. `WandMotifBackdrop` draws and moves it.
/// — Claude Opus 5.6
enum WandMotif: String, CaseIterable {
    // HUD cards.
    case switcher, dial, equalizer, rewind, advance, speed, levels, volume, brightness, marquee, space, enter
    case clipboard, create, close, keys, apps, zoom, undo, review, stage, arrows, backspace, shift, save
    case panels, overview, snap, voice, spark, search, pin, secure, terminal, steps, profile, shiftDown, notifications, pulse
    // Notices: the bottom reminder's four contents, then the HUD's own messages.
    case creatingChat, reviewStatus, stageStatus, doubleClick, confirmed, informed, unconfirmed, problem

    /// Notices are drawn across their whole pill; cards are drawn in a square.
    var isNotice: Bool {
        switch self {
        case .creatingChat, .reviewStatus, .stageStatus, .doubleClick, .confirmed, .informed, .unconfirmed, .problem: return true
        default: return false
        }
    }

    // MARK: Choosing

    static func notice(for content: WandIndicatorContent) -> WandMotif {
        switch content {
        case .review(let mode): return mode == "changes" ? .reviewStatus : .stageStatus
        case .creatingChat: return .creatingChat
        case .repeatKeysHint: return .doubleClick
        }
    }

    static func notice(for tone: ModeHUDFeedback.Tone) -> WandMotif {
        switch tone {
        case .confirmed: return .confirmed
        case .informational: return .informed
        case .notConfirmed: return .unconfirmed
        }
    }

    /// Resolve from what the card does. A numbered cell means different things
    /// on different pages (11 is Switch App at home and Zoom in Utility), so
    /// only the wand's own slots may be matched by cell.
    static func card(for item: ModeHUDLegendItem) -> WandMotif {
        switch item.cell {
        case .wandReviewChanges: return .review
        case .wandReviewFiles: return .stage
        case .wandPlayPause, .wandYouTubePlayPause: return .equalizer
        case .wandNextTrack: return .advance
        case .wandSpeed: return .speed
        case .wandLevels: return .levels
        case .wandBrightness: return .brightness
        case .wandHandwriting: return .create
        case .wandUndo: return .undo
        case .wandSpace: return .space
        case .wandCodexNewChat: return .create
        case .wandZoom: return .zoom
        case .wandBackspace: return .backspace
        case .wandCopy: return .clipboard
        case .wandArrows: return .arrows
        default: break
        }
        let title = item.displayTitle(on: .wand).lowercased()
        if title.contains("exit") { return .close }
        // An app's own card or an app to open, whatever the app is called.
        if item.appBackdrop != nil { return .apps }
        if title == "pp" { return .secure }
        if title == "tab" { return .keys }
        return words.first { rule in rule.needles.contains { title.contains($0) } }?.motif ?? .pulse
    }

    /// First match wins, so a narrower word sits above a wider one
    /// ("backspace" before "back", "close tab" before "tab").
    private static let words: [(needles: [String], motif: WandMotif)] = [
        (["switch app"], .switcher),
        // An app card whose app could not be identified still has its name.
        (["finder"], .apps),
        (["backspace"], .backspace),
        (["stage"], .stage),
        (["reopen", "undo", "redo", "reload", "rotate", "reset"], .undo),
        (["close", "quit", "clear", "interrupt", "cancel", "minimise"], .close),
        (["eyes", "review", "unread", "quick look"], .review),
        (["2×", "speed", "fast"], .speed),
        (["brightness", "theme"], .brightness),
        (["volume"], .volume),
        (["tracks", "shuffle", "repeat", "play", "queue"], .equalizer),
        (["−5", "previous", "backward", "back"], .rewind),
        (["next", "forward"], .advance),
        (["zoom", "actual size", "to fit", "to screen", "full screen", "transform"], .zoom),
        (["select all", "screenshot"], .marquee),
        (["mission", "desktop", "exposé", "windows"], .overview),
        (["snapping", "width", "height", "split", "sidebar", "inspector", "toolbar"], .snap),
        (["copy", "paste"], .clipboard),
        (["get new mail", "save", "download", "archive"], .save),
        (["move source up", "shift"], .shift),
        (["move source down"], .shiftDown),
        (["notifications"], .notifications),
        (["open profile"], .profile),
        (["new "], .create),
        (["spaces", "space left", "space right", "tab", "scroll", "history", "chats"], .panels),
        (["space"], .space),
        (["side chat", "claude session"], .create),
        (["enter", "return", "reply"], .enter),
        (["voice", "dictation", "speak"], .voice),
        (["terminal", "palette", "devtools"], .terminal),
        (["find", "search", "address", "peek", "get info", "go to folder", "help"], .search),
        (["pin", "flag"], .pin),
        (["keypad", "keys"], .keys),
        (["effort"], .steps),
        (["intelligence", "gemini", "grok"], .spark),
        (["utility", "utilities", "settings", "preferences", "filter"], .dial),
        (["mode", "app", "website", "youtube", "github", "facebook", "linkedin", "home"], .apps),
    ]

    // MARK: Drawing

    /// `reach` is half the width in units. A thin outer card is a wide band
    /// whose words fill its middle, so a card motif appears at both ends.
    func marks(reach: CGFloat = 1) -> [WandMotifMark] {
        guard !isNotice else { return noticeMarks(max(1.6, reach)) }
        let square = cardMarks()
        guard reach > 1.6 else { return square }
        return square.map { $0.moved(by: 1 - reach) } + square.map { $0.moved(by: reach - 1) }
    }

    private func cardMarks() -> [WandMotifMark] {
        var s = WandMotifSketch()
        switch self {
        case .switcher:
            // Ethan (2026-12-24): "when I hold command tab and you know that
            // thing that appears? Like the UI can be based around that ... just
            // like an app icon being switched back and forth". The same row, in
            // miniature under the card's words: the app you're in, then others,
            // with the selection stepping across and back. Only the app you're
            // in gets a real icon, because it is the only one known for certain.
            let row = Switcher.self
            s.add(Draw.box(row.panel.width, row.panel.height, 0.12), at: CGPoint(x: 0, y: row.y), width: nil, opacity: 0.2, .grow(0.8))
            s.add(Draw.box(row.panel.width, row.panel.height, 0.12), at: CGPoint(x: 0, y: row.y), width: 0.012, opacity: 0.5, .grow(0.8))
            let tiles: [(opacity: Float, life: WandMotifMark.Life)] = [(1, .trade(0.86)), (0.6, .trade(1.14)), (0.35, .still)]
            for (step, tile) in tiles.enumerated() {
                s.add(Draw.box(row.tile, row.tile, row.tile * 0.24), at: CGPoint(x: CGFloat(step - 1) * row.spacing, y: row.y), width: nil,
                      opacity: tile.opacity, .grow(0.4), tile.life, showsAppIcon: step == 0)
            }
            // No delays: the frame and the tiles it visits step together.
            s.add(Draw.box(row.frame, row.frame, row.frame * 0.26), at: CGPoint(x: -row.spacing, y: row.y), width: 0.032, opacity: 0.95,
                  .fade, .hop(row.spacing, 0))
        case .dial:
            // 24 ticks with eight-fold symmetry, so an eighth of a turn is seamless.
            let ticks = CGMutablePath()
            for step in 0..<24 {
                let angle = CGFloat(step) * .pi / 12
                ticks.move(to: Draw.polar(angle, step % 3 == 0 ? 0.7 : 0.82))
                ticks.addLine(to: Draw.polar(angle, 0.95))
            }
            s.add(ticks, width: 0.05, opacity: 0.65, .grow(0.8), .turn(.pi / 4))
            s.add(Draw.arc(0.56, from: -2.4, sweep: 3.4), width: 0.09, opacity: 0.5, .draw, .rock(0.5), beats: 2)
        case .equalizer:
            let heights: [CGFloat] = [0.5, 0.95, 0.65, 1.3, 0.8, 1.1, 0.45]
            for (index, height) in heights.enumerated() {
                let peak: CGFloat = index % 2 == 0 ? 1.7 : 0.45
                s.add(Draw.bar(0.15, height), at: CGPoint(x: CGFloat(index - 3) * 0.27, y: 0.8), width: nil, opacity: 0.5,
                      .slide(0, 0.7), .stretch(peak), delay: 0.07 * Double(index), beats: 0.5)
            }
        case .rewind: Self.chevrons(&s, way: -1)
        case .advance: Self.chevrons(&s, way: 1)
        case .speed:
            let rows: [(y: CGFloat, half: CGFloat)] = [(-0.75, 0.5), (-0.42, 0.8), (0, 0.6), (0.42, 0.85), (0.75, 0.45)]
            for (index, row) in rows.enumerated() {
                s.add(Draw.line(-row.half, 0, row.half, 0), at: CGPoint(x: 0, y: row.y), width: index % 2 == 0 ? 0.05 : 0.1,
                      opacity: 0.55, .slide(-1.4, 0), .stream(1.3, 0), delay: 0.09 * Double(index), beats: 0.5)
            }
        case .levels:
            // Sound to one side, light to the other: the card's two axes.
            Self.waves(&s, at: CGPoint(x: -0.62, y: 0.42))
            Self.sun(&s, at: CGPoint(x: 0.48, y: -0.5), size: 0.62)
        case .volume: Self.waves(&s, at: CGPoint(x: -0.45, y: 0))
        case .brightness: Self.sun(&s, at: .zero, size: 1)
        case .marquee:
            s.add(Draw.box(1.55, 1.3, 0.06), width: 0.055, opacity: 0.75, dash: [0.16, 0.1], .grow(0.4), .march(4))
            s.add(Draw.box(1.55, 1.3, 0.06), width: nil, opacity: 0.14, .grow(0.4), .glow(0.26))
            for corner in Draw.corners(0.775, 0.65) {
                s.add(Draw.box(0.15, 0.15, 0.03), at: corner, width: nil, opacity: 0.9, .grow(0), .breathe(1.35), delay: 0.1)
            }
        case .space:
            // Two edges push apart over the space bar's own mark.
            for side in [CGFloat(-1), 1] {
                s.add(Draw.line(0, -0.5, 0, 0.5), at: CGPoint(x: side * 0.5, y: 0), opacity: 0.6, .slide(-side * 0.5, 0), .sway(side * 0.24, 0))
                s.add(Draw.chevron(side > 0 ? 0 : .pi, 0.14), at: CGPoint(x: side * 0.7, y: 0), opacity: 0.6, .slide(-side * 0.6, 0), .sway(side * 0.24, 0))
            }
            s.add(Draw.poly([(-0.6, 0.6), (-0.6, 0.82), (0.6, 0.82), (0.6, 0.6)]), width: 0.08, opacity: 0.6, .draw, .glow(0.95))
        case .enter:
            s.add(Draw.poly([(0.72, -0.72), (0.72, 0.6), (-0.6, 0.6)]), width: 0.1, opacity: 0.6, .draw, .glow(0.95))
            s.add(Draw.chevron(.pi, 0.24), at: CGPoint(x: -0.55, y: 0.6), width: 0.1, opacity: 0.8, .slide(1, 0), .sway(-0.14, 0), delay: 0.2)
            for row in 0..<3 {
                s.add(Draw.line(-0.5, 0, 0.35, 0), at: CGPoint(x: 0, y: -0.68 + 0.32 * CGFloat(row)), opacity: 0.3,
                      .fade, .stream(-0.7, 0), delay: 0.12 * Double(row))
            }
        case .clipboard:
            // A sheet lifts off its copy.
            for step in 0..<3 {
                let shift = CGFloat(step - 1) * 0.24
                s.add(Draw.box(0.95, 1.15, 0.12), at: CGPoint(x: shift, y: -shift * 0.8), opacity: 0.35 + 0.2 * Float(step),
                      .slide(-shift, shift), .sway(shift * 0.6, -shift * 0.5), delay: 0.06 * Double(step))
            }
        case .create:
            Self.bubble(&s, at: .zero, size: 1)
        case .close:
            // An iris closing on its centre.
            for (index, radius) in [CGFloat(0.95), 0.7, 0.45].enumerated() {
                s.add(Draw.ring(radius), width: 0.065, opacity: 0.35 + 0.15 * Float(index), .grow(1.5), .ripple(0.55), delay: 0.16 * Double(index))
            }
        case .keys:
            // A wave of light over the keyboard.
            for row in 0..<4 {
                for column in 0..<4 {
                    let place = CGPoint(x: (CGFloat(column) - 1.5) * 0.44, y: (CGFloat(row) - 1.5) * 0.44)
                    s.add(Draw.box(0.32, 0.32, 0.08), at: place, width: nil, opacity: 0.24, .grow(0.3), .glow(0.8),
                          delay: 0.09 * Double(row + column))
                }
            }
        case .apps:
            // Windows opening toward you.
            for (index, size) in [CGFloat(0.8), 1.25, 1.7].enumerated() {
                s.add(Draw.box(size, size, size * 0.24), width: 0.06, opacity: 0.6 - 0.14 * Float(index), .grow(0.4), .ripple(1.35),
                      delay: 0.18 * Double(index))
            }
        case .zoom:
            for (index, radius) in [CGFloat(0.35), 0.62, 0.9].enumerated() {
                s.add(Draw.ring(radius), width: 0.055, opacity: 0.6 - 0.13 * Float(index), .grow(0.2), .ripple(1.5), delay: 0.2 * Double(index))
            }
            for corner in Draw.corners(0.62, 0.62) {
                let x: CGFloat = corner.x > 0 ? -0.2 : 0.2
                let y: CGFloat = corner.y > 0 ? -0.2 : 0.2
                s.add(Draw.poly([(x, 0), (0, 0), (0, y)]), at: corner, width: 0.08, opacity: 0.85,
                      .slide(-corner.x * 0.6, -corner.y * 0.6), .sway(corner.x * 0.22, corner.y * 0.22))
            }
        case .undo:
            // Time wound back, anticlockwise.
            s.add(Draw.arc(0.78, from: -0.5, sweep: -4.6), width: 0.1, opacity: 0.6, .draw, .rock(-0.7))
            s.add(Draw.arc(0.5, from: -0.5, sweep: -4.6), width: 0.05, opacity: 0.35, .draw, .rock(-0.4), delay: 0.1)
            let tip = Draw.polar(-0.5, 0.78)
            s.add(Draw.poly([(tip.x - 0.3, tip.y + 0.02), (tip.x, tip.y), (tip.x + 0.04, tip.y - 0.3)]), width: 0.1, opacity: 0.6, .fade, .rock(-0.7))
        case .review:
            Self.page(&s, at: .zero)
            s.add(Draw.line(-0.8, 0, 0.8, 0), at: CGPoint(x: 0, y: -0.8), width: 0.06, opacity: 0.95, .fade, .sway(0, 1.6), beats: 1.5)
        case .stage:
            // Sheets drop into the tray.
            s.add(Draw.poly([(-0.8, 0.35), (-0.8, 0.85), (0.8, 0.85), (0.8, 0.35)]), width: 0.09, opacity: 0.7, .draw)
            for step in 0..<3 {
                s.add(Draw.box(1.05, 0.16, 0.05), at: CGPoint(x: 0, y: 0.62 - 0.3 * CGFloat(step)), width: nil, opacity: 0.5 - 0.1 * Float(step),
                      .slide(0, -1), .sway(0, step == 0 ? 0 : -0.16), delay: 0.12 * Double(step))
            }
        case .arrows:
            for step in 0..<4 {
                let angle = CGFloat(step) * .pi / 2, out = Draw.polar(angle, 1)
                s.add(Draw.chevron(angle, 0.24), at: Draw.polar(angle, 0.7), width: 0.11, opacity: 0.75,
                      .slide(-out.x * 0.5, -out.y * 0.5), .sway(out.x * 0.17, out.y * 0.17), delay: 0.12 * Double(step))
                s.add(Draw.chevron(angle, 0.16), at: Draw.polar(angle, 0.45), width: 0.06, opacity: 0.35, .fade, .glow(0.8), delay: 0.12 * Double(step))
            }
        case .backspace:
            // Letters vanish from the end of each line.
            for row in 0..<3 {
                for column in 0..<5 {
                    s.add(Draw.box(0.26, 0.2, 0.05), at: CGPoint(x: (CGFloat(column) - 2) * 0.36, y: (CGFloat(row) - 1) * 0.56), width: nil,
                          opacity: 0.45, .slide(0.3, 0), .glow(0), delay: 0.11 * Double(4 - column) + 0.05 * Double(row))
                }
            }
        case .shift, .shiftDown:
            let direction: CGFloat = self == .shift ? -1 : 1
            for step in 0..<3 {
                let y = direction * (0.5 * CGFloat(step) - 0.6)
                s.add(Draw.chevron(direction * .pi / 2, 0.42), at: CGPoint(x: 0, y: y), width: 0.1, opacity: 0.35 + 0.18 * Float(step),
                      .slide(0, -0.6 * direction), .stream(0, 0.5 * direction), delay: 0.1 * Double(step))
            }
        case .save:
            s.add(Draw.poly([(-0.75, 0.3), (-0.75, 0.82), (0.75, 0.82), (0.75, 0.3)]), width: 0.1, opacity: 0.65, .draw, .glow(0.95))
            s.add(Draw.poly([(0, -0.8), (0, 0.3)]), width: 0.1, opacity: 0.7, .slide(0, -0.7), .sway(0, 0.2))
            s.add(Draw.chevron(.pi / 2, 0.28), at: CGPoint(x: 0, y: 0.2), width: 0.1, opacity: 0.7, .slide(0, -0.7), .sway(0, 0.2))
        case .panels:
            for step in 0..<3 {
                let x = CGFloat(step - 1) * 0.95
                s.add(Draw.box(0.8, 1.05, 0.12), at: CGPoint(x: x, y: 0), width: step == 1 ? 0.08 : 0.05, opacity: step == 1 ? 0.75 : 0.4,
                      .slide(0.7, 0), .sway(-0.34, 0))
            }
        case .overview:
            for corner in Draw.corners(0.46, 0.4) {
                s.add(Draw.box(0.72, 0.58, 0.09), at: corner, width: nil, opacity: 0.36, .slide(-corner.x, -corner.y), .sway(corner.x * 0.36, corner.y * 0.36))
            }
        case .snap:
            s.add(Draw.box(1.7, 1.2, 0.12), width: 0.06, opacity: 0.55, .grow(0.8))
            s.add(Draw.box(0.76, 1.04, 0.08), at: CGPoint(x: -0.41, y: 0), width: nil, opacity: 0.42, .slide(0.41, 0), .sway(0.82, 0), beats: 1.5)
        case .voice:
            // Sine waves are periodic, so a scroll of one period is seamless.
            for (index, height) in [CGFloat(0.55), 0.32].enumerated() {
                let period: CGFloat = index == 0 ? 0.9 : 0.6
                s.add(Draw.wave(height, period: period, half: 2), width: 0.07, opacity: 0.6 - 0.2 * Float(index), .fade,
                      .scroll(index == 0 ? period : -period, 0))
            }
        case .spark:
            let stars: [(CGPoint, CGFloat)] = [(CGPoint(x: -0.42, y: -0.45), 0.44), (CGPoint(x: 0.52, y: 0.1), 0.6), (CGPoint(x: -0.38, y: 0.6), 0.3)]
            for (index, star) in stars.enumerated() {
                s.add(Draw.star(star.1), at: star.0, width: nil, opacity: 0.6, .grow(0), .breathe(0.55), delay: 0.28 * Double(index))
            }
            s.add(Draw.ring(0.92), width: 0.04, opacity: 0.35, dash: [0.03, 0.17], .grow(0.6), .turn(2 * .pi), beats: 4)
        case .search:
            Self.page(&s, at: .zero)
            let lens = CGMutablePath()
            lens.addPath(Draw.ring(0.36))
            lens.move(to: CGPoint(x: 0.26, y: 0.26)); lens.addLine(to: CGPoint(x: 0.56, y: 0.56))
            s.add(lens, at: CGPoint(x: -0.35, y: -0.3), width: 0.1, opacity: 0.85, .slide(-0.5, -0.4), .sway(0.62, 0.5), beats: 1.5)
        case .pin:
            for (index, radius) in [CGFloat(0.3), 0.6, 0.9].enumerated() {
                s.add(Draw.oval(radius, radius * 0.36), at: CGPoint(x: 0, y: 0.6), opacity: 0.6 - 0.14 * Float(index), .grow(0.1), .ripple(1.4),
                      delay: 0.25 + 0.14 * Double(index))
            }
            s.add(Draw.line(0, -0.35, 0, 0.6), width: 0.07, opacity: 0.75, .slide(0, -0.9), .sway(0, -0.1))
            s.add(Draw.dot(0.2, at: CGPoint(x: 0, y: -0.45)), width: nil, opacity: 0.75, .slide(0, -0.9), .sway(0, -0.1))
        case .secure:
            // Combination rings. The motif never hints at what is stored.
            for (index, radius) in [CGFloat(0.9), 0.66, 0.42].enumerated() {
                s.add(Draw.arc(radius, from: CGFloat(index) * 2, sweep: 4.9), width: 0.09, opacity: 0.55, .draw,
                      .turn(index % 2 == 0 ? 2 * .pi : -2 * .pi), delay: 0.08 * Double(index), beats: 3)
            }
        case .terminal:
            s.add(Draw.chevron(0, 0.24), at: CGPoint(x: -0.62, y: -0.5), width: 0.1, opacity: 0.8, .slide(-0.4, 0))
            s.add(Draw.box(0.34, 0.12, 0.02), at: CGPoint(x: -0.1, y: -0.3), width: nil, opacity: 0.85, .fade, .glow(0), beats: 0.5)
            for (index, half) in [CGFloat(0.7), 0.5, 0.62].enumerated() {
                s.add(Draw.line(0, 0, half * 2, 0), at: CGPoint(x: -0.74, y: 0.12 + 0.32 * CGFloat(index)), opacity: 0.4, .draw, .glow(0.7),
                      delay: 0.16 * Double(index))
            }
        case .steps:
            for step in 0..<5 {
                s.add(Draw.bar(0.24, 0.3 + 0.3 * CGFloat(step)), at: CGPoint(x: (CGFloat(step) - 2) * 0.36, y: 0.8), width: nil, opacity: 0.36,
                      .slide(0, 0.6), .glow(0.8), delay: 0.14 * Double(step))
            }
        case .profile:
            s.add(Draw.ring(0.9), opacity: 0.4, .draw, .breathe(1.05))
            s.add(Draw.ring(0.29), at: CGPoint(x: 0, y: -0.31), width: 0.08, opacity: 0.65, .grow(0.2), .glow(0.9))
            s.add(Draw.arc(0.69, from: -.pi * 0.86, sweep: .pi * 0.72), at: CGPoint(x: 0, y: 0.84),
                  width: 0.08, opacity: 0.65, .draw, .glow(0.9), delay: 0.12)
        case .notifications, .pulse:
            if self == .notifications {
                s.add(Draw.dot(0.15, at: .zero), width: nil, opacity: 0.8, .grow(0.2), .breathe(1.28))
            }
            for (index, radius) in [CGFloat(0.3), 0.6, 0.9].enumerated() {
                s.add(Draw.ring(radius), opacity: 0.55 - 0.12 * Float(index), .grow(0.3), .ripple(1.3), delay: 0.18 * Double(index))
            }
        case .creatingChat, .reviewStatus, .stageStatus, .doubleClick, .confirmed, .informed, .unconfirmed, .problem:
            break
        }
        return s.marks
    }

    /// Notices keep their bright pieces at the ends, clear of the words.
    private func noticeMarks(_ reach: CGFloat) -> [WandMotifMark] {
        var s = WandMotifSketch()
        let end = reach - 1
        switch self {
        case .creatingChat:
            Self.bubble(&s, at: CGPoint(x: -end, y: 0), size: 0.72)
            // The new message being written along the bottom of the pill.
            s.add(Draw.wave(0.1, period: 0.36, half: max(0.4, end - 0.9)), at: CGPoint(x: 0, y: 0.72), width: 0.05, opacity: 0.6,
                  .draw, .glow(1), beats: 1)
            s.add(Draw.poly([(0.42, -0.42), (-0.24, 0.24), (-0.36, 0.42), (-0.18, 0.3), (0.48, -0.36)], closed: true),
                  at: CGPoint(x: end, y: 0), width: 0.07, opacity: 0.9, .slide(-0.8, 0.3), .sway(-0.24, 0.08), beats: 0.5)
        case .reviewStatus:
            // One reading line scans the change from end to end.
            for side in [CGFloat(-1), 1] { Self.page(&s, at: CGPoint(x: side * end, y: 0)) }
            s.add(Draw.line(0, -1.1, 0, 1.1), at: CGPoint(x: 0.35 - reach, y: 0), width: 0.07, opacity: 0.9, .fade, .sway(2 * reach - 0.7, 0), beats: 2)
            s.add(Draw.oval(reach * 0.9, 0.8), width: 0.03, opacity: 0.35, .grow(0.8), .breathe(1.05))
        case .stageStatus:
            for side in [CGFloat(-1), 1] {
                for step in 0..<3 {
                    let lift = 0.3 - 0.3 * CGFloat(step)
                    s.add(Draw.box(0.8, 0.95, 0.1), at: CGPoint(x: side * end + side * 0.14 * CGFloat(step - 1), y: lift), width: 0.05,
                          opacity: 0.35 + 0.2 * Float(step), .slide(side * 0.8, -0.8), .sway(0, -0.16 * CGFloat(step)),
                          delay: 0.1 * Double(step))
                }
            }
            s.add(Draw.line(-end + 0.8, 0.86, end - 0.8, 0.86), width: 0.05, opacity: 0.5, .draw, .glow(0.9))
        case .doubleClick:
            // Two quick rings, a pause, then again: the gesture itself.
            for side in [CGFloat(-1), 1] {
                for step in 0..<2 {
                    s.add(Draw.ring(0.36 + 0.34 * CGFloat(step)), at: CGPoint(x: side * end, y: 0), width: 0.08, opacity: 0.75 - 0.25 * Float(step),
                          .grow(0.2), .ripple(1.7), delay: 0.2 * Double(step))
                }
                s.add(Draw.dot(0.13, at: .zero), at: CGPoint(x: side * end, y: 0), width: nil, opacity: 0.95, .grow(0), .breathe(0.6))
            }
        case .confirmed:
            // Rings close on the message's own dot, then one line of light runs out.
            for (index, radius) in [CGFloat(0.75), 1.15, 1.6].enumerated() {
                s.add(Draw.ring(radius), at: CGPoint(x: 0.9 - reach, y: 0), width: 0.08, opacity: 0.55 - 0.12 * Float(index), .grow(2.4), .glow(0.85),
                      delay: 0.1 * Double(index))
            }
            s.add(Draw.line(-reach + 1.4, 0.82, reach - 0.8, 0.82), width: 0.08, opacity: 0.6, .draw, .glow(0.95), delay: 0.3)
        case .informed:
            for (index, radius) in [CGFloat(0.75), 1.25, 1.8].enumerated() {
                s.add(Draw.ring(radius), at: CGPoint(x: 0.9 - reach, y: 0), width: 0.07, opacity: 0.5 - 0.12 * Float(index), .grow(0.2), .ripple(1.6),
                      delay: 0.16 * Double(index), beats: 0.75)
            }
            for step in 0..<3 {
                s.add(Draw.chevron(0, 0.3), at: CGPoint(x: reach - 0.7 - 0.45 * CGFloat(step), y: 0), width: 0.08, opacity: 0.5 - 0.12 * Float(step),
                      .slide(-1, 0), .stream(0.6, 0), delay: 0.1 * Double(2 - step), beats: 0.75)
            }
        case .unconfirmed:
            // Asked, but nothing answered: rings that never close.
            for (index, radius) in [CGFloat(0.75), 1.2, 1.7].enumerated() {
                s.add(Draw.ring(radius), at: CGPoint(x: 0.9 - reach, y: 0), width: 0.09, opacity: 0.6 - 0.12 * Float(index), dash: [0.22, 0.3],
                      .grow(0.6), .turn(index % 2 == 0 ? 2 * .pi : -2 * .pi), beats: 3)
            }
            s.add(Draw.line(-reach + 1.4, 0.82, reach - 0.8, 0.82), width: 0.08, opacity: 0.55, dash: [0.3, 0.35], .fade, .glow(0.2))
        case .problem:
            // Warning stripes creep one stripe per beat; a fault line flickers.
            let period: CGFloat = 1.1, stripes = CGMutablePath()
            var x = -reach - 3 * period
            while x < reach + 2 * period {
                stripes.move(to: CGPoint(x: x, y: 1.2)); stripes.addLine(to: CGPoint(x: x + 1.2, y: -1.2))
                x += period
            }
            s.add(stripes, width: 0.36, opacity: 0.2, .fade, .scroll(period, 0))
            let fault: [(CGFloat, CGFloat)] = [(-1, 0.1), (-0.5, 0.1), (-0.3, -0.5), (0, 0.6), (0.25, -0.35), (0.42, 0.1), (1, 0.1)]
            s.add(Draw.poly(fault), at: CGPoint(x: reach - 1.4, y: 0), width: 0.1, opacity: 0.85, .draw, .glow(0.25), beats: 0.5)
        default: break
        }
        return s.marks
    }

    /// The app row's sizes. It fits between the centre's last line of words
    /// and the disc's lower edge, so it never needs dimming behind them.
    enum Switcher {
        static let y: CGFloat = 0.68
        static let panel = CGSize(width: 0.94, height: 0.36)
        static let tile: CGFloat = 0.23
        static let frame: CGFloat = 0.30
        static let spacing: CGFloat = 0.295
    }

    // MARK: Shared pieces

    private static func chevrons(_ s: inout WandMotifSketch, way: CGFloat) {
        for step in 0..<4 {
            s.add(Draw.chevron(way > 0 ? 0 : .pi, 0.5), at: CGPoint(x: way * (CGFloat(step) - 1.5) * 0.46, y: 0), width: 0.1,
                  opacity: 0.22 + 0.17 * Float(step), .slide(-way * 0.7, 0), .stream(way * 0.55, 0), delay: 0.08 * Double(step), beats: 0.75)
        }
    }

    private static func waves(_ s: inout WandMotifSketch, at place: CGPoint) {
        s.add(Draw.dot(0.12, at: .zero), at: place, width: nil, opacity: 0.8, .grow(0), .breathe(1.3))
        for step in 0..<3 {
            s.add(Draw.arc(0.36 + 0.28 * CGFloat(step), from: -0.8, sweep: 1.6), at: place, width: 0.09, opacity: 0.55 - 0.1 * Float(step),
                  .draw, .ripple(1.3), delay: 0.14 * Double(step), beats: 0.75)
        }
    }

    private static func sun(_ s: inout WandMotifSketch, at place: CGPoint, size: CGFloat) {
        s.add(Draw.ring(0.34 * size), at: place, width: 0.08, opacity: 0.7, .grow(0.3), .breathe(1.12))
        for step in 0..<12 {
            let angle = CGFloat(step) * .pi / 6
            let from = Draw.polar(angle, 0.52 * size), to = Draw.polar(angle, (step % 2 == 0 ? 0.92 : 0.74) * size)
            s.add(Draw.line(from.x, from.y, to.x, to.y), at: place, width: 0.07, opacity: 0.55, .grow(0.4), .breathe(1.16), delay: 0.04 * Double(step))
        }
    }

    private static func bubble(_ s: inout WandMotifSketch, at place: CGPoint, size: CGFloat) {
        let outline: [(CGFloat, CGFloat)] = [
            (-0.55, -0.6), (0.55, -0.6), (0.8, -0.35), (0.8, 0.2), (0.55, 0.45), (-0.1, 0.45), (-0.45, 0.8),
            (-0.45, 0.45), (-0.55, 0.45), (-0.8, 0.2), (-0.8, -0.35),
        ]
        s.add(Draw.poly(outline.map { ($0.0 * size, $0.1 * size) }, closed: true), at: place, width: 0.08, opacity: 0.65, .draw, .breathe(1.05))
        for step in 0..<3 {
            s.add(Draw.dot(0.1 * size, at: .zero), at: CGPoint(x: place.x + CGFloat(step - 1) * 0.36 * size, y: place.y - 0.08 * size), width: nil,
                  opacity: 0.6, .grow(0), .sway(0, -0.2 * size), delay: 0.16 * Double(step), beats: 0.5)
        }
    }

    private static func page(_ s: inout WandMotifSketch, at place: CGPoint) {
        for (index, half) in [CGFloat(0.62), 0.4, 0.68, 0.5, 0.3].enumerated() {
            s.add(Draw.line(0, 0, half * 2, 0), at: CGPoint(x: place.x - 0.68, y: place.y + (CGFloat(index) - 2) * 0.34), width: 0.07,
                  opacity: 0.38, .draw, .glow(0.7), delay: 0.12 * Double(index))
        }
    }
}

/// Collects marks. The defaults are a plain thin stroke that fades in.
private struct WandMotifSketch {
    private(set) var marks: [WandMotifMark] = []

    mutating func add(_ path: CGPath, at pivot: CGPoint = .zero, width: CGFloat? = 0.055, opacity: Float, dash: [CGFloat] = [],
                      _ entrance: WandMotifMark.Entrance = .fade, _ life: WandMotifMark.Life = .still,
                      delay: Double = 0, beats: Double = 1, showsAppIcon: Bool = false) {
        marks.append(WandMotifMark(path: path, pivot: pivot, width: width, opacity: opacity, dash: dash,
                                   entrance: entrance, life: life, delay: delay, beats: beats, showsAppIcon: showsAppIcon))
    }
}

/// Small paths in motif units. Angles are radians from 3 o'clock, clockwise
/// on screen, because y points down.
private enum Draw {
    static func polar(_ angle: CGFloat, _ radius: CGFloat) -> CGPoint {
        CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
    }
    static func oval(_ x: CGFloat, _ y: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: -x, y: -y, width: x * 2, height: y * 2), transform: nil)
    }
    static func ring(_ radius: CGFloat) -> CGPath { oval(radius, radius) }
    static func dot(_ radius: CGFloat, at place: CGPoint) -> CGPath {
        CGPath(ellipseIn: CGRect(x: place.x - radius, y: place.y - radius, width: radius * 2, height: radius * 2), transform: nil)
    }
    static func arc(_ radius: CGFloat, from start: CGFloat, sweep: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.addRelativeArc(center: .zero, radius: radius, startAngle: start, delta: sweep)
        return path
    }
    static func line(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> CGPath { poly([(x0, y0), (x1, y1)]) }
    static func poly(_ points: [(CGFloat, CGFloat)], closed: Bool = false) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        if closed { path.closeSubpath() }
        return path
    }
    static func box(_ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) -> CGPath {
        let corner = min(radius, width / 2, height / 2)
        return CGPath(roundedRect: CGRect(x: -width / 2, y: -height / 2, width: width, height: height),
                      cornerWidth: corner, cornerHeight: corner, transform: nil)
    }
    /// Stands on its pivot, so stretching grows it upward.
    static func bar(_ width: CGFloat, _ height: CGFloat) -> CGPath {
        CGPath(roundedRect: CGRect(x: -width / 2, y: -height, width: width, height: height),
               cornerWidth: min(width, height) * 0.3, cornerHeight: min(width, height) * 0.3, transform: nil)
    }
    static func chevron(_ angle: CGFloat, _ size: CGFloat) -> CGPath {
        let tip = polar(angle, size * 0.5)
        let a = polar(angle + .pi / 2, size), b = polar(angle - .pi / 2, size)
        return poly([(a.x - tip.x, a.y - tip.y), (tip.x, tip.y), (b.x - tip.x, b.y - tip.y)])
    }
    static func corners(_ x: CGFloat, _ y: CGFloat) -> [CGPoint] {
        [CGPoint(x: -x, y: -y), CGPoint(x: x, y: -y), CGPoint(x: x, y: y), CGPoint(x: -x, y: y)]
    }
    static func wave(_ height: CGFloat, period: CGFloat, half: CGFloat) -> CGPath {
        let steps = max(2, Int((2 * half / period * 16).rounded(.up)))
        return poly((0...steps).map { index in
            let x = -half + 2 * half * CGFloat(index) / CGFloat(steps)
            return (x, sin(x / period * 2 * .pi) * height)
        })
    }
    static func star(_ size: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -size))
        for step in 1...4 {
            let angle = -CGFloat.pi / 2 + CGFloat(step) * .pi / 2
            path.addQuadCurve(to: polar(angle, size), control: polar(angle - .pi / 4, size * 0.16))
        }
        path.closeSubpath()
        return path
    }
}
