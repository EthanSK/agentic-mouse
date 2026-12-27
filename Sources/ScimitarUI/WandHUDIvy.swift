import AppKit
import ImageIO
import SwiftUI

/// The Receiver owns both the switch and the artwork. An older or absent
/// Receiver leaves the wheel exactly as it was. Retry a missing atlas when
/// the HUD next opens, never on a pointer sample.
struct WandIvyArt {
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

/// Ethan wants ivy embedded in the HUD outline. Put it behind the native
/// glass so opening a fan always reveals the whole title and the real target.
struct WandHUDIvy: NSViewRepresentable, Equatable {
    let reduceMotion: Bool
    func makeNSView(context: Context) -> WandIvyView { WandIvyView(art: .installed()) }
    func updateNSView(_ view: WandIvyView, context: Context) { view.setMotion(!reduceMotion) }
    static func dismantleNSView(_ view: WandIvyView, coordinator: ()) { view.stop() }
}

final class WandIvyView: NSView {
    let garden = CALayer()
    private var paths: [(CALayer, CGPath)] = []
    private var permitsMotion = false

    init(art: WandIvyArt?) {
        let size = WandWheelMetrics.wheelSize
        super.init(frame: NSRect(x: 0, y: 0, width: size, height: size))
        setAccessibilityElement(false)
        guard let art else { return }
        wantsLayer = true
        garden.frame = bounds
        layer?.addSublayer(garden)
        grow(art)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// The stems emerge from behind the cards. Ladybirds trace the same
    /// curves as the stems, including their little changes of direction.
    private func grow(_ art: WandIvyArt) {
        let centre = bounds.midX
        let rim = WandWheelMetrics.outerRadius
        let seed = CGFloat.random(in: 0..<(2 * .pi))
        let stems = CGMutablePath()
        let tendrils = CGMutablePath()
        let leaves = CALayer()
        leaves.frame = bounds

        func point(_ angle: CGFloat, _ radius: CGFloat) -> CGPoint {
            CGPoint(x: centre + sin(angle) * radius, y: centre + cos(angle) * radius)
        }
        func sprig(_ angle: CGFloat, _ size: CGFloat, _ tilt: CGFloat, young: Bool, root: CGPoint) {
            let leaf = CALayer()
            leaf.contents = young ? art.young : art.mature
            leaf.minificationFilter = .trilinear
            leaf.bounds = CGRect(x: 0, y: 0, width: size, height: size)
            leaf.anchorPoint = CGPoint(x: 0.5, y: 0.2)
            leaf.position = root
            leaf.setAffineTransform(CGAffineTransform(rotationAngle: -angle + tilt))
            leaves.addSublayer(leaf)
        }

        for (i, start) in [-1.73, 0.55, 2.63].enumerated() {
            let origin = CGFloat(start) + sin(seed + CGFloat(i)) * 0.24
            let span: CGFloat = [2.08, 1.96, 1.82][i]
            let path = CGMutablePath()
            for k in 0...160 {
                let t = CGFloat(k) / 160
                let angle = origin + span * t
                let wave = sin(angle * 8 + seed)
                let reach = (30 + 7 * wave + 4 * cos(angle * 17)) * sin(t * .pi)
                let root = point(angle, rim - 8 + reach)
                if k == 0 { path.move(to: root) } else { path.addLine(to: root) }
                guard k % 10 == 5 else { continue }
                let tilt = (k / 10).isMultiple(of: 2) ? -0.94 : 0.52
                let size = 26 + 17 * sin(t * .pi) + 5 * wave
                sprig(angle, size, tilt + wave * 0.31, young: t > 0.82, root: root)
                if k % 30 == 15 {
                    let tip = point(angle + 0.062, rim + reach + 14)
                    tendrils.move(to: root)
                    tendrils.addCurve(to: tip, control1: point(angle + 0.07, rim + reach - 7),
                                     control2: point(angle - 0.01, rim + reach + 15))
                    sprig(angle, 0.67 * size, -tilt, young: true, root: tip)
                    sprig(angle, 0.39 * size, tilt - 0.5, young: false, root: tip)
                }
            }
            stems.addPath(path)
            let rider = CALayer()
            let bug = CALayer()
            bug.contents = art.ladybird
            bug.minificationFilter = .trilinear
            bug.bounds = CGRect(x: 0, y: 0, width: 22, height: 22)
            bug.setAffineTransform(CGAffineTransform(rotationAngle: -.pi / 2))
            rider.addSublayer(bug)
            rider.opacity = 0
            paths.append((rider, path))
        }

        for (width, color, path) in [(4.0, 0x1b3825, stems), (1.5, 0x89ac4e, stems), (1.6, 0x7b9b36, tendrils)] {
            let vine = CAShapeLayer()
            vine.path = path
            vine.strokeColor = CGColor(red: CGFloat(color >> 16) / 255, green: CGFloat((color >> 8) & 255) / 255,
                                       blue: CGFloat(color & 255) / 255, alpha: 1)
            vine.fillColor = nil
            vine.lineWidth = width
            vine.lineCap = .round
            garden.addSublayer(vine)
        }
        garden.addSublayer(leaves)
        for (rider, _) in paths { garden.addSublayer(rider) }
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
