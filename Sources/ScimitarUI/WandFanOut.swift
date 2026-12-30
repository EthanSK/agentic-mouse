import CoreGraphics
import ScimitarKit
import SwiftUI

/// Ethan (2026-12-23): the outer cards shouldn't always "be showing taking up
/// screen space". While nobody is on the parent card, its actions share one
/// slim strip, "split into like three chunks or whatever". Going near it, they
/// "jello combine and all like move out to, like fan out essentially".
///
/// This is a picture only. What the wand selects comes from its own movement
/// and `WandRadialLayout`, so a card can be chosen before, during and after
/// the motion, and nothing here can change what a release does.
/// — Claude Opus 5.6
struct WandFanOut: Equatable {
    /// This action's piece of the closed strip, and its full card.
    let strip: WandWedge
    let card: WandWedge

    static let stripHeight: CGFloat = 30
    static let stripCorner: CGFloat = 8
    /// Between two pieces of one strip: close enough to read as one thing.
    static let seam: CGFloat = 3
    /// Height of the lone picture on a closed piece.
    static let pictureHeight: CGFloat = 20
    /// The bounce past fully open moves the whole group out together, never
    /// more than this.
    static let bounce: CGFloat = 6

    /// Where this action is drawn: 0 is the strip, 1 its card, and a little
    /// past either end is the spring settling.
    ///
    /// It slides out first and widens second. Doing both at once would push
    /// two actions of one group through each other on the way.
    func wedge(at openness: Double) -> WandWedge {
        guard openness.isFinite, openness != 1 else { return card }
        let t = max(0, min(1, openness))
        // The last YouTube card travels farther. Spread that motion over more
        // of the same spring so its leading edge never jumps ahead.
        let out = CGFloat(Self.slide(t, distance: card.outer - strip.outer)), wide = Self.widen(t)
        func mix(_ a: CGFloat, _ b: CGFloat, _ amount: CGFloat) -> CGFloat { a + (b - a) * amount }
        var result = card
        result.inner = mix(strip.inner, card.inner, out)
        result.outer = mix(strip.outer, card.outer, out)
        result.centerAngle = strip.centerAngle + (card.centerAngle - strip.centerAngle) * wide
        result.halfWidth = strip.halfWidth + (card.halfWidth - strip.halfWidth) * wide
        result.halfGap = mix(strip.halfGap, card.halfGap, CGFloat(wide))
        result.cornerRadius = mix(strip.cornerRadius, card.cornerRadius, out)
        let push = CGFloat(openness - t) * 45
        let shift = max(-Self.bounce / 2, min(Self.bounce, push))
        result.inner += shift
        result.outer += shift
        return result
    }

    private static func slide(_ t: Double, distance: CGFloat) -> Double {
        let duration = max(0.6, min(1, Double(distance) / 190))
        return 1 - pow(1 - min(1, t / duration), 3)
    }
    private static func widen(_ t: Double) -> Double { ramp(t, from: 0.4, to: 1) }

    /// 0 before `from`, 1 after `to`, smooth in between.
    static func ramp(_ t: Double, from: Double, to: Double) -> Double {
        let x = max(0, min(1, (t - from) / (to - from)))
        return x * x * (3 - 2 * x)
    }

    /// The closed piece's picture hands over to the card's words and picture.
    /// The words wait until the card is nearly wide enough to hold them, and
    /// the picture stays until they have started, so the card is never blank.
    static func pictureOpacity(at openness: Double) -> Double { 1 - ramp(openness, from: 0.5, to: 0.85) }
    static func labelOpacity(at openness: Double) -> Double { ramp(openness, from: 0.6, to: 0.95) }

    /// The parent whose actions are fanned out: the outlined card's own group,
    /// whether the outline is on the parent or already on one of its actions.
    /// Moving between them therefore never closes it. The centre only aims,
    /// so nothing opens until the wand really reaches a card.
    static func openParent(focus: PhysicalCell?, isActive: Bool, in layout: WandRadialLayout) -> PhysicalCell? {
        guard isActive, let focus else { return nil }
        if let index = layout.outerIndex(of: focus) { return layout.outer[index].parent }
        return layout.outer.contains { $0.parent == focus } ? focus : nil
    }

    /// Opening is soft and springy, over in about a third of a second. Closing
    /// is calmer. Ethan (2026-12-24): "when it goes from an outer widget back
    /// to the center, it just like jumps ... on the way out it seems to be more
    /// smooth. Well something just disappears". The words fade early in the
    /// fold, so the opening spring wiped them in about three frames. Nothing
    /// waits for either: a second change of mind turns it round where it is.
    static func animation(opening: Bool, reduceMotion: Bool) -> Animation? {
        let spring = opening ? opens : closes
        return reduceMotion ? nil : .interactiveSpring(response: spring.response, dampingFraction: spring.damping, blendDuration: 0)
    }

    static let opens = (response: 0.34, damping: 0.7)
    static let closes = (response: 0.5, damping: 0.95)
}

extension WandWheelGeometry {
    /// Outer card `index` with its piece of the closed strip. A parent's
    /// actions normally line up nearest first, then clockwise.
    func fanOut(at index: Int) -> WandFanOut {
        let card = outerWedge(at: index)
        guard let parent = layout.parentRingIndex(ofOuter: index) else { return WandFanOut(strip: card, card: card) }
        var group = layout.outerIndices(ofRing: parent).sorted {
            layout.outer[$0].layer != layout.outer[$1].layer ? layout.outer[$0].layer < layout.outer[$1].layer : $0 < $1
        }
        // Ethan wants the minimised Undo and Redo arrows pointing outwards.
        // Clockwise runs right to left below the centre. Only swap their
        // folded slots, so Undo still opens nearer the ring. — GPT-6.3 Astra
        if layout.ring[parent] == .keysModeEntry, group.count == 2,
           layout.outer[group[0]].cell == .wandUndo, layout.outer[group[1]].cell == .wandRedo,
           cos(layout.angle(at: parent)) < 0 {
            group.reverse()
        }
        let inner = WandWheelMetrics.outerLayerInner
        let outer = inner + WandFanOut.stripHeight
        // The strip as a whole keeps the wheel's ordinary gap to its
        // neighbours; only the seams inside it are finer.
        let seam = WandFanOut.seam / 2
        let inset = Double((WandWheelMetrics.gap / 2 - seam) / inner)
        let width = (layout.sectorWidth - 2 * inset) / Double(max(1, group.count))
        let place = Double(group.firstIndex(of: index) ?? 0)
        let strip = WandWedge(
            centerAngle: layout.angle(at: parent) - layout.sectorWidth / 2 + inset + width * (place + 0.5),
            halfWidth: width / 2, inner: inner, outer: outer, halfGap: seam, cornerRadius: WandFanOut.stripCorner)
        return WandFanOut(strip: strip, card: card)
    }

    /// Everywhere this card is drawn from strip to card, bounce included.
    func fanBounds(at index: Int) -> CGRect {
        let fan = fanOut(at: index)
        // The pieces move out before they widen. A corner can travel
        // outside BOTH end shapes, especially on Utility. Cover the whole
        // swept sector with its two edge rays and any compass points inside.
        // That also avoids rebuilding two sampled outlines for every frame.
        let start = min(fan.strip.centerAngle - fan.strip.halfWidth, fan.card.centerAngle - fan.card.halfWidth)
        let end = max(fan.strip.centerAngle + fan.strip.halfWidth, fan.card.centerAngle + fan.card.halfWidth)
        let inner = min(fan.strip.inner, fan.card.inner) - WandFanOut.bounce / 2
        let outer = max(fan.strip.outer, fan.card.outer) + WandFanOut.bounce
        var frame = CGRect.null
        func include(_ angle: Double) {
            let ray = WandWedge.radial(angle)
            for radius in [inner, outer] {
                let point = CGPoint(x: center.x + radius * ray.x, y: center.y + radius * ray.y)
                frame = frame.union(CGRect(origin: point, size: .zero))
            }
        }
        include(start)
        include(end)
        let step = Double.pi / 2
        var angle = ceil(start / step) * step
        while angle < end { include(angle); angle += step }
        return frame.insetBy(dx: -2, dy: -2)
    }
}
