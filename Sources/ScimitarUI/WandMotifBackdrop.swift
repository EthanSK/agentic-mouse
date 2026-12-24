import AppKit
import QuartzCore
import ScimitarKit
import SwiftUI

/// The colour a motif is drawn in. Plain numbers, so equal inks compare equal
/// and an aim sample never looks like a change.
struct WandMotifInk: Equatable {
    var red: Double, green: Double, blue: Double

    static let white = WandMotifInk(red: 1, green: 1, blue: 1)
    var cgColor: CGColor { CGColor(srgbRed: red, green: green, blue: blue, alpha: 1) }
    var color: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: 1) }

    init(red: Double, green: Double, blue: Double) { self.red = red; self.green = green; self.blue = blue }

    /// Ink for a card: always the side of its fill away from the words' colour
    /// where there is room, and otherwise a deeper shade of the same hue.
    /// - White words sit on ink made from the card's own colour, lightened.
    /// - Black words sit on white ink, or on a deeper tint when the card is
    ///   already so pale that white would vanish.
    init(fill: ScimitarKit.RGBColor, foregroundIsDark: Bool) {
        let r = Double(fill.red) / 255, g = Double(fill.green) / 255, b = Double(fill.blue) / 255
        if foregroundIsDark {
            self = fill.relativeLuminance > 0.72 ? WandMotifInk(red: r * 0.55, green: g * 0.55, blue: b * 0.55) : .white
        } else {
            self = WandMotifInk(red: r + (1 - r) * 0.55, green: g + (1 - g) * 0.55, blue: b + (1 - b) * 0.55)
        }
    }
}

/// Everything one background needs. The layer view compares it whole and does
/// nothing when it is unchanged, so the review reminder's heartbeat and every
/// wand aim sample cost one comparison.
struct WandMotifContent: Equatable {
    enum Clip: Equatable {
        case capsule
        case rounded(CGFloat)
        case disc(radius: CGFloat)
        /// A ring card; `wheelCenter` is in this view's own points.
        case wedge(WandWedge, wheelCenter: CGPoint)

        /// In the view's points, y down.
        func path(in size: CGSize) -> CGPath {
            let bounds = CGRect(origin: .zero, size: size)
            switch self {
            case .capsule:
                let radius = min(size.width, size.height) / 2
                return CGPath(roundedRect: bounds, cornerWidth: radius, cornerHeight: radius, transform: nil)
            case .rounded(let radius):
                let corner = min(radius, size.width / 2, size.height / 2)
                return CGPath(roundedRect: bounds, cornerWidth: corner, cornerHeight: corner, transform: nil)
            case .disc(let radius):
                return CGPath(ellipseIn: CGRect(x: bounds.midX - radius, y: bounds.midY - radius, width: radius * 2, height: radius * 2),
                              transform: nil)
            case .wedge(let wedge, let wheel):
                let path = CGMutablePath()
                path.addLines(between: wedge.outline().map { CGPoint(x: $0.x + wheel.x, y: $0.y + wheel.y) })
                path.closeSubpath()
                return path
            }
        }
    }

    /// Where motif units land in the view. Nil means a pill: the middle, with
    /// one unit equal to half its height and the motif as wide as the pill.
    struct Place: Equatable {
        var centre: CGPoint
        var unit: CGFloat
        var reach: CGFloat = 1
        var rotation: CGFloat = 0
    }

    var motif: WandMotif
    var ink: WandMotifInk
    var clip: Clip
    var place: Place?
    /// How much ink stays behind the words in the middle, 0...1.
    var quiet: CGFloat
    /// Beats of life before the motif rests. Always finite: a reminder can
    /// stay up for an hour and must not keep the display busy that long.
    var beats: Int
    /// The front app's real icon, only for a motif that shows one. The HUD's
    /// icon provider keeps one image per app, so comparing it is only an
    /// identity check and a new app is the only thing that redraws it.
    var appIcon: NSImage? = nil
    var previousAppIcons: [NSImage] = []

    func icon(for mark: WandMotifMark) -> NSImage? {
        guard let slot = mark.appSlot else { return nil }
        if slot == 0 { return appIcon }
        return previousAppIcons.indices.contains(slot - 1) ? previousAppIcons[slot - 1] : nil
    }

    static let beat: TimeInterval = 2.4

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.appIcon === rhs.appIcon && lhs.previousAppIcons.elementsEqual(rhs.previousAppIcons, by: { $0 === $1 })
            && lhs.motif == rhs.motif && lhs.ink == rhs.ink && lhs.clip == rhs.clip
            && lhs.place == rhs.place && lhs.quiet == rhs.quiet && lhs.beats == rhs.beats
    }

    func resolved(in size: CGSize) -> Place {
        if let place { return place }
        let unit = max(1, size.height / 2)
        return Place(centre: CGPoint(x: size.width / 2, y: size.height / 2), unit: unit, reach: size.width / 2 / unit)
    }

    /// The quiet well's half axes: across a pill's words, or a card's title.
    func wellRadius(in size: CGSize) -> CGSize {
        guard let place else { return CGSize(width: size.width * 0.5, height: size.height * 1.4) }
        return CGSize(width: place.unit * 1.05, height: place.unit * 0.8)
    }

    // MARK: The wand's surfaces

    static func pill(_ motif: WandMotif, ink: WandMotifInk = .white, clip: Clip = .capsule, quiet: CGFloat = 0.45, beats: Int = 8) -> Self {
        WandMotifContent(motif: motif, ink: ink, clip: clip, place: nil, quiet: quiet, beats: beats)
    }

    /// A wheel card. `frame` is the card's bounds in the wheel's own points.
    static func card(_ motif: WandMotif, shape: WandCardShape, frame: CGRect, wheelCenter: CGPoint,
                     textRotation: CGFloat, ink: WandMotifInk, appIcon: NSImage? = nil, previousAppIcons: [NSImage] = []) -> Self {
        let wheel = CGPoint(x: wheelCenter.x - frame.minX, y: wheelCenter.y - frame.minY)
        switch shape {
        case .disc(let disc):
            let place = Place(centre: CGPoint(x: frame.width / 2, y: frame.height / 2), unit: disc.radius)
            // The app row already sits clear of the words. Dimming the middle
            // for them would only wash out the icon.
            return WandMotifContent(motif: motif, ink: ink, clip: .disc(radius: disc.radius), place: place,
                                    quiet: motif == .switcher ? 1 : 0.3, beats: 6, appIcon: motif == .switcher ? appIcon : nil,
                                    previousAppIcons: motif == .switcher ? previousAppIcons : [])
        case .wedge(let card):
            let wedge = card.wedge
            let middle = (wedge.inner + wedge.outer) / 2, half = (wedge.outer - wedge.inner) / 2
            let direction = WandWedge.radial(wedge.centerAngle)
            let chord = max(half * 0.5, middle * CGFloat(sin(min(wedge.halfWidth, .pi / 2))) - wedge.halfGap)
            var place = Place(centre: CGPoint(x: wheel.x + direction.x * middle, y: wheel.y + direction.y * middle),
                              unit: min(96, (chord + half) / 2))
            var quiet: CGFloat = 0.36
            if chord > half * 1.6 {
                // A thin outer band: lie along it like its words do, with the
                // motif at both ends and the words left alone.
                place.unit = half
                place.reach = chord / half
                place.rotation = textRotation
                quiet = 1
            }
            return WandMotifContent(motif: motif, ink: ink, clip: .wedge(wedge, wheelCenter: wheel), place: place, quiet: quiet, beats: 6)
        }
    }
}

/// Draws a motif with Core Animation. The render server moves the layers, so
/// there is no timer, display link or per-frame SwiftUI work, and pointer aim
/// is never waiting on it.
///
/// Lifecycle: SwiftUI makes one of these when a notice appears or a card is
/// hovered, and drops it when that ends. `show` rebuilds only for different
/// content. A new size rebuilds once; a new screen scale only sharpens.
final class WandMotifView: NSView {
    private(set) var content: WandMotifContent?
    private(set) var animates = true
    /// Counts for tests: a repeated update must change neither.
    private(set) var builds = 0
    private(set) var plays = 0
    private(set) var shapes: [CAShapeLayer] = []
    private var marks: [WandMotifMark] = []
    private var unit: CGFloat = 1

    /// Everything lives on a stage flipped to SwiftUI's y-down space, clipped
    /// to the card or pill.
    let stage = CALayer()
    private let outline = CAShapeLayer()
    private let ink = CALayer()
    private let canvas = CALayer()
    private let well = CAGradientLayer()
    private let sheen = CAGradientLayer()
    private var builtSize: CGSize = .zero
    private var needsBuild = false
    private var needsPlay = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.addSublayer(stage)
        outline.fillColor = CGColor(gray: 1, alpha: 1)
        stage.mask = outline
        stage.addSublayer(sheen)
        stage.addSublayer(ink)
        ink.addSublayer(canvas)
        well.type = .radial
        well.locations = [0, 0.5, 1]
        sheen.startPoint = CGPoint(x: 0, y: 0.35); sheen.endPoint = CGPoint(x: 1, y: 0.65)
        // Only ever seen while it crosses.
        sheen.opacity = 0
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func show(_ content: WandMotifContent, animates: Bool) {
        guard content != self.content || animates != self.animates else { return }
        self.content = content
        self.animates = animates
        needsBuild = true
        needsLayout = true
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        if newSize != builtSize { needsBuild = true; needsLayout = true }
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsLayout = true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stop() } else { needsPlay = true; needsLayout = true }
    }

    override func layout() {
        super.layout()
        refresh()
        // An animation added outside a window would start late or never.
        if needsPlay, window != nil { play() }
    }

    /// Builds if anything changed. Separate from `layout` so tests can inspect
    /// the layers without a window.
    func refresh() {
        guard let content, bounds.width > 0, bounds.height > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if needsBuild {
            build(content, size: bounds.size)
            needsBuild = false
            needsPlay = true
        }
        // Includes the HUD's own size setting, so strokes stay sharp at any scale.
        let scale = max(1, convertToBacking(NSSize(width: 1, height: 1)).width)
        var layers: [CALayer] = [stage, outline, ink, canvas, well, sheen]
        layers.append(contentsOf: shapes)
        for each in layers where each.contentsScale != scale { each.contentsScale = scale }
        CATransaction.commit()
    }

    private func build(_ content: WandMotifContent, size: CGSize) {
        stop()
        builds += 1
        builtSize = size
        let area = CGRect(origin: .zero, size: size)
        let place = content.resolved(in: size)
        unit = place.unit
        stage.bounds = area
        stage.position = CGPoint(x: area.midX, y: area.midY)
        stage.transform = CATransform3DMakeScale(1, -1, 1)
        outline.frame = area
        outline.path = content.clip.path(in: size)
        ink.frame = area
        canvas.position = place.centre
        canvas.transform = CATransform3DMakeRotation(place.rotation, 0, 0, 1)

        if content.quiet < 1 {
            let radius = content.wellRadius(in: size)
            well.frame = area
            well.startPoint = CGPoint(x: place.centre.x / size.width, y: place.centre.y / size.height)
            well.endPoint = CGPoint(x: (place.centre.x + radius.width) / size.width, y: (place.centre.y + radius.height) / size.height)
            well.colors = [content.quiet, content.quiet, 1].map { CGColor(gray: 1, alpha: $0) }
            ink.mask = well
        } else {
            ink.mask = nil
        }

        sheen.bounds = CGRect(x: 0, y: 0, width: max(40, size.width * 0.5), height: size.height)
        sheen.position = place.centre
        sheen.colors = [0, 0.34, 0].map { content.ink.cgColor.copy(alpha: $0) ?? content.ink.cgColor }

        shapes.forEach { $0.removeFromSuperlayer() }
        marks = content.motif.marks(reach: place.reach)
        var grow = CGAffineTransform(scaleX: unit, y: unit)
        shapes = marks.map { mark in
            let shape = CAShapeLayer()
            shape.path = mark.path.copy(using: &grow)
            // The path is drawn round its pivot, so scale and turn happen there.
            shape.position = CGPoint(x: mark.pivot.x * unit, y: mark.pivot.y * unit)
            shape.fillColor = mark.width == nil ? content.ink.cgColor : nil
            shape.strokeColor = mark.width == nil ? nil : content.ink.cgColor
            shape.lineWidth = WandMotifStill.lineWidth(mark, unit: unit)
            shape.lineCap = mark.dash.isEmpty ? .round : .butt
            shape.lineJoin = .round
            if !mark.dash.isEmpty { shape.lineDashPattern = mark.dash.map { NSNumber(value: Double($0 * unit)) } }
            shape.opacity = mark.opacity
            if let icon = content.icon(for: mark) { addIcon(icon, to: shape, box: shape.path?.boundingBoxOfPath ?? .zero) }
            canvas.addSublayer(shape)
            return shape
        }
    }

    /// The app's own icon rides on its tile, so it moves with the tile's
    /// existing motion. Decoded once here, at the size it is shown.
    private func addIcon(_ icon: NSImage, to tile: CAShapeLayer, box: CGRect) {
        let side = box.width * WandMotifStill.iconScale
        // Enough pixels for a Retina screen with the HUD enlarged.
        var wanted = CGRect(x: 0, y: 0, width: side * 3, height: side * 3)
        guard side > 0, let image = icon.cgImage(forProposedRect: &wanted, context: nil, hints: nil) else { return }
        let picture = CALayer()
        picture.contents = image
        picture.contentsGravity = .resizeAspect
        picture.minificationFilter = .trilinear
        picture.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        picture.position = CGPoint(x: box.midX, y: box.midY)
        // The stage is turned over to draw with y down. Turn the image back.
        picture.transform = CATransform3DMakeScale(1, -1, 1)
        tile.fillColor = nil
        tile.addSublayer(picture)
    }

    func stop() {
        for shape in shapes { shape.removeAllAnimations() }
        sheen.removeAllAnimations()
        stage.removeAllAnimations()
    }

    // MARK: Motion

    /// Starts the current motif from its entrance. Under Reduce Motion the
    /// finished picture simply stays.
    func play() {
        needsPlay = false
        stop()
        guard animates, let content else { return }
        plays += 1
        let now = stage.convertTime(CACurrentMediaTime(), from: nil)
        run(stage, "opacity", [0, 1], start: now, duration: 0.12, name: "arrive")
        let travel = (stage.bounds.width + sheen.bounds.width) / 2
        run(sheen, "transform.translation.x", [-travel, travel], start: now + 0.05, duration: 0.75, name: "sheen")
        run(sheen, "opacity", [0, 1, 1, 0], start: now + 0.05, duration: 0.75, name: "sheen.fade")
        for (mark, shape) in zip(marks, shapes) {
            enter(shape, mark, start: now + mark.delay * 0.5)
            live(shape, mark, start: now + Self.entrance + 0.1 + mark.delay, beats: content.beats)
        }
    }

    static let entrance: TimeInterval = 0.5

    private func enter(_ shape: CAShapeLayer, _ mark: WandMotifMark, start: CFTimeInterval) {
        run(shape, "opacity", [0, CGFloat(mark.opacity)], start: start, duration: Self.entrance * 0.6, name: "enter.opacity")
        switch mark.entrance {
        case .fade: break
        case .draw: run(shape, "strokeEnd", [0, 1], start: start, duration: Self.entrance, .easeInEaseOut, name: "enter.draw")
        case .slide(let x, let y):
            // A small overshoot settles the piece without a spring's long tail.
            if x != 0 { run(shape, "transform.translation.x", [x * unit, -x * unit * 0.07, 0], start: start, duration: Self.entrance, name: "enter.x") }
            if y != 0 { run(shape, "transform.translation.y", [y * unit, -y * unit * 0.07, 0], start: start, duration: Self.entrance, name: "enter.y") }
        case .grow(let from):
            run(shape, "transform.scale", [from, 1 + (1 - from) * 0.06, 1], start: start, duration: Self.entrance, name: "enter.scale")
        }
    }

    /// Every cycle starts and ends on the finished picture, so stopping after
    /// the last beat never jumps.
    private func live(_ shape: CAShapeLayer, _ mark: WandMotifMark, start: CFTimeInterval, beats: Int) {
        let duration = WandMotifContent.beat * mark.beats
        let cycles = Float(max(1, Int(Double(beats) / mark.beats)))
        let rest = CGFloat(mark.opacity)
        func cycle(_ key: String, _ values: [CGFloat], times: [Double]? = nil, _ curve: CAMediaTimingFunctionName = .easeInEaseOut) {
            run(shape, key, values, start: start, duration: duration, curve, times: times, cycles: cycles, name: "life." + key)
        }
        // Out, unseen while it changes sides, and back in from the other side.
        let passage: [Double] = [0, 0.44, 0.56, 1]
        // Rest, a quick step, rest, a quick step back: a key press, not a drift.
        let steps: [Double] = [0, 0.38, 0.5, 0.88, 1]
        switch mark.life {
        case .still: break
        case .stream(let x, let y):
            if x != 0 { cycle("transform.translation.x", [0, x * unit, -x * unit, 0], times: passage, .linear) }
            if y != 0 { cycle("transform.translation.y", [0, y * unit, -y * unit, 0], times: passage, .linear) }
            cycle("opacity", [rest, 0, 0, rest], times: passage, .linear)
        case .scroll(let x, let y):
            if x != 0 { cycle("transform.translation.x", [0, x * unit], .linear) }
            if y != 0 { cycle("transform.translation.y", [0, y * unit], .linear) }
        case .sway(let x, let y):
            if x != 0 { cycle("transform.translation.x", [0, x * unit, 0]) }
            if y != 0 { cycle("transform.translation.y", [0, y * unit, 0]) }
        case .hop(let x, let y):
            if x != 0 { cycle("transform.translation.x", [0, 0, x * unit, x * unit, 0], times: steps) }
            if y != 0 { cycle("transform.translation.y", [0, 0, y * unit, y * unit, 0], times: steps) }
        case .trade(let size): cycle("transform.scale", [1, 1, size, size, 1], times: steps)
        case .ripple(let size):
            cycle("transform.scale", [1, size, 1 / size, 1], times: passage, .linear)
            cycle("opacity", [rest, 0, 0, rest], times: passage, .linear)
        case .breathe(let size): cycle("transform.scale", [1, size, 1])
        case .stretch(let height): cycle("transform.scale.y", [1, height, 0.75, 1])
        case .turn(let angle): cycle("transform.rotation.z", [0, angle], .linear)
        case .rock(let angle): cycle("transform.rotation.z", [0, angle, -angle * 0.25, 0])
        case .glow(let peak): cycle("opacity", [rest, CGFloat(peak), rest])
        case .march(let periods): cycle("lineDashPhase", [0, -CGFloat(periods) * mark.dash.reduce(0, +) * unit], .linear)
        }
    }

    private func run(_ target: CALayer, _ key: String, _ values: [CGFloat], start: CFTimeInterval, duration: CFTimeInterval,
                     _ curve: CAMediaTimingFunctionName = .easeOut, times: [Double]? = nil, cycles: Float = 1, name: String) {
        let motion = CAKeyframeAnimation(keyPath: key)
        motion.values = values
        motion.keyTimes = times.map { $0.map { NSNumber(value: $0) } }
        motion.timingFunctions = values.dropFirst().map { _ in CAMediaTimingFunction(name: curve) }
        motion.duration = duration
        motion.repeatCount = cycles
        motion.beginTime = start
        // An entrance holds its first pose until its turn; life must not,
        // because it would hide the entrance that comes before it.
        motion.fillMode = cycles == 1 && !name.hasPrefix("life.") ? .backwards : .removed
        target.add(motion, forKey: name)
    }
}

/// The finished picture, drawn by SwiftUI from the same marks. ImageRenderer
/// cannot draw AppKit views, so inspection renders use this. It is also the
/// exact composition a live motif rests on and Reduce Motion shows, except
/// that the quiet middle is approximate.
struct WandMotifStill: View {
    let content: WandMotifContent

    /// macOS app icons carry a clear margin, so draw them a little larger and
    /// the artwork itself fills the tile.
    static let iconScale: CGFloat = 1.22

    static func lineWidth(_ mark: WandMotifMark, unit: CGFloat) -> CGFloat {
        // Never thinner than a point, so small pills keep crisp lines.
        mark.width.map { max(1, $0 * unit) } ?? 0
    }

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let place = content.resolved(in: size)
            context.clip(to: Path(content.clip.path(in: size)))
            context.translateBy(x: place.centre.x, y: place.centre.y)
            context.rotate(by: .radians(Double(place.rotation)))
            for mark in content.motif.marks(reach: place.reach) {
                let shift = CGAffineTransform(translationX: mark.pivot.x * place.unit, y: mark.pivot.y * place.unit)
                    .scaledBy(x: place.unit, y: place.unit)
                let path = Path(mark.path).applying(shift)
                let shading = GraphicsContext.Shading.color(content.ink.color.opacity(Double(mark.opacity)))
                if let icon = content.icon(for: mark) {
                    let box = path.boundingRect, side = box.width * Self.iconScale
                    context.draw(Image(nsImage: icon), in: CGRect(x: box.midX - side / 2, y: box.midY - side / 2, width: side, height: side))
                } else if mark.width == nil {
                    context.fill(path, with: shading)
                } else {
                    context.stroke(path, with: shading, style: StrokeStyle(
                        lineWidth: Self.lineWidth(mark, unit: place.unit), lineCap: mark.dash.isEmpty ? .round : .butt, lineJoin: .round,
                        dash: mark.dash.map { $0 * place.unit }))
                }
            }
        }
        .mask {
            GeometryReader { proxy in
                let place = content.resolved(in: proxy.size), radius = content.wellRadius(in: proxy.size)
                let words = Color.white.opacity(Double(content.quiet))
                Rectangle().fill(EllipticalGradient(stops: [.init(color: words, location: 0), .init(color: words, location: 0.5),
                                                            .init(color: .white, location: 1)], center: .center))
                    .frame(width: radius.width * 2, height: radius.height * 2)
                    .position(place.centre)
                    .background(alignment: .topLeading) {
                        // Everything outside the well keeps its full ink.
                        Path { path in
                            path.addRect(CGRect(origin: .zero, size: proxy.size))
                            path.addRect(CGRect(x: place.centre.x - radius.width, y: place.centre.y - radius.height,
                                                width: radius.width * 2, height: radius.height * 2))
                        }.fill(Color.white, style: FillStyle(eoFill: true))
                    }
            }
        }
    }
}

/// A motif behind the wand's words. Decorative only: no hits, no
/// accessibility element and no size of its own.
struct WandMotifBackdrop: View {
    let content: WandMotifContent
    /// False draws the still picture, for ImageRenderer.
    var live = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if live {
                WandMotifLayer(content: content, animates: !reduceMotion)
            } else {
                WandMotifStill(content: content)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct WandMotifLayer: NSViewRepresentable {
    let content: WandMotifContent
    let animates: Bool

    func makeNSView(context: Context) -> WandMotifView {
        let view = WandMotifView(frame: .zero)
        view.show(content, animates: animates)
        return view
    }

    func updateNSView(_ nsView: WandMotifView, context: Context) {
        nsView.show(content, animates: animates)
    }

    static func dismantleNSView(_ nsView: WandMotifView, coordinator: ()) { nsView.stop() }
}
