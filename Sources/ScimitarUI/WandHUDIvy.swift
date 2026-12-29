import AppKit
import ImageIO
import ScimitarKit
import SwiftUI

/// The Receiver owns the switch and the shared ladybird and fallback leaf atlas. An older or absent
/// Receiver leaves the wheel exactly as it was. Retry a missing atlas when
/// the HUD next opens, never on a pointer sample.
struct WandIvyArt: Sendable {
    let mature: CGImage
    let young: CGImage
    let ladybird: CGImage

    let leaves: [IvyLeaf]

    init?(_ atlas: CGImage, scanURL: URL? = Bundle.main.url(forResource: "Hedera", withExtension: "jpg")) {
        let side = atlas.height
        guard side > 0, atlas.width == side * 3 else { return nil }
        func tile(_ index: Int) -> CGImage? {
            atlas.cropping(to: CGRect(x: index * side, y: 0, width: side, height: side))
        }
        guard let mature = tile(0), let young = tile(1), let ladybird = tile(2) else { return nil }
        self.mature = mature
        self.young = young
        self.ladybird = ladybird
        leaves = scanURL.map(IvyLeaf.fromScan) ?? []
    }

    // One atlas owns its renderings. NSCache serializes access to immutable
    // keys and images, even if two displays request the same wheel at once.
    private final class Canopies: NSCache<NSNumber, WandIvyGrowth>, @unchecked Sendable {
        // Two openings can race the same cold render. Only worker tasks wait.
        let renderLock = NSLock()
    }
    private let canopies: Canopies = {
        let result = Canopies()
        result.countLimit = 3
        // Three wheels, each with its few small loose leaves.
        result.totalCostLimit = 38 * 1024 * 1024
        return result
    }()

    /// The part of the wheel that never moves. Its loose leaves are not in it.
    func canopy(count: Int) -> CGImage? { growth(count: count)?.still }

    func growth(count: Int) -> WandIvyGrowth? {
        let key = NSNumber(value: count)
        if let old = canopies.object(forKey: key) { return old }
        canopies.renderLock.lock()
        defer { canopies.renderLock.unlock() }
        if let old = canopies.object(forKey: key) { return old }
        guard let grown = WandIvyCanopy.render(art: self, count: count,
            size: WandWheelMetrics.wheelSize,
            inner: (WandWheelMetrics.centerRadius + WandWheelMetrics.innerRadius) / 2,
            rim: WandWheelMetrics.outerRadius + WandWheelMetrics.gap / 2) else { return nil }
        canopies.setObject(grown, forKey: key, cost: grown.cost)
        return grown
    }

    @MainActor private static var cached: WandIvyArt?
    @MainActor static func installed() -> WandIvyArt? {
        if let cached { return cached }
        let id = "com.ethansk.wand-receiver"
        guard let url = NSRunningApplication.runningApplications(withBundleIdentifier: id).first?.bundleURL
                ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: id),
              let bundle = Bundle(url: url), bundle.bundleIdentifier == id,
              let art = bundle.url(forResource: "Ivy", withExtension: "png", subdirectory: "SpellArt"),
              let source = CGImageSourceCreateWithURL(art as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        cached = Self(image)
        return cached
    }
}

/// One wheel's ivy, rendered once and shared by every opening and display.
/// Nothing here changes after it is made. Core Animation copies each breeze as
/// it is added to a layer, so the originals are only ever read.
final class WandIvyGrowth: @unchecked Sendable {
    /// A leaf that can move. Its picture is already turned and shaded for its
    /// place, so at rest it lands on the very pixels it was lifted from.
    struct Leaf {
        let image: CGImage
        let frame: CGRect
        /// Where its petiole joins the vine, in the wheel. It never moves.
        let root: CGPoint
        let breeze: CAKeyframeAnimation
    }
    let still: CGImage
    let loose: [Leaf]

    init(still: CGImage, loose: [Leaf]) {
        self.still = still
        self.loose = loose
    }

    var cost: Int {
        loose.reduce(still.bytesPerRow * still.height) { $0 + $1.image.bytesPerRow * $1.image.height }
    }
}

/// Each Home card gets its colour from a scene lit for that action. A single
/// decoded sheet supplies stable CGImages throughout a drag or a fan opening.
/// The control, not its current place around the wheel, owns the landscape.
struct WandHomeScenes: Sendable {
    static let installed = Bundle.main.url(forResource: "Realivy", withExtension: "png")
        .flatMap { WandHomeScenes(url: $0) }
    private let tiles: [PhysicalCell: (full: CGImage, close: CGImage)]

    init?(url: URL) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let atlas = CGImageSourceCreateImageAtIndex(source, 0,
                    [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
              atlas.width == atlas.height, atlas.width >= 1024 else { return nil }
        // Ethan wants less detail behind each title. Frame one quieter part
        // of each scene, keeping its own colours and its identifying shape.
        // The left edge, top edge and square side are fractions of that tile.
        let cells: [(cell: PhysicalCell, left: CGFloat, top: CGFloat, side: CGFloat)] = [
            (.clipboardWheelControl, 0.28, 0.01, 0.54), // paired towers
            (PhysicalCell(rawValue: 7)!, 0.25, 0.03, 0.61), // arch over the path
            (.wandSpace, 0.21, 0.33, 0.57), // crescent sandbank
            (.youtubeScrubWheelControl, 0.36, 0.18, 0.60), // reflected sunset
            (.modeExit, 0.29, 0.18, 0.58), // light between the cliffs
            (.keysModeEntry, 0.19, 0.22, 0.62), // stepping stones
            (.modePickerEntry, 0.19, 0.37, 0.62), // water and lilac reflections
            (.frontmostAppModeSelector, 0.23, 0.09, 0.62), // sunlit summit
            (.wandLevels, 0.09, 0.18, 0.56), // dune ridges
            (.wandHandwriting, 0.07, 0.30, 0.63), // silver river bend
            (.wandPlayPause, 0.13, 0.21, 0.74), // twin falls
            (.wandCodexNewChat, 0.16, 0.20, 0.64), // island and turquoise shallows
            (.switchApp, 0.23, 0.22, 0.60) // quiet inlet
        ]
        var images: [PhysicalCell: (full: CGImage, close: CGImage)] = [:]
        for (index, framing) in cells.enumerated() {
            let x = index % 4, y = index / 4
            let bounds = CGRect(x: x * atlas.width / 4 + 2, y: y * atlas.height / 4 + 2,
                                width: atlas.width / 4 - 4, height: atlas.height / 4 - 4)
            guard let tile = atlas.cropping(to: bounds) else { return nil }
            // Crop both views of the decoded atlas once, never during aim.
            let side = (bounds.width * framing.side).rounded()
            let rect = CGRect(x: (bounds.width * framing.left).rounded(), y: (bounds.height * framing.top).rounded(),
                              width: side, height: side)
            guard let close = tile.cropping(to: rect) else { return nil }
            images[framing.cell] = (tile, close)
        }
        tiles = images
    }

    func scene(for cell: PhysicalCell, in layout: WandRadialLayout, calm: Bool = false) -> CGImage? {
        guard layout.center == .switchApp, layout.ring.contains(.clipboardWheelControl),
              cell == layout.center || layout.ring.contains(cell) else { return nil }
        return calm ? tiles[cell]?.close : tiles[cell]?.full
    }
}

/// Realivy uses the real lobes, colour and veins from three scanned leaves.
/// Andrikkos, CC0 1.0, https://commons.wikimedia.org/wiki/File:Hedera_scanned_leaves1.jpg
/// Coordinates are in the original scan, starting at each petiole. The
/// transparent tiles face upwards and rotate about that point on the vine.
struct IvyLeaf: Sendable {
    let image: CGImage
    let length: CGFloat
    /// Its edge, from the petiole with the tip straight up, in the scan's units.
    let lobes: [CGPoint]

    static func fromScan(_ url: URL) -> [IvyLeaf] {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == 654, image.height == 656 else { return [] }
        func cut(_ outline: [CGFloat]) -> IvyLeaf? {
            let root = CGPoint(x: outline[0], y: outline[1])
            let dx = outline[2] - root.x, dy = outline[3] - root.y
            let length = hypot(dx, dy)
            var edge = [root]
            for i in stride(from: 4, to: outline.count, by: 2) {
                edge.append(CGPoint(x: outline[i], y: outline[i+1]))
            }
            let path = CGMutablePath()
            path.addLines(between: edge)
            path.closeSubpath()
            let upright = CGAffineTransform(rotationAngle: atan2(dx, -dy))
                .scaledBy(x: 1, y: -1).translatedBy(x: -root.x, y: -root.y)
            let lobes = edge.map { $0.applying(upright) }
            guard let c = CGContext(data: nil, width: 480, height: 384, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            c.translateBy(x: 240, y: 132)
            c.rotate(by: atan2(dx, -dy))
            c.scaleBy(x: 1, y: -1)
            c.translateBy(x: -root.x, y: -root.y)
            c.addPath(path)
            c.clip()
            c.translateBy(x: 0, y: CGFloat(image.height))
            c.scaleBy(x: 1, y: -1)
            c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return c.makeImage().map { IvyLeaf(image: $0, length: length, lobes: lobes) }
        }
        return [
            cut([388,223,414,9, 365,256,334,275,310,276,288,266,277,245,264,225,245,193,
                 237,153,229,121,261,118,284,109,312,107,337,75,355,60,390,38,414,9,
                 432,44,451,71,480,98,490,117,496,154,520,158,551,174,568,190,550,210,
                 530,242,504,291,491,307,463,316,441,313,413,297,397,276,391,253]),
            cut([179,458,86,248, 194,486,192,504,181,529,151,560,138,561,126,547,123,509,
                 114,504,79,510,58,505,28,486,11,463,42,435,61,424,103,418,106,412,91,390,
                 82,356,83,270,86,248,117,270,143,298,170,340,185,372,195,377,252,352,
                 280,345,298,347,292,397,281,423,258,447,278,463,288,482,285,494,256,499,
                 225,494,203,481]),
            cut([568,446,449,645, 523,430,491,425,469,426,444,441,428,466,422,499,427,546,
                 437,597,449,636,449,645,480,632,543,611,597,582,626,554,640,524,639,496,
                 626,475,610,464,585,455])
        ].compactMap { $0 }
    }
}

/// Bake the stationary leaves and vines. Loose leaves and visiting animals
/// animate independently, so moving the pointer never repaints the canopy.
private enum WandIvyCanopy {
    /// One leaf where it grows, turned about its petiole.
    private struct Leaf {
        let image: CGImage, box: CGRect, place: CGAffineTransform
        let root: CGPoint, turn: CGFloat, length: CGFloat
        /// Its edge in the wheel, and all that its picture can touch.
        let edge: [CGPoint], outline: CGPath, reach: CGRect

        init(_ image: CGImage, box: CGRect, lobes: [CGPoint], place: CGAffineTransform,
             root: CGPoint, turn: CGFloat, length: CGFloat, whole: Bool) {
            self.image = image; self.box = box; self.place = place
            self.root = root; self.turn = turn; self.length = length
            edge = lobes.map { $0.applying(place) }
            let path = CGMutablePath()
            path.addLines(between: edge)
            path.closeSubpath()
            outline = path
            // Room for the shadow too, on whole points so a lifted leaf keeps its exact pixels.
            reach = (whole ? box.applying(place) : path.boundingBox).insetBy(dx: -3, dy: -3).integral
        }

        func draw(in canvas: CGContext) {
            canvas.saveGState()
            canvas.concatenate(place)
            canvas.setShadow(offset: CGSize(width: 0, height: -1), blur: 2,
                             color: CGColor(gray: 0, alpha: 0.5))
            canvas.draw(image, in: box)
            canvas.restoreGState()
        }
    }
    private enum Part { case stalk([CGPoint], vine: Bool), leaf(Leaf) }

    /// Ethan wants wind across the actual HUD. Let neighbouring leaves catch
    /// the same gust. Keep two depths along each divider, including leaves
    /// near the hub. Use small independent tiles rather than redrawing the wheel.
    /// Nothing baked may lie over one, or lifting it out would change the still wheel.
    private static func loosen(_ parts: [Part], center: CGFloat, rim: CGFloat) -> [Int] {
        var taken = Set<Int>(), free = [Int](), above = [Part]()
        for i in parts.indices.reversed() {
            if case let .leaf(leaf) = parts[i], leaf.length >= 12 {
                let x = leaf.root.x - center, y = leaf.root.y - center
                let radius = hypot(x, y)
                let outer = radius > rim - 10, places = outer ? 36 : 12
                let band = outer ? 0 : radius > rim * 0.70 ? 36 : 48
                let around = (atan2(x, y) + .pi) / (2 * .pi)
                let slot = min(places - 1, Int(around * CGFloat(places))) + band
                if !taken.contains(slot), !above.contains(where: { covers($0, leaf) }) {
                    taken.insert(slot)
                    free.append(i)
                    continue
                }
            }
            above.append(parts[i])
        }
        return free.reversed()
    }
    private static func covers(_ part: Part, _ leaf: Leaf) -> Bool {
        func over(_ points: [CGPoint]) -> Bool {
            points.contains { leaf.reach.contains($0) && leaf.outline.contains($0) }
        }
        switch part {
        case let .stalk(points, _): return over(points)
        case let .leaf(other):
            return other.reach.intersects(leaf.reach) &&
                (over(other.edge) || leaf.edge.contains { other.outline.contains($0) })
        }
    }
    /// The same drawing on its own small sheet.
    private static func lift(_ leaf: Leaf, center: CGFloat, rim: CGFloat, seed: Int) -> WandIvyGrowth.Leaf? {
        guard let sheet = CGContext(data: nil, width: Int(leaf.reach.width * 2), height: Int(leaf.reach.height * 2),
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        sheet.scaleBy(x: 2, y: 2)
        sheet.translateBy(x: -leaf.reach.minX, y: -leaf.reach.minY)
        sheet.interpolationQuality = .high
        leaf.draw(in: sheet)
        guard let image = sheet.makeImage() else { return nil }
        let breeze = WandIvyBreeze.sway(from: CGPoint(x: leaf.root.x - center, y: leaf.root.y - center),
                                        rim: rim, turn: leaf.turn, length: leaf.length, seed: seed)
        return WandIvyGrowth.Leaf(image: image, frame: leaf.reach, root: leaf.root, breeze: breeze)
    }

    static func render(art: WandIvyArt, count: Int, size: CGFloat, inner: CGFloat, rim: CGFloat) -> WandIvyGrowth? {
        let width = Int(size * 2)
        guard count > 0, let canvas = CGContext(data: nil, width: width, height: width,
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        canvas.scaleBy(x: 2, y: 2)
        canvas.interpolationQuality = .high
        canvas.setLineCap(.round)
        let center = size / 2
        func position(_ a: CGFloat, _ r: CGFloat) -> CGPoint {
            CGPoint(x: center + r * sin(a), y: center + r * cos(a))
        }
        func stalk(_ points: [CGPoint], _ vine: Bool) {
            let shade = vine ? CGColor(red: 0.05, green: 0.19, blue: 0.07, alpha: 1)
                             : CGColor(red: 0.12, green: 0.09, blue: 0.04, alpha: 1)
            let light = vine ? CGColor(red: 0.52, green: 0.73, blue: 0.22, alpha: 1)
                             : CGColor(red: 0.45, green: 0.46, blue: 0.19, alpha: 1)
            canvas.addLines(between: points)
            canvas.setStrokeColor(shade)
            canvas.setLineWidth(vine ? 2.0 : 3.4)
            canvas.strokePath()
            canvas.addLines(between: points)
            canvas.setStrokeColor(light)
            canvas.setLineWidth(vine ? 0.8 : 1.25)
            canvas.strokePath()
        }
        // A deterministic canopy for this wheel. Gaps, paired shoots and
        // changes in handedness break up the spokes without moving the cards.
        var state = UInt64(count) &* 7919
        func sample() -> CGFloat {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(state >> 40) / 16777216
        }
        // Plan the whole wheel in drawing order before inking any of it.
        var parts = [Part]()
        func leaf(_ a: CGFloat, _ r: CGFloat, _ length: CGFloat, _ turn: CGFloat) {
            let p = position(a, r)
            let stand = CGAffineTransform(translationX: p.x, y: p.y).rotated(by: turn - a)
            if !art.leaves.isEmpty {
                let cut = art.leaves[Int(sample() * CGFloat(art.leaves.count))]
                let scale = length / cut.length
                let hand: CGFloat = sample() < 0.5 ? -1 : 1
                let wide = hand * scale * (0.68 + 0.32 * sample())
                parts.append(.leaf(Leaf(cut.image, box: CGRect(x: -240, y: -132, width: 480, height: 384),
                    lobes: cut.lobes, place: stand.scaledBy(x: wide, y: scale),
                    root: p, turn: turn - a, length: length, whole: false)))
            } else {
                // The painted leaves have no known edge. Allow for a round one.
                let lobes = (0..<16).map { k -> CGPoint in
                    let around = CGFloat(k) * .pi / 8
                    return CGPoint(x: length * 0.7 * sin(around), y: length * (0.4 + 0.7 * cos(around)))
                }
                parts.append(.leaf(Leaf(sample() < 0.5 ? art.young : art.mature,
                    box: CGRect(x: -length * 0.7, y: -length * 0.3, width: length * 1.4, height: length * 1.4),
                    lobes: lobes, place: stand, root: p, turn: turn - a, length: length, whole: true)))
            }
        }
        let arc = CGFloat.pi * 2 / CGFloat(count)
        func curl(_ a: CGFloat) -> CGFloat { 2.2 * sin(7*a) + 1.5 * sin(13*a+1) + 0.9 * cos(23*a) }
        for radius in [inner, rim] {
            for phase in [-1.0, 1.0] as [CGFloat] {
                let points = (0...360).map { step -> CGPoint in
                    let angle = CGFloat(step) * .pi / 180
                    return position(angle, radius + phase * curl(angle))
                }
                parts.append(.stalk(points, vine: phase > 0))
            }
        }
        for k in 0..<count {
            let a = (CGFloat(k) + 0.5) * arc
            let offset = sample() * 6, turns = 5 + 6 * sample()
            func sway(_ t: CGFloat) -> CGFloat { sin(t * turns + offset) * 3 + sin(t * 17) * 1.1 }
            for phase in [-1.0, 1.0] as [CGFloat] {
                let points = (0...48).map { j -> CGPoint in
                    let t = CGFloat(j) / 48, r = inner + t * (rim - inner)
                    return position(a + phase * sway(t) / r, r)
                }
                parts.append(.stalk(points, vine: phase > 0))
            }
            var t = sample() * 0.23
            while t < 0.94 {
                let r = inner + t * (rim - inner)
                let side: CGFloat = sample() < 0.5 ? 1 : -1
                let tilt = side * (0.21 + sample() * 0.65)
                let length = min(r * arc * 0.19, 12 + sample() * 14)
                leaf(a + sway(t) / r, r, length, tilt)
                if sample() < 0.33 { leaf(a - sway(t) / r, r, length * 0.72, -tilt) }
                t += 0.08 + sample() * 0.31
            }
            // Follow the outer runner in uneven clumps rather than repeating
            // one motif at each boundary. Keep the centre and labels exposed.
            let start = a + arc * (sample() - 0.5) * 0.66
            let shoots = 2 + Int(sample() * 5)
            for j in 0..<shoots {
                let angle = start + CGFloat(j) * (0.034 + 0.044 * sample())
                let length = (23 + 24 * sample()) * (1 - CGFloat(j) * 0.09)
                let tilt = (sample() - 0.5) * 2.9
                leaf(angle, rim + curl(angle), length, tilt)
            }
        }
        // Leave the loose leaves out of the bake, so none has a ghost beneath it when it moves.
        let free = loosen(parts, center: center, rim: rim), skip = Set(free)
        for (i, part) in parts.enumerated() where !skip.contains(i) {
            switch part {
            case let .stalk(points, vine): stalk(points, vine)
            case let .leaf(leaf): leaf.draw(in: canvas)
            }
        }
        guard let image = canvas.makeImage() else { return nil }
        // Still in drawing order, so two that touch keep the right one on top.
        let loose = free.compactMap { i -> WandIvyGrowth.Leaf? in
            guard case let .leaf(leaf) = parts[i] else { return nil }
            return lift(leaf, center: center, rim: rim, seed: i)
        }
        return WandIvyGrowth(still: image, loose: loose)
    }
}

/// Ethan: "You know what I think looks so weird about the ivy? It doesn't like sway in the wind or
/// look dynamic. That's why it looks dead and fake."
///
/// So a few puffs of air cross the wheel, each with its own direction, speed and strength, and a
/// patch where it is strongest. The front reaches each leaf in its turn. A leaf is a damped spring
/// on its petiole: broadside it swings, end on it flutters, small ones are quicker, and all of them
/// ring down on their own. Then the air drops and they rest.
///
/// It is worked out once, beside the canopy, and becomes one Core Animation timeline for each leaf.
/// Nothing runs in this process while they play. — Claude Opus 5.6
enum WandIvyBreeze {
    private struct Puff {
        let at: Double, heading: Double, strength: Double, speed: Double, hold: Double
        /// Where it is strongest, with the rim at 1.
        let over: CGPoint
    }
    /// Display the first frame in moving air. Never make a short press
    /// wait for a front to reach the far side or restart it on hover.
    static let openingLead = 0.4
    static let chapter = 9.0, chapters = 3
    private static let rate = 10, substeps = 6
    // Ethan looks for wind on the HUD itself. Start the travelling front
    // just outside the ring before the first frame and keep lighter gusts
    // crossing the far side while the other leaves rest.
    private static let puffs: [[Puff]] = [
        [Puff(at: -0.13, heading: 0.3, strength: 1, speed: 640, hold: 0.8, over: CGPoint(x: -0.35, y: 0.6)),
         Puff(at: 3, heading: 0.7, strength: 0.55, speed: 430, hold: 0.4, over: CGPoint(x: 0.75, y: -0.2)),
         Puff(at: 5.0, heading: -0.6, strength: 0.95, speed: 560, hold: 0.6, over: CGPoint(x: -0.2, y: -0.6)),
         Puff(at: 6.6, heading: 0.95, strength: 0.7, speed: 740, hold: 0.4, over: CGPoint(x: 0.1, y: 0.55))],
        [Puff(at: -0.13, heading: 2.8, strength: 0.9, speed: 560, hold: 0.5, over: CGPoint(x: 0.55, y: 0.45)),
         Puff(at: 2.7, heading: 2.4, strength: 0.65, speed: 480, hold: 0.9, over: CGPoint(x: -0.65, y: -0.4)),
         Puff(at: 4.9, heading: 1.3, strength: 0.95, speed: 620, hold: 0.5, over: CGPoint(x: -0.7, y: 0.35)),
         Puff(at: 6.2, heading: 2.6, strength: 0.8, speed: 590, hold: 0.8, over: CGPoint(x: 0.65, y: -0.55))],
        [Puff(at: -0.13, heading: -0.45, strength: 0.8, speed: 500, hold: 1.2, over: CGPoint(x: -0.6, y: -0.1)),
         Puff(at: 3.3, heading: -0.15, strength: 0.9, speed: 610, hold: 0.3, over: CGPoint(x: 0.3, y: -0.75)),
         Puff(at: 5.2, heading: 0.8, strength: 0.92, speed: 710, hold: 0.5, over: CGPoint(x: 0.6, y: 0.2)),
         Puff(at: 6.7, heading: -0.42, strength: 0.65, speed: 630, hold: 0.4, over: CGPoint(x: -0.5, y: 0.48))]
    ]
    private static func ease(_ x: Double) -> Double {
        let t = min(1, max(0, x))
        return t * t * (3 - 2 * t)
    }

    /// `root` is measured from the middle of the wheel. `turn` is the leaf's angle from upright.
    static func sway(from root: CGPoint, rim: CGFloat, turn: CGFloat, length: CGFloat, seed: Int) -> CAKeyframeAnimation {
        var state = UInt64(seed + 1) &* 104729
        func sample() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 40) / 16777216
        }
        _ = sample()
        // Longer leaves respond more slowly. Keep the largest sweeps on the rim, clear of the words.
        let size = min(1, max(0, (Double(length) - 14) / 33))
        let spring = 6.4 - 2.2 * size + 1.1 * sample(), twirl = 4.1 + 1.3 * sample()
        let damping = 0.16 + 0.09 * sample()
        let outer = hypot(root.x, root.y) > rim - 10
        let give = min(outer ? 0.36 : 0.28, (outer ? 11.0 : 5.5) / Double(length))
        let gusty = (1.7 + sample(), 3.1 + 1.3 * sample(), 2.3 + 1.4 * sample())
        let phase = (2 * Double.pi * sample(), 2 * Double.pi * sample(), 2 * Double.pi * sample())

        // What each puff does here: when it arrives, how hard, and how far across the leaf.
        let x = Double(root.x), y = Double(root.y), radius = Double(rim)
        let tip = (x: -sin(Double(turn)), y: cos(Double(turn)))
        let felt = puffs.map { book in
            book.map { puff -> (from: Double, power: Double, across: Double, hold: Double) in
                let way = (x: cos(puff.heading), y: sin(puff.heading))
                let far = hypot(x / radius - Double(puff.over.x), y / radius - Double(puff.over.y)) / 0.86
                return (puff.at + (x * way.x + y * way.y + radius) / (puff.speed * (puff.at < 0 ? 2.05 : 1.25)),
                        puff.strength * (0.30 + 0.70 * exp(-far * far / 2)),
                        tip.x * way.y - tip.y * way.x, puff.hold)
            }
        }

        let frames = Int(chapter) * rate, total = frames * chapters, dt = 1 / Double(rate * substeps)
        var values = [NSValue](), times = [NSNumber](), calm = 0
        var swing = 0.0, swinging = 0.0, twist = 0.0, twisting = 0.0
        for frame in 0...total {
            let within = frame % frames, clock = Double(within) / Double(rate)
            if within == 0 { swing = 0; swinging = 0; twist = 0; twisting = 0 }
            // Vary sheltered spells. A small patch rests while neighbours
            // continue to move. Ease across the join of consecutive fronts.
            let shelter = 2.0 + 4.6 * Double(seed % 17) / 16
            let settle = (1 - ease((clock - 8.6) / 0.4)) * ease((abs(clock - shelter) - 0.32) / 0.48)
            let lean = give * tanh(swing) * settle, roll = 0.78 * tanh(twist) * settle
            // A leaf at rest holds one pose between two keys, however long the calm lasts.
            let still = abs(lean) * Double(length) < 0.05 && abs(roll) < 0.04
            let time = NSNumber(value: Double(frame) / Double(total))
            if still && calm >= 2 {
                times[times.count - 1] = time
            } else {
                values.append(NSValue(caTransform3D: still ? CATransform3DIdentity : pose(lean, roll, turn)))
                times.append(time)
            }
            calm = still ? calm + 1 : 0

            let air = felt[(frame / frames) % chapters]
            for step in 0..<substeps {
                let now = clock + Double(step) * dt
                var across = 0.0, along = 0.0
                for puff in air {
                    let since = now - puff.from
                    let power = puff.power * ease(since / 0.35) * (1 - ease((since - 0.35 - puff.hold) / 0.9))
                    across += power * puff.across
                    along += power
                }
                // Rough air. The three rates never line up, and none of it is felt in the calm.
                let first = sin(now * gusty.0 + phase.0), second = sin(now * gusty.1 + phase.1)
                // Smaller eddies follow the wind, even on blades aligned with it.
                let push = across * (1.55 + 0.68 * first) + along * 0.44 * second
                let flutter = along * 1.5 * sin(now * gusty.2 + phase.2)
                swinging += (spring * spring * (push - swing) - 2 * damping * spring * swinging) * dt
                swing += swinging * dt
                twisting += (twirl * twirl * (flutter - twist) - 2 * damping * twirl * twisting) * dt
                twist += twisting * dt
            }
        }
        let breeze = CAKeyframeAnimation(keyPath: "transform")
        breeze.values = values
        breeze.keyTimes = times
        breeze.calculationMode = .linear
        breeze.duration = chapter * Double(chapters)
        breeze.repeatCount = .infinity
        return breeze
    }

    /// The petiole is stiff where it meets the vine, so the leaf turns less there than at its tip.
    /// A flutter rolls it about its midrib, seen here as a narrower leaf. All about the root.
    private static func pose(_ lean: Double, _ roll: Double, _ turn: CGFloat) -> CATransform3D {
        let flex = CGAffineTransform(a: cos(roll), b: 0, c: -tan(0.3 * lean), d: 1, tx: 0, ty: 0)
        let moved = CGAffineTransform(rotationAngle: -turn).concatenating(flex)
            .concatenating(CGAffineTransform(rotationAngle: turn + CGFloat(0.7 * lean)))
        return CATransform3DMakeAffineTransform(moved)
    }
}

/// Realivy mode. Grow over the glass edges but under the focus outline.
struct WandHUDIvy: NSViewRepresentable, Equatable {
    let reduceMotion: Bool
    let count: Int
    func makeNSView(context: Context) -> WandIvyView { WandIvyView(art: .installed(), count: count) }
    func updateNSView(_ view: WandIvyView, context: Context) { view.setMotion(!reduceMotion) }
    static func dismantleNSView(_ view: WandIvyView, coordinator: ()) { view.retire() }
}

final class WandIvyView: NSView {
    let garden = CALayer()
    private var visitors: [CALayer] = []
    private var sheets: [WandIvyVisitor: CGImage] = [:]
    private var hatch: Task<Void, Never>?
    private var lastVisit: [WandIvyVisitor] = []
    private var blades: [(CALayer, CAKeyframeAnimation)] = []
    private var arrival: Task<Void, Never>?
    private var permitsMotion = false
    /// Between `start` and `stop`. The leaves can arrive on either side of it.
    private var moving = false

    init(art: WandIvyArt?, count: Int = WandRingOrder.home.count) {
        let size = WandWheelMetrics.wheelSize
        super.init(frame: NSRect(x: 0, y: 0, width: size, height: size))
        setAccessibilityElement(false)
        guard let art else { return }
        wantsLayer = true
        garden.frame = bounds
        layer?.addSublayer(garden)
        grow(art, count: count)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Keep the rim clear of text and leave the centre free for the app icon.
    private func grow(_ art: WandIvyArt, count: Int) {
        let picture = CALayer()
        picture.frame = bounds
        picture.contentsScale = 2
        garden.addSublayer(picture)
        // The canopy and its loose leaves are reused across all displays and HUD openings.
        // Ignore a completed render when its view has already gone away.
        arrival = Task { @MainActor [weak self, weak picture] in
            let growth = await Task.detached(priority: .userInitiated) {
                art.growth(count: count)
            }.value
            guard !Task.isCancelled, let self, let picture, let growth else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            picture.contents = growth.still
            self.unfurl(growth.loose, on: picture)
            CATransaction.commit()
        }
        sheets[.ladybird] = art.ladybird
        for _ in 0..<3 {
            let rider = CALayer()
            rider.contentsScale = 2
            rider.opacity = 0
            visitors.append(rider)
            garden.addSublayer(rider)
        }
    }

    // The first opening may precede the sheets. The creatures take their
    // current poses as soon as the worker returns, without replaying entry.
    private func dressVisitors() {
        for (rider, species) in zip(visitors, lastVisit) {
            rider.contents = sheets[species]
            rider.bounds = CGRect(origin: .zero, size: species.size)
            rider.contentsRect = species.tile(0)
        }
    }

    /// Put the loose leaves back where they grew, over the canopy and under
    /// the visitors. Each leaf turns about its own petiole.
    private func unfurl(_ leaves: [WandIvyGrowth.Leaf], on picture: CALayer) {
        for leaf in leaves {
            let blade = CALayer()
            blade.contents = leaf.image
            blade.contentsScale = 2
            blade.bounds = CGRect(origin: .zero, size: leaf.frame.size)
            blade.anchorPoint = CGPoint(x: (leaf.root.x - leaf.frame.minX) / leaf.frame.width,
                                        y: (leaf.root.y - leaf.frame.minY) / leaf.frame.height)
            blade.position = leaf.root
            picture.addSublayer(blade)
            blades.append((blade, leaf.breeze))
        }
        if moving { stir() }
    }

    func setMotion(_ allowed: Bool) {
        guard permitsMotion != allowed else { return }
        permitsMotion = allowed
        updateMotion()
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if let window {
            NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeOcclusionStateNotification, object: window)
        }
        stop()
        super.viewWillMove(toWindow: newWindow)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window {
            NotificationCenter.default.addObserver(self, selector: #selector(occlusionChanged(_:)),
                name: NSWindow.didChangeOcclusionStateNotification, object: window)
        }
        updateMotion()
    }

    override func viewDidHide() { super.viewDidHide(); stop() }
    override func viewDidUnhide() { super.viewDidUnhide(); updateMotion() }

    @objc private func occlusionChanged(_ notification: Notification) { updateMotion() }

    private func updateMotion() {
        guard permitsMotion, !isHiddenOrHasHiddenAncestor, window?.occlusionState.contains(.visible) == true
        else { stop(); return }
        start()
    }

    /// All motion runs on Core Animation, independent of pointer updates.
    func start() {
        guard permitsMotion, !moving else { return }
        moving = true
        stir()
        // Don't charge the cost of making poses to the first leaf, a hidden
        // panel or a user who has Reduce Motion on.
        if hatch == nil {
            hatch = Task { @MainActor [weak self] in
                let sprites = await Task.detached(priority: .userInitiated) { WandIvyVisitor.sheets }.value
                guard !Task.isCancelled, let self else { return }
                sheets.merge(sprites) { first, _ in first }
                guard moving else { return }
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                dressVisitors()
                CATransaction.commit()
            }
        }
        lastVisit = WandIvyVisitor.encounter(after: lastVisit)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        dressVisitors()
        let now = CACurrentMediaTime()
        let offset = Double.random(in: 0..<(2 * .pi))
        for (i, rider) in visitors.enumerated() {
            let species = lastVisit[i]
            let start = rider.convertTime(now, from: nil) + [0, 0.3, 2.1][i]
            let travel = species.journey(from: offset + Double(i) * 2 * .pi / 3,
                                         clockwise: i != 1, start: start)
            rider.add(travel, forKey: "crawl")
        }
        CATransaction.commit()
    }

    /// One breeze for the whole wheel, so every leaf shares its clock. Openings
    /// begin partway through different gusts.
    private func stir() {
        guard let first = blades.first?.0, first.animation(forKey: "breeze") == nil else { return }
        let now = first.convertTime(CACurrentMediaTime(), from: nil)
        let opening = Double(Int.random(in: 0..<WandIvyBreeze.chapters)) * WandIvyBreeze.chapter
                    + WandIvyBreeze.openingLead
        for (blade, sway) in blades {
            guard let breeze = sway.copy() as? CAKeyframeAnimation else { continue }
            breeze.beginTime = now
            breeze.timeOffset = opening
            blade.add(breeze, forKey: "breeze")
        }
    }

    func stop() {
        moving = false
        for rider in visitors { rider.removeAnimation(forKey: "crawl") }
        for (blade, _) in blades { blade.removeAnimation(forKey: "breeze") }
    }

    /// This wheel has gone for good. A canopy still on its way, or one last
    /// notice from its window, must not set it moving again.
    func retire() {
        arrival?.cancel()
        arrival = nil
        hatch?.cancel()
        hatch = nil
        permitsMotion = false
        stop()
    }
}
