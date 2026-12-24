import AppKit
import CoreGraphics
import QuartzCore
import SwiftUI

/// The native glass configuration every Agentic Mouse HUD surface uses. The
/// grid's outer panel and the wand wheel's card-shaped backing share it, so the
/// untinted Liquid Glass configuration lives in one place.
enum ModeHUDNativeGlass {
    /// ImageRenderer cannot draw AppKit glass. Offscreen visual checks use
    /// this neutral fill wherever a live HUD shows native glass.
    static let offscreenStandIn = Color(white: 0.11)

    static func makeEffectView(cornerRadius: CGFloat) -> NSView {
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            update(glass, cornerRadius: cornerRadius)
            glass.contentView = NSView()
            return glass
        }

        let fallback = NSVisualEffectView()
        fallback.material = .hudWindow
        fallback.blendingMode = .behindWindow
        fallback.state = .active
        fallback.wantsLayer = true
        fallback.layer?.cornerRadius = cornerRadius
        return fallback
    }

    static func update(_ view: NSView, cornerRadius: CGFloat) {
        if #available(macOS 26.0, *), let glass = view as? NSGlassEffectView {
            glass.style = .clear
            glass.tintColor = nil
            glass.cornerRadius = cornerRadius
        } else {
            view.layer?.cornerRadius = cornerRadius
        }
    }
}

// MARK: - Silhouette

/// Every card the wheel draws, as one shape: the centre disc and each ring
/// wedge, in the wheel frame's own coordinates. Gutters, the gap between the
/// disc and the ring, and everything outside the ring are not part of it.
/// Cards never overlap, so their outlines simply combine.
struct WandWheelSilhouette: Shape {
    let geometry: WandWheelGeometry
    let includesCenter: Bool
    let ringIndices: [Int]
    var outerIndices: [Int] = []
    /// The native mask follows the same spring as the cards, including both
    /// the returning card and the newly selected card during a quick reversal.
    var lifted: WandWheelGeometry.Slot? = nil
    var liftValues: [Double]? = nil
    /// How far each outer card is fanned out; nil draws them all open.
    var openness: [Double]? = nil

    var targetLiftValues: [Double] {
        var values = [Double](repeating: 0, count: 1 + geometry.layout.ring.count + geometry.layout.outer.count)
        if let lifted { values[liftIndex(lifted)] = 1 }
        return values
    }

    private func liftIndex(_ slot: WandWheelGeometry.Slot) -> Int {
        switch slot {
        case .center: return 0
        case .ring(let index): return 1 + index
        case .outer(let index): return 1 + geometry.layout.ring.count + index
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func add(_ card: Path, slot: WandWheelGeometry.Slot) {
            let index = liftIndex(slot)
            let amount = liftValues.flatMap { index < $0.count ? $0[index] : nil } ?? (slot == lifted ? 1 : 0)
            guard amount != 0 else { return path.addPath(card) }
            var pose = WandCardLift.pose(for: slot, lifted: true, in: geometry)
            pose.scale = 1 + (pose.scale - 1) * amount
            pose.offset.width *= amount
            pose.offset.height *= amount
            path.addPath(card.applying(WandCardLift.transform(pose, size: geometry.size)))
        }
        if includesCenter {
            add(WandCenterDiscShape(radius: WandWheelMetrics.centerRadius).path(in: rect), slot: .center)
        }
        for index in ringIndices {
            add(WandWedgeShape(wedge: geometry.wedge(at: index)).path(in: rect), slot: .ring(index))
        }
        for index in outerIndices {
            let open = openness.flatMap { index < $0.count ? $0[index] : nil } ?? 1
            let wedge = open == 1 ? geometry.outerWedge(at: index) : geometry.fanOut(at: index).wedge(at: open)
            add(WandWedgeShape(wedge: wedge).path(in: rect), slot: .outer(index))
        }
        return path
    }
}

/// Rasterizes the silhouette as a mask: opaque inside a card, transparent
/// everywhere else. `path` uses SwiftUI's y-down coordinates within `canvas`;
/// the returned image's first row is the top of the wheel.
enum WandWheelMask {
    /// SwiftUI paths are y-down; the hosted AppKit layer is y-up. Transform
    /// the same card contours directly instead of allocating and painting a
    /// full Retina bitmap at every frame of the existing card-lift spring.
    static func vectorPath(of path: CGPath, canvas: CGSize, size: CGSize) -> CGPath? {
        guard canvas.width > 0, canvas.height > 0, size.width > 0, size.height > 0 else { return nil }
        var transform = CGAffineTransform(a: size.width / canvas.width, b: 0,
                                         c: 0, d: -size.height / canvas.height,
                                         tx: 0, ty: size.height)
        return path.copy(using: &transform)
    }

    static func image(of path: CGPath, canvas: CGSize, size: CGSize, scale: CGFloat) -> CGImage? {
        let width = Int((size.width * scale).rounded(.up))
        let height = Int((size.height * scale).rounded(.up))
        guard width > 0, height > 0, canvas.width > 0, canvas.height > 0,
              let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }
        // Bitmap contexts are y-up. Flip once so the y-down path lands with
        // the wheel's top in the image's first row.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: CGFloat(width) / canvas.width, y: -CGFloat(height) / canvas.height)
        context.addPath(path)
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fillPath()
        return context.makeImage()
    }
}

// MARK: - Liquid Glass cards

/// Ethan: "make sure that all the HUD items are slightly translucent and use
/// the native liquid glass effect that melds liquidy with the background and
/// then the edges ... just like warp the text".
///
/// Two things hid the glass before. Every card was painted fully opaque over
/// it, and one square sheet was cut into cards, so macOS bent the light at the
/// square's edge and never at a card's. Now each card is its own piece of
/// glass, and its colour thins out towards the edge where the bending happens.
/// The middle keeps enough colour for the words to stay readable.
/// — Claude Opus 5.6
enum WandCardGlass {
    /// The clearer edge, in wheel points. Words and icons stay inside it.
    static let rimWidth: CGFloat = 9
    /// A few plain fills soften that edge. A blur here would cost a filter on
    /// every card for the whole time the HUD is open.
    static let steps = 3
    /// How far an app's picture stops short of the card's edge.
    static let pictureInset: CGFloat = 6
    /// Colour covering the edge, then the middle.
    static let action = (rim: 0.30, middle: 0.70)
    /// Mode tiles and review cards carry coloured or dark ink that was chosen
    /// for a solid fill, so they stay closer to solid.
    static let strong = (rim: 0.45, middle: 0.84)

    /// Older macOS, offscreen renders, Reduce Transparency and Increase
    /// Contrast all keep the solid cards.
    static func isOn(native: Bool, reduceTransparency: Bool, increasedContrast: Bool) -> Bool {
        guard native, !reduceTransparency, !increasedContrast else { return false }
        if #available(macOS 26.0, *) { return true }
        return false
    }

    /// The opacity of each stacked step that takes `rim` up to `middle`.
    static func stepOpacity(rim: Double, middle: Double) -> Double {
        1 - pow((1 - middle) / (1 - rim), 1 / Double(steps))
    }
}

/// A card's colour over its glass: clear at the edge, fuller in the middle.
struct WandGlassFill: View {
    let shape: WandCardShape
    let color: Color
    let isStrong: Bool

    var body: some View {
        let cover = isStrong ? WandCardGlass.strong : WandCardGlass.action
        let step = WandCardGlass.stepOpacity(rim: cover.rim, middle: cover.middle)
        ZStack {
            shape.fill(color.opacity(cover.rim))
            ForEach(1...WandCardGlass.steps, id: \.self) { index in
                shape.inset(by: WandCardGlass.rimWidth * CGFloat(index) / CGFloat(WandCardGlass.steps))
                    .fill(color.opacity(step))
            }
        }
    }
}

/// One card's place in the glass layer. No wedge means the centre disc.
struct WandGlassCard: Identifiable, Equatable {
    let id: Int
    let wedge: WandWedge?
    /// The card's own bounds in the wheel frame.
    let frame: CGRect
    let pose: WandCardLift.Pose
    /// Only an outer action, which spends most of its time as a piece of its
    /// parent's slim strip.
    var fan: WandFanOut? = nil
    var isOpen = true
}

/// A card's outline moved into its own small frame, so each piece of glass
/// covers its card and not the whole wheel.
struct WandGlassCardShape: Shape {
    let wedge: WandWedge?
    let frame: CGRect
    let wheelSize: CGFloat

    func path(in rect: CGRect) -> Path {
        let wheel = CGRect(x: 0, y: 0, width: wheelSize, height: wheelSize)
        let card = wedge.map { WandWedgeShape(wedge: $0).path(in: wheel) }
            ?? WandCenterDiscShape(radius: WandWheelMetrics.centerRadius).path(in: wheel)
        return card.offsetBy(dx: rect.minX - frame.minX, dy: rect.minY - frame.minY)
    }
}

/// One native glass piece per card, all in one container so macOS samples the
/// desktop once for the set. No spacing: neighbours keep their gaps at rest,
/// and a raised card may only meld with one it actually touches.
///
/// A lift moves and scales the finished glass with the card's own pose and
/// spring. It never rebuilds an outline, and comparing the cards means small
/// aiming movements within a card do no work here at all.
@available(macOS 26.0, *)
struct WandLiquidGlassCards: View, Equatable {
    let cards: [WandGlassCard]
    let size: CGFloat
    let reduceMotion: Bool

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.cards == rhs.cards && lhs.size == rhs.size && lhs.reduceMotion == rhs.reduceMotion
    }

    var body: some View {
        GlassEffectContainer(spacing: 0) {
            ZStack {
                ForEach(cards) { card in
                    WandGlassPiece(card: card, wheelSize: size)
                        .animation(WandFanOut.animation(opening: card.isOpen, reduceMotion: reduceMotion), value: card.isOpen)
                        .wandCardLift(card.pose, reduceMotion: reduceMotion)
                }
            }
            .frame(width: size, height: size)
            // A third band at 3 o'clock reaches past the square wheel. Give
            // the glass that room without moving the wheel.
            .padding(.horizontal, WandWheelMetrics.sideRoom)
        }
        .padding(.horizontal, -WandWheelMetrics.sideRoom)
        // Most words are white, so keep the glass dark over a white page too.
        .environment(\.colorScheme, .dark)
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// One card's glass. A fanning action changes its real outline every frame, so
/// the glass edge travels with the card instead of being cut out behind it. Its
/// frame already covers the whole journey and never changes size.
@available(macOS 26.0, *)
private struct WandGlassPiece: View, Animatable {
    let card: WandGlassCard
    let wheelSize: CGFloat
    var animatableData: Double

    init(card: WandGlassCard, wheelSize: CGFloat) {
        self.card = card
        self.wheelSize = wheelSize
        animatableData = card.isOpen ? 1 : 0
    }

    var body: some View {
        let wedge = card.fan.map { $0.wedge(at: animatableData) } ?? card.wedge
        // Regular, like the Dock: its frosting keeps words readable over a
        // busy page, and its edge still bends what's behind.
        Color.clear
            .frame(width: card.frame.width, height: card.frame.height)
            .glassEffect(.regular, in: WandGlassCardShape(wedge: wedge, frame: card.frame, wheelSize: wheelSize))
            // A new page's glass appears with its card, never after it.
            .glassEffectTransition(.identity)
            .position(x: card.frame.midX, y: card.frame.midY)
    }
}

// MARK: - Backing

/// Ethan: each wedge's background "should still be as if it were on top of
/// the normal background that we just removed ... just for that wedge, it's
/// like masked". One shared glass surface, the same one the grid panel uses,
/// sits under the whole wheel and shows only through the cards. Card fills,
/// artwork and borders draw above it exactly as they did over the old panel.
/// A scalar for every card lets SwiftUI retain the displayed pose when input
/// changes mid-spring. Interpolating only the selected index would jump on reversal.
struct WandGlassLiftValues: VectorArithmetic {
    var values: [Double]
    static let zero = Self(values: [])
    static func + (lhs: Self, rhs: Self) -> Self { combine(lhs, rhs, sign: 1) }
    static func - (lhs: Self, rhs: Self) -> Self { combine(lhs, rhs, sign: -1) }
    private static func combine(_ lhs: Self, _ rhs: Self, sign: Double) -> Self {
        let count = max(lhs.values.count, rhs.values.count)
        let values: [Double] = (0..<count).map { index in
            let left = index < lhs.values.count ? lhs.values[index] : 0.0
            let right = index < rhs.values.count ? rhs.values[index] : 0.0
            return left + sign * right
        }
        return Self(values: values)
    }
    mutating func scale(by rhs: Double) { values = values.map { $0 * rhs } }
    var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }
}

struct WandWheelBacking: View, Animatable {
    let silhouette: WandWheelSilhouette
    let size: CGFloat
    let usesNativeGlass: Bool
    var animatableData: WandGlassLiftValues

    init(silhouette: WandWheelSilhouette, size: CGFloat, usesNativeGlass: Bool) {
        self.silhouette = silhouette
        self.size = size
        self.usesNativeGlass = usesNativeGlass
        self.animatableData = WandGlassLiftValues(values: silhouette.targetLiftValues)
    }

    private var animatedSilhouette: WandWheelSilhouette {
        var result = silhouette
        result.liftValues = animatableData.values
        return result
    }

    var body: some View {
        Group {
            if usesNativeGlass {
                // AppKit cuts this view at its frame, so it also covers the
                // side room a third band at 3 o'clock reaches into.
                let room = WandWheelMetrics.sideRoom
                let canvas = CGSize(width: size + room * 2, height: size)
                WandWheelGlassBacking(
                    silhouette: animatedSilhouette.path(in: CGRect(x: 0, y: 0, width: size, height: size))
                        .applying(CGAffineTransform(translationX: room, y: 0)).cgPath,
                    canvas: canvas
                )
                .frame(width: canvas.width, height: canvas.height)
                .padding(.horizontal, -room)
            } else {
                animatedSilhouette.fill(ModeHUDNativeGlass.offscreenStandIn)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// The backing for older macOS, Increase Contrast and still renders, with its
/// outer cards fanning. Opening and lifting are two springs with two lengths,
/// so each animates in its own layer of view and neither restarts the other.
struct WandFanBacking: View, Animatable {
    let silhouette: WandWheelSilhouette
    let size: CGFloat
    let usesNativeGlass: Bool
    let reduceMotion: Bool
    var animatableData: WandGlassLiftValues

    /// `openness` has one value per outer card.
    init(silhouette: WandWheelSilhouette, openness: [Double], size: CGFloat, usesNativeGlass: Bool, reduceMotion: Bool) {
        self.silhouette = silhouette
        self.size = size
        self.usesNativeGlass = usesNativeGlass
        self.reduceMotion = reduceMotion
        animatableData = WandGlassLiftValues(values: openness)
    }

    var body: some View {
        WandWheelBacking(silhouette: fanned, size: size, usesNativeGlass: usesNativeGlass)
            .animation(WandCardLift.animation(reduceMotion: reduceMotion), value: silhouette.lifted)
    }

    private var fanned: WandWheelSilhouette {
        var result = silhouette
        result.openness = animatableData.values
        return result
    }
}

private struct WandWheelGlassBacking: NSViewRepresentable {
    let silhouette: CGPath
    let canvas: CGSize

    func makeNSView(context: Context) -> WandMaskedGlassView {
        let view = WandMaskedGlassView(frame: NSRect(origin: .zero, size: canvas))
        view.setSilhouette(silhouette, canvas: canvas)
        return view
    }

    func updateNSView(_ nsView: WandMaskedGlassView, context: Context) {
        nsView.setSilhouette(silhouette, canvas: canvas)
    }
}

/// Native glass clipped to the wheel's cards. SwiftUI clipping is not relied
/// on for a hosted AppKit view: macOS 26 glass is masked by its container's
/// layer using a vector mask, and the older visual-effect fallback uses its
/// documented `maskImage`. Both follow the same card contours and orientation.
/// Without a usable mask the glass stays hidden, so
/// the wheel can never fall back to a square or circular plate.
final class WandMaskedGlassView: NSView {
    private let effect = ModeHUDNativeGlass.makeEffectView(cornerRadius: 0)
    private let maskLayer = CAShapeLayer()
    private var silhouette: CGPath?
    private var canvas: CGSize = .zero

    /// The mask is rebuilt only when the cards, size or backing scale change,
    /// never while the outline moves.
    private struct MaskKey: Equatable {
        let path: CGPath
        let canvas: CGSize
        let size: CGSize
        let scale: CGFloat

        static func == (lhs: MaskKey, rhs: MaskKey) -> Bool {
            CFEqual(lhs.path, rhs.path) && lhs.canvas == rhs.canvas && lhs.size == rhs.size && lhs.scale == rhs.scale
        }
    }
    private var appliedMask: MaskKey?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        effect.isHidden = true
        effect.frame = bounds
        effect.autoresizingMask = [.width, .height]
        addSubview(effect)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    func setSilhouette(_ path: CGPath, canvas: CGSize) {
        if let silhouette, CFEqual(silhouette, path), canvas == self.canvas { return }
        silhouette = path
        self.canvas = canvas
        needsLayout = true
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsLayout = true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        needsLayout = true
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        effect.frame = bounds
        applyMask()
    }

    private func applyMask() {
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        guard let silhouette, bounds.width > 0, bounds.height > 0 else {
            effect.isHidden = true
            return
        }
        let key = MaskKey(path: silhouette, canvas: canvas, size: bounds.size, scale: scale)
        guard key != appliedMask else { return }
        if #available(macOS 26.0, *) {
            guard let path = WandWheelMask.vectorPath(of: silhouette, canvas: canvas, size: bounds.size) else {
                effect.isHidden = true; appliedMask = nil; return
            }
            // SwiftUI already supplies each animated lift pose. An implicit
            // Core Animation transition here would chase those poses again.
            // Only presentation work changes; navigation and its timing do not.
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            maskLayer.path = path
            maskLayer.fillColor = NSColor.white.cgColor
            maskLayer.frame = layer?.bounds ?? bounds
            layer?.mask = maskLayer
            CATransaction.commit()
        } else if let fallback = effect as? NSVisualEffectView {
            guard let image = WandWheelMask.image(of: silhouette, canvas: canvas, size: bounds.size, scale: scale) else {
                effect.isHidden = true; appliedMask = nil; return
            }
            fallback.maskImage = NSImage(cgImage: image, size: bounds.size)
        }
        effect.isHidden = false
        appliedMask = key
    }
}
