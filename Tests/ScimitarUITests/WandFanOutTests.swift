// Check the folded, moving and expanded Wand cards. — GPT-6.3 Astra
import AppKit
import ScimitarKit
import SwiftUI
@testable import ScimitarUI
import XCTest

/// Ethan (2026-12-23): the outer actions wait as chunks of one slim strip and
/// "fan out essentially" while the wand is on their wedge.
/// — Claude Opus 5.6
final class WandFanOutTests: XCTestCase {
    private func page(_ app: AppSpecificTarget, open: [Int] = [], focus: PhysicalCell? = nil) -> ModeHUDSnapshot {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.resolveFrontmostApp = {
            FrontmostAppModeContext(target: app, displayName: app.displayName, bundleIdentifier: app.bundleIdentifier)
        }
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        for raw in open {
            for phase in [ModePickerCommand.Phase.press, .release] {
                coordinator.handle(.init(action: .select, source: .wand, physicalCell: PhysicalCell(rawValue: raw)!, phase: phase))
            }
        }
        if let focus { coordinator.setPointerFocus(ModeHUDPointerFocus(cell: focus)) }
        return hud.snapshots.last!
    }

    /// Every wand page with outer actions.
    private var pages: [(name: String, geometry: WandWheelGeometry)] {
        [("home", page(.chrome)), ("home with VS Code", page(.vsCode)),
         ("Utility", page(.chrome, open: [12])), ("Chrome", page(.chrome, open: [2]))]
            .map { ($0.0, WandWheelGeometry(layout: $0.1.wandRadialLayout!)) }
    }

    /// The whole spring, including a little past each end.
    private let moments = Array(stride(from: -0.1, through: 1.1, by: 0.05)) + [0, 1]

    private func parents(_ layout: WandRadialLayout) -> [Int] {
        layout.ring.indices.filter { !layout.outerIndices(ofRing: $0).isEmpty }
    }

    // MARK: The strip

    func testEachParentHasOneStripWithOneChunkPerAction() {
        for (name, geometry) in pages {
            let layout = geometry.layout
            XCTAssertFalse(layout.outer.isEmpty, name)
            for parent in parents(layout) {
                let strips = layout.outerIndices(ofRing: parent).map { geometry.fanOut(at: $0).strip }
                    .sorted { $0.centerAngle < $1.centerAngle }
                XCTAssertEqual(Set(strips.map(\.inner)), [WandWheelMetrics.outerLayerInner], "\(name): one strip, never two bands")
                XCTAssertEqual(Set(strips.map(\.outer)), [WandWheelMetrics.outerLayerInner + WandFanOut.stripHeight], name)
                for (a, b) in zip(strips, strips.dropFirst()) {
                    XCTAssertEqual(a.centerAngle + a.halfWidth, b.centerAngle - b.halfWidth, accuracy: 1e-9, "\(name): side by side")
                    XCTAssertEqual(a.halfWidth, b.halfWidth, accuracy: 1e-9, "\(name): equal chunks")
                }
                // Room for the picture on every chunk.
                let narrowest = strips.map { CGFloat(2 * $0.halfWidth) * $0.inner - 2 * $0.halfGap }.min()!
                XCTAssertGreaterThan(narrowest, WandFanOut.pictureHeight * 2, name)
            }
        }
        let youtube = pages[0].geometry.layout
        XCTAssertEqual(youtube.outerIndices(ofRing: youtube.ringIndex(of: .youtubeScrubWheelControl)!).count, 3)
    }

    @MainActor
    func testFoldedArrowsPointOutwardsAndOpenIntoTheirOwnActions() throws {
        for app in [AppSpecificTarget.chrome, .codex, .vsCode] {
            let home = page(app)
            let layout = try XCTUnwrap(home.wandRadialLayout)
            let geometry = WandWheelGeometry(layout: layout)
            let undo = geometry.fanOut(at: try XCTUnwrap(layout.outerIndex(of: .wandUndo)))
            let redo = geometry.fanOut(at: try XCTUnwrap(layout.outerIndex(of: .wandRedo)))
            XCTAssertLessThan(WandWheelGeometry.bandMiddle(of: undo.strip).x,
                              WandWheelGeometry.bandMiddle(of: redo.strip).x)
            XCTAssertLessThan(redo.card.outer, undo.card.inner)
            XCTAssertGreaterThan(WandWheelGeometry.bandMiddle(of: undo.card).y,
                                 WandWheelGeometry.bandMiddle(of: redo.card).y)
            for (cell, name, symbol) in [(PhysicalCell.wandUndo, "Undo", "arrow.uturn.backward"),
                                         (.wandRedo, "Redo", "arrow.uturn.forward")] {
                let item = try XCTUnwrap(home.legend.first { $0.cell == cell })
                XCTAssertEqual(WandRadialWheel.entry(for: item, in: layout).icons.first?.symbol, symbol)
                XCTAssertTrue(WandRadialWheel.spokenTitle(for: item, on: .wand).contains(name))
                XCTAssertEqual(WandFanOut.openParent(focus: cell, isActive: true, in: layout), .keysModeEntry)
            }
        }
    }

    @MainActor
    func testKeysSwapKeepsBothExpandedTargetsAndTheOtherStrips() throws {
        let layout = try XCTUnwrap(page(.vsCode).wandRadialLayout)
        // Reconstruct the previous two destinations. An identical wedge also
        // gives the focus animation the same travel and bounds. — GPT-6.3 Astra
        let prior = WandRadialLayout(center: layout.center, ring: layout.ring, outer: layout.outer.map { card in
            guard card.parent == .keysModeEntry else { return card }
            return WandOuterCard(cell: card.cell, parent: card.parent, height: card.height,
                                 layer: card.cell == .wandUndo ? 1 : 2)
        })
        let old = WandWheelGeometry(layout: prior), current = WandWheelGeometry(layout: layout)
        for (index, card) in layout.outer.enumerated() {
            let cell = card.cell
            let previous: PhysicalCell = cell == .wandRedo ? .wandUndo : cell == .wandUndo ? .wandRedo : cell
            let was = try XCTUnwrap(prior.outerIndex(of: previous))
            XCTAssertEqual(current.outerWedge(at: index), old.outerWedge(at: was))
            if card.parent != .keysModeEntry {
                XCTAssertEqual(current.fanOut(at: index), old.fanOut(at: was))
            }
        }
    }

    func testAClosedStripIsSlimmerThanAnyOpenCard() {
        XCTAssertLessThan(WandFanOut.stripHeight, WandWheelMetrics.thinOuterHeight)
        for (name, geometry) in pages {
            for index in geometry.layout.outer.indices {
                let fan = geometry.fanOut(at: index)
                XCTAssertEqual(fan.wedge(at: 0), fan.strip, name)
                XCTAssertEqual(fan.wedge(at: 1), geometry.outerWedge(at: index), "\(name): open is exactly the card the wand selects")
            }
        }
    }

    // MARK: The motion

    /// Two chunks of one group must never push through each other, and no
    /// group may leave its own wedge or run into the ring.
    func testNothingOverlapsAtAnyMomentOfTheSpring() {
        for (name, geometry) in pages {
            let layout = geometry.layout
            for parent in parents(layout) {
                let group = layout.outerIndices(ofRing: parent)
                for t in moments {
                    let shapes = group.map { geometry.fanOut(at: $0).wedge(at: t) }
                    for (position, shape) in shapes.enumerated() {
                        for point in shape.outline(step: 5) {
                            XCTAssertGreaterThan(hypot(point.x, point.y), WandWheelMetrics.outerRadius + 4, "\(name) at \(t): clear of the ring")
                            let theta = WandRadialLayout.angle(x: Double(point.x), y: Double(point.y))
                            let offset = WandRadialLayout.angularDifference(theta, layout.angle(at: parent))
                            XCTAssertLessThan(abs(offset), layout.sectorWidth / 2, "\(name) at \(t): inside its own wedge")
                            for (other, neighbour) in shapes.enumerated() where other != position {
                                XCTAssertFalse(neighbour.contains(point, margin: 0), "\(name) at \(t): \(position) runs into \(other)")
                            }
                        }
                    }
                }
            }
        }
    }

    func testTheMotionHasNoJumpAndTheBounceIsSmall() {
        for (name, geometry) in pages {
            for index in geometry.layout.outer.indices {
                let fan = geometry.fanOut(at: index)
                var last = fan.wedge(at: 0)
                for step in 1...200 {
                    let next = fan.wedge(at: Double(step) / 200)
                    XCTAssertLessThan(abs(next.outer - last.outer), 3, "\(name) \(index)")
                    XCTAssertLessThan(abs(next.centerAngle - last.centerAngle), 0.01, "\(name) \(index)")
                    XCTAssertGreaterThanOrEqual(next.outer, last.outer - 1e-9, "\(name) \(index): it only travels outward")
                    last = next
                }
                XCTAssertEqual(last, fan.card)
                XCTAssertLessThanOrEqual(fan.wedge(at: 5).outer - fan.card.outer, WandFanOut.bounce)
                XCTAssertEqual(fan.wedge(at: .nan), fan.card, "a bad value rests open")
            }
        }
    }

    /// Lifted, outlined and at the top of its bounce, every action still fits
    /// inside the panel, whose size never changes.
    func testEveryOpenActionFitsThePanel() {
        XCTAssertEqual(WandWheelMetrics.panelWidth, 1054)
        XCTAssertEqual(WandWheelMetrics.wheelSize, 820, "the wheel and the panel's height are unchanged")
        let side = WandWheelMetrics.panelPadding + WandWheelMetrics.sideRoom, above = WandWheelMetrics.panelPadding
        for (name, geometry) in pages {
            for index in geometry.layout.outer.indices {
                let pose = WandCardLift.transform(WandCardLift.pose(for: .outer(index), lifted: true, in: geometry), size: geometry.size)
                for point in geometry.fanOut(at: index).wedge(at: 1.2).expanded(by: WandWheelMetrics.focusOutset).outline(step: 4) {
                    let drawn = CGPoint(x: point.x + geometry.center.x, y: point.y + geometry.center.y).applying(pose)
                    XCTAssertTrue((-side...(geometry.size + side)).contains(drawn.x), "\(name) \(index): \(drawn)")
                    XCTAssertTrue((-above...(geometry.size + above)).contains(drawn.y), "\(name) \(index): \(drawn)")
                }
                let frame = geometry.fanBounds(at: index)
                for t in moments {
                    for point in geometry.fanOut(at: index).wedge(at: t).outline(step: 8) {
                        XCTAssertTrue(frame.contains(CGPoint(x: point.x + geometry.center.x, y: point.y + geometry.center.y)),
                                      "\(name) \(index) at \(t): its glass is never cut off")
                    }
                }
            }
        }
    }

    func testThePictureHandsOverToTheWords() {
        XCTAssertEqual(WandFanOut.pictureOpacity(at: 0), 1)
        XCTAssertEqual(WandFanOut.labelOpacity(at: 0), 0)
        XCTAssertEqual(WandFanOut.pictureOpacity(at: 1), 0)
        XCTAssertEqual(WandFanOut.labelOpacity(at: 1), 1)
        for t in moments {
            XCTAssertGreaterThan(WandFanOut.pictureOpacity(at: t) + WandFanOut.labelOpacity(at: t), 0.5, "never blank at \(t)")
        }
    }

    // MARK: When it opens

    func testTheParentOrAnyOfItsActionsKeepsTheGroupOpen() {
        let layout = pages[0].geometry.layout
        func open(_ cell: PhysicalCell?, isActive: Bool = true) -> PhysicalCell? {
            WandFanOut.openParent(focus: cell, isActive: isActive, in: layout)
        }
        for cell in [PhysicalCell.youtubeScrubWheelControl, .wandSpeed, .wandYouTubeVolume, .wandYouTubePlayPause] {
            XCTAssertEqual(open(cell), .youtubeScrubWheelControl, "moving between them never closes it")
        }
        XCTAssertEqual(open(.wandUndo), .keysModeEntry)
        XCTAssertNil(open(.switchApp), "the centre only aims")
        XCTAssertEqual(open(.wandSpace), .wandSpace)
        XCTAssertEqual(open(.wandSelectAll), .wandSpace)
        XCTAssertNil(open(.wandHandwriting), "a card without outer actions")
        XCTAssertNil(open(nil))
        XCTAssertNil(open(.wandSpeed, isActive: false))
    }

    /// The fan is only a picture: every action can be aimed at, whatever is open.
    func testEveryActionIsReachableFromTheCentre() {
        for (name, geometry) in pages {
            let layout = geometry.layout
            for card in layout.outer {
                var navigator = WandRadialNavigator(layout: layout, start: layout.center!)!
                let goal = WandRadialNavigator.restingPosition(of: card.cell, in: layout)
                for _ in 0..<60 { navigator.apply(deltaX: goal.x / 60, deltaY: goal.y / 60) }
                XCTAssertEqual(navigator.focusedCell, card.cell, name)
            }
        }
    }

    func testReduceMotionOpensAtOnce() {
        for opening in [true, false] {
            XCTAssertNil(WandFanOut.animation(opening: opening, reduceMotion: true))
            XCTAssertNotNil(WandFanOut.animation(opening: opening, reduceMotion: false))
        }
    }

    /// Ethan (2026-12-24): on the way back to the centre "something just
    /// disappears". The words must take several frames to go, and the picture
    /// must already be arriving, however the spring is tuned.
    func testClosingFadesTheWordsOverSeveralFrames() {
        let frame = 1.0 / 60
        let closing = stride(from: 0, through: 0.7, by: frame).map {
            1 - WandMorphReplay.spring($0, response: WandFanOut.closes.response, damping: WandFanOut.closes.damping)
        }
        let words = closing.map { WandFanOut.labelOpacity(at: $0) }
        XCTAssertGreaterThanOrEqual(words.filter { $0 > 0.02 && $0 < 0.98 }.count, 3, "a fade, not a cut")
        for (a, b) in zip(words, words.dropFirst()) { XCTAssertLessThan(a - b, 0.45, "no single frame wipes them") }
        XCTAssertEqual(words.last!, 0)
        XCTAssertEqual(closing.last!, 0, accuracy: 0.01, "and it is over soon")
        XCTAssertLessThan(closing.map { -$0 }.max()!, 0.01, "no bounce into the ring")
    }

    // MARK: Drawn

    @MainActor
    func testTheDrawnWheelShowsChunksUntilTheWandIsOnTheWedge() throws {
        /// How solid the picture is at `radius` straight out through YouTube.
        func alpha(_ focus: PhysicalCell, radius: CGFloat) throws -> CGFloat {
            let model = ModeHUDViewModel(source: .wand, appIconProvider: NoFanIconProvider())
            model.apply(page(.chrome, focus: focus))
            let renderer = ImageRenderer(content: ModeHUDView(model: model, usesNativeGlass: false).environment(\.colorScheme, .dark))
            renderer.scale = 1
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(renderer.nsImage?.tiffRepresentation)))
            XCTAssertEqual(CGFloat(bitmap.pixelsWide), WandWheelMetrics.panelWidth, accuracy: 1)
            let middle = WandWheelMetrics.wheelSize / 2 + WandWheelMetrics.panelPadding
            // Seven degrees below straight right, clear of the seam between chunks.
            let direction = WandWedge.radial(97 * .pi / 180)
            let x = middle + WandWheelMetrics.sideRoom + direction.x * radius
            return try XCTUnwrap(bitmap.colorAt(x: Int(x), y: Int(middle + direction.y * radius))).alphaComponent
        }
        let strip = WandWheelMetrics.outerLayerInner + WandFanOut.stripHeight / 2
        let speed = WandWheelMetrics.outerLayerInner + WandWheelMetrics.thinOuterHeight - 6
        let play = WandWheelMetrics.outerLayerInner + WandWheelMetrics.thinOuterHeight + WandWheelMetrics.gap + 25
        XCTAssertGreaterThan(try alpha(.switchApp, radius: strip), 0.95, "the strip is there at rest")
        XCTAssertLessThan(try alpha(.switchApp, radius: speed), 0.05, "and nothing beyond it")
        XCTAssertLessThan(try alpha(.switchApp, radius: play), 0.05)
        for focus in [PhysicalCell.youtubeScrubWheelControl, .wandSpeed, .wandYouTubeVolume, .wandYouTubePlayPause] {
            XCTAssertGreaterThan(try alpha(focus, radius: play), 0.95, "\(focus): Volume is out")
        }
    }

    // MARK: Colours

    func testTheSwitchBringsBackTheOldColoursExactly() {
        XCTAssertTrue(ModeHUDViewModel(source: .wand, appIconProvider: NoFanIconProvider()).wandUsesNewColors, "new colours by default")
        for snapshot in [page(.chrome), page(.vsCode, open: [12]), page(.chrome, open: [2])] {
            for item in snapshot.legend {
                let old = ModeHUDCardColors(modeAccent: snapshot.accent, actionAccent: item.accent,
                                            destinationModeAccent: item.destinationModeAccent,
                                            usesAppArtwork: item.appBackdrop != nil, presentationStyle: snapshot.presentationStyle)
                func colors(_ usesNew: Bool) -> ModeHUDCardColors {
                    WandCardPalette.colors(for: item, modeAccent: snapshot.accent, style: snapshot.presentationStyle, usesNewColors: usesNew)
                }
                XCTAssertEqual(colors(false), old)
                XCTAssertEqual(colors(true), item.appBackdrop != nil ? old
                    : .wand(actionAccent: item.accent, destinationModeAccent: item.destinationModeAccent))
                XCTAssertEqual(colors(false), old, "asking for one never changes the other")
            }
        }
    }

    func testANewPageNeverResetsTheColourSwitch() {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoFanIconProvider())
        model.wandUsesNewColors = false
        model.apply(page(.chrome))
        model.apply(page(.chrome, open: [2]))
        XCTAssertFalse(model.wandUsesNewColors)
    }
}

private final class NoFanIconProvider: ModeHUDAppIconProviding {
    func icon(for backdrop: ModeHUDAppBackdrop) -> NSImage? { nil }
}
