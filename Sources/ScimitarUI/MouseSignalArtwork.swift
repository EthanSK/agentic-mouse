import AppKit
import QuartzCore
import SwiftUI

/// Three strands follow each thumb plate’s rows. Connection and mode still
/// come from the control window, never from a simulated input stream. — GPT-6.3 Astra
struct MouseSignalArtwork: NSViewRepresentable {
    let leftConnected: Bool
    let rightConnected: Bool

    func makeNSView(context: Context) -> MouseSignalView {
        let view = MouseSignalView(frame: .zero)
        updateNSView(view, context: context)
        return view
    }

    func updateNSView(_ view: MouseSignalView, context: Context) {
        view.configure(leftConnected: leftConnected, rightConnected: rightConnected)
    }
}

@MainActor
final class MouseSignalView: NSView {
    static let spill: CGFloat = 24
    private let razer = MouseEdgeLighting(.razer)
    private let corsair = MouseEdgeLighting(.corsair)
    private let dial = MouseEdgeLighting(.dial)
    private let left = MouseSignalBank(mirrored: false)
    private let right = MouseSignalBank(mirrored: true)
    private var displayAsleep = false
    private var sessionInactive = false

    override var isFlipped: Bool { true }
    var animatedSideCount: Int { [left, right].filter(\.isAnimating).count }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        setAccessibilityElement(false)
        for edge in [razer, corsair, dial] { layer?.addSublayer(edge.layer) }
        layer?.addSublayer(left.gradient)
        layer?.addSublayer(right.gradient)
        // A SwiftUI reparent between sleep and wake must not lose the wake edge.
        for name in [NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
                     NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
                     NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(changed), name: name, object: nil)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func configure(leftConnected: Bool, rightConnected: Bool) {
        guard left.connected != leftConnected || right.connected != rightConnected || left.gradient.colors == nil else { return }
        left.connected = leftConnected
        right.connected = rightConnected
        refreshMotion()
    }

    static func shouldAnimate(visible: Bool, reduceMotion: Bool, lowPower: Bool) -> Bool {
        visible && !reduceMotion && !lowPower
    }

    func refreshMotion() {
        let visible = window?.isVisible == true && window?.isMiniaturized == false
            && window?.occlusionState.contains(.visible) == true && NSApp.isActive && !NSApp.isHidden
            && !isHiddenOrHasHiddenAncestor && !visibleRect.isEmpty && !displayAsleep && !sessionInactive
        let workspace = NSWorkspace.shared
        let animate = Self.shouldAnimate(visible: visible, reduceMotion: workspace.accessibilityDisplayShouldReduceMotion,
                                         lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let contrast = workspace.accessibilityDisplayShouldIncreaseContrast
        let scale = window?.backingScaleFactor ?? 2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let rails = bounds.insetBy(dx: 0, dy: Self.spill)
        for bank in [left, right] {
            bank.update(in: rails, scale: scale, dark: dark, contrast: contrast, animate: animate)
        }
        razer.update(center: CGPoint(x: rails.minX + 93, y: rails.midY),
                     scale: scale, dark: dark, animate: left.isAnimating)
        corsair.update(center: CGPoint(x: rails.maxX - 93, y: rails.midY),
                       scale: scale, dark: dark, animate: right.isAnimating)
        dial.update(center: CGPoint(x: rails.midX, y: rails.minY + 38),
                    scale: scale, dark: dark, animate: left.isAnimating || right.isAnimating)
        CATransaction.commit()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        let center = NotificationCenter.default
        center.removeObserver(self)
        if let window {
            for name in [NSWindow.didChangeOcclusionStateNotification, NSWindow.didMiniaturizeNotification,
                         NSWindow.didDeminiaturizeNotification, NSWindow.didBecomeKeyNotification] {
                center.addObserver(self, selector: #selector(changed), name: name, object: window)
            }
            for name in [NSApplication.didBecomeActiveNotification, NSApplication.didResignActiveNotification,
                         NSApplication.didHideNotification, NSApplication.didUnhideNotification] {
                center.addObserver(self, selector: #selector(changed), name: name, object: NSApp)
            }
            center.addObserver(self, selector: #selector(powerChanged), name: .NSProcessInfoPowerStateDidChange, object: nil)
        }
        refreshMotion()
    }

    @objc private func changed(_ note: Notification) {
        switch note.name {
        case NSWorkspace.screensDidSleepNotification: displayAsleep = true
        case NSWorkspace.screensDidWakeNotification: displayAsleep = false
        case NSWorkspace.sessionDidResignActiveNotification: sessionInactive = true
        case NSWorkspace.sessionDidBecomeActiveNotification: sessionInactive = false
        default: break
        }
        refreshMotion()
    }

    @objc nonisolated private func powerChanged(_ note: Notification) {
        // Foundation posts power changes on a global queue.
        Task { @MainActor [weak self] in self?.refreshMotion() }
    }

    override func layout() { super.layout(); refreshMotion() }
    override func viewDidHide() { super.viewDidHide(); refreshMotion() }
    override func viewDidUnhide() { super.viewDidUnhide(); refreshMotion() }
    override func viewDidChangeBackingProperties() { super.viewDidChangeBackingProperties(); refreshMotion() }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); refreshMotion() }
}

@MainActor
final class MouseSignalBank {
    let gradient = CAGradientLayer()
    var connected = false
    var isAnimating: Bool { gradient.animation(forKey: "spectrum") != nil }
    private let mirrored: Bool
    private let mask = CALayer()
    private let traces = CAShapeLayer()
    private let nodes = CAShapeLayer()
    private let tips = [CAShapeLayer(), CAShapeLayer(), CAShapeLayer()]
    private var paths: [CGPath] = []
    private var appearance: (dark: Bool, connected: Bool)?
    private var startTime: CFTimeInterval = 0

    init(mirrored: Bool) {
        self.mirrored = mirrored
        gradient.anchorPoint = .zero
        gradient.setAffineTransform(CGAffineTransform(scaleX: mirrored ? -1 : 1, y: 1))
        gradient.startPoint = mirrored ? CGPoint(x: 1, y: 0.78) : CGPoint(x: 0, y: 0.22)
        gradient.endPoint = mirrored ? CGPoint(x: 0, y: 0.22) : CGPoint(x: 1, y: 0.78)
        gradient.mask = mask
        traces.fillColor = nil
        traces.strokeColor = NSColor.white.cgColor
        traces.lineCap = .round
        nodes.opacity = 0.82
        mask.sublayers = [traces, nodes] + tips
        for tip in tips {
            tip.opacity = 0
            tip.shadowOpacity = 1
            tip.shadowRadius = 4.4
            tip.shadowOffset = .zero
        }
    }

    func update(in bounds: CGRect, scale: CGFloat, dark: Bool, contrast: Bool, animate: Bool) {
        // Emerge four points inside each plate and stop just shy of the dial.
        // Only the lower fork occupies the vertical band with status text.
        let start: CGFloat = 154
        let size = CGSize(width: max(0, bounds.width / 2 - 39 - start), height: bounds.height)
        let resized = gradient.bounds.size != size
        gradient.position = CGPoint(x: mirrored ? bounds.maxX - start : bounds.minX + start, y: bounds.minY)
        gradient.isHidden = size.width < 50 || size.height < 94
        if !gradient.isHidden && resized { draw(size) }
        for layer in [gradient, mask, traces, nodes] + tips { layer.contentsScale = scale }
        traces.lineWidth = contrast ? 1.4 : 1
        traces.opacity = contrast ? 0.65 : 0.42
        let recolored = appearance?.dark != dark || appearance?.connected != connected
        let paint = dark ? Self.darkColors : Self.lightColors
        if recolored {
            appearance = (dark, connected)
            let neutral = NSColor(white: dark ? 0.72 : 0.36, alpha: 0.56).cgColor
            gradient.colors = connected ? paint : [neutral, neutral]
        }
        guard connected && animate && !gradient.isHidden else {
            if isAnimating {
                gradient.removeAnimation(forKey: "spectrum")
                for tip in tips { tip.removeAnimation(forKey: "travel") }
            }
            return
        }
        if !isAnimating { startTime = CACurrentMediaTime() }
        if resized || !isAnimating { animateTips() }
        if recolored || !isAnimating {
            let shift = CAKeyframeAnimation(keyPath: "colors")
            shift.values = [paint, [paint[1], paint[2], paint[3], paint[2]], Array(paint.reversed())]
            shift.duration = mirrored ? 7 : 9
            shift.autoreverses = true
            shift.repeatCount = .infinity
            gradient.add(shift, forKey: "spectrum")
        }
    }

    private static let darkColors = spectrum([0x4ceafa, 0x8fc2ff, 0xb09aff, 0xe593ff])
    private static let lightColors = spectrum([0x06859e, 0x436bdf, 0x7152e8, 0xb039b8])

    private static func spectrum(_ colors: [Int]) -> [CGColor] {
        colors.map {
            NSColor(srgbRed: CGFloat($0 >> 16) / 255, green: CGFloat(($0 >> 8) & 255) / 255,
                    blue: CGFloat($0 & 255) / 255, alpha: 1).cgColor
        }
    }

    private func draw(_ size: CGSize) {
        let width = size.width
        gradient.bounds = CGRect(origin: .zero, size: size)
        mask.frame = gradient.bounds
        traces.frame = mask.bounds
        nodes.frame = mask.bounds
        let rails = CGMutablePath(), dots = CGMutablePath()
        let length = min(36, width * 0.34)
        let spark = CGMutablePath()
        spark.move(to: .zero)
        spark.addArc(center: CGPoint(x: length, y: 0), radius: 2.65, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
        spark.closeSubpath()
        paths = tips.enumerated().map { index, tip in
            tip.bounds = spark.boundingBoxOfPath
            tip.anchorPoint = CGPoint(x: 0.98, y: 0.5)
            tip.path = spark
            tip.shadowPath = spark
            let row = CGFloat(index - 1)
            let y = size.height / 2 + row * 28
            let end = CGPoint(x: width - (row == 0 ? 5 : 15), y: 38 + row * 14)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: y))
            path.addCurve(to: end, control1: CGPoint(x: end.x * 0.47, y: y),
                          control2: CGPoint(x: end.x * 0.53, y: end.y))
            rails.addPath(path)
            dots.addEllipse(in: CGRect(x: end.x - 1.65, y: end.y - 1.65, width: 3.3, height: 3.3))
            if row == 0 {
                rails.addEllipse(in: CGRect(x: end.x - 4, y: end.y - 4, width: 8, height: 8))
            } else if width >= 95 {
                let branch = CGPoint(x: row < 0 ? width * 0.58 : width - 67, y: y + row * 10)
                rails.move(to: CGPoint(x: branch.x * 0.18, y: y))
                rails.addCurve(to: branch, control1: CGPoint(x: branch.x * 0.63, y: y),
                               control2: CGPoint(x: branch.x * 0.57, y: branch.y))
                dots.addEllipse(in: CGRect(x: branch.x - 1, y: branch.y - 1, width: 2, height: 2))
            }
            return path
        }
        traces.path = rails
        nodes.path = dots
    }

    private func animateTips() {
        for (index, tip) in tips.enumerated() {
            let period = [3.0, 2.4, 3.65][index] + (mirrored ? 0.43 : 0)
            let travel = CAKeyframeAnimation(keyPath: "position")
            travel.path = paths[index]
            travel.calculationMode = .paced
            travel.rotationMode = .rotateAuto
            travel.duration = period * 0.79
            let light = CAKeyframeAnimation(keyPath: "opacity")
            light.keyTimes = [0, 0.12, 0.46, 0.55, 0.7, 0.79, 1]
            light.values = [0, 0.82, 0.91, 1, 0.82, 0, 0]
            light.duration = period
            let flow = CAAnimationGroup()
            flow.animations = [travel, light]
            flow.duration = period
            flow.beginTime = startTime
            flow.timeOffset = period * ([0.08, 0.39, 0.65][index] + (mirrored ? 0.18 : 0))
            flow.repeatCount = .infinity
            tip.add(flow, forKey: "travel")
        }
    }
}
