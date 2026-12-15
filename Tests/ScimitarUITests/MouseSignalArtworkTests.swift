import AppKit
import QuartzCore
import XCTest
@testable import ScimitarUI

@MainActor
final class MouseSignalArtworkTests: XCTestCase {
    func testReducedMotionPowerAndVisibilityIndependentlyStopMotion() {
        for visible in [false, true] {
            for reduce in [false, true] {
                for lowPower in [false, true] {
                    XCTAssertEqual(MouseSignalView.shouldAnimate(visible: visible, reduceMotion: reduce, lowPower: lowPower),
                                   visible && !reduce && !lowPower)
                }
            }
        }
    }

    func testDecorationHasNoInputOwnershipOrDetachedWork() {
        let view = MouseSignalView(frame: NSRect(x: 0, y: 0, width: 600, height: 102))
        view.configure(leftConnected: true, rightConnected: true)
        XCTAssertNil(view.hitTest(NSPoint(x: 180, y: 51)))
        XCTAssertFalse(view.isAccessibilityElement())
        XCTAssertEqual(view.animatedSideCount, 0)
    }

    func testActiveAndStaticStatesKeepBothMousePlatesAndStatusClear() throws {
        for mirrored in [false, true] {
            let bank = MouseSignalBank(mirrored: mirrored)
            func update(width: CGFloat = 600, animate: Bool = true, dark: Bool = false) {
                bank.update(in: CGRect(x: 0, y: 0, width: width, height: 102), scale: 2,
                            dark: dark, contrast: dark, animate: animate)
            }
            update()
            XCTAssertFalse(bank.isAnimating)
            bank.connected = true
            update()
            let gradient = bank.gradient
            let change = try XCTUnwrap(gradient.animation(forKey: "spectrum") as? CAKeyframeAnimation)
            XCTAssertTrue(change.autoreverses)
            XCTAssertTrue(change.repeatCount.isInfinite)
            let colours = try XCTUnwrap(change.values as? [[CGColor]])
            XCTAssertGreaterThan(colours.count, 2)
            XCTAssertNotEqual(colours.first, colours.last)
            let layers = try XCTUnwrap(gradient.mask?.sublayers)
            let travellers = layers.filter { $0.animation(forKey: "travel") != nil }
            XCTAssertEqual(travellers.count, 3)
            let start = try XCTUnwrap(travellers.first?.animation(forKey: "travel")?.beginTime)
            for width: CGFloat in [560, 600, 720, 600] {
                update(width: width, dark: width == 600)
                XCTAssertTrue(bank.isAnimating)
                XCTAssertEqual(gradient.frame.minX, mirrored ? width / 2 + 39 : 154, accuracy: 0.1)
                XCTAssertEqual(gradient.frame.maxX, mirrored ? width - 154 : width / 2 - 39, accuracy: 0.1)
                for tip in travellers {
                    let flight = try XCTUnwrap(tip.animation(forKey: "travel") as? CAAnimationGroup)
                    XCTAssertEqual(flight.beginTime, start)
                    XCTAssertTrue(flight.repeatCount.isInfinite)
                    XCTAssertEqual((flight.animations as? [CAKeyframeAnimation])?.compactMap(\.keyPath), ["position", "opacity"])
                }
            }
            update(animate: false)
            XCTAssertNil(gradient.animationKeys())
            XCTAssertTrue(travellers.allSatisfy { $0.animationKeys() == nil && $0.opacity == 0 })
            XCTAssertFalse(gradient.isHidden)
            update()
            XCTAssertTrue(bank.isAnimating)
            bank.connected = false
            update()
            XCTAssertFalse(bank.isAnimating)
            XCTAssertTrue(travellers.allSatisfy { $0.animationKeys() == nil })
        }
    }
}

extension MouseSignalArtworkTests {
    func testEdgeLightsTravelAroundBothGridsWithoutMovingTheirKeys() throws {
        for part in [MouseEdgeLighting.Part.razer, .corsair, .dial] {
            let edge = MouseEdgeLighting(part)
            let initial = CGPoint(x: 93, y: 75)
            edge.update(center: initial, scale: 2, dark: true, animate: true)
            let track = try XCTUnwrap(edge.layer.mask?.sublayers?.last as? CAShapeLayer)
            let light = try XCTUnwrap(edge.layer.sublayers?.first as? CAGradientLayer)
            let path = try XCTUnwrap(track.path)
            let maskCentre = CGPoint(x: edge.layer.bounds.midX, y: edge.layer.bounds.midY)
            XCTAssertEqual(edge.layer.position, initial)
            XCTAssertEqual(light.position, maskCentre)
            XCTAssertEqual(path.boundingBoxOfPath.width, part == .dial ? 68 : 133)
            XCTAssertEqual(path.boundingBoxOfPath.height, part == .dial ? 68 : 105)
            XCTAssertNotNil(track.shadowPath)
            XCTAssertTrue(track.fillColor == nil)
            XCTAssertGreaterThan(track.shadowOpacity, 0)
            XCTAssertEqual(light.type, .conic)
            let colors = try XCTUnwrap(light.colors as? [CGColor])
            XCTAssertEqual(colors.first, colors.last)
            XCTAssertEqual(colors.count, light.locations?.count)
            XCTAssertGreaterThan(colors.count, 4)
            XCTAssertTrue(edge.layer.animationKeys() == nil)
            XCTAssertTrue(track.animationKeys() == nil)
            let sweep = try XCTUnwrap(light.animation(forKey: "sweep") as? CABasicAnimation)
            XCTAssertEqual(sweep.keyPath, "transform.rotation.z")
            XCTAssertEqual(sweep.autoreverses, part == .dial)
            XCTAssertTrue(sweep.repeatCount.isInfinite)
            let turn = try XCTUnwrap(sweep.toValue as? Double)
            if part == .dial {
                XCTAssertLessThan(abs(turn), .pi)
            } else {
                XCTAssertEqual(turn, (part == .razer ? 2 : -2) * Double.pi, accuracy: 0.0001)
            }
            let pulse = try XCTUnwrap(light.animation(forKey: "glow") as? CABasicAnimation)
            XCTAssertTrue(pulse.repeatCount.isInfinite)
            XCTAssertTrue(pulse.autoreverses)
            XCTAssertNotEqual(sweep.duration, pulse.duration)
            edge.update(center: CGPoint(x: 300, y: 75), scale: 1, dark: false, animate: true)
            XCTAssertTrue(sweep === light.animation(forKey: "sweep"))
            XCTAssertNotEqual(light.colors as? [CGColor], colors)
            XCTAssertEqual(track.contentsScale, 1)
            XCTAssertEqual(edge.layer.position.x, 300)
            edge.update(center: initial, scale: 1, dark: false, animate: false)
            XCTAssertTrue(edge.layer.isHidden)
            XCTAssertNil(light.animationKeys())
            edge.update(center: initial, scale: 1, dark: false, animate: true)
            XCTAssertFalse(edge.layer.isHidden)
            XCTAssertNotNil(light.animation(forKey: "sweep"))
        }
    }
}
