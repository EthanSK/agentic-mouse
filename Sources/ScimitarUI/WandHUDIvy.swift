import AppKit
import ImageIO
import ScimitarKit
import SwiftUI

/// The Receiver owns both the switch and the artwork. An older or absent
/// Receiver leaves the wheel exactly as it was. Retry a missing atlas when
/// the HUD next opens, never on a pointer sample.
struct WandIvyArt: Sendable {
    let mature: CGImage
    let young: CGImage
    let ladybird: CGImage

    init?(_ atlas: CGImage) {
        let side = atlas.height
        guard side > 0, atlas.width == side * 3 else { return nil }
        func tile(_ index: Int) -> CGImage? {
            atlas.cropping(to: CGRect(x: index * side, y: 0, width: side, height: side))
        }
        guard let mature = tile(0), let young = tile(1), let ladybird = tile(2) else { return nil }
        self.mature = mature
        self.young = young
        self.ladybird = ladybird
    }

    // One atlas owns its renderings. NSCache serializes access to immutable
    // keys and images, even if two displays request the same wheel at once.
    private final class Canopies: NSCache<NSNumber, CGImage>, @unchecked Sendable {}
    private let canopies: Canopies = {
        let result = Canopies()
        result.countLimit = 3
        result.totalCostLimit = 34 * 1024 * 1024
        return result
    }()

    func canopy(count: Int) -> CGImage? {
        let key = NSNumber(value: count)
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
            canvas.setLineWidth(vine ? 2.7 : 4.7)
            canvas.strokePath()
            canvas.addPath(path)
            canvas.setStrokeColor(light)
            canvas.setLineWidth(vine ? 1.3 : 2.1)
            canvas.strokePath()
        }
        func leaf(_ a: CGFloat, _ r: CGFloat, _ side: CGFloat, _ turn: CGFloat, _ new: Bool) {
            let p = position(a, r)
            canvas.saveGState()
            canvas.translateBy(x: p.x, y: p.y)
            canvas.rotate(by: turn - a)
            canvas.setShadow(offset: CGSize(width: 0, height: -1), blur: 2,
                             color: CGColor(gray: 0, alpha: 0.6))
            canvas.draw(new ? art.young : art.mature,
                        in: CGRect(x: -side / 2, y: -side * 0.2, width: side, height: side))
            canvas.restoreGState()
        }
        // The circular stems stay in the two gutters. The arms follow the
        // true angular boundaries, including submenus with fewer wedges.
        for radius in [inner, rim] {
            for phase in [-1.0, 1.0] as [CGFloat] {
                let path = CGMutablePath()
                for step in 0...360 {
                    let angle = CGFloat(step) * .pi / 180
                    let p = position(angle, radius + phase * 2.3 * sin(9 * angle))
                    if step == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
                stalk(path, phase > 0)
            }
        }
        let arc = CGFloat.pi * 2 / CGFloat(count)
        for k in 0..<count {
            let a = (CGFloat(k) + 0.5) * arc
            for phase in [-1.0, 1.0] as [CGFloat] {
                let path = CGMutablePath()
                for j in 0...72 {
                    let r = inner + CGFloat(j) * (rim - inner) / 72
                    let twist = 3.2 * sin((r - inner) * .pi / 48 + CGFloat(k) * .pi)
                    let p = position(a + phase * twist / r, r)
                    if j == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
                stalk(path, phase > 0)
            }
            let side: CGFloat = k.isMultiple(of: 2) ? 1 : -1
            for j in 0..<5 {
                let t = CGFloat(j) / 4
                let tilt = side * (j.isMultiple(of: 2) ? 1 : -1) * (0.8 - t * 0.22)
                leaf(a, inner + 31 + t * 126, 21 + 19 * t, tilt, (j + k).isMultiple(of: 3))
            }
            leaf(a, inner, 29, 0.56 * side, true)
            leaf(a, rim - 3, 55 + 4 * sin(a * 3), side * 0.7, false)
            leaf(a, rim - 2, 48, -side * 1.05, true)
            leaf(a, rim - 6, 42, side * 2.42, false)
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
