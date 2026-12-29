import CoreGraphics
import Foundation
import QuartzCore

/// Ethan's “creepy crawlies” live in the ivy, not in the control layout.
/// A short cycle of poses on one small sheet lets Core Animation articulate
/// the body as it walks. Each animal stays inside its own third of the rim.
enum WandIvyVisitor: CaseIterable, Sendable {
    case treeSnake, morpho, inchworm, jumpingSpider, ladybird

    static func encounter(after last: [Self] = []) -> [Self] {
        // A gliding animal, one that flits and one that walks. Randomise the
        // latter two and the compass bearing each time the HUD opens.
        let flier: Self = Bool.random() ? .morpho : .jumpingSpider
        var walker: Self = Bool.random() ? .inchworm : .ladybird
        if [.treeSnake, flier, walker] == last {
            walker = walker == .ladybird ? .inchworm : .ladybird
        }
        return [.treeSnake, flier, walker]
    }

    var size: CGSize {
        switch self {
        case .treeSnake: return CGSize(width: 100, height: 34)
        case .morpho: return CGSize(width: 32, height: 40)
        case .inchworm: return CGSize(width: 36, height: 26)
        case .jumpingSpider: return CGSize(width: 28, height: 28)
        case .ladybird: return CGSize(width: 24, height: 24)
        }
    }

    private var frames: Int {
        switch self {
        case .treeSnake: return 36
        case .morpho: return 14
        case .inchworm: return 22
        case .jumpingSpider: return 12
        case .ladybird: return 1
        }
    }

    // The atlas for the ladybird already belongs to Wand Receiver. The other
    // four sheets are shared by all displays and built once on a worker.
    static let sheets: [Self: CGImage] = {
        var result: [Self: CGImage] = [:]
        for visitor in allCases where visitor != .ladybird {
            result[visitor] = visitor.render()
        }
        return result
    }()

    func tile(_ index: Int) -> CGRect {
        let width = 1 / CGFloat(frames)
        return CGRect(x: CGFloat(index % frames) * width, y: 0, width: width, height: 1)
    }

    /// Return the speed along the vine to zero between hops. Inchworm feet
    /// plant in alternation. A morpho darts, alights and slowly folds its wings.
    private func stride(_ t: Double) -> (along: Double, away: Double, pose: Double) {
        let cycle = 2 * Double.pi * t
        switch self {
        case .treeSnake:
            return (t, 2 * sin(cycle * 3), 6 * t)
        case .morpho:
            let beat = t * 4, f = beat - floor(beat)
            let u = min(1, f / 0.61)
            let flap = f < 0.61 ? u * 4 : 4 + (f - 0.61) / 0.39
            return ((floor(beat) + u * u * (3 - 2 * u)) / 4, 10 * sin(.pi * u), flap)
        case .inchworm:
            // Advance a half-body per beat, holding one end on the stalk.
            let beats = 14.0
            return (t - sin(cycle * beats * 2) / (4 * .pi * beats), 1.5 * sin(3 * cycle), t * beats)
        case .jumpingSpider:
            let beat = t * 9, f = beat - floor(beat)
            let u = min(1, f / 0.46)
            return ((floor(beat) + u * u * (3 - 2 * u)) / 9, 6 * sin(.pi * u), u)
        case .ladybird:
            return (t + 0.013 * sin(5 * cycle), 2.3 * sin(3 * cycle), 0)
        }
    }

    /// Prepared once per opening. No display callbacks or changes on hover.
    func journey(from angle: Double, clockwise: Bool, start: Double) -> CAAnimationGroup {
        let centre = WandWheelMetrics.wheelSize / 2
        let rim = WandWheelMetrics.outerRadius + WandWheelMetrics.gap / 2
        let direction = clockwise ? 1.0 : -1.0
        let duration: Double
        let distance: Double
        switch self {
        case .treeSnake: (duration, distance) = (6.6, 407)
        case .morpho: (duration, distance) = (7.2, 368)
        case .inchworm: (duration, distance) = (9.8, 196)
        case .jumpingSpider: (duration, distance) = (6.3, 306)
        case .ladybird: (duration, distance) = (8, 338)
        }
        let steps = Int(duration * 30)
        var places = [NSValue](), headings = [NSNumber](), tiles = [NSValue]()
        for i in 0...steps {
            let gait = stride(Double(i) / Double(steps))
            let theta = angle + direction * (gait.along - 0.5) * distance / rim
            let radius = rim + gait.away
            places.append(NSValue(point: CGPoint(x: centre + radius * sin(theta), y: centre + radius * cos(theta))))
            let heading = -theta + (clockwise ? 0 : .pi) - (self == .ladybird ? .pi / 2 : 0)
            headings.append(NSNumber(value: heading))
            if frames > 1 { tiles.append(NSValue(rect: tile(Int(gait.pose * Double(frames))))) }
        }
        func track(_ key: String, _ samples: [Any]) -> CAKeyframeAnimation {
            let motion = CAKeyframeAnimation(keyPath: key)
            motion.values = samples
            motion.duration = duration
            return motion
        }
        let fade = track("opacity", [0, 1, 1, 0])
        fade.keyTimes = [0, 0.045, 0.94, 1]
        var tracks = [track("position", places), track("transform.rotation.z", headings), fade]
        if frames > 1 {
            let flip = track("contentsRect", tiles)
            flip.calculationMode = .discrete
            tracks.append(flip)
        }
        let journey = CAAnimationGroup()
        journey.animations = tracks
        journey.duration = duration + (self == .treeSnake ? 2.1 : 4.4)
        journey.repeatCount = .infinity
        journey.beginTime = start
        return journey
    }

    private func render() -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(size.width) * frames * 2,
            height: Int(size.height) * 2, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        let ink = VisitorInk(context: context)
        context.scaleBy(x: 2, y: 2)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        for frame in 0..<frames {
            context.saveGState()
            context.translateBy(x: (CGFloat(frame) + 0.5) * size.width, y: size.height / 2)
            let phase = 2 * Double.pi * Double(frame) / Double(frames)
            switch self {
            case .treeSnake: ink.snake(phase)
            case .morpho: ink.butterfly(phase)
            case .inchworm: ink.caterpillar(phase)
            case .jumpingSpider: ink.spider(phase)
            case .ladybird: break
            }
            context.restoreGState()
        }
        return context.makeImage()
    }
}

private struct VisitorInk {
    let context: CGContext

    func pigment(_ rgb: Int) -> CGColor {
        CGColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    func dot(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ rgb: Int) {
        context.setFillColor(pigment(rgb))
        context.fillEllipse(in: CGRect(x: x - w, y: y - h, width: w * 2, height: h * 2))
    }

    func stroke(_ xy: [(Double, Double)], _ width: Double, _ rgb: Int) {
        context.setStrokeColor(pigment(rgb))
        context.setLineWidth(width)
        context.addLines(between: xy.map { CGPoint(x: $0.0, y: $0.1) })
        context.strokePath()
    }

    /// A travelling bend runs back down the body at its forward speed. Saddle
    /// markings stay attached to the scales as the wave reaches the thin tail.
    func snake(_ phase: Double) {
        func y(_ x: Double) -> Double {
            let bend = x * 2 * .pi / 68 + phase
            return 6.8 * sin(bend) + 1.1 * sin(2 * bend + 0.85) - x*x / 657
        }
        // Offset along the local normal so a steep bend stays as thick as
        // the straight section. Taper both ends and keep the scales attached.
        var left = [(Double, Double)](), right = [(Double, Double)]()
        for i in 0...80 {
            let x = Double(i) - 44, h = y(x)
            let radius = 0.35 + 3.55 * min(1, pow(Double(i) / 32, 0.78)) - 0.8 * max(0, (x - 26) / 10)
            let slope = (y(x + 0.5) - y(x - 0.5))
            let dy = radius / hypot(1, slope), dx = -slope * dy
            left.append((x + dx, h + dy))
            right.append((x - dx, h - dy))
        }
        func skin(_ high: Double, _ low: Double, _ rgb: Int) {
            func point(_ index: Int, _ f: Double) -> CGPoint {
                let a = left[index], b = right[index]
                return CGPoint(x: a.0 + (b.0 - a.0) * f, y: a.1 + (b.1 - a.1) * f)
            }
            let outline = left.indices.map { point($0, high) } + left.indices.reversed().map { point($0, low) }
            context.setFillColor(pigment(rgb))
            context.addLines(between: outline)
            context.fillPath()
        }
        skin(-0.07, 1.15, 0x081e1a)
        skin(0, 0.96, 0xeabe52)
        skin(0.035, 0.86, 0x116045)
        skin(0.10, 0.65, 0x269b71)
        skin(0.17, 0.39, 0x75d995)
        for i in 5...79 {
            let a = left[i], b = right[i]
            let h = (a.0 * 0.6 + b.0 * 0.4, a.1 * 0.6 + b.1 * 0.4)
            if i % 10 == 5 {
                let thickness = min(1, Double(i) / 32)
                stroke([a, h, b], 2.95 * thickness, 0x083936)
                stroke([a, h, b], 1.22 * thickness, 0xffca4b)
            } else if i % 2 == 0 { dot(h.0, h.1, 0.5, 0.54, 0xa6db91) }
        }
        context.translateBy(x: 36, y: y(36))
        context.rotate(by: atan2(y(37) - y(35), 2))
        let flick = 4.6 * pow(max(0, cos(phase * 2)), 4)
        if flick > 0.2 {
            stroke([(4, 0), (6 + flick, 0), (7 + flick, 1.3)], 0.85, 0xff7856)
            stroke([(6 + flick, 0), (7 + flick, -1.3)], 0.85, 0xff7856)
        }
        dot(1, -0.35, 6.2, 4.8, 0x0c241e)
        dot(1, 0.25, 5.7, 4.1, 0x24845a)
        dot(1, 0.6, 4.2, 1.9, 0x55b97b)
        dot(-0.6, 0.9, 1.6, 0.6, 0xa2eca3)
        for side in [-1.0, 1.0] {
            dot(2.7, side * 2.65, 1.4, 1.2, 0xffd545)
            dot(3, side * 2.65, 0.52, 1, 0x1c1815)
            dot(5.4, side, 0.42, 0.3, 0x113733)
        }
    }

    func butterfly(_ phase: Double) {
        for side in [-1.0, 1.0] {
            context.saveGState()
            context.scaleBy(x: 1, y: side * (0.14 + 0.86 * (0.5 + 0.5 * cos(phase))))
            // Scalloped dark margins around translucent blue cells.
            dot(-4.3, 6.9, 6.3, 6.6, 0x081727)
            let wing = CGMutablePath()
            wing.move(to: .zero)
            wing.addCurve(to: CGPoint(x: 10, y: 18), control1: CGPoint(x: -9, y: 11),
                          control2: CGPoint(x: 1, y: 17))
            wing.addCurve(to: CGPoint(x: 3, y: 0), control1: CGPoint(x: 15, y: 16),
                          control2: CGPoint(x: 7, y: 3))
            context.addPath(wing)
            context.setFillColor(pigment(0x081727))
            context.fillPath()
            dot(-4.1, 6.2, 5.1, 5.4, 0x2569bf)
            dot(-3.4, 5.7, 4, 4.2, 0x48c7ff)
            for i in 0...5 {
                let x = Double(i) * 2.05 - 1.8
                let y = 12.9 + x * 0.4 - 0.069 * (x - 3) * (x - 3)
                stroke([(1, 1), (x, y)], 2.05, 0x2060ab)
                stroke([(1, 1), (x, y * 0.8)], 1.55, 0x3fcdff)
                stroke([(1, 1), (x, y * 0.48)], 1.2, 0xbdfbff)
                dot(x, y + 1.6, 0.62, 0.69, 0xd2f8ff)
            }
            dot(-6.2, 9.1, 1.45, 1.4, 0x112e49)
            dot(-6.2, 9.1, 0.7, 0.6, 0xffde7b)
            context.restoreGState()
            stroke([(3, 0), (7, side * 1.5), (9, side * 4.1)], 0.65, 0x182440)
        }
        dot(-0.8, 0, 7.8, 1.5, 0x081523)
        dot(1.9, 0.4, 2.6, 0.6, 0xbce3ef)
    }

    func caterpillar(_ phase: Double) {
        let bunch = 0.5 - 0.5 * cos(phase)
        let reach = 11 - 7 * bunch
        for i in 0...10 {
            let part = Double(i) / 10
            let x = (2 * part - 1) * reach
            let y = -5 + sin(.pi * part) * (1 + 8.6 * bunch)
            let r = 2.7 - 0.38 * cos(part * 2 * .pi)
            if i < 2 || i > 7 { stroke([(x, y), (x - 0.4, y - 3.8)], 1.2, 0x371f0f) }
            dot(x, y, r, r + 0.65, 0x193812)
            dot(x, y + 0.45, r * 0.86, r, i % 3 == 0 ? 0xfacf41 : 0x99ca28)
            dot(x - 0.3, y + 1.7, 0.65, 0.5, 0xf8ffb3)
            dot(x, y - 0.65, 0.55, 0.62, 0x422a04)
        }
        dot(reach + 0.8, -4.8, 2.7, 3, 0x652d11)
        dot(reach + 1.1, -4.1, 2.2, 2.3, 0xeb8236)
        dot(reach + 2.1, -4.1, 0.75, 0.84, 0x301911)
    }

    func spider(_ phase: Double) {
        for side in [-1.0, 1.0] {
            for leg in 0..<4 {
                let x = Double(leg) * 2.25 - 3.4
                let pull = sin(phase + Double(leg) * .pi) * side
                let knee = (x * 1.95 + pull, side * (8.0 - 0.25 * x * x))
                let foot = (x * 2.87 + 1.7 * pull, side * (10.8 - 0.43 * x * x))
                stroke([(x, 0), knee, foot], 1.75, 0x1c1314)
                stroke([knee, ((knee.0 + foot.0) / 2, (knee.1 + foot.1) / 2)], 1.25, 0xe29e59)
            }
        }
        dot(-3.2, 0, 5.2, 4.1, 0x211716)
        dot(-4, 0, 3.5, 3, 0xb5431e)
        dot(-4.5, 0.4, 2.6, 1.55, 0xffaf49)
        dot(3, 0, 4.8, 4.1, 0x17181d)
        for side in [-1.0, 1.0] {
            dot(4.8, side * 1.9, 1.5, 1.4, 0x24626a)
            dot(5.3, side * 1.9, 0.62, 0.68, 0xb7fffc)
        }
    }
}
