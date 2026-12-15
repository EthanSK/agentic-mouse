import AppKit
import QuartzCore

/// Ethan wants visible light moving around the hardware between clicks. The glow
/// stays outside each button grid and the dial, never over the labels. — GPT-6.3 Astra
@MainActor
final class MouseEdgeLighting {
    enum Part { case razer, corsair, dial }

    let layer = CALayer()
    private let light = CAGradientLayer()
    private let rim = CAShapeLayer()
    private let halo = CAShapeLayer()
    private let part: Part
    private var darkAppearance: Bool?
    private var backingScale: CGFloat = 0
    private var running: Bool { light.animation(forKey: "sweep") != nil }

    init(_ part: Part) {
        self.part = part
        layer.isHidden = true
        let field = CALayer()
        layer.mask = field
        field.sublayers = [halo, rim]
        for stroke in [rim, halo] {
            stroke.fillColor = nil
            stroke.strokeColor = NSColor.white.cgColor
        }
        rim.lineWidth = part == .dial ? 2.6 : 3.0
        halo.lineWidth = part == .dial ? 4.5 : 6.5
        halo.opacity = 0.33
        rim.shadowColor = NSColor.white.cgColor
        rim.shadowOpacity = 1
        rim.shadowOffset = .zero
        rim.shadowRadius = part == .dial ? 4 : 8
        light.type = .conic
        light.startPoint = CGPoint(x: 0.5, y: 0.5)
        light.endPoint = CGPoint(x: 0.5, y: 0)
        light.locations = [0, 0.13, 0.24, 0.34, 0.49, 0.58, 0.68, 0.84, 1]
        layer.addSublayer(light)
    }

    func update(center: CGPoint, scale: CGFloat, dark: Bool, animate: Bool) {
        guard animate else {
            layer.isHidden = true
            light.removeAllAnimations()
            return
        }
        layer.isHidden = false
        layer.position = center
        if backingScale != scale || layer.bounds.isEmpty {
            backingScale = scale
            let dial = part == .dial
            let frame = CGRect(origin: .zero, size: dial ? CGSize(width: 86, height: 86) : CGSize(width: 176, height: 148))
            layer.bounds = frame
            layer.mask?.frame = frame
            let outline = frame.insetBy(dx: dial ? 9 : 21.5, dy: dial ? 9 : 21.5)
            let radius: CGFloat = dial ? 34 : 22
            let track = CGPath(roundedRect: outline, cornerWidth: radius, cornerHeight: radius, transform: nil)
            for stroke in [rim, halo] {
                stroke.frame = frame
                stroke.contentsScale = scale
                stroke.path = track
            }
            // A fixed, precomputed light spill lets Core Animation move colour
            // over the edge without recalculating a blur from the keys.
            rim.shadowPath = track.copy(strokingWithWidth: dial ? 7 : 17, lineCap: .round, lineJoin: .round, miterLimit: 1)
            let side = ceil(hypot(frame.width, frame.height))
            light.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            light.position = CGPoint(x: frame.midX, y: frame.midY)
            light.contentsScale = scale
        }
        if darkAppearance != dark {
            darkAppearance = dark
            let palette: [Int] = switch part {
            case .razer: dark ? [0x45faff, 0x7469ff, 0x37ffc1] : [0x0087c8, 0x6245ff, 0x00a58d]
            case .corsair: dark ? [0xff7ee2, 0x796dff, 0xff9b72] : [0xdd3799, 0x5a3ae2, 0xde523f]
            case .dial: dark ? [0x9beaff, 0xab73ff, 0x55bcff] : [0x1889df, 0x9b46d9, 0x1765d3]
            }
            func color(_ i: Int, _ alpha: CGFloat) -> CGColor {
                let c = palette[i]
                return NSColor(srgbRed: CGFloat(c >> 16) / 255, green: CGFloat((c >> 8) & 255) / 255,
                               blue: CGFloat(c & 255) / 255, alpha: alpha).cgColor
            }
            let peak = dark ? NSColor.white.cgColor : color(0, 1)
            light.colors = [color(1, 0.09), color(1, 0.55), color(0, 1), peak, color(0, 0.07),
                            color(1, 0.24), color(2, 0.96), color(1, 0.76), color(1, 0.09)]
        }
        guard !running else { return }
        let sweep = CABasicAnimation(keyPath: "transform.rotation.z")
        // The dial rocks between the banks like a pointer. A full spin here
        // would suggest that a connected mouse is waiting to finish loading.
        sweep.fromValue = part == .dial ? -1.35 : 0
        sweep.toValue = part == .dial ? 1.35 : (part == .razer ? 2 : -2) * Double.pi
        sweep.autoreverses = part == .dial
        sweep.timingFunction = CAMediaTimingFunction(name: part == .dial ? .easeInEaseOut : .linear)
        sweep.duration = part == .dial ? 2.1 : part == .razer ? 4.8 : 5.6
        sweep.repeatCount = .infinity
        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.fromValue = 0.66
        pulse.toValue = 1.0
        pulse.autoreverses = true
        pulse.duration = part == .dial ? 1.45 : part == .razer ? 1.8 : 2.3
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        pulse.repeatCount = .infinity
        light.add(sweep, forKey: "sweep")
        light.add(pulse, forKey: "glow")
    }
}
