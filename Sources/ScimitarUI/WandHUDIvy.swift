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
    private final class Canopies: NSCache<NSNumber, CGImage>, @unchecked Sendable {
        // Two openings can race the same cold render. Only worker tasks wait.
        let renderLock = NSLock()
    }
    private let canopies: Canopies = {
        let result = Canopies()
        result.countLimit = 3
        result.totalCostLimit = 34 * 1024 * 1024
        return result
    }()

    func canopy(count: Int) -> CGImage? {
        let key = NSNumber(value: count)
        if let old = canopies.object(forKey: key) { return old }
        canopies.renderLock.lock()
        defer { canopies.renderLock.unlock() }
        if let old = canopies.object(forKey: key) { return old }
        guard let image = WandIvyCanopy.render(art: self, count: count,
            size: WandWheelMetrics.wheelSize,
            inner: (WandWheelMetrics.centerRadius + WandWheelMetrics.innerRadius) / 2,
            rim: WandWheelMetrics.outerRadius + WandWheelMetrics.gap / 2) else { return nil }
        canopies.setObject(image, forKey: key, cost: image.bytesPerRow * image.height)
        return image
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

/// Each Home card gets its colour from a scene lit for that action. A single
/// decoded sheet supplies stable CGImages throughout a drag or a fan opening.
/// The control, not its current place around the wheel, owns the landscape.
struct WandHomeScenes: Sendable {
    static let installed = Bundle.main.url(forResource: "Realivy", withExtension: "png")
        .flatMap { WandHomeScenes(url: $0) }
    private let tiles: [PhysicalCell: CGImage]

    init?(url: URL) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let atlas = CGImageSourceCreateImageAtIndex(source, 0,
                    [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
              atlas.width == atlas.height, atlas.width >= 1024 else { return nil }
        let cells: [PhysicalCell] = [
            .clipboardWheelControl, PhysicalCell(rawValue: 7)!, .wandSpace, .youtubeScrubWheelControl,
            .modeExit, .keysModeEntry, .modePickerEntry, .frontmostAppModeSelector,
            .wandLevels, .wandHandwriting, .wandPlayPause, .wandCodexNewChat, .switchApp
        ]
        var images: [PhysicalCell: CGImage] = [:]
        for (index, cell) in cells.enumerated() {
            let x = index % 4, y = index / 4
            let bounds = CGRect(x: x * atlas.width / 4 + 2, y: y * atlas.height / 4 + 2,
                                width: atlas.width / 4 - 4, height: atlas.height / 4 - 4)
            guard let tile = atlas.cropping(to: bounds) else { return nil }
            images[cell] = tile
        }
        tiles = images
    }

    func scene(for cell: PhysicalCell, in layout: WandRadialLayout) -> CGImage? {
        guard layout.center == .switchApp, layout.ring.contains(.clipboardWheelControl),
              cell == layout.center || layout.ring.contains(cell) else { return nil }
        return tiles[cell]
    }
}

/// Realivy uses the real lobes, colour and veins from three scanned leaves.
/// Andrikkos, CC0 1.0, https://commons.wikimedia.org/wiki/File:Hedera_scanned_leaves1.jpg
/// Coordinates are in the original scan, starting at each petiole. The
/// transparent tiles face upwards and rotate about that point on the vine.
struct IvyLeaf: Sendable {
    let image: CGImage
    let length: CGFloat

    static func fromScan(_ url: URL) -> [IvyLeaf] {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == 654, image.height == 656 else { return [] }
        func cut(_ outline: [CGFloat]) -> IvyLeaf? {
            let root = CGPoint(x: outline[0], y: outline[1])
            let dx = outline[2] - root.x, dy = outline[3] - root.y
            let length = hypot(dx, dy)
            let path = CGMutablePath()
            path.move(to: root)
            for i in stride(from: 4, to: outline.count, by: 2) {
                path.addLine(to: CGPoint(x: outline[i], y: outline[i+1]))
            }
            path.closeSubpath()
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
            return c.makeImage().map { IvyLeaf(image: $0, length: length) }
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

/// Bake only the stationary leaves and vines. Three ladybirds animate
/// independently, so moving the pointer never repaints the canopy.
private enum WandIvyCanopy {
    static func render(art: WandIvyArt, count: Int, size: CGFloat, inner: CGFloat, rim: CGFloat) -> CGImage? {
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
        func stalk(_ path: CGPath, _ vine: Bool) {
            let shade = vine ? CGColor(red: 0.05, green: 0.19, blue: 0.07, alpha: 1)
                             : CGColor(red: 0.12, green: 0.09, blue: 0.04, alpha: 1)
            let light = vine ? CGColor(red: 0.52, green: 0.73, blue: 0.22, alpha: 1)
                             : CGColor(red: 0.45, green: 0.46, blue: 0.19, alpha: 1)
            canvas.addPath(path)
            canvas.setStrokeColor(shade)
            canvas.setLineWidth(vine ? 2.0 : 3.4)
            canvas.strokePath()
            canvas.addPath(path)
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
        func leaf(_ a: CGFloat, _ r: CGFloat, _ length: CGFloat, _ turn: CGFloat) {
            let p = position(a, r)
            canvas.saveGState()
            canvas.translateBy(x: p.x, y: p.y)
            canvas.rotate(by: turn - a)
            canvas.setShadow(offset: CGSize(width: 0, height: -1), blur: 2,
                             color: CGColor(gray: 0, alpha: 0.5))
            if !art.leaves.isEmpty {
                let cut = art.leaves[Int(sample() * CGFloat(art.leaves.count))]
                let scale = length / cut.length
                canvas.scaleBy(x: (sample() < 0.5 ? -1 : 1) * scale * (0.68 + 0.32 * sample()), y: scale)
                canvas.draw(cut.image, in: CGRect(x: -240, y: -132, width: 480, height: 384))
            } else {
                canvas.draw(sample() < 0.5 ? art.young : art.mature,
                    in: CGRect(x: -length * 0.7, y: -length * 0.3, width: length * 1.4, height: length * 1.4))
            }
            canvas.restoreGState()
        }
        let arc = CGFloat.pi * 2 / CGFloat(count)
        func curl(_ a: CGFloat) -> CGFloat { 2.2 * sin(7*a) + 1.5 * sin(13*a+1) + 0.9 * cos(23*a) }
        for radius in [inner, rim] {
            for phase in [-1.0, 1.0] as [CGFloat] {
                let path = CGMutablePath()
                for step in 0...360 {
                    let angle = CGFloat(step) * .pi / 180
                    let p = position(angle, radius + phase * curl(angle))
                    if step == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
                stalk(path, phase > 0)
            }
        }
        for k in 0..<count {
            let a = (CGFloat(k) + 0.5) * arc
            let offset = sample() * 6, turns = 5 + 6 * sample()
            func sway(_ t: CGFloat) -> CGFloat { sin(t * turns + offset) * 3 + sin(t * 17) * 1.1 }
            for phase in [-1.0, 1.0] as [CGFloat] {
                let path = CGMutablePath()
                for j in 0...48 {
                    let t = CGFloat(j) / 48, r = inner + t * (rim - inner)
                    let p = position(a + phase * sway(t) / r, r)
                    if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
                stalk(path, phase > 0)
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
        guard let image = canvas.makeImage() else { return nil }
        return image
    }
}

/// Realivy mode. Grow over the glass edges but under the focus outline.
struct WandHUDIvy: NSViewRepresentable, Equatable {
    let reduceMotion: Bool
    let count: Int
    func makeNSView(context: Context) -> WandIvyView { WandIvyView(art: .installed(), count: count) }
    func updateNSView(_ view: WandIvyView, context: Context) { view.setMotion(!reduceMotion) }
    static func dismantleNSView(_ view: WandIvyView, coordinator: ()) { view.stop() }
}

final class WandIvyView: NSView {
    let garden = CALayer()
    private var paths: [(CALayer, CGPath)] = []
    private var permitsMotion = false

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

    /// Ladybirds move around the rim without covering words or the opening
    /// app icon. The natural curves stay put when the user changes direction.
    private func grow(_ art: WandIvyArt, count: Int) {
        let size = bounds.width
        let centre = size / 2
        let rim = WandWheelMetrics.outerRadius + WandWheelMetrics.gap / 2
        let picture = CALayer()
        picture.frame = bounds
        picture.contentsScale = 2
        garden.addSublayer(picture)
        // The still canopy is reused across all displays and HUD openings.
        // Ignore a completed render when its view has already gone away.
        Task { @MainActor [weak picture] in
            let image = await Task.detached(priority: .userInitiated) {
                art.canopy(count: count)
            }.value
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            picture?.contents = image
            CATransaction.commit()
        }
        for i in 0..<3 {
            let path = CGMutablePath()
            for j in 0...144 {
                let a = (CGFloat(i) + CGFloat(j) / 144) * (CGFloat.pi * 2 / 3)
                let radius = rim + 2.3 * sin(9 * a)
                let p = CGPoint(x: centre + sin(a) * radius, y: centre + cos(a) * radius)
                if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            let rider = CALayer()
            let bug = CALayer()
            bug.contents = art.ladybird
            bug.minificationFilter = .trilinear
            bug.bounds = CGRect(x: 0, y: 0, width: 24, height: 24)
            bug.setAffineTransform(CGAffineTransform(rotationAngle: -.pi / 2))
            rider.addSublayer(bug)
            rider.opacity = 0
            paths.append((rider, path))
            garden.addSublayer(rider)
        }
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
    /// Each ladybird starts under a leaf and disappears before reappearing.
    func start() {
        guard permitsMotion else { return }
        for (i, (rider, path)) in paths.enumerated() where rider.animation(forKey: "crawl") == nil {
            let walk = CAKeyframeAnimation(keyPath: "position")
            walk.path = path
            walk.rotationMode = .rotateAuto
            walk.calculationMode = .paced
            walk.duration = 6 + Double(i)
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.08, 0.91, 1]
            fade.duration = walk.duration
            let travel = CAAnimationGroup()
            travel.animations = [walk, fade]
            travel.beginTime = rider.convertTime(CACurrentMediaTime(), from: nil) + Double(i) * 5.75
            travel.duration = 18 + Double(i) * 1.7
            travel.repeatCount = .infinity
            rider.add(travel, forKey: "crawl")
        }
    }

    func stop() {
        for (rider, _) in paths { rider.removeAnimation(forKey: "crawl") }
    }
}
