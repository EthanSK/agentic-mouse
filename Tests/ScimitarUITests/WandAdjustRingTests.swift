import AppKit
import ScimitarKit
@testable import ScimitarUI
import SwiftUI
import XCTest

final class WandAdjustRingTests: XCTestCase {
    private let card = PhysicalCell(rawValue: 4)!

    func testAdjustingRingIsVisiblyDistinctFromNavigationAndArming() {
        XCTAssertNotEqual(WandAdjustRingStyle.dash, ModeHUDPointerFocusMetrics.armedDash,
                          "a ratchet, not the armed dashes")
        XCTAssertFalse(WandAdjustRingStyle.dash.isEmpty, "never the solid navigation outline")
        XCTAssertGreaterThan(WandAdjustRingStyle.lineWidth, ModeHUDPointerFocusMetrics.lineWidth)
        XCTAssertEqual(WandAdjustRingStyle.dash.reduce(0, +), WandAdjustRingStyle.dashPeriod)
    }

    func testEachSentDetentMovesTheRatchetExactlyOneNotchInItsDirection() {
        XCTAssertEqual(WandAdjustRingStyle.dashPhase(netSteps: 0), 0)
        XCTAssertEqual(WandAdjustRingStyle.dashPhase(netSteps: 1), WandAdjustRingStyle.dashPeriod)
        XCTAssertEqual(WandAdjustRingStyle.dashPhase(netSteps: -2), -2 * WandAdjustRingStyle.dashPeriod)
        XCTAssertLessThan(WandAdjustRingStyle.rippleOffset(lastStepWasUp: true), 0, "up pulses toward the top")
        XCTAssertGreaterThan(WandAdjustRingStyle.rippleOffset(lastStepWasUp: false), 0)
        XCTAssertEqual(WandAdjustRingStyle.rippleOffset(lastStepWasUp: nil), 0)
    }

    func testReduceMotionKeepsTheInformationButRemovesEveryMotion() {
        let stepped = ModeHUDWheelAdjustment(pull: -0.4, netSteps: 2, sentSteps: 2, lastStepWasUp: true)
        XCTAssertNil(WandAdjustRingStyle.notchAnimation(reduceMotion: true))
        XCTAssertNil(WandAdjustRingStyle.stretchAnimation(reduceMotion: true))
        XCTAssertNil(WandAdjustRingStyle.rippleAnimation(reduceMotion: true))
        XCTAssertFalse(WandAdjustRingStyle.showsRipple(stepped, reduceMotion: true))
        XCTAssertNotNil(WandAdjustRingStyle.notchAnimation(reduceMotion: false))
        XCTAssertTrue(WandAdjustRingStyle.showsRipple(stepped, reduceMotion: false))
        XCTAssertFalse(WandAdjustRingStyle.showsRipple(ModeHUDWheelAdjustment(), reduceMotion: false),
                       "no pulse before anything is sent")
    }

    func testAdjustmentNeverCarriesNavigationPull() {
        let focus = ModeHUDPointerFocus(cell: card, pullX: 0.8, pullY: -0.6,
                                        adjustment: ModeHUDWheelAdjustment(pull: 0.3))
        XCTAssertEqual(focus.pullX, 0)
        XCTAssertEqual(focus.pullY, 0)
        XCTAssertTrue(focus.isArmed)
        XCTAssertEqual(ModeHUDWheelAdjustment(pull: 4, netSteps: 5_000, sentSteps: -3).pull, 1)
        XCTAssertNil(ModeHUDWheelAdjustment(sentSteps: 0, lastStepWasUp: true).lastStepWasUp)
    }

    func testAdjustmentUpdatesStayOnTheFocusOnlyPathSoThePanelNeverReflows() {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoAdjustIconProvider())
        XCTAssertFalse(model.apply(snapshot(focus: ModeHUDPointerFocus(cell: card, isArmed: true))))
        for adjustment in [
            ModeHUDWheelAdjustment(),
            ModeHUDWheelAdjustment(pull: -0.5),
            ModeHUDWheelAdjustment(pull: 0.3, netSteps: 1, sentSteps: 1, lastStepWasUp: true),
            ModeHUDWheelAdjustment(pull: 0.1, netSteps: -1, sentSteps: 3, lastStepWasUp: false),
        ] {
            XCTAssertTrue(model.apply(snapshot(focus: ModeHUDPointerFocus(cell: card, adjustment: adjustment))),
                          "adjustment feedback must not remeasure or reposition the HUD")
            XCTAssertEqual(model.pointerFocus?.adjustment, adjustment)
        }
        XCTAssertTrue(model.apply(snapshot(focus: nil)), "release clears it on the same cheap path")
        XCTAssertNil(model.pointerFocus)
    }

    @MainActor
    func testEveryOutlineStateRendersInTheSameFrame() throws {
        let states: [ModeHUDPointerFocus?] = [
            nil,
            ModeHUDPointerFocus(cell: card, pullX: 0.6),
            ModeHUDPointerFocus(cell: card, isArmed: true),
            ModeHUDPointerFocus(cell: card, adjustment: ModeHUDWheelAdjustment(pull: -0.9)),
            ModeHUDPointerFocus(cell: card, adjustment: ModeHUDWheelAdjustment(pull: 0.4, netSteps: 3, sentSteps: 3, lastStepWasUp: true)),
        ]
        var sizes: [CGSize] = []
        var images: [NSImage] = []
        for focus in states {
            let model = ModeHUDViewModel(source: .wand, appIconProvider: NoAdjustIconProvider())
            model.apply(snapshot(focus: focus))
            let renderer = ImageRenderer(content: ModeHUDView(model: model))
            renderer.scale = 1
            let image = try XCTUnwrap(renderer.nsImage)
            sizes.append(image.size)
            images.append(image)
        }
        XCTAssertEqual(Set(sizes.map { "\($0.width)x\($0.height)" }).count, 1,
                       "no outline state may change HUD geometry: \(sizes)")
        if let destination = ProcessInfo.processInfo.environment["WAND_WHEEL_VISUAL_OUTPUT"],
           let cardSize = sizes.first {
            let gap: CGFloat = 20
            let preview = NSImage(size: CGSize(width: cardSize.width * 3 + gap * 4,
                                               height: cardSize.height * 2 + gap * 3))
            preview.lockFocus()
            NSColor.black.setFill()
            NSRect(origin: .zero, size: preview.size).fill()
            for (index, image) in images.enumerated() {
                let x = gap + CGFloat(index % 3) * (cardSize.width + gap)
                let y = preview.size.height - gap - CGFloat(index / 3 + 1) * cardSize.height - CGFloat(index / 3) * gap
                image.draw(in: NSRect(origin: CGPoint(x: x, y: y), size: cardSize))
            }
            preview.unlockFocus()
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(preview.tiffRepresentation)))
            let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            try png.write(to: URL(fileURLWithPath: destination))
        }
    }

    private func snapshot(focus: ModeHUDPointerFocus?) -> ModeHUDSnapshot {
        ModeHUDSnapshot(
            isActive: true,
            modeTitle: "Codex mode",
            source: .wand,
            selection: nil,
            legend: AppSpecificTarget.codex.definition.legend,
            accent: CodexMode.accent,
            footerTitle: "Codex mode",
            presentationStyle: .boldOpaque,
            showsOnAllDisplays: true,
            pointerFocus: focus
        )
    }
}

/// Ethan (2026-12-24): "I don't like the arrow animation when I scroll up and
/// down". These replay the real step tracker, so the arrows are judged on what
/// the wand actually sends. Set WAND_ARROW_OUTPUT to a directory to keep a strip
/// of Volume moving up and back down.
/// — Claude Opus 5.6
final class WandAdjustArrowFlowTests: XCTestCase {
    /// One card held while the wand moves, reported exactly as the HUD gets it.
    private struct Hold {
        var tracker = WandAdjustDetentTracker()
        var sent = 0, net = 0
        var lastUp: Bool?

        /// Negative is up. Returns the new state and whether a step was sent.
        mutating func move(_ degrees: Double) -> (state: ModeHUDWheelAdjustment, stepped: Bool) {
            let steps = tracker.apply(deltaY: degrees)
            for step in steps {
                sent += 1
                net += step == .physicalUp ? 1 : -1
                lastUp = step == .physicalUp
            }
            return (ModeHUDWheelAdjustment(pull: tracker.progress, netSteps: net, sentSteps: sent, lastStepWasUp: lastUp), !steps.isEmpty)
        }
    }

    private func glyphs(_ arrow: WandAdjustArrowFlow.Arrow, reduceMotion: Bool = false) -> [WandAdjustArrowFlow.Glyph] {
        WandAdjustArrowFlow.glyphs(arrow, isHeld: true, increasedContrast: false, reduceMotion: reduceMotion)
    }

    /// What the eye sees of one arrow at a resting place `at` points outward.
    private func ink(_ glyphs: [WandAdjustArrowFlow.Glyph], at place: CGFloat) -> Double {
        glyphs.reduce(0) { $0 + $1.opacity * Double(max(0, 1 - abs($1.offset - place) / 4)) }
    }

    func testMovingOneWayNeverLightsTheOtherArrow() {
        for up in [true, false] {
            var hold = Hold()
            for _ in 0..<700 {
                let state = hold.move(up ? -0.1 : 0.1).state
                let arrows = WandAdjustArrowFlow.arrows(for: state)
                let other = up ? arrows.positive : arrows.negative
                XCTAssertEqual(other.light, 0, accuracy: 1e-9, "the old flicker after every step")
                XCTAssertEqual(other.travel, 0, accuracy: 1e-9)
            }
            XCTAssertGreaterThan(hold.sent, 5)
        }
    }

    /// Up, a turn halfway through a step, down, and up again.
    func testEveryMomentFlowsIntoTheNextIncludingStepsAndTurns() {
        var hold = Hold(), last: [[WandAdjustArrowFlow.Glyph]]?
        var steps = 0
        let journey = Array(repeating: -0.02, count: 1200) + Array(repeating: 0.02, count: 2000) + Array(repeating: -0.02, count: 900)
        for degrees in journey {
            let (state, stepped) = hold.move(degrees)
            if stepped { steps += 1 }
            let arrows = WandAdjustArrowFlow.arrows(for: state)
            let now = [glyphs(arrows.negative), glyphs(arrows.positive)]
            if let last {
                for side in 0...1 {
                    for place in stride(from: CGFloat(-8), through: 8, by: 2) {
                        XCTAssertEqual(ink(now[side], at: place), ink(last[side], at: place), accuracy: 0.05,
                                       "side \(side) jumps at \(hold.sent) steps")
                    }
                    let size = now[side].map(\.scale).max()!, before = last[side].map(\.scale).max()!
                    XCTAssertEqual(size, before, accuracy: 0.01)
                }
            }
            last = now
        }
        XCTAssertGreaterThan(steps, 6, "it crossed real steps both ways")
    }

    func testANewArrowLandsExactlyWhenAStepIsSent() {
        let about = ModeHUDWheelAdjustment(pull: -1)
        let landing = glyphs(WandAdjustArrowFlow.arrows(for: about).negative)
        XCTAssertEqual(landing[0].opacity, 0, accuracy: 1e-9, "the old one has gone")
        XCTAssertEqual(landing[1].offset, 0, accuracy: 1e-9, "the new one is in place")
        XCTAssertEqual(landing[1].opacity, 1, accuracy: 1e-9)
        let sent = ModeHUDWheelAdjustment(pull: WandAdjustArrowFlow.leftover, netSteps: 1, sentSteps: 1, lastStepWasUp: true)
        let resting = glyphs(WandAdjustArrowFlow.arrows(for: sent).negative)
        XCTAssertEqual(resting[0].offset, 0, accuracy: 1e-9)
        XCTAssertEqual(resting[0].opacity, 1, accuracy: 1e-9)
        XCTAssertEqual(resting[0].scale, landing[1].scale, accuracy: 1e-9)
        XCTAssertEqual(resting[1].opacity, 0, accuracy: 1e-9)
    }

    /// Mission Control, Spaces and Pin act once per swipe and then report no
    /// travel until the wand settles.
    func testASwipeControlRestsAfterItsOneAction() {
        let done = WandAdjustArrowFlow.arrows(for: ModeHUDWheelAdjustment(pull: 0, netSteps: 1, sentSteps: 1, lastStepWasUp: true))
        XCTAssertEqual(done.negative, .init(light: 1, travel: 0), "in place, showing what was sent")
        XCTAssertEqual(done.positive, .init())
        let back = WandAdjustArrowFlow.arrows(for: ModeHUDWheelAdjustment(pull: 1, netSteps: 1, sentSteps: 1, lastStepWasUp: true))
        XCTAssertEqual(back.positive.travel, 1, accuracy: 1e-9)
        XCTAssertEqual(back.positive.light, 1, accuracy: 1e-9)
        XCTAssertEqual(back.negative.light, 0, accuracy: 1e-9)
    }

    func testWaitingReduceMotionAndContrast() {
        let waiting = WandAdjustArrowFlow.arrows(for: ModeHUDWheelAdjustment(pull: -0.8, sentSteps: 1, lastStepWasUp: true, isHeld: false))
        XCTAssertEqual(waiting.negative, .init(), "nothing listens while the HUD button is up")
        for travel in stride(from: 0.0, through: 1, by: 0.1) {
            let arrow = WandAdjustArrowFlow.Arrow(light: 1, travel: travel)
            let still = glyphs(arrow, reduceMotion: true)
            XCTAssertEqual(still[0], .init(offset: 0, opacity: 1, scale: 1), "direction by brightness alone")
            XCTAssertEqual(still[1].opacity, 0)
            // Two half-handed-over arrows never fade out together.
            XCTAssertGreaterThan(glyphs(arrow).map(\.opacity).max()!, 0.7)
        }
        for held in [true, false] {
            let plain = WandAdjustArrowFlow.glyphs(.init(), isHeld: held, increasedContrast: false, reduceMotion: false)[0].opacity
            let strong = WandAdjustArrowFlow.glyphs(.init(), isHeld: held, increasedContrast: true, reduceMotion: false)[0].opacity
            XCTAssertGreaterThan(strong, plain)
            XCTAssertLessThan(strong, 0.6, "the lit arrow still stands out")
        }
    }

    func testOnlyTheTwoAxisCardsPrepareBothPairs() {
        for horizontal in [true, false] {
            XCTAssertEqual(WandAdjustArrowPlacement.axes(for: .wandLevels, horizontal: horizontal), [false, true])
            XCTAssertEqual(WandAdjustArrowPlacement.axes(for: .wandArrows, horizontal: horizontal), [false, true])
            XCTAssertEqual(WandAdjustArrowPlacement.axes(for: .wandZoom, horizontal: horizontal), [horizontal])
        }
    }

    @MainActor
    func testRenderArrowStripForVisualInspection() throws {
        guard let folder = ProcessInfo.processInfo.environment["WAND_ARROW_OUTPUT"] else { throw XCTSkip("opt-in visual artifact") }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.enterWandHome(source: .wand, pointerFocus: nil)
        var home = try XCTUnwrap(hud.snapshots.last), hold = Hold()
        for index in 0..<36 {
            home.pointerFocus = ModeHUDPointerFocus(cell: .wandLevels, adjustment: hold.move(index < 20 ? -1 : 1).state)
            let model = ModeHUDViewModel(source: .wand, appIconProvider: NoAdjustIconProvider())
            model.apply(home)
            let renderer = ImageRenderer(content: ModeHUDView(model: model, usesNativeGlass: false)
                .environment(\.colorScheme, .dark).background(Color(white: 0.11)))
            renderer.scale = 2
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(renderer.nsImage?.tiffRepresentation)))
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                .write(to: URL(fileURLWithPath: folder).appendingPathComponent(String(format: "arrows-%02d.png", index)))
        }
    }
}

private final class NoAdjustIconProvider: ModeHUDAppIconProviding {
    func icon(for backdrop: ModeHUDAppBackdrop) -> NSImage? { nil }
}
