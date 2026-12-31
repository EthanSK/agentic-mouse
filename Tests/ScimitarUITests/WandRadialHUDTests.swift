// Render the Wand HUD and verify its targets, icons and labels. — GPT-6.3 Astra
import AppKit
import ImageIO
import ScimitarKit
import SwiftUI
@testable import ScimitarUI
import XCTest

/// Renders the wand's weapon wheel through the real coordinator snapshots
/// and the real view, at representative card counts and outline states.
/// Set WAND_RADIAL_VISUAL_OUTPUT to a directory to keep the PNGs.
final class WandRadialHUDTests: XCTestCase {
    private func coordinator(frontmost: AppSpecificTarget?) -> (ModePickerCoordinator, RecordingModeHUDPresenter) {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(
            lease: WandModeLease(),
            hud: hud,
            scheduler: ManualTickScheduler(),
            log: Log(category: "test", sink: NullLogSink())
        )
        coordinator.resolveFrontmostApp = {
            FrontmostAppModeContext(
                target: frontmost,
                displayName: frontmost?.displayName ?? "Finder",
                bundleIdentifier: frontmost?.bundleIdentifier
            )
        }
        return (coordinator, hud)
    }

    private func homeSnapshot(frontmost: AppSpecificTarget?, focus: ModeHUDPointerFocus? = nil) throws -> ModeHUDSnapshot {
        let (coordinator, hud) = coordinator(frontmost: frontmost)
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        if let focus { coordinator.setPointerFocus(focus) }
        return try XCTUnwrap(hud.snapshots.last)
    }

    private func childSnapshot(
        open: (ModePickerCoordinator) -> Void,
        frontmost: AppSpecificTarget? = .chrome,
        focus: ((WandRadialLayout) -> ModeHUDPointerFocus?)? = nil
    ) throws -> ModeHUDSnapshot {
        let (coordinator, hud) = coordinator(frontmost: frontmost)
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        open(coordinator)
        if let focus, let value = focus(coordinator.wandRadialLayout) { coordinator.setPointerFocus(value) }
        return try XCTUnwrap(hud.snapshots.last)
    }

    func testHomeYouTubeVolumeUsesOnlyTheVerticalPlayerControl() throws {
        let home = try homeSnapshot(frontmost: .chrome)
        let item = try XCTUnwrap(home.legend.first { $0.cell == .wandYouTubeVolume })
        let entry = WandRadialWheel.entry(for: item, in: try XCTUnwrap(home.wandRadialLayout))
        XCTAssertEqual(entry.icons.first?.motion, .upDown)
        XCTAssertEqual(entry.icons.first?.symbol, "speaker.wave.2.fill")
        XCTAssertEqual(entry.title, "Volume")
        XCTAssertTrue(WandRadialWheel.spokenTitle(for: item, on: .wand).contains("YouTube Volume"))
        let play = try XCTUnwrap(home.legend.first { $0.cell == .wandYouTubePlayPause })
        let outer = WandRadialWheel.entry(for: play, in: try XCTUnwrap(home.wandRadialLayout))
        XCTAssertEqual(outer.icons.first?.symbol, "playpause.fill")
        XCTAssertEqual(outer.title, "Play/Pause")
    }

    func testHomeYouTubeShowsTheLeftRightScrubArrow() throws {
        let home = try homeSnapshot(frontmost: .chrome)
        let item = try XCTUnwrap(home.legend.first { $0.cell == .youtubeScrubWheelControl })
        let entry = WandRadialWheel.entry(for: item, in: try XCTUnwrap(home.wandRadialLayout))
        XCTAssertEqual(entry.icons.first?.motion, .leftRight)
        XCTAssertEqual(entry.icons.first?.symbol, "gobackward.5")
        XCTAssertTrue(WandRadialWheel.spokenTitle(for: item, on: .wand).contains("rewind 5 seconds"))
        XCTAssertEqual(WandCardIcon.symbol(for: .leftRight), "arrow.left.and.right")
    }

    private func select(_ coordinator: ModePickerCoordinator, _ raw: Int) {
        let cell = PhysicalCell(rawValue: raw)!
        coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .press))
        coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .release))
    }

    @MainActor
    private func render(_ snapshot: ModeHUDSnapshot) throws -> NSImage {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        model.apply(snapshot)
        let renderer = ImageRenderer(content: ModeHUDView(model: model).background(Color(white: 0.16)))
        renderer.scale = 1
        return try XCTUnwrap(renderer.nsImage)
    }

    private func navigatorFocus(
        _ layout: WandRadialLayout,
        from start: PhysicalCell,
        moves: [(Double, Double)]
    ) -> ModeHUDPointerFocus {
        var navigator = WandRadialNavigator(layout: layout, start: start)!
        for move in moves { navigator.apply(deltaX: move.0, deltaY: move.1) }
        return navigator.pointerFocus
    }

    @MainActor
    func testOnlyChangedWandCardsNeedNewArtworkAsTheOutlineMoves() throws {
        var snapshot = try homeSnapshot(frontmost: .codex)
        let layout = try XCTUnwrap(snapshot.wandRadialLayout)
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        let cells = layout.cells
        func looks() -> [WandCardLook] { cells.map { WandCardLook(model, cell: $0) } }
        model.apply(snapshot)
        let initial = looks()
        let next = try XCTUnwrap(layout.ring.first)
        snapshot.pointerFocus = ModeHUDPointerFocus(cell: .switchApp, pullX: 0.58, pullY: -0.1, aim: next)
        XCTAssertTrue(model.apply(snapshot))
        XCTAssertEqual(model.pointerFocus, snapshot.pointerFocus)
        XCTAssertEqual(initial, looks(), "The centre changes its outline without changing the cards")

        var last = try XCTUnwrap(layout.center)
        for cell in layout.ring + layout.outer.map(\.cell) {
            let before = looks()
            snapshot.pointerFocus = ModeHUDPointerFocus(cell: cell)
            XCTAssertTrue(model.apply(snapshot))
            let after = looks()
            let changed = cells.indices.filter { before[$0] != after[$0] }.map { cells[$0] }
            XCTAssertEqual(Set(changed), Set([last, cell]))
            XCTAssertTrue(WandCardLook(model, cell: cell).hovered)
            snapshot.pointerFocus = ModeHUDPointerFocus(cell: cell, isArmed: true, pullX: -0.22, pullY: 0.1)
            XCTAssertTrue(model.apply(snapshot))
            XCTAssertEqual(model.pointerFocus, snapshot.pointerFocus)
            XCTAssertEqual(looks(), after)
            last = cell
        }

        let resting = WandCardLook(model, cell: last)
        model.selection = ModeHUDSelection(cell: last, title: "Selected", accent: model.accent)
        XCTAssertTrue(WandCardLook(model, cell: last).selected)
        XCTAssertFalse(resting.selected)
        model.selection = nil
        model.wandShowsTouchHint = true
        XCTAssertNotEqual(WandCardLook(model, cell: last), resting)
        model.wandShowsTouchHint = false
        model.wandUsesNewColors.toggle()
        XCTAssertNotEqual(WandCardLook(model, cell: last), resting)
        model.wandUsesNewColors.toggle()
        model.wandShowingFollowUps = true
        XCTAssertNotEqual(WandCardLook(model, cell: last), resting)
        model.resetAfterHide()
        XCTAssertFalse(WandCardLook(model, cell: last).hovered)
    }

    @MainActor
    func testWandSweepsUpdateTheOutlineWithoutReshowingThePanel() throws {
        for onHome in [true, false] {
            let (target, hud) = coordinator(frontmost: .codex)
            if onHome {
                target.enterWandHome(source: .wand, pointerFocus: .init(cell: .switchApp))
            } else {
                target.enterAppSpecific(source: .wand)
            }
            let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
            let initial = try XCTUnwrap(hud.snapshots.last)
            XCTAssertFalse(model.wandNatureTrail)
            XCTAssertFalse(model.apply(initial))
            let layout = try XCTUnwrap(initial.wandRadialLayout)
            var nav = try XCTUnwrap(WandRadialNavigator(layout: layout, start: try XCTUnwrap(layout.center)))
            for step in 0..<240 {
                let angle = Double(step) * .pi / 60
                let radius = nav.tuning.reachDegrees * 1.2
                nav.apply(deltaX: radius * sin(angle) - nav.positionX, deltaY: -radius * cos(angle) - nav.positionY)
                if step == 60 { model.wandHUDBackgrounds = true }
                if step == 120 { model.wandNatureTrail = true }
                if step == 180 { model.wandHUDBackgrounds = false }
                target.setPointerFocus(nav.pointerFocus)
                let update = try XCTUnwrap(hud.snapshots.last)
                XCTAssertTrue(model.apply(update), "Focus alone must skip panel reconciliation")
                XCTAssertEqual(model.pointerFocus, nav.pointerFocus)
            }
            XCTAssertEqual(hud.showCount, 1)
            XCTAssertEqual(hud.hideCount, 0)
        }
    }

    @MainActor
    func testFoldedHomeButtonsStayReadableEvenUnderDenseIvy() throws {
        let snapshot = try homeSnapshot(frontmost: .codex)
        let geometry = WandWheelGeometry(layout: try XCTUnwrap(snapshot.wandRadialLayout))
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        model.apply(snapshot)
        model.wandNatureTrail = true
        // A solid black canopy is a deliberately worse overlap than any
        // real leaf. It must cover the wheel but leave every outer icon lit.
        let mask = try XCTUnwrap(CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        mask.setFillColor(CGColor(gray: 0, alpha: 1))
        mask.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        let wheel = WandRadialWheel(model: model, reduceMotion: true, usesNativeGlass: false,
                                    canopyPreview: try XCTUnwrap(mask.makeImage()))
        let renderer = ImageRenderer(content: wheel.environment(\.colorScheme, .dark))
        renderer.scale = 1
        let bitmap = NSBitmapImageRep(cgImage: try XCTUnwrap(renderer.cgImage))
        let center = geometry.center
        func light(_ x: Int, _ y: Int) -> CGFloat {
            guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { return 0 }
            return min(color.redComponent, color.greenComponent, color.blueComponent)
        }
        XCTAssertLessThan(light(Int(center.x), Int(center.y)), 0.05)
        XCTAssertFalse(geometry.layout.outer.isEmpty)
        for index in geometry.layout.outer.indices {
            let point = WandWheelGeometry.bandMiddle(of: geometry.fanOut(at: index).wedge(at: 0))
            let x = Int(center.x + point.x), y = Int(center.y + point.y)
            var bright = 0
            for i in x-10...x+10 {
                for j in y-10...y+10 where light(i, j) > 0.8 { bright += 1 }
            }
            XCTAssertGreaterThan(bright, 6, "Missing icon on \(geometry.layout.outer[index].cell)")
        }
    }

    @MainActor
    func testIvyIsDecorativeAndStopsOnHideOrReducedMotion() throws {
        let missing = WandIvyView(art: nil)
        XCTAssertNil(missing.garden.sublayers)
        func image(width: Int) throws -> CGImage {
            let context = try XCTUnwrap(CGContext(data: nil, width: width, height: 16, bitsPerComponent: 8,
                bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            return try XCTUnwrap(context.makeImage())
        }
        XCTAssertNil(WandIvyArt(try image(width: 16)))
        let art = try XCTUnwrap(WandIvyArt(try image(width: 48)))
        XCTAssertEqual(art.ladybird.width, 16)
        let canopy = try XCTUnwrap(art.canopy(count: 12))
        XCTAssertTrue(art.canopy(count: 12) === canopy)
        XCTAssertFalse(art.canopy(count: 10) === canopy, "Align the dividers to this menu")
        let other = try XCTUnwrap(WandIvyArt(try image(width: 48)))
        XCTAssertFalse(other.canopy(count: 12) === canopy, "Never reuse a different atlas")
        XCTAssertNil(art.canopy(count: 0))
        let view = WandIvyView(art: art)
        let layers = try XCTUnwrap(view.garden.sublayers)
        func moving() -> [CALayer] { layers.filter { $0.animation(forKey: "crawl") != nil } }
        XCTAssertNil(view.hitTest(CGPoint(x: view.bounds.midX, y: 40)))
        XCTAssertTrue(moving().isEmpty)
        view.setMotion(true)
        XCTAssertTrue(moving().isEmpty, "No window, no animation")
        view.start()
        XCTAssertEqual(moving().count, 3)
        let times = moving().map { $0.animation(forKey: "crawl")?.beginTime }
        view.setMotion(true)
        XCTAssertEqual(moving().map { $0.animation(forKey: "crawl")?.beginTime }, times)
        view.setMotion(false)
        view.start()
        XCTAssertTrue(moving().isEmpty)
        view.setMotion(true)
        view.start()
        view.isHidden = true
        XCTAssertTrue(moving().isEmpty)
    }

    // MARK: Layout contract

    func testExpandedHomeActionsClearTheHighlightedParent() throws {
        let layout = try XCTUnwrap(homeSnapshot(frontmost: .vsCode).wandRadialLayout)
        let geometry = WandWheelGeometry(layout: layout)
        for card in layout.outer {
            let i = try XCTUnwrap(layout.ringIndex(of: card.parent))
            let pose = WandCardLift.pose(for: .ring(i), lifted: true, in: geometry)
            let transform = WandCardLift.transform(pose, size: geometry.size)
            let edge = geometry.wedge(at: i).outline().map { point in
                let p = CGPoint(x: point.x + geometry.center.x, y: point.y + geometry.center.y).applying(transform)
                return hypot(p.x - geometry.center.x, p.y - geometry.center.y)
            }
            XCTAssertLessThanOrEqual(try XCTUnwrap(edge.max()), WandWheelMetrics.outerLayerInner - 5, "gutter below \(card.cell)")
        }
        XCTAssertGreaterThanOrEqual(WandCardIcon.motionScale, 0.75)
    }

    func testHomeZoomReusesUtilityGestureAndAccent() throws {
        let home = try homeSnapshot(frontmost: .chrome)
        let item = try XCTUnwrap(home.legend.first { $0.cell == .wandZoom })
        XCTAssertEqual(item.gesture, WheelChordControl.zoom.hudGesture)
        XCTAssertEqual(item.accent, WheelChordControl.zoom.hudAccent)
        XCTAssertEqual(item.displayTitle(on: .wand),
                       ModeHUDLegendItem(cell: .zoomWheelControl, gesture: WheelChordControl.zoom.hudGesture,
                                         accent: WheelChordControl.zoom.hudAccent).displayTitle(on: .wand))
    }

    @MainActor
    func testHomeWheelCentresSwitchAppAndKeepsEveryOtherCardInOrder() throws {
        let home = try homeSnapshot(frontmost: .chrome)
        XCTAssertEqual(WandRadialWheel.versionLabel("v1.2.3 (456)"), "wand V1.2.3 (456)")
        if let directory = ProcessInfo.processInfo.environment["WAND_RADIAL_VISUAL_OUTPUT"] {
            try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: try XCTUnwrap(render(home).tiffRepresentation)))
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                .write(to: URL(fileURLWithPath: directory).appendingPathComponent("home-version.png"))
        }
        let layout = try XCTUnwrap(home.wandRadialLayout)
        XCTAssertEqual(layout.center, .switchApp)
        let others = home.legend.map(\.cell).filter { $0 != .switchApp && layout.outerIndex(of: $0) == nil }
        XCTAssertEqual(Set(layout.ring), Set(others), "every other home card, once")
        XCTAssertEqual(layout.ring.count, others.count)
        // Ethan's grouped order (2026-10-30), from one definition.
        XCTAssertEqual(layout.ring, WandRingOrder.home)
        XCTAssertEqual(layout.ring.last, .clipboardWheelControl, "Copy and Paste at noon")
        XCTAssertEqual(layout.ring.firstIndex(of: .frontmostAppModeSelector), layout.ring.firstIndex(of: .modePickerEntry).map { $0 + 1 },
                       "Current App is immediately left of Utility")
        XCTAssertEqual(layout.outer.map(\.cell), [.wandSelectAll, .wandSpeed, .wandYouTubeVolume, .wandYouTubePlayPause, .wandRedo, .wandUndo, .wandZoom, .wandNextTrack],
                       "outer cards follow their parents clockwise, nearest first")
        XCTAssertEqual(layout.ringIndex(of: .wandPlayPause), 9, "Play/Pause in the former Volume/Brightness slot")

        // Ethan: "you don't want to break your muscle memory of like where
        // exactly the normal wedge stuff is." VS Code adds outer cards only.
        let vsCode = try XCTUnwrap(homeSnapshot(frontmost: .vsCode).wandRadialLayout)
        XCTAssertEqual(vsCode.ring, layout.ring, "the twelve ring cards keep their exact clock positions")
        for index in layout.ring.indices {
            XCTAssertEqual(vsCode.angle(at: index), layout.angle(at: index), accuracy: 1e-12)
        }
        XCTAssertEqual(Set(vsCode.outer.map(\.cell)), [.wandReviewChanges, .wandReviewFiles, .wandSpeed, .wandYouTubeVolume, .wandYouTubePlayPause,
                                                         .wandNextTrack, .wandSelectAll, .wandUndo, .wandRedo, .wandZoom])
        let app = try XCTUnwrap(vsCode.ringIndex(of: .frontmostAppModeSelector))
        let review = try XCTUnwrap(vsCode.outerIndex(of: .wandReviewChanges))
        let stage = try XCTUnwrap(vsCode.outerIndex(of: .wandReviewFiles))
        XCTAssertEqual(vsCode.outerAngle(at: stage), vsCode.angle(at: app), accuracy: 1e-12)
        XCTAssertEqual(vsCode.outer[stage].layer, 1)
        XCTAssertEqual(vsCode.outer[review].layer, 2)
        XCTAssertLessThan(abs(WandRadialLayout.angularDifference(vsCode.outerAngle(at: review), vsCode.angle(at: app))),
                          vsCode.outerHalfWidth(at: review), "one straight sweep must reach both actions")
        let redo = try XCTUnwrap(vsCode.outerIndex(of: .wandRedo))
        XCTAssertEqual(vsCode.outerAngle(at: redo), vsCode.angle(at: try XCTUnwrap(vsCode.ringIndex(of: .keysModeEntry))), accuracy: 1e-12)
        XCTAssertEqual(vsCode.outer[redo].height, .thin, "Redo is a very thin card")
        let undo = try XCTUnwrap(vsCode.outerIndex(of: .wandUndo))
        // Away from 3 and 9 o'clock a third layer leans toward a diagonal
        // to fit the frame. A straight reach through Redo must hit Undo.
        let delta = abs(WandRadialLayout.angularDifference(vsCode.outerAngle(at: undo), vsCode.outerAngle(at: redo)))
        XCTAssertEqual(vsCode.outerHalfWidth(at: undo) * 2, vsCode.sectorWidth * WandRadialLayout.thirdLayerSpan, accuracy: 1e-12)
        XCTAssertLessThan(delta, vsCode.outerHalfWidth(at: undo))
        XCTAssertLessThanOrEqual(delta + vsCode.outerHalfWidth(at: undo), vsCode.outerHalfWidth(at: redo) + 1e-12)
        let geometry = WandWheelGeometry(layout: vsCode)
        XCTAssertGreaterThan(geometry.outerWedge(at: undo).inner, geometry.outerWedge(at: redo).inner)
        XCTAssertGreaterThan(geometry.outerWedge(at: review).inner, geometry.outerWedge(at: stage).outer)
    }

    func testWandHomeShowsCloseAndCopyPasteWithoutSpaceOrHoldCommand() throws {
        let home = try homeSnapshot(frontmost: .chrome)
        let close = try XCTUnwrap(home.legend.first { $0.cell == .modeExit })
        XCTAssertEqual(close.actionTitle, "Close")
        XCTAssertFalse(home.legend.contains { $0.actionTitle.contains("Hold ⌘") }, "no Hold Command on the wand HUD")
        let clip = try XCTUnwrap(home.legend.first { $0.cell == .clipboardWheelControl })
        XCTAssertNil(clip.gesture?.click, "Space is its own ring card on the wand")
        XCTAssertFalse(clip.actionTitle.contains("Space"))
        XCTAssertEqual(home.legend.first { $0.cell == .wandSpace }?.actionTitle, "Space")
        XCTAssertEqual(home.legend.first { $0.cell == .wandHandwriting }?.actionTitle, "Draw to Text")
        XCTAssertEqual(home.legend.first { $0.cell == .wandUndo }?.actionTitle, "Undo")
        // Cell 5 belongs to Select All here. The 5 + 6 mouse volume chord
        // must never replace its label or show up as another action.
        XCTAssertEqual(home.legend.filter { $0.cell == YouTubeVolumeModifierCommand.triggerCell }.map(\.actionTitle), ["Select All"])
        let layout = try XCTUnwrap(home.wandRadialLayout)
        XCTAssertEqual(layout.ringIndex(of: .wandHandwriting), 8)
        XCTAssertEqual(WandRadialWheel.symbols["space"], "space")
        XCTAssertEqual(WandRadialWheel.symbols["enter"], "return")
        XCTAssertEqual(WandRadialWheel.entry(for: clip, in: layout).icons.first?.symbol, "doc.on.clipboard")
        // Ethan: "Make it taller and the text bigger so I can read it."
        let geometry = WandWheelGeometry(layout: layout)
        for cell in [PhysicalCell.wandRedo, .wandNextTrack, .wandSpeed] {
            let index = try XCTUnwrap(layout.outerIndex(of: cell))
            let wedge = geometry.outerWedge(at: index)
            XCTAssertGreaterThanOrEqual(wedge.outer - wedge.inner, 50)
            let text = try XCTUnwrap(WandOuterCardText.layout(title: try XCTUnwrap(home.legend.first { $0.cell == cell }).actionTitle, wedge: wedge, lines: 1))
            XCTAssertGreaterThanOrEqual(text.titleSize, 20, "readable outer text")
            XCTAssertLessThanOrEqual(wedge.outer + WandCardLift.rise, WandWheelMetrics.wheelSize / 2, "stays inside the fixed wheel frame")
        }
        // The physical mice keep Legend toggle · Hold ⌘ and Copy / Paste's Space click.
        for source in MouseSource.allCases where source != .wand {
            let mouse = DefaultMapLegend.snapshot(source: source)
            XCTAssertEqual(mouse.legend.first { $0.cell == DefaultMapHintCommand.triggerCell(for: source) }?.actionTitle,
                           ModeHUDCopy.legendToggleTitle)
            XCTAssertEqual(mouse.legend.first { $0.cell == .clipboardWheelControl }?.gesture?.click, "Space")
            XCTAssertTrue(mouse.legend.first { $0.cell == YouTubeVolumeModifierCommand.triggerCell }?.actionTitle.contains("Volume") == true,
                          "the physical mice keep the Forward / Hold + 6 for Volume chord")
            XCTAssertFalse(mouse.legend.contains { $0.cell.isWandOnlySlot })
        }
    }

    func testChildPagesCentreTheirOwnExitAndDropSparesAndDuplicateExits() throws {
        let keys = try childSnapshot(open: { self.select($0, 9) })
        let keysLayout = try XCTUnwrap(keys.wandRadialLayout)
        XCTAssertEqual(keysLayout.center, .modeExit)
        XCTAssertEqual(keysLayout.ring, WandRingOrder.keys)

        let codex = try childSnapshot(open: { self.select($0, 2) }, frontmost: .codex)
        let codexLayout = try XCTUnwrap(codex.wandRadialLayout)
        XCTAssertEqual(codexLayout.center, .frontmostAppModeSelector)
        XCTAssertFalse(codexLayout.contains(.modeExit), "cell 10 is the same exit as the centre")
        for item in codex.legend where item.isUnassignedSpare {
            XCTAssertFalse(codexLayout.contains(item.cell), "a Spare never takes a wand slot")
        }
    }

    @MainActor
    func testPhysicalMiceNeverDrawTheWheelAndKeepTheirGridWidth() throws {
        for source in MouseSource.allCases {
            let hud = RecordingModeHUDPresenter()
            let mouse = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                              log: Log(category: "test", sink: NullLogSink()))
            mouse.enterKeys(source: source)
            let snapshot = try XCTUnwrap(hud.snapshots.last)
            XCTAssertNil(snapshot.wandRadialLayout)
            let model = ModeHUDViewModel(source: source, appIconProvider: NoRadialIconProvider())
            model.apply(snapshot)
            let renderer = ImageRenderer(content: ModeHUDView(model: model))
            renderer.scale = 1
            XCTAssertEqual(try XCTUnwrap(renderer.nsImage).size.width, 705, accuracy: 1, "\(source) keeps its grid")
        }
    }

    func testReduceMotionRemovesEveryWheelAnimation() {
        XCTAssertNil(WandRadialFocusStyle.slideAnimation(reduceMotion: true))
        XCTAssertNotNil(WandRadialFocusStyle.slideAnimation(reduceMotion: false))
    }

    func testOutlineSlidesTheShortWayRoundTheWheel() {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        var home = ModeHUDSnapshot(isActive: true, modeTitle: "Default mode", source: .wand, selection: nil,
                                   legend: DefaultMapLegend.snapshot(source: .wand).legend
                                       + [ModeHUDLegendItem(cell: .wandPlayPause, actionTitle: "Play/Pause", accent: ModeHUDActionFamilyPalette.media)],
                                   accent: DefaultMapLegend.accent, footerTitle: "Default mode")
        home.wandRadialLayout = .wandMenu(legend: home.legend, page: .modes, isHome: true)
        let layout = home.wandRadialLayout!
        let twelve = layout.ring.last!, one = layout.ring[0]
        home.pointerFocus = ModeHUDPointerFocus(cell: twelve) // 12 o'clock, 2π
        model.apply(home)
        let top = model.wandFocusAngle
        home.pointerFocus = ModeHUDPointerFocus(cell: one) // 1 o'clock
        XCTAssertTrue(model.apply(home))
        XCTAssertEqual(model.wandFocusAngle - top, layout.sectorWidth, accuracy: 1e-9,
                       "12 o'clock → 1 o'clock moves one sector clockwise, not eleven back")
        home.pointerFocus = ModeHUDPointerFocus(cell: twelve)
        XCTAssertTrue(model.apply(home))
        XCTAssertEqual(model.wandFocusAngle, top, accuracy: 1e-9)
    }

    func testReturningToCentreKeepsTheIncomingWedgeDirection() throws {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        var snapshot = try homeSnapshot(frontmost: nil)
        let layout = try XCTUnwrap(snapshot.wandRadialLayout)
        let centre = try XCTUnwrap(layout.center)
        for wedge in layout.ring {
            snapshot.pointerFocus = ModeHUDPointerFocus(cell: wedge)
            model.apply(snapshot)
            let incoming = model.wandFocusAngle
            // The wand may be pulled up, down or across as it enters the
            // centre. That changes the disc's lean, not the return route.
            for pull in [CGPoint(x: 0, y: -0.7), CGPoint(x: -0.6, y: 0), CGPoint(x: 0.5, y: 0.4), .zero] {
                snapshot.pointerFocus = ModeHUDPointerFocus(cell: centre, pullX: pull.x, pullY: pull.y)
                XCTAssertTrue(model.apply(snapshot))
                XCTAssertEqual(model.wandFocusAngle, incoming, accuracy: 1e-9,
                               "returning from \(wedge) must not detour toward the centre's live pull")
            }
        }
    }

    /// A centre preview can rotate while its radius shrinks. That is still
    /// the incoming return, not permission to drag its in-flight wedge end
    /// toward the new preview. No real card selection changes in this case.
    func testShrinkingCentreAimCannotBendTheReturnTowardAnotherWedge() throws {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        var snapshot = try homeSnapshot(frontmost: .chrome)
        let layout = try XCTUnwrap(snapshot.wandRadialLayout)
        let centre = try XCTUnwrap(layout.center)
        for (index, card) in layout.ring.enumerated() {
            var navigator = try XCTUnwrap(WandRadialNavigator(layout: layout, start: card))
            snapshot.pointerFocus = navigator.pointerFocus
            model.apply(snapshot)
            let incoming = model.wandFocusAngle
            for step in 0..<8 {
                let direction = layout.direction(at: (index + step) % layout.ring.count)
                let radius = (0.4 - Double(step) * 0.04) * navigator.tuning.reachDegrees
                navigator.apply(deltaX: direction.x * radius - navigator.positionX,
                                deltaY: direction.y * radius - navigator.positionY)
                snapshot.pointerFocus = navigator.pointerFocus
                model.apply(snapshot)
                XCTAssertEqual(model.wandFocusAngle, incoming, accuracy: 1e-9,
                               "an inward centre return must not detour to the preview card")
                XCTAssertEqual(model.pointerFocus?.cell, centre)
            }
            // A genuinely outward reach still previews the next real card.
            let target = (index + 3) % layout.ring.count
            let direction = layout.direction(at: target)
            snapshot.pointerFocus = .init(cell: centre, pullX: direction.x * 0.6,
                                           pullY: direction.y * 0.6, aim: layout.ring[target])
            model.apply(snapshot)
            XCTAssertEqual(WandRadialLayout.angularDifference(model.wandFocusAngle, layout.angle(at: target)),
                           0, accuracy: 1e-9)
        }
    }

    func testCentreCanAimAroundTheRingAtAConstantRadiusAndAfterHide() throws {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        var snapshot = try homeSnapshot(frontmost: .chrome)
        let layout = try XCTUnwrap(snapshot.wandRadialLayout)
        let centre = try XCTUnwrap(layout.center)
        for index in layout.ring.indices {
            let direction = layout.direction(at: index)
            snapshot.pointerFocus = .init(cell: centre, pullX: direction.x * 0.4,
                                           pullY: direction.y * 0.4, aim: layout.ring[index])
            model.apply(snapshot)
            XCTAssertEqual(WandRadialLayout.angularDifference(model.wandFocusAngle, layout.angle(at: index)),
                           0, accuracy: 1e-9, "sideways centre aiming is not an inward return")
        }
        model.resetAfterHide()
        let direction = layout.direction(at: 0)
        snapshot.pointerFocus = .init(cell: centre, pullX: direction.x * 0.2,
                                       pullY: direction.y * 0.2, aim: layout.ring[0])
        model.apply(snapshot)
        XCTAssertEqual(WandRadialLayout.angularDifference(model.wandFocusAngle, layout.angle(at: 0)),
                       0, accuracy: 1e-9, "hiding discards the prior return radius")
    }

    /// Ethan (2026-11-01): "towards an actual valid wedge ... midway through
    /// committing that movement." Real navigator output drives the view
    /// model: the return keeps the incoming angle, aiming elsewhere moves the
    /// wedge end while only the disc is drawn, and the reach then grows
    /// straight out instead of sweeping round from the last card.
    func testTheReachGrowsStraightTowardTheAimedCard() throws {
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
        var snapshot = try homeSnapshot(frontmost: .chrome)
        let layout = try XCTUnwrap(snapshot.wandRadialLayout)
        let start = layout.ring[0], opposite = layout.ring[6]
        var navigator = try XCTUnwrap(WandRadialNavigator(layout: layout, start: start))
        snapshot.pointerFocus = navigator.pointerFocus
        model.apply(snapshot)
        let incoming = model.wandFocusAngle
        let inward = layout.direction(at: 0)
        var angleWhenTheReachHappened: Double?
        for _ in 0..<64 {
            navigator.apply(deltaX: -inward.x * 0.25, deltaY: -inward.y * 0.25)
            let before = model.wandFocusAngle
            snapshot.pointerFocus = navigator.pointerFocus
            model.apply(snapshot)
            if navigator.focusedCell == layout.center, navigator.pointerFocus.aim == start {
                XCTAssertEqual(model.wandFocusAngle, incoming, accuracy: 1e-9, "the return keeps its own direction")
            }
            if navigator.focusedCell == opposite {
                angleWhenTheReachHappened = before
                XCTAssertEqual(model.wandFocusAngle, before, accuracy: 1e-9, "the reach itself does not turn the wedge")
                break
            }
        }
        let reached = try XCTUnwrap(angleWhenTheReachHappened, "the straight line through the middle reaches the far card")
        XCTAssertEqual(WandRadialLayout.angularDifference(reached, layout.angle(at: 6)), 0, accuracy: 1e-9,
                       "the wedge end was already pointing at the aimed card")
    }

    /// The angle each card is drawn at is the angle the navigator selects.
    func testDrawnCardsSitExactlyWhereSelectionAimsForThem() {
        let layout = WandRadialLayout(center: .modeExit, ring: PhysicalCell.all.filter { $0 != .modeExit })
        let geometry = WandWheelGeometry(layout: layout)
        for (index, cell) in layout.ring.enumerated() {
            let wedge = geometry.wedge(at: index)
            XCTAssertEqual(wedge.centerAngle, layout.angle(at: index))
            let rest = WandRadialNavigator.restingPosition(of: cell, in: layout)
            XCTAssertEqual(WandRadialLayout.angularDifference(WandRadialLayout.angle(x: rest.x, y: rest.y), wedge.centerAngle),
                           0, accuracy: 1e-9)
            let mid = (wedge.inner + wedge.outer) / 2
            let direction = WandWedge.radial(wedge.centerAngle)
            XCTAssertTrue(wedge.contains(CGPoint(x: direction.x * mid, y: direction.y * mid), margin: 0))
            for anchor in geometry.textAnchors(at: index) {
                XCTAssertTrue(wedge.contains(anchor, margin: 0), "text for \(cell) is laid out in its own card")
            }
        }
    }

    func testLiquidOutlineIsExactAtRestAndMovesItsCornersWhenPulled() {
        let wedge = WandWheelGeometry(layout: WandRadialLayout(center: .modeExit, ring: PhysicalCell.all.filter { $0 != .modeExit }))
            .wedge(at: 2).expanded(by: WandWheelMetrics.focusOutset)
        XCTAssertEqual(wedge.liquidOutline(along: 0, inward: 0), wedge.outline(), "rest is the card's own shape")
        let rest = wedge.outline()
        let pulled = wedge.liquidOutline(along: 0.8, inward: 0)
        func bounds(_ points: [CGPoint]) -> CGRect {
            let xs = points.map(\.x), ys = points.map(\.y)
            return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
        }
        // Every part of the silhouette travels: the leading and trailing
        // ends both move clockwise, the leading end further.
        func angularExtent(_ points: [CGPoint]) -> (Double, Double) {
            let offsets = points.map { WandRadialLayout.angularDifference(WandRadialLayout.angle(x: Double($0.x), y: Double($0.y)), wedge.centerAngle) }
            return (offsets.min()!, offsets.max()!)
        }
        let (restStart, restEnd) = angularExtent(rest)
        let (pulledStart, pulledEnd) = angularExtent(pulled)
        XCTAssertGreaterThan(pulledEnd - restEnd, pulledStart - restStart, "the leading end reaches further")
        XCTAssertGreaterThan(pulledStart - restStart, 0, "the trailing end follows rather than staying pinned")
        XCTAssertTrue(pulled.allSatisfy { $0.x.isFinite && $0.y.isFinite })
        XCTAssertNotEqual(bounds(pulled), bounds(rest))
        let disc = WandLiquidDisc.outline(radius: 100, pull: .zero)
        XCTAssertEqual(disc.map { hypot($0.x, $0.y) }.max()!, 100, accuracy: 1e-9)
        let drop = WandLiquidDisc.outline(radius: 100, pull: CGPoint(x: 0.8, y: 0))
        XCTAssertGreaterThan(drop.map(\.x).max()!, 120, "the drop reaches toward the pull")
        XCTAssertGreaterThan(drop.map(\.x).min()!, -100, "and its trailing side follows")
    }

    // MARK: Renders

    @MainActor
    func testWheelRendersInOneFixedFrameForEveryCountAndOutlineState() throws {
        let home = try homeSnapshot(frontmost: .chrome)
        let layout = try XCTUnwrap(home.wandRadialLayout)
        let utility = PhysicalCell.modePickerEntry
        var states: [(String, ModeHUDSnapshot)] = [("home-rest", home)]

        var centrePull = home
        centrePull.pointerFocus = navigatorFocus(layout, from: .switchApp, moves: [(3.2, -2.4)])
        states.append(("home-centre-pull", centrePull))

        var ring = home
        ring.pointerFocus = navigatorFocus(layout, from: .switchApp, moves: [(0, -10)])
        states.append(("home-ring-arrival", ring))

        var along = home
        along.pointerFocus = navigatorFocus(layout, from: utility, moves: [(1.4, 0)])
        states.append(("ring-partial-along", along))

        var nearBoundary = home
        nearBoundary.pointerFocus = navigatorFocus(layout, from: utility, moves: [(3.1, 0.5)])
        states.append(("ring-near-boundary", nearBoundary))

        var inward = home
        inward.pointerFocus = navigatorFocus(layout, from: utility, moves: [(0, 5.2)])
        states.append(("ring-inward", inward))

        var diagonal = home
        diagonal.pointerFocus = navigatorFocus(layout, from: PhysicalCell(rawValue: 4)!, moves: [(-2.2, -2.6)])
        states.append(("ring-diagonal", diagonal))

        var armed = home
        armed.pointerFocus = ModeHUDPointerFocus(cell: PhysicalCell(rawValue: 1)!, isArmed: true)
        states.append(("ring-armed", armed))

        var adjusting = home
        adjusting.pointerFocus = ModeHUDPointerFocus(
            cell: PhysicalCell(rawValue: 1)!,
            adjustment: ModeHUDWheelAdjustment(pull: -0.7, netSteps: 2, sentSteps: 2, lastStepWasUp: true)
        )
        states.append(("ring-adjusting", adjusting))

        let vsCode = try homeSnapshot(frontmost: .vsCode)
        var vsCodeReview = vsCode
        vsCodeReview.wandReviewSelection = .wandReviewChanges
        vsCodeReview.pointerFocus = ModeHUDPointerFocus(cell: .wandReviewFiles, pullX: -0.35, pullY: 0)
        states.append(("home-vscode-outer-review", vsCodeReview))
        var fullSweep = vsCode
        fullSweep.pointerFocus = ModeHUDPointerFocus(cell: .wandReviewChanges)
        states.append(("home-vscode-full-sweep", fullSweep))

        var vsCodeRest = vsCode
        vsCodeRest.pointerFocus = ModeHUDPointerFocus(cell: .switchApp)
        states.append(("home-vscode-rest", vsCodeRest))

        let vsLayout = try XCTUnwrap(vsCode.wandRadialLayout)
        var leanOut = vsCode
        let appDirection = vsLayout.direction(at: try XCTUnwrap(vsLayout.ringIndex(of: .frontmostAppModeSelector)))
        leanOut.pointerFocus = navigatorFocus(vsLayout, from: .frontmostAppModeSelector,
                                              moves: [(appDirection.x * 4.5, appDirection.y * 4.5)])
        states.append(("home-vscode-app-lean-out", leanOut))

        // Follow the current Keys wedge. A fixed leftward move now reaches
        // the app selector and leaves both arrows folded. — GPT-6.3 Astra
        for (cell, name) in [(PhysicalCell.keysModeEntry, "home-keys"),
                             (.wandUndo, "home-outer-undo"), (.wandRedo, "home-outer-redo"),
                             (.wandYouTubeVolume, "home-outer-youtube-volume"),
                             (.wandYouTubePlayPause, "home-outer-youtube-play")] {
            let target = WandRadialNavigator.restingPosition(of: cell, in: layout)
            let moves = Array(repeating: (target.x / 60, target.y / 60), count: 60)
            var action = home
            action.pointerFocus = navigatorFocus(layout, from: .switchApp, moves: moves)
            XCTAssertEqual(action.pointerFocus?.cell, cell)
            states.append((name, action))
        }

        var volume = home
        volume.pointerFocus = ModeHUDPointerFocus(cell: .wandYouTubeVolume,
            adjustment: .init(pull: -0.55, netSteps: -1, sentSteps: 1, lastStepWasUp: true, isHorizontal: false, isHeld: true))
        states.append(("home-outer-youtube-adjusting", volume))
        var space = home
        space.pointerFocus = ModeHUDPointerFocus(cell: .wandSpace)
        states.append(("home-outer-space", space))

        var armedSwitch = home
        armedSwitch.pointerFocus = ModeHUDPointerFocus(cell: .switchApp, isArmed: true)
        states.append(("home-switch-app-armed", armedSwitch))

        var switchChoosing = home
        switchChoosing.pointerFocus = ModeHUDPointerFocus(
            cell: .switchApp, adjustment: ModeHUDWheelAdjustment(pull: 0.4, netSteps: 2, sentSteps: 2, lastStepWasUp: false))
        states.append(("home-switch-app-held-choosing", switchChoosing))

        var clipboardDotted = home
        clipboardDotted.pointerFocus = ModeHUDPointerFocus(
            cell: .clipboardWheelControl, adjustment: ModeHUDWheelAdjustment(pull: -0.3, netSteps: 1, sentSteps: 1, lastStepWasUp: true))
        states.append(("home-copy-paste-dotted", clipboardDotted))

        let keys = try childSnapshot(open: { self.select($0, 9) }, focus: { layout in
            self.navigatorFocus(layout, from: .modeExit, moves: [(-6.8, 2.4)])
        })
        states.append(("keys-odd", keys))

        let codex = try childSnapshot(open: { self.select($0, 2) }, frontmost: .codex)
        states.append(("codex-child", codex))
        let codexRing = try XCTUnwrap(codex.wandRadialLayout)
        let codexTargets: [(String, PhysicalCell, Double, Double)] = [
            ("speed", CodexMode.responseSpeedWheelCell, -4.1, -5.7),
            ("side-chat", CodexModeAction.openSideChat.cell, -6.7, -2.2),
            ("new-chat", CodexModeAction.newTask.cell, 6.7, -2.2),
            ("voice", CodexModeAction.toggleVoiceMode.cell, 6.7, 2.2)
        ]
        for (name, expected, x, y) in codexTargets {
            var aimed = codex
            aimed.pointerFocus = navigatorFocus(codexRing, from: .frontmostAppModeSelector, moves: [(x, y)])
            XCTAssertEqual(aimed.pointerFocus?.cell, expected)
            states.append(("codex-" + name, aimed))
        }


        // Utility submenu: Zoom (cell 11 on a child page, never Switch App)
        // in dotted mode, and plain unheld wedge selection on the same page.
        let zoomCell = try XCTUnwrap(WheelChordControl.zoom.utilityCell)
        let utilityZoom = try childSnapshot(open: { self.select($0, 12) }, focus: { _ in
            ModeHUDPointerFocus(cell: zoomCell, adjustment: ModeHUDWheelAdjustment(pull: 0.5, netSteps: -1, sentSteps: 1, lastStepWasUp: false))
        })
        states.append(("utility-zoom-dotted", utilityZoom))
        let utilityAim = try childSnapshot(open: { self.select($0, 12) }, focus: { layout in
            self.navigatorFocus(layout, from: .modeExit, moves: [(5, -6)])
        })
        states.append(("utility-wedge-selection", utilityAim))
        let quit = try childSnapshot(open: { self.select($0, 12) }, focus: { layout in
            let target = WandRadialNavigator.restingPosition(of: .wandQuitApp, in: layout)
            return self.navigatorFocus(layout, from: .modeExit, moves: [(target.x, target.y)])
        })
        let quitLayout = try XCTUnwrap(quit.wandRadialLayout)
        let index = try XCTUnwrap(quitLayout.ringIndex(of: .wandQuitApp))
        XCTAssertEqual(quitLayout.ring[index - 1], .storedPassword)
        XCTAssertEqual(quitLayout.ring[index + 1], .keysModeSelector)
        XCTAssertEqual(quit.pointerFocus?.cell, .wandQuitApp)
        let quitItem = try XCTUnwrap(quit.legend.first { $0.cell == .wandQuitApp })
        let quitEntry = WandRadialWheel.entry(for: quitItem, in: quitLayout)
        XCTAssertEqual(quitEntry.title, ModeUtilityAction.quitApp.actionTitle)
        XCTAssertEqual(quitEntry.icons.first?.symbol, "xmark.circle.fill")
        states.append(("utility-quit-app", quit))
        // Select all's second and third layers, using the real Utility page.
        for cell in [PhysicalCell.wandBackspace, .wandCopy] {
            let snapshot = try childSnapshot(open: { self.select($0, 12) }, focus: { _ in
                ModeHUDPointerFocus(cell: cell)
            })
            states.append((cell == .wandBackspace ? "utility-outer-backspace" : "utility-outer-copy", snapshot))
        }

        var followUp = home
        followUp.pointerFocus = ModeHUDPointerFocus(cell: .wandSelectAll)
        states.append(("home-follow-up", followUp))
        states.append(("home-follow-up-waiting", home))
        var chromeHome = home
        chromeHome.pointerFocus = ModeHUDPointerFocus(cell: .frontmostAppModeSelector)
        states.append(("home-app-artwork", chromeHome))

        // Check the label and arrows in the expanded card while its parent
        // is still selected, as well as when pointing at the outer action.
        for (name, cell) in [("zoom-parent", PhysicalCell.modePickerEntry), ("levels", .wandLevels),
                             ("space-parent", .wandSpace), ("select-all", .wandSelectAll),
                             ("play-pause", .wandPlayPause), ("next-track", .wandNextTrack),
                             ("draw", .wandHandwriting), ("new-chat", .wandCodexNewChat)] {
            var expanded = home
            expanded.pointerFocus = ModeHUDPointerFocus(cell: cell)
            states.append(("home-" + name, expanded))
        }

        // Zoom is the sole outer card one reach beyond home Utility.
        var zoomAimed = home
        zoomAimed.pointerFocus = navigatorFocus(layout, from: .modePickerEntry,
                                                moves: [(sin(layout.outerAngle(at: layout.outerIndex(of: .wandZoom)!)) * 17,
                                                         -cos(layout.outerAngle(at: layout.outerIndex(of: .wandZoom)!)) * 17)])
        states.append(("home-outer-zoom-aimed", zoomAimed))
        var zoomAdjusting = home
        zoomAdjusting.pointerFocus = ModeHUDPointerFocus(
            cell: .wandZoom, adjustment: ModeHUDWheelAdjustment(pull: 0.6, netSteps: 2, sentSteps: 2, lastStepWasUp: true))
        states.append(("home-outer-zoom-adjusting", zoomAdjusting))
        // Spaces moves left and right on the wand: ↔ title and arrows.
        let spacesAdjusting = try childSnapshot(open: { self.select($0, 12) }, focus: { _ in
            ModeHUDPointerFocus(cell: .spacesWheelControl, adjustment: ModeHUDWheelAdjustment(
                pull: 0.5, netSteps: 1, sentSteps: 1, lastStepWasUp: false, isHorizontal: true))
        })
        states.append(("utility-spaces-adjusting", spacesAdjusting))

        var sizes: Set<String> = []
        var images: [(String, NSImage)] = []
        for (name, snapshot) in states {
            let image = try render(snapshot)
            sizes.insert("\(image.size.width)x\(image.size.height)")
            images.append((name, image))
        }
        XCTAssertEqual(sizes.count, 1, "no count or outline state may change the panel: \(sizes)")
        let size = try XCTUnwrap(images.first?.1.size)
        XCTAssertEqual(size.width, WandWheelMetrics.panelWidth, accuracy: 1)

        if let directory = ProcessInfo.processInfo.environment["WAND_RADIAL_VISUAL_OUTPUT"] {
            // ImageRenderer cannot draw AppKit's native glass, so inspection
            // renders show the wheel over a dark stand-in.
            try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
            // Each case's fitted text, beside its PNG, so the shared fitting
            // rules can be judged card by card (size, rows, tilt, arrows).
            var report = ""
            for (name, snapshot) in states {
                report += Self.typographyReport(name: name, snapshot: snapshot)
            }
            try report.write(toFile: (directory as NSString).appendingPathComponent("typography.txt"), atomically: true, encoding: .utf8)
            // Nothing under the wheel at rest; a result message when there is one.
            for (name, feedback) in [("home-rest", nil), ("home-feedback", ModeHUDFeedback(message: "Copied", tone: .confirmed))] {
                let model = ModeHUDViewModel(source: .wand, appIconProvider: NoRadialIconProvider())
                model.apply(home)
                model.feedback = feedback
                let renderer = ImageRenderer(content: ModeHUDView(model: model, usesNativeGlass: false).background(Color(white: 0.11)))
                renderer.scale = 2
                let image = try XCTUnwrap(renderer.nsImage)
                let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(image.tiffRepresentation)))
                try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                    .write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(name).png"))
            }
            for (name, snapshot) in states {
                let icons: ModeHUDAppIconProviding = name.contains("artwork") ? SystemIconProvider() : NoRadialIconProvider()
                let model = ModeHUDViewModel(source: .wand, appIconProvider: icons)
                model.apply(snapshot)
                model.wandShowingFollowUps = name.hasPrefix("home-follow-up")
                let content = WandRadialWheel(model: model, reduceMotion: false, usesNativeGlass: false)
                    .padding(WandWheelMetrics.panelPadding)
                    .padding(.horizontal, WandWheelMetrics.sideRoom)
                    .background(RoundedRectangle(cornerRadius: 27).fill(Color(white: 0.11)))
                let renderer = ImageRenderer(content: content)
                renderer.scale = 2
                let image = try XCTUnwrap(renderer.nsImage)
                let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(image.tiffRepresentation)))
                let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                try png.write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(name).png"))
            }
        }
    }
}

extension WandRadialHUDTests {
    /// One line per drawn card: slot, size, rows and tilt, plus the arrow
    /// pair for an adjusting card, exactly as the wheel plans them.
    static func typographyReport(name: String, snapshot: ModeHUDSnapshot) -> String {
        guard let layout = snapshot.wandRadialLayout else { return "" }
        let geometry = WandWheelGeometry(layout: layout)
        let cards = Dictionary(snapshot.legend.map {
            ($0.cell, WandRadialWheel.entry(for: $0, in: geometry.layout))
        }, uniquingKeysWith: { first, _ in first })
        let plan = WandWheelPlan.plan(for: geometry, cards: cards)
        func describe(_ slot: String, _ cell: PhysicalCell, _ text: WandCardText?) -> String {
            guard let text else { return "  \(slot) \(cell.rawValue): no layout\n" }
            let rows = text.lines.map(\.text).joined(separator: " | ")
            let caption = text.label.text.isEmpty ? "" : " [caption: \(text.label.text)]"
            return String(format: "  %@ %d: %.1f pt, %d row(s), tilt %.0f°: %@%@\n", slot, cell.rawValue, text.titleSize,
                          text.lines.count, text.rotation * 180 / .pi, rows, caption)
        }
        var out = "\(name) (shared \(plan.sharedSize) pt)\n"
        if let center = layout.center { out += describe("centre", center, plan.center?.text) }
        for (index, cell) in layout.ring.enumerated() { out += describe("ring\(index)", cell, plan.ring[index].text) }
        for (index, card) in layout.outer.enumerated() where index < plan.outer.count {
            out += describe("outer\(index)", card.cell, plan.outer[index].text)
        }
        if let focus = snapshot.pointerFocus, let adjustment = focus.adjustment, let slot = geometry.slot(for: focus.cell) {
            if let arrows = WandAdjustArrowPlacement.points(for: slot, horizontal: adjustment.isHorizontal, in: geometry,
                                                            avoiding: plan.text(for: slot)) {
                out += String(format: "  arrows %d: (%.0f, %.0f) (%.0f, %.0f)\n", focus.cell.rawValue,
                              arrows.negative.x, arrows.negative.y, arrows.positive.x, arrows.positive.y)
            }
        }
        return out
    }
}

private final class NoRadialIconProvider: ModeHUDAppIconProviding {
    func icon(for backdrop: ModeHUDAppBackdrop) -> NSImage? { nil }
}

/// Inspection only: a real installed system icon stands in for the app.
private final class SystemIconProvider: ModeHUDAppIconProviding {
    func icon(for backdrop: ModeHUDAppBackdrop) -> NSImage? {
        NSWorkspace.shared.icon(forFile: "/System/Applications/Calculator.app")
    }
}

final class WandWheelPlanTimingTests: XCTestCase {
    /// First use of a new card count must not hitch the main thread.
    func testPlanningANewWheelIsCheap() {
        for count in [9, 13, 15, 16] {
            let cells = PhysicalCell.all.filter { $0 != .modeExit } + [.wandPlayPause, .wandReviewChanges, .wandReviewFiles, .switchApp]
            let layout = WandRadialLayout(center: .modeExit, ring: Array(cells.prefix(count)))
            let cards = Dictionary(uniqueKeysWithValues: layout.cells.map {
                ($0, WandWheelPlan.Entry(title: "Horizontal Scroll + Wheel \(count)", label: "CORSAIR 12"))
            })
            let start = ProcessInfo.processInfo.systemUptime
            _ = WandWheelPlan.plan(for: WandWheelGeometry(layout: layout), cards: cards)
            let elapsed = ProcessInfo.processInfo.systemUptime - start
            XCTAssertLessThan(elapsed, 0.25, "\(count) cards took \(elapsed) s")
        }
    }
}

/// Ethan: "make the text bigger in the HUD". Larger whole-word titles laid
/// out in each card's real shape, at a size most cards share.
final class WandWheelTypographyTests: XCTestCase {
    private func snapshot(_ frontmost: AppSpecificTarget?, open: [Int] = []) -> ModeHUDSnapshot {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.resolveFrontmostApp = {
            FrontmostAppModeContext(target: frontmost, displayName: frontmost?.displayName ?? "Finder", bundleIdentifier: frontmost?.bundleIdentifier)
        }
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        for raw in open {
            let cell = PhysicalCell(rawValue: raw)!
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .press))
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .release))
        }
        return hud.snapshots.last!
    }

    private func opened(_ frontmost: AppSpecificTarget?, open: [Int] = []) -> (ModePickerCoordinator, ModeHUDSnapshot) {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.resolveFrontmostApp = {
            FrontmostAppModeContext(target: frontmost, displayName: frontmost?.displayName ?? "Finder", bundleIdentifier: frontmost?.bundleIdentifier)
        }
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        for raw in open {
            let cell = PhysicalCell(rawValue: raw)!
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .press))
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .release))
        }
        return (coordinator, hud.snapshots.last!)
    }

    private func entries(_ snapshot: ModeHUDSnapshot) -> [PhysicalCell: WandWheelPlan.Entry] {
        Dictionary(snapshot.legend.map {
            // Plan exactly what the wheel draws, motion arrow included.
            ($0.cell, WandWheelPlan.Entry(title: $0.displayTitle(on: .wand), label: $0.printedControlLabel(on: .wand).uppercased(),
                                          reservesArrows: $0.gesture?.isAvailable(on: .wand) == true))
        }, uniquingKeysWith: { first, _ in first })
    }

    private func plan(
        _ snapshot: ModeHUDSnapshot,
        tilt: WandCardTypography.TiltPolicy = .whenLarger
    ) -> (WandWheelGeometry, WandWheelPlan) {
        let geometry = WandWheelGeometry(layout: snapshot.wandRadialLayout!)
        return (geometry, WandWheelPlan.plan(for: geometry, cards: entries(snapshot), tilt: tilt))
    }

    private var everyPage: [(String, ModeHUDSnapshot)] {
        [("home", snapshot(.chrome)), ("VS Code home", snapshot(.vsCode)), ("Finder home", snapshot(nil)),
         ("Keys", snapshot(.chrome, open: [9])), ("Codex", snapshot(.codex, open: [2])),
         ("Utility", snapshot(.chrome, open: [12])), ("Extra Utilities", snapshot(.chrome, open: [12, 12])),
         ("Chrome", snapshot(.chrome, open: [2])), ("VS Code", snapshot(.vsCode, open: [2])),
         ("Spotify", snapshot(.spotify, open: [2]))]
    }

    func testTitlesAreAsLargeAsTheirCardsAllow() {
        // The first wheel capped every ring title at 13 pt, and the crowded
        // VS Code home fell to 9.5 pt; the level-only planner reached 18 and
        // 17.5. Ethan: "make it as big as possible".
        let pages: [(String, ModeHUDSnapshot, CGFloat, CGFloat)] = [
            ("home", snapshot(.chrome), 21.5, 16.5),
            ("VS Code home", snapshot(.vsCode), 19.5, 13),
            ("Keys", snapshot(.chrome, open: [9]), 25.5, 21.5),
            ("Codex", snapshot(.codex, open: [2]), 25.5, 22),
            ("Utility", snapshot(.chrome, open: [12]), 20.5, 18.5),
            ("Chrome", snapshot(.chrome, open: [2]), 25.5, 24),
        ]
        for (name, page, sharedFloor, cardFloor) in pages {
            let (_, plan) = plan(page)
            XCTAssertGreaterThanOrEqual(plan.sharedSize, sharedFloor, name)
            for card in plan.ring { XCTAssertGreaterThanOrEqual(card.titleSize, cardFloor, "\(name) card") }
            XCTAssertGreaterThanOrEqual(plan.center?.titleSize ?? 0, 28, "\(name) centre")
            XCTAssertLessThanOrEqual(plan.sharedSize, WandCardTypography.maximumRingSize)
        }
    }

    func testOneLongTitleNeverShrinksTheRestOfTheWheel() {
        let page = snapshot(.vsCode)
        let geometry = WandWheelGeometry(layout: page.wandRadialLayout!)
        let normal = WandWheelPlan.plan(for: geometry, cards: entries(page))
        var cards = entries(page)
        let victim = page.wandRadialLayout!.ring[3]
        cards[victim] = .init(title: "An extraordinarily long hypothetical action name that cannot fit comfortably", label: "WAND")
        let long = WandWheelPlan.plan(for: geometry, cards: cards)
        XCTAssertGreaterThanOrEqual(long.sharedSize, normal.sharedSize - WandCardTypography.step,
                                    "one outlier moves the shared size by at most one step")
        XCTAssertLessThan(long.ring[3].titleSize, long.sharedSize - 2, "the long title shrinks on its own")
        for index in long.ring.indices where index != 3 {
            XCTAssertGreaterThanOrEqual(long.ring[index].titleSize, normal.ring[index].titleSize - WandCardTypography.step)
        }
    }

    func testEveryTitleKeepsWholeWordsInsideItsOwnCard() {
        for (_, page) in everyPage {
            let (geometry, plan) = plan(page)
            for (index, cell) in geometry.layout.ring.enumerated() {
                let item = page.legend.first { $0.cell == cell }!
                guard let text = plan.ring[index].text else { return XCTFail("\(item.actionTitle) has no layout") }
                // Whole words in order; a slash compound may wrap just after its slash.
                func unwrapped(_ value: String) -> String { value.replacingOccurrences(of: "/ ", with: "/") }
                let normalized = item.displayTitle(on: .wand).split(separator: " ").joined(separator: " ")
                XCTAssertEqual(unwrapped(text.lines.map(\.text).joined(separator: " ")), unwrapped(normalized), "whole words, in order")
                XCTAssertLessThanOrEqual(text.lines.count, WandCardTypography.maximumLines)
                if normalized == CodexModeAction.pasteVoiceCommand.title {
                    XCTAssertTrue(text.lines.contains { $0.text.contains("“\(CodexMode.voiceCommand)”") },
                                  "The slash and both quotes stay with the command on one line")
                }
                for line in text.lines {
                    XCTAssertLessThanOrEqual(line.measured, line.room + 0.01, "\(line.text) fits its line")
                    XCTAssertFalse(["·", "/", "+"].contains(String(line.text.prefix(1))), "no line starts with a separator: \(line.text)")
                }
                XCTAssertEqual(text.label.text, item.printedControlLabel(on: .wand).uppercased(), "the printed label stays underneath")
                XCTAssertGreaterThan(text.label.center.y, text.lines.last!.center.y)
                // Where it is drawn, including any tilt.
                let wedge = geometry.wedge(at: index)
                for corners in text.drawnCorners {
                    for corner in corners {
                        XCTAssertTrue(wedge.contains(corner, margin: 0), "\(item.actionTitle) stays inside its card")
                    }
                }
                for (a, b) in zip(text.rows, text.rows.dropFirst()) {
                    XCTAssertLessThanOrEqual(a.maxY, b.minY + 0.01, "rows never overlap")
                }
            }
        }
        let codex = plan(snapshot(.codex, open: [2]))
        let voice = codex.0.layout.ring.firstIndex { $0.rawValue == 12 }!
        XCTAssertFalse(codex.1.ring[voice].text!.label.text.contains("❌"), "accepted Voice control has no stale repair marker")
    }

    // MARK: Tilt

    /// Ethan: "make the text be like angled correctly so it has more space ...
    /// although it's easier to read [level]". A card tilts only to follow its
    /// own shape, and only where that makes its title clearly larger.
    func testTiltFollowsItsCardExactlyAndAlwaysReadsUpright() {
        for (name, page) in everyPage {
            let (geometry, plan) = plan(page)
            for (index, card) in plan.ring.enumerated() {
                guard let text = card.text, text.rotation != 0 else { continue }
                XCTAssertLessThanOrEqual(abs(text.rotation), WandCardTypography.maximumTilt + 1e-9,
                                         "\(name): never steeper than the limit, never upside down")
                let theta = geometry.layout.angle(at: index)
                let along = WandWheelGeometry.upright(theta - .pi / 2), across = WandWheelGeometry.upright(theta)
                XCTAssertTrue(abs(text.rotation - along) < 1e-9 || abs(text.rotation - across) < 1e-9,
                              "\(name): exactly along or across its card, never a random slant")
                XCTAssertLessThanOrEqual(text.lines.count, WandCardTypography.maximumTiltedLines,
                                         "\(name): a tilted block stays short")
                // Its lines read left to right.
                let start = text.drawn(CGPoint(x: -10, y: 0)), end = text.drawn(CGPoint(x: 10, y: 0))
                XCTAssertGreaterThan(end.x, start.x)
            }
        }
    }

    func testTiltIsUsedOnlyWhereItMakesTheTitleClearlyLarger() {
        XCTAssertFalse(WandCardTypography.tiltEarnsSpace(tilted: 22, flat: 21), "1 pt is not worth a tilt")
        XCTAssertFalse(WandCardTypography.tiltEarnsSpace(tilted: 26, flat: 24.5), "nor 6% on a roomy card")
        XCTAssertTrue(WandCardTypography.tiltEarnsSpace(tilted: 22, flat: 15.5))
        XCTAssertTrue(WandCardTypography.tiltEarnsSpace(tilted: 12, flat: nil), "level text that cannot fit at all")
        // The tilted search starts at the first size that could win.
        XCTAssertEqual(WandCardTypography.smallestWorthwhileTilt(flat: 21), 23.5)
        XCTAssertTrue(WandCardTypography.tiltEarnsSpace(tilted: 23.5, flat: 21))
        XCTAssertFalse(WandCardTypography.tiltEarnsSpace(tilted: 23, flat: 21))
        for (name, page) in everyPage {
            let (geometry, plan) = plan(page)
            let cards = entries(page)
            for (index, card) in plan.ring.enumerated() {
                guard let text = card.text, text.rotation != 0, let entry = cards[geometry.layout.ring[index]] else { continue }
                let flat = WandCardTextLayout(title: entry.title, label: entry.label, lock: false,
                                              room: WandCardRoom(shape: .wedge(geometry.wedge(at: index))),
                                              anchors: geometry.textAnchors(at: index))
                    .readableSize(maximum: WandCardTypography.maximumRingSize)
                XCTAssertGreaterThanOrEqual(text.titleSize - min(flat ?? 0, text.titleSize), WandCardTypography.tiltGain,
                                            "\(name): \(entry.title) tilts to \(text.titleSize) pt only because level text reaches \(flat ?? 0) pt")
            }
            let (_, level) = self.plan(page, tilt: .never)
            XCTAssertTrue(level.ring.allSatisfy { ($0.text?.rotation ?? 0) == 0 })
        }
    }

    func testTiltNeverShrinksACardAndKeepsMostOfTheWheelLevel() {
        for (name, page) in everyPage {
            let (_, tilted) = plan(page)
            let (_, level) = plan(page, tilt: .never)
            XCTAssertGreaterThanOrEqual(tilted.sharedSize, level.sharedSize, name)
            for (a, b) in zip(tilted.ring, level.ring) {
                XCTAssertGreaterThanOrEqual(a.titleSize, b.titleSize, "\(name): no card is smaller for its neighbours tilting")
            }
            let count = tilted.ring.filter { ($0.text?.rotation ?? 0) != 0 }.count
            XCTAssertLessThanOrEqual(count * 2, tilted.ring.count, "\(name): most cards stay level")
        }
        // The amount of improvement depends on the authored labels. Every
        // page above still proves tilt never shrinks a card or the shared size.
    }

    func testTiltedTextIsDrawnTurnedAboutTheWheelCentre() {
        let line = WandCardText.Line(text: "A", center: CGPoint(x: 0, y: -200), room: 50, measured: 10)
        var text = WandCardText(titleSize: 20, lineHeight: 24, lines: [line], label: line, lock: nil)
        XCTAssertEqual(text.drawn(line.center), line.center, "level text is drawn where it was laid out")
        text.rotation = .pi / 6
        let drawn = text.drawn(line.center)
        // 12 o'clock turned 30° clockwise lands at 1 o'clock.
        XCTAssertEqual(drawn.x, 200 * sin(.pi / 6), accuracy: 1e-9)
        XCTAssertEqual(drawn.y, -200 * cos(.pi / 6), accuracy: 1e-9)
        XCTAssertEqual(WandWheelGeometry.upright(.pi * 5 / 6), -.pi / 6, accuracy: 1e-9, "never upside down")
        XCTAssertEqual(WandWheelGeometry.upright(-.pi * 2 / 3), .pi / 3, accuracy: 1e-9)
    }

    func testSeparatorsStayWithTheWordBeforeThem() {
        XCTAssertEqual(WandCardTextLayout.breakableWords("YouTube · Hold 2× / Scrub + Wheel"),
                       ["YouTube ·", "Hold", "2× /", "Scrub +", "Wheel"])
        XCTAssertEqual(WandCardTextLayout.breakableWords("⌘S Save"), ["⌘S", "Save"])
    }

    /// A slash compound may wrap after its slash, which stays on the first
    /// row; spaced separators, short halves and symbols never split.
    func testSlashCompoundsMayWrapAfterTheSlash() {
        func tokens(_ title: String) -> [String] {
            WandCardTextLayout.breakableTokens(title).map { ($0.attached ? "+" : "") + $0.text }
        }
        XCTAssertEqual(tokens("Play/Pause"), ["Play/", "+Pause"])
        XCTAssertEqual(tokens("Pin/Unpin + Hold 2"), ["Pin/", "+Unpin +", "Hold", "2"])
        XCTAssertEqual(tokens("Copy / Paste ↕"), ["Copy /", "Paste ↕"])
        XCTAssertEqual(tokens("1/2 A/B"), ["1/2", "A/B"])
    }

    /// Ethan (2026-10-30) uses the wand lounging back from the screen. The
    /// narrow 12 o'clock wedge's Play/Pause used one small row; it now wraps
    /// at its slash and matches its neighbours.
    func testNarrowSlashCompoundWrapsToReachTheSharedSize() {
        // Play/Pause in the narrow 12 o'clock wedge, where it used to sit.
        let page = snapshot(.chrome)
        let home = page.wandRadialLayout!
        let layout = WandRadialLayout(center: home.center, ring: home.ring.filter { $0 != .wandPlayPause } + [.wandPlayPause])
        let geometry = WandWheelGeometry(layout: layout)
        let plan = WandWheelPlan.plan(for: geometry, cards: entries(page))
        let index = layout.ring.firstIndex(of: .wandPlayPause)!
        let text = plan.ring[index].text!
        XCTAssertEqual(text.lines.map(\.text), ["Play/", "Pause"])
        XCTAssertEqual(text.titleSize, plan.sharedSize, "no longer an outlier")
        XCTAssertEqual(text.rotation, 0)
    }

    /// Outer cards use the ring's fitting rules: inside their own band,
    /// upright, level unless following the band clearly earns space, and
    /// siblings on one parent wedge share a size.
    func testOuterCardsFitTheirBandsUprightAndSiblingsShareOneSize() {
        for (name, page) in [("home", snapshot(.chrome)), ("VS Code home", snapshot(.vsCode))] {
            let (geometry, plan) = plan(page)
            let layout = geometry.layout
            XCTAssertEqual(plan.outer.count, layout.outer.count, name)
            for (index, card) in layout.outer.enumerated() {
                let text = try! XCTUnwrap(plan.outer[index].text, "\(name) \(card.cell)")
                let wedge = geometry.outerWedge(at: index)
                for corners in text.drawnCorners where corners[0] != corners[1] {
                    for corner in corners { XCTAssertTrue(wedge.contains(corner, margin: 0), "\(name): \(card.cell) stays in its band") }
                }
                XCTAssertGreaterThan(text.rotation, -.pi / 2 - 1e-9)
                XCTAssertLessThanOrEqual(text.rotation, .pi / 2 + 1e-9, "never upside down")
                let start = text.drawn(CGPoint(x: -10, y: 0)), end = text.drawn(CGPoint(x: 10, y: 0))
                XCTAssertTrue(end.x > start.x || (abs(end.x - start.x) < 1e-6 && end.y > start.y), "\(name): reads forward")
                XCTAssertLessThanOrEqual(text.lines.count, card.height == .large ? 2 : 1)
                // Undo and Space reach 26+ pt; New Codex chat and the review
                // pair are limited by their narrow sectors.
                XCTAssertGreaterThanOrEqual(text.titleSize, card.height == .large ? 15 : 18, "\(name): \(card.cell) readable")
                if [.wandReviewFiles, .wandReviewChanges].contains(card.cell) {
                    XCTAssertGreaterThanOrEqual(text.titleSize, 18, "both VS Code shortcuts must remain readable")
                }
                if [.wandUndo, .wandSpeed, .wandNextTrack].contains(card.cell) { XCTAssertGreaterThanOrEqual(text.titleSize, 26, "\(name): \(card.cell)") }
                if text.rotation != 0 {
                    let options = WandOuterCardText.candidates(title: page.legend.first { $0.cell == card.cell }!.displayTitle(on: .wand),
                                                               wedge: wedge, lines: card.height == .large ? 2 : 1)
                    XCTAssertLessThan(options.flatBest ?? 0, text.titleSize, "\(name): \(card.cell) tilts only where level text cannot reach its size")
                }
                for sibling in layout.outer.indices where layout.outer[sibling].parent == card.parent
                    && layout.outer[sibling].layer == card.layer {
                    XCTAssertEqual(plan.outer[sibling].titleSize, plan.outer[index].titleSize, "\(name): siblings match")
                }
            }
        }
    }

    /// Adjustment arrows never print over a title, on every card the wand
    /// can adjust, along that control's own axis (and Switch App choosing).
    func testAdjustmentArrowsKeepClearOfEveryTitle() {
        let pages: [(String, AppSpecificTarget?, [Int])] = [
            ("home", .chrome, []), ("VS Code home", .vsCode, []), ("Keys", .chrome, [9]), ("Codex", .codex, [2]),
            ("Utility", .chrome, [12]), ("Extra Utilities", .chrome, [12, 12]), ("Chrome", .chrome, [2]),
            ("VS Code", .vsCode, [2]), ("Spotify", .spotify, [2]),
        ]
        var checked = 0
        for (name, frontmost, open) in pages {
            let (coordinator, page) = opened(frontmost, open: open)
            let (geometry, plan) = plan(page)
            var axes: [(PhysicalCell, Bool)] = geometry.layout.cells.compactMap { cell in
                coordinator.wandAdjustableControl(for: cell).map { (cell, $0.wandAxis == .horizontal) }
            }
            if open.isEmpty { axes.append((.switchApp, true)) }
            for (cell, horizontal) in axes {
                guard let slot = geometry.slot(for: cell), let text = plan.text(for: slot) else { continue }
                let arrows = WandAdjustArrowPlacement.points(for: slot, horizontal: horizontal, in: geometry, avoiding: text)
                guard let arrows else { XCTFail("\(name): \(cell.rawValue) has no arrows"); continue }
                let rows = WandAdjustArrowPlacement.drawnRows(text)
                for point in [arrows.negative, arrows.positive] {
                    let local = CGPoint(x: point.x - geometry.center.x, y: point.y - geometry.center.y)
                    let distance = rows.map { $0.distance(to: local) }.min() ?? .infinity
                    XCTAssertGreaterThanOrEqual(distance, WandAdjustArrowPlacement.textClearance,
                                                "\(name): \(cell.rawValue) \(horizontal ? "↔" : "↕") arrow overlaps its title")
                }
                checked += 1
            }
        }
        XCTAssertGreaterThan(checked, 10, "the adjustable cards were found")
    }
}

/// Ethan: the liquid outline should travel between cards, not fade out and
/// reappear.
final class WandLiquidMorphTests: XCTestCase {
    private let geometry = WandWheelGeometry(layout: WandRadialLayout(center: .switchApp, ring: PhysicalCell.all.filter { $0 != .switchApp }))
    private var wedge: WandWedge { geometry.wedge(at: 1).expanded(by: WandWheelMetrics.focusOutset) }
    private let radius = WandWheelMetrics.centerRadius + WandWheelMetrics.focusOutset

    private func area(_ points: [CGPoint]) -> CGFloat {
        abs(points.indices.reduce(CGFloat(0)) { sum, index in
            let p = points[index], q = points[(index + 1) % points.count]
            return sum + p.x * q.y - q.x * p.y
        }) / 2
    }

    func testFreshCentrePreviewCannotSwingAnIncomingOutline() {
        func shape(_ progress: Double, _ angle: Double) -> WandLiquidMorphOutline {
            WandLiquidMorphOutline(progress: progress, angle: angle, pullX: 0, pullY: 0, wedge: wedge, discRadius: radius)
        }
        let departure = 2 * Double.pi + 0.3
        var incoming = shape(1, departure)
        let original = incoming.animatableData
        let preview = shape(0, departure - .pi).animatableData
        for fraction in [0.05, 0.5, 0.9, 0.999] {
            var delta = preview - original
            delta.scale(by: fraction)
            incoming.animatableData = original + delta
            XCTAssertEqual(incoming.angle, departure, accuracy: 1e-9)
            XCTAssertEqual(incoming.progress, 1 - fraction, accuracy: 1e-9)
        }
        XCTAssertEqual(preview, shape(0, departure).animatableData)
    }

    func testSweepMatchesExhaustiveIntersectionsIncludingTwelveOClock() {
        // Independent reference for the previous per-ray exhaustive scan.
        // Compare every ray, including grazing corners and live stretch. — GPT-6.3 Astra
        func scan(_ points: [CGPoint], _ center: CGPoint) -> [CGFloat] {
            (0..<WandLiquidMorph.samples).map { i in
                let a = 2 * Double.pi * Double(i) / Double(WandLiquidMorph.samples)
                let rx = sin(a), ry = -cos(a)
                var best: CGFloat = 0
                for j in points.indices {
                    let p = points[j], q = points[(j + 1) % points.count]
                    let dx = q.x - p.x, dy = q.y - p.y
                    let d = rx * dy - ry * dx
                    guard abs(d) > 1e-9 else { continue }
                    let x = p.x - center.x, y = p.y - center.y
                    let s = (x * ry - y * rx) / d
                    if s >= 0 && s <= 1 { best = max(best, (x * dy - y * dx) / d) }
                }
                return best
            }
        }
        var polygons = [WandLiquidDisc.outline(radius: radius, pull: .zero)]
        for i in geometry.layout.ring.indices {
            let card = geometry.wedge(at: i).expanded(by: WandWheelMetrics.focusOutset)
            for t in [-1.0, 0, 0.6, 1] {
                polygons.append(card.liquidOutline(along: t, inward: abs(t)))
                polygons.append(WandLiquidDisc.outline(radius: radius, pull: CGPoint(x: t, y: -0.4)))
            }
        }
        for points in polygons {
            let c = WandLiquidMorph.centroid(points)
            let radii = WandLiquidMorph.radii(points, center: c)
            for (x, y) in zip(radii, scan(points, c)) { XCTAssertEqual(x, y, accuracy: 1e-7) }
        }
        if ProcessInfo.processInfo.environment["WAND_MORPH_BENCHMARK"] != nil {
            for (name, measure) in [("scan", scan), ("sweep", WandLiquidMorph.radii)] {
                let start = ProcessInfo.processInfo.systemUptime
                var check: CGFloat = 0
                for _ in 0..<12 {
                    for points in polygons {
                        check += measure(points, WandLiquidMorph.centroid(points)).reduce(0, +)
                    }
                }
                let elapsed = ProcessInfo.processInfo.systemUptime - start
                print(name, polygons.count * 12, elapsed, check)
            }
        }
    }

    func testTheEndsAreExactlyTheExistingOutlines() {
        let pull = CGPoint(x: 0.2, y: -0.3)
        XCTAssertEqual(WandLiquidMorph.outline(progress: 0, angle: wedge.centerAngle, pull: pull, wedge: wedge, discRadius: radius),
                       WandLiquidDisc.outline(radius: radius, pull: pull))
        let parts = wedge.components(ofPull: pull)
        XCTAssertEqual(WandLiquidMorph.outline(progress: 1, angle: wedge.centerAngle, pull: pull, wedge: wedge, discRadius: radius),
                       wedge.liquidOutline(along: parts.along, inward: parts.inward))
    }

    func testReturningToCenterDoesNotJumpAtDeparture() {
        let start = WandLiquidMorph.centroid(WandLiquidMorph.outline(progress: 1, angle: wedge.centerAngle,
            pull: .zero, wedge: wedge, discRadius: radius))
        let next = WandLiquidMorph.centroid(WandLiquidMorph.outline(progress: 0.999, angle: wedge.centerAngle,
            pull: .zero, wedge: wedge, discRadius: radius))
        XCTAssertLessThan(hypot(next.x - start.x, next.y - start.y), 1,
                          "a tiny animation step must not snap the outline inward")
    }

    func testTheMorphTravelsAsOneSolidBlobNeverFading() {
        let direction = WandWedge.radial(wedge.centerAngle)
        var previous: CGFloat = -1
        let smallest = min(area(WandLiquidDisc.outline(radius: radius, pull: .zero)), area(wedge.outline()))
        do {
            previous = -1
            for step in 0...20 {
                let progress = Double(step) / 20
                let points = WandLiquidMorph.outline(progress: progress, angle: wedge.centerAngle, pull: .zero,
                                                     wedge: wedge, discRadius: radius)
                XCTAssertTrue(points.allSatisfy { $0.x.isFinite && $0.y.isFinite })
                XCTAssertGreaterThan(area(points), smallest * 0.5, "the outline never shrinks away")
                let centre = WandLiquidMorph.centroid(points)
                let travel = centre.x * direction.x + centre.y * direction.y
                XCTAssertGreaterThanOrEqual(travel, previous - 0.5, "it moves steadily toward the card")
                previous = travel
            }
        }
    }
}

/// Frames of the centre-to-card morph and a card-to-card slide, rendered at
/// fixed progress because ImageRenderer cannot capture a running animation.
/// Set WAND_RADIAL_VISUAL_OUTPUT to keep them.
/// Ethan (2026-10-30): "make that item animation fully seamless so it animates
/// all the way instead of jumps at a certain point ... like a blob moving
/// around." SwiftUI interpolates the outline's animatable values (progress,
/// angle, pull, wedge) with the focus spring; this replays that spring so the
/// geometry and the rendered frames show the motion the HUD actually draws.
struct WandMorphReplay {
    struct State {
        var progress: Double
        var angle: Double
        var pull: CGPoint
        var wedge: WandWedge
    }
    static let radius = WandWheelMetrics.centerRadius + WandWheelMetrics.focusOutset

    /// Replay the exact response and damping used by the wheel. — GPT-6.3 Astra
    static func spring(_ t: Double, response: Double = WandCardLift.response, damping zeta: Double = WandCardLift.damping) -> Double {
        guard t > 0 else { return 0 }
        let omega = 2 * Double.pi / response, damped = omega * (1 - zeta * zeta).squareRoot()
        return 1 - exp(-zeta * omega * t) * (cos(damped * t) + zeta * omega / damped * sin(damped * t))
    }

    static func mix(_ a: State, _ b: State, _ f: Double) -> State {
        let c = CGFloat(f)
        var wedge = a.wedge
        wedge.halfWidth = a.wedge.halfWidth + (b.wedge.halfWidth - a.wedge.halfWidth) * f
        wedge.inner = a.wedge.inner + (b.wedge.inner - a.wedge.inner) * c
        wedge.outer = a.wedge.outer + (b.wedge.outer - a.wedge.outer) * c
        return State(progress: a.progress + (b.progress - a.progress) * f, angle: a.angle + (b.angle - a.angle) * f,
                     pull: CGPoint(x: a.pull.x + (b.pull.x - a.pull.x) * c, y: a.pull.y + (b.pull.y - a.pull.y) * c),
                     wedge: wedge)
    }

    /// The states at `step` intervals while one focus change springs from `a` to `b`.
    static func run(_ a: State, _ b: State, seconds: Double = 0.45, step: Double, response: Double = WandCardLift.response) -> [State] {
        stride(from: 0, through: seconds, by: step).map { mix(a, b, spring($0, response: response)) }
    }

    static func outline(_ s: State) -> [CGPoint] {
        WandLiquidMorph.outline(progress: s.progress, angle: s.angle, pull: s.pull, wedge: s.wedge, discRadius: radius)
    }

    /// Largest distance from any point of one outline to the other outline.
    static func gap(_ a: [CGPoint], _ b: [CGPoint]) -> CGFloat {
        func toPolygon(_ p: CGPoint, _ q: [CGPoint]) -> CGFloat {
            var best = CGFloat.infinity
            for i in q.indices {
                let u = q[i], v = q[(i + 1) % q.count]
                let d = CGPoint(x: v.x - u.x, y: v.y - u.y), len = d.x * d.x + d.y * d.y
                let t = len > 0 ? max(0, min(1, ((p.x - u.x) * d.x + (p.y - u.y) * d.y) / len)) : 0
                best = min(best, hypot(u.x + d.x * t - p.x, u.y + d.y * t - p.y))
            }
            return best
        }
        return max(a.map { toPolygon($0, b) }.max() ?? 0, b.map { toPolygon($0, a) }.max() ?? 0)
    }

    /// Straight between an outer card and the centre, the long way Ethan saw
    /// jump, with each direction also turned round halfway.
    static func farJourneys(_ geometry: WandWheelGeometry) -> [(String, [State], [State])] {
        // Measure the same distance on each release. The first band at Keys
        // is now Redo. The next band has a different radius and angle. — GPT-6.3 Astra
        let layout = geometry.layout, keys = layout.ringIndex(of: .keysModeEntry)!
        let first = layout.outerIndices(ofRing: keys, layer: 1).first!, angle = layout.outerAngle(at: first)
        let radial = WandWedge.radial(angle)
        func at(_ slot: WandWheelGeometry.Slot, _ progress: Double, pull: CGFloat) -> State {
            State(progress: progress, angle: angle, pull: CGPoint(x: radial.x * pull, y: radial.y * pull),
                  wedge: geometry.focusWedge(for: slot, angle: angle).expanded(by: WandWheelMetrics.focusOutset))
        }
        let outer = at(.outer(first), 1, pull: -0.5), centre = at(.center, 0, pull: 0.9)
        let response = WandRadialFocusStyle.farResponse
        func go(_ a: State, _ b: State, seconds: Double = 0.6) -> [State] { run(a, b, seconds: seconds, step: 0.001, response: response) }
        func turned(_ a: State, _ b: State) -> [State] {
            let half = go(a, b, seconds: 0.09)
            return half + go(half.last!, a).dropFirst()
        }
        return [
            ("outer-to-centre", [outer], go(outer, centre)),
            ("centre-to-outer", [centre], go(centre, outer)),
            ("outer-to-centre-and-back", [outer], turned(outer, centre)),
            ("centre-to-outer-and-back", [centre], turned(centre, outer)),
        ]
    }

    /// The five focus changes Ethan sees, on the real home layout.
    static func journeys(_ geometry: WandWheelGeometry) -> [(String, [State], [State])] {
        let layout = geometry.layout
        // Three neighbours across the top: 11, 12 and 1 o'clock.
        let eleven = layout.ringIndex(of: .wandCodexNewChat)!, noon = layout.ringIndex(of: .clipboardWheelControl)!
        let enter = layout.ringIndex(of: PhysicalCell(rawValue: 7)!)!
        func ring(_ i: Int, angle: Double? = nil) -> WandWedge {
            geometry.wedge(at: i, angle: angle).expanded(by: WandWheelMetrics.focusOutset)
        }
        func scaled(_ v: CGPoint, _ k: CGFloat) -> CGPoint { CGPoint(x: v.x * k, y: v.y * k) }
        let a = layout.angle(at: noon), radial = WandWedge.radial(a)
        // Centre drop leaning out toward Clipboard at noon, then arriving there.
        let centre = State(progress: 0, angle: a, pull: scaled(radial, 0.95), wedge: ring(noon))
        let onNoon = State(progress: 1, angle: a, pull: .zero, wedge: ring(noon))
        // The noon card drawn in toward the centre, then the centre leaning back.
        let leaving = State(progress: 1, angle: a, pull: scaled(radial, -0.95), wedge: ring(noon))
        let back = State(progress: 0, angle: a, pull: scaled(radial, 0.3), wedge: ring(noon))
        // New Codex chat (11 o'clock) to Clipboard (12) and on across 12 o'clock to Enter.
        let k = layout.angle(at: eleven), next = layout.angle(at: enter) + 2 * Double.pi
        let onEleven = State(progress: 1, angle: k, pull: scaled(WandWedge.tangent(k), 0.95), wedge: ring(eleven))
        let arrivedNoon = State(progress: 1, angle: a, pull: scaled(WandWedge.tangent(a), -0.9), wedge: ring(noon))
        let towardEnter = State(progress: 1, angle: a, pull: scaled(WandWedge.tangent(a), 0.95), wedge: ring(noon))
        let onEnter = State(progress: 1, angle: next, pull: scaled(WandWedge.tangent(next), -0.9), wedge: ring(enter, angle: next))
        // The Keys bearing is independent of the top three cards. — GPT-6.3 Astra
        let keys = layout.ringIndex(of: .keysModeEntry)!
        let keysAngle = layout.angle(at: keys)
        // One reach past Keys, then lean back towards it. — GPT-6.3 Astra
        let first = layout.outerIndices(ofRing: keys, layer: 1).first!
        let outer = geometry.outerWedge(at: first).expanded(by: WandWheelMetrics.focusOutset)
        let keysOut = State(progress: 1, angle: keysAngle, pull: scaled(WandWedge.radial(keysAngle), 0.95), wedge: ring(keys))
        let onFirst = State(progress: 1, angle: layout.outerAngle(at: first), pull: scaled(WandWedge.radial(keysAngle), -0.5), wedge: outer)
        // A fast reversal: centre toward noon, retargeted back after 80 ms.
        let out = run(centre, onNoon, seconds: 0.08, step: 0.001)
        let reversal = out + run(out.last!, back, step: 0.001).dropFirst()
        return [
            ("centre-to-ring", [centre], run(centre, onNoon, step: 0.001)),
            ("ring-to-centre", [leaving], run(leaving, back, step: 0.001)),
            ("ring-neighbours-across-12", [onEleven], run(onEleven, arrivedNoon, step: 0.001)
                + run(arrivedNoon, towardEnter, step: 0.001).dropFirst() + run(towardEnter, onEnter, step: 0.001).dropFirst()),
            ("ring-to-outer", [keysOut], run(keysOut, onFirst, step: 0.001)),
            ("reversal", [centre], Array(reversal)),
        ]
    }
}

final class WandSeamlessMorphTests: XCTestCase {
    private let geometry: WandWheelGeometry = {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.enterWandHome(source: .wand, pointerFocus: nil)
        return WandWheelGeometry(layout: coordinator.wandRadialLayout)
    }()

    /// The focus change itself never moves the outline: the frame before it
    /// and the first frame after it are the same shape. (Measured before the
    /// fix: 40.7 pt centre to ring, 37.6 pt ring to centre.)
    func testTheOutlineDoesNotJumpWhenFocusChanges() {
        for (name, before, frames) in WandMorphReplay.journeys(geometry) {
            let gap = WandMorphReplay.gap(WandMorphReplay.outline(before[0]), WandMorphReplay.outline(frames[1]))
            XCTAssertLessThan(gap, 2.5, "\(name): \(gap) pt at the switch")
        }
    }

    /// Every millisecond of every journey, reversal included, moves the outline
    /// a little: no frame jumps, so the blob travels all the way.
    func testEveryJourneyMovesContinuously() {
        for (name, _, frames) in WandMorphReplay.journeys(geometry) {
            var worst: CGFloat = 0
            for step in stride(from: 2, to: frames.count, by: 2) {
                worst = max(worst, WandMorphReplay.gap(WandMorphReplay.outline(frames[step - 2]), WandMorphReplay.outline(frames[step])))
            }
            XCTAssertLessThan(worst, 6, "\(name): \(worst) pt in 2 ms")
            let last = frames.last!, settled = frames[frames.count - 2]
            XCTAssertLessThan(WandMorphReplay.gap(WandMorphReplay.outline(settled), WandMorphReplay.outline(last)), 0.5,
                              "\(name): it comes to rest")
        }
    }

    /// Ethan (2026-12-24): "when it goes from an outer widget back to the
    /// center, it just like jumps instead of transitions ... maybe both ways".
    func testStraightBetweenAnOuterCardAndTheCentreIsContinuousBothWays() {
        for (name, before, frames) in WandMorphReplay.farJourneys(geometry) {
            let outlines = stride(from: 0, to: frames.count, by: 2).map { WandMorphReplay.outline(frames[$0]) }
            XCTAssertLessThan(WandMorphReplay.gap(WandMorphReplay.outline(before[0]), WandMorphReplay.outline(frames[1])), 2.5,
                              "\(name): nothing moves at the switch")
            let steps = zip(outlines, outlines.dropFirst()).map { WandMorphReplay.gap($0, $1) }
            XCTAssertLessThan(steps.max()!, 9, "\(name): the furthest it goes in 2 ms")
            XCTAssertLessThan(steps.last!, 0.5, "\(name): it comes to rest")
        }
    }
}

final class WandMorphRenderTests: XCTestCase {
    @MainActor
    func testMorphFramesRender() throws {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.resolveFrontmostApp = { FrontmostAppModeContext(target: .chrome, displayName: "Chrome", bundleIdentifier: AppSpecificTarget.chrome.bundleIdentifier) }
        coordinator.enterWandHome(source: .wand, pointerFocus: nil)
        var home = try XCTUnwrap(hud.snapshots.last)
        home.pointerFocus = nil
        let layout = try XCTUnwrap(home.wandRadialLayout)
        let geometry = WandWheelGeometry(layout: layout)
        let target = try XCTUnwrap(layout.ringIndex(of: .frontmostAppModeSelector))
        let next = try XCTUnwrap(layout.ringIndex(of: .wandCodexNewChat))
        let model = ModeHUDViewModel(source: .wand, appIconProvider: NoMorphIconProvider())
        model.apply(home)

        func frame(progress: Double, angle: Double, pull: CGPoint = .zero, wedge: WandWedge? = nil) -> some View {
            ZStack {
                WandRadialWheel(model: model, reduceMotion: true, usesNativeGlass: false)
                WandLiquidMorphOutline(progress: progress, angle: angle, pullX: Double(pull.x), pullY: Double(pull.y),
                                       wedge: wedge ?? geometry.wedge(at: target).expanded(by: WandWheelMetrics.focusOutset),
                                       discRadius: WandWheelMetrics.centerRadius + WandWheelMetrics.focusOutset)
                    .stroke(Color.white, style: StrokeStyle(lineWidth: ModeHUDPointerFocusMetrics.lineWidth, lineJoin: .round))
                    .frame(width: geometry.size, height: geometry.size)
                    .shadow(color: .white.opacity(0.75), radius: 6)
            }
            .padding(WandWheelMetrics.panelPadding)
            .background(RoundedRectangle(cornerRadius: 27).fill(Color(white: 0.11)))
        }

        var frames: [(String, AnyView)] = []
        for (index, progress) in [0, 0.2, 0.35, 0.5, 0.65, 0.8, 1].enumerated() {
            frames.append(("morph-out-\(index)", AnyView(frame(progress: progress, angle: layout.angle(at: target)))))
        }
        for (index, progress) in [0.75, 0.5, 0.25].enumerated() {
            frames.append(("morph-back-\(index)", AnyView(frame(progress: progress, angle: layout.angle(at: target)))))
        }
        let a = layout.angle(at: target), b = layout.angle(at: next)
        frames.append(("slide-half", AnyView(frame(progress: 1, angle: a + (b - a) / 2))))
        // Ethan's seamless blob: each focus change replayed through the focus
        // spring at 40 frames per second, saved as frames and a looping GIF.
        var journeys: [(String, [WandMorphReplay.State])] = []
        for (name, before, states) in WandMorphReplay.journeys(geometry) + WandMorphReplay.farJourneys(geometry) {
            journeys.append((name, before + stride(from: 0, to: states.count, by: 25).map { states[$0] } + [states.last!]))
        }
        for (name, view) in frames {
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let image = try XCTUnwrap(renderer.nsImage, name)
            guard let directory = ProcessInfo.processInfo.environment["WAND_RADIAL_VISUAL_OUTPUT"] else { continue }
            try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(image.tiffRepresentation)))
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                .write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(name).png"))
        }
        guard let directory = ProcessInfo.processInfo.environment["WAND_RADIAL_VISUAL_OUTPUT"] else { return }
        let folder = URL(fileURLWithPath: directory).appendingPathComponent("blob-journeys")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, states) in journeys {
            let gif = folder.appendingPathComponent("\(name).gif") as CFURL
            let destination = try XCTUnwrap(CGImageDestinationCreateWithURL(gif, "com.compuserve.gif" as CFString, states.count, nil))
            CGImageDestinationSetProperties(destination, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
            for (index, state) in states.enumerated() {
                let renderer = ImageRenderer(content: frame(progress: state.progress, angle: state.angle, pull: state.pull, wedge: state.wedge))
                renderer.scale = 1
                let image = try XCTUnwrap(renderer.cgImage, "\(name) \(index)")
                // Hold the resting first and last frames so the loop reads.
                let delay = index == 0 || index == states.count - 1 ? 0.5 : 0.025
                CGImageDestinationAddImage(destination, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]] as CFDictionary)
                if index % 3 == 0 || index == states.count - 1 {
                    let bitmap = NSBitmapImageRep(cgImage: image)
                    try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                        .write(to: folder.appendingPathComponent(String(format: "%@-%02d.png", name, index)))
                }
            }
            XCTAssertTrue(CGImageDestinationFinalize(destination), name)
        }
    }
}

private final class NoMorphIconProvider: ModeHUDAppIconProviding {
    func icon(for backdrop: ModeHUDAppBackdrop) -> NSImage? { nil }
}

/// Root's 2026-10-30 visual QA on the final 029 renders.
final class WandFinalVisualQATests: XCTestCase {
    private func page(_ frontmost: AppSpecificTarget?, open: [Int] = []) -> ModeHUDSnapshot {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.resolveFrontmostApp = {
            FrontmostAppModeContext(target: frontmost, displayName: frontmost?.displayName ?? "Finder", bundleIdentifier: frontmost?.bundleIdentifier)
        }
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        for raw in open {
            let cell = PhysicalCell(rawValue: raw)!
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .press))
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .release))
        }
        return hud.snapshots.last!
    }

    private func plan(_ snapshot: ModeHUDSnapshot) -> (WandWheelGeometry, WandWheelPlan) {
        let geometry = WandWheelGeometry(layout: snapshot.wandRadialLayout!)
        let cards = Dictionary(snapshot.legend.map {
            ($0.cell, WandRadialWheel.entry(for: $0, in: geometry.layout))
        }, uniquingKeysWith: { first, _ in first })
        return (geometry, WandWheelPlan.plan(for: geometry, cards: cards))
    }

    /// The icon and title block's centre, as drawn, relative to the wheel centre.
    private func blockCentre(_ text: WandCardText) -> CGPoint {
        let points = text.rows.map { text.drawn(CGPoint(x: $0.midX, y: $0.midY)) }
        return CGPoint(x: points.map(\.x).reduce(0, +) / CGFloat(points.count),
                       y: points.map(\.y).reduce(0, +) / CGFloat(points.count))
    }

    /// Ethan asked earlier for text "more centered in the wedges". New chat in
    /// a bottom wedge fit on one row only against the outer arc. Chat selection
    /// is at the bottom now, so put New chat back there to keep the rule tested.
    func testAnExtraRowWinsOnlyWhereItClearlyCentresTheTitle() {
        var codex = page(.codex, open: [2])
        let shown = codex.wandRadialLayout!
        let swap = [CodexModeAction.newTask.cell: CodexMode.chatHistoryWheelCell,
                    CodexMode.chatHistoryWheelCell: CodexModeAction.newTask.cell]
        codex.wandRadialLayout = WandRadialLayout(center: shown.center, ring: shown.ring.map { swap[$0] ?? $0 }, outer: shown.outer)
        let (geometry, plan) = plan(codex)
        let index = geometry.layout.ringIndex(of: CodexModeAction.newTask.cell)!
        XCTAssertGreaterThan(geometry.layout.direction(at: index).y, 0.99, "straight down")
        let text = plan.ring[index].text!
        XCTAssertEqual(text.lines.map(\.text), ["New", "chat"])
        XCTAssertEqual(text.titleSize, plan.sharedSize, "centred at the same size, not shrunk")
        let centroid = geometry.textCenter(for: geometry.wedge(at: index))
        let centre = blockCentre(text)
        XCTAssertLessThan(hypot(centre.x - centroid.x, centre.y - centroid.y), 12, "the block sits at the wedge's visual centre")
        // The native Shift icon gets its own row. The title stays together.
        let keys = page(.chrome, open: [9])
        let (keysGeometry, keysPlan) = self.plan(keys)
        let shift = keysGeometry.layout.ringIndex(of: KeysModeAction.holdShift.cell)!
        let shiftText = keysPlan.ring[shift].text!
        XCTAssertEqual(shiftText.lines.map(\.text), ["Hold Shift"])
        XCTAssertEqual(shiftText.labelStyle, .symbol)
        XCTAssertFalse(shiftText.icons.isEmpty)
        XCTAssertEqual(shiftText.rows.count, 2)
        // Near-centred one-row titles keep one row everywhere.
        for (name, snapshot) in [("home", page(.chrome)), ("Keys", page(.chrome, open: [9]))] {
            let (g, p) = self.plan(snapshot)
            for (i, cell) in g.layout.ring.enumerated() {
                guard let t = p.ring[i].text, let item = snapshot.legend.first(where: { $0.cell == cell }),
                      !item.displayTitle(on: .wand).contains(" "), !item.displayTitle(on: .wand).contains("/") else { continue }
                XCTAssertEqual(t.lines.count, 1, "\(name): \(item.displayTitle(on: .wand)) stays one word on one row")
            }
        }
    }

    func testKeyAndMediaCuesUseRealSymbolsAndFitTheSameWedges() throws {
        for symbol in Set(WandRadialWheel.symbols.values) {
            XCTAssertNotNil(NSImage(systemSymbolName: symbol, accessibilityDescription: nil), symbol)
        }
        for snapshot in [page(.chrome), page(.chrome, open: [9]), page(.chrome, open: [12]), page(.codex, open: [2]), page(.chrome, open: [2]), page(.vsCode, open: [2])] {
            let (geometry, plan) = plan(snapshot)
            for (index, cell) in geometry.layout.ring.enumerated() {
                let text = try XCTUnwrap(plan.ring[index].text)
                guard text.labelStyle == .symbol else {continue}
                XCTAssertGreaterThanOrEqual(text.label.room, WandCardTypography.iconWidth)
                XCTAssertFalse(text.lines.isEmpty, "keep a readable name for \(cell)")
            }
        }
    }

    func testEveryOpenPageCentreSaysHowToClose() {
        for snapshot in [page(.chrome), page(.chrome, open: [9]), page(.chrome, open: [12]), page(.codex, open: [2])] {
            let (geometry, plan) = plan(snapshot)
            let centre = geometry.layout.center!
            XCTAssertEqual(WandRadialWheel.caption(for: centre, in: geometry.layout), "Double click to close")
            let text = plan.center!.text!
            XCTAssertEqual(text.label.text, "Double click to close")
            XCTAssertEqual(text.labelStyle, .caption)
            XCTAssertLessThanOrEqual(text.label.measured, text.label.room + 0.01, "the caption fits unshrunk")
            for corner in text.drawnCorners.joined() {
                XCTAssertLessThanOrEqual(hypot(corner.x, corner.y), WandWheelMetrics.centerRadius, "inside the centre disc")
            }
            for cell in geometry.layout.ring { XCTAssertNil(WandRadialWheel.caption(for: cell, in: geometry.layout)) }
        }
    }

    /// An sRGB bitmap at one pixel per point. App icons can promote
    /// ImageRenderer's own output to HDR, which these limits do not describe.
    @MainActor
    private func bitmap(_ content: some View) throws -> NSBitmapImageRep {
        var rendered: CGImage?
        ImageRenderer(content: content).render { size, draw in
            guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            draw(context)
            rendered = context.makeImage()
        }
        return NSBitmapImageRep(cgImage: try XCTUnwrap(rendered))
    }

    /// The strongest alpha in the row under the wheel.
    private func strongestUnderTheWheel(_ bitmap: NSBitmapImageRep) -> CGFloat {
        let bottom = bitmap.pixelsHigh - Int(WandWheelMetrics.panelPadding)
        var strongest: CGFloat = 0
        for y in (bottom - 18)..<bottom {
            for x in stride(from: 0, to: bitmap.pixelsWide, by: 2) {
                strongest = max(strongest, bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0)
            }
        }
        return strongest
    }

    /// Ethan: "Codex mode and info at the bottom of the HUD. We don't need
    /// that floating there." Result messages still appear, without moving the
    /// wheel. The mice keep their footer.
    @MainActor
    func testNothingFloatsUnderTheWandWheelExceptAResult() throws {
        for snapshot in [page(.chrome), page(.codex, open: [2]), page(.chrome, open: [9]), page(.chrome, open: [12])] {
            let model = ModeHUDViewModel(source: .wand)
            model.apply(snapshot)
            let resting = try bitmap(ModeHUDView(model: model, usesNativeGlass: false))
            XCTAssertLessThan(strongestUnderTheWheel(resting), 0.02, "\(snapshot.modeTitle): no mode, gesture or version line")
            model.feedback = ModeHUDFeedback(message: "Copied", tone: .confirmed)
            let reporting = try bitmap(ModeHUDView(model: model, usesNativeGlass: false))
            XCTAssertGreaterThan(strongestUnderTheWheel(reporting), 0.8, "a result is still shown")
            XCTAssertEqual(reporting.pixelsHigh, resting.pixelsHigh, "and never moves the wheel")
        }
        for source in MouseSource.allCases where source != .wand {
            XCTAssertEqual(ModeHUDFooterType(source: source), ModeHUDFooterType(source: .corsair))
            XCTAssertFalse(ModeHUDFooterType(source: source).floatsOverDesktop)
        }
    }

    /// Shaped like a macOS app icon: a rounded tile inside a clear margin.
    private var tileIcon: NSImage {
        // Supply a real bitmap, like the app icon cache. A drawing-handler
        // representation can render as a white placeholder in ImageRenderer.
        let cg = CGContext(data: nil, width: 512, height: 512, bitsPerComponent: 8, bytesPerRow: 0,
                           space: CGColorSpace(name: CGColorSpace.sRGB)!,
                           bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        cg.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        cg.addPath(CGPath(roundedRect: CGRect(x: 50, y: 50, width: 412, height: 412),
                          cornerWidth: 92, cornerHeight: 92, transform: nil))
        cg.fillPath()
        return NSImage(cgImage: cg.makeImage()!, size: NSSize(width: 512, height: 512))
    }

    @MainActor
    func testHUDAnimationsOffKeepsTheHeldCardLiveAndRestoresIndependentChoices() throws {
        let model = ModeHUDViewModel(source: .wand)
        model.wandTrailIntensity = 2
        model.smoothHUDSelection = true
        model.wandNatureTrail = true
        model.calmHUDScenes = true
        var home = page(.codex)
        let card = PhysicalCell.youtubeScrubWheelControl
        home.pointerFocus = .init(cell: card, adjustment: .init(pull: 0.65, netSteps: 1,
            sentSteps: 1, lastStepWasUp: true, isHorizontal: true))
        model.apply(home)
        let aim = try XCTUnwrap(model.pointerFocus)
        let layout = try XCTUnwrap(model.wandRadialLayout)
        let original = WandCardLook(model, cell: card)
        XCTAssertTrue(original.hovered)
        XCTAssertTrue(model.wandTrailEffects)
        model.hudAnimations = false
        XCTAssertFalse(WandCardLook(model, cell: card).hovered)
        model.hudTransitions = true
        XCTAssertTrue(WandCardLook(model, cell: card).hovered)
        XCTAssertNotNil(WandFanOut.animation(opening: true, reduceMotion: !model.movesHUD))
        XCTAssertNotNil(WandFanOut.animation(opening: false, reduceMotion: !model.movesHUD))
        XCTAssertFalse(model.wandTrailEffects)
        model.hudTransitions = nil
        XCTAssertFalse(model.wandTrailEffects)
        XCTAssertEqual(model.pointerFocus, aim)
        XCTAssertEqual(model.wandRadialLayout, layout)
        XCTAssertEqual(WandFanOut.openParent(focus: aim.cell, isActive: true, in: layout), card)
        let first = try bitmap(ModeHUDView(model: model, usesNativeGlass: false))
        home.pointerFocus = .init(cell: card, adjustment: .init(pull: -0.8, netSteps: -2,
            sentSteps: 4, lastStepWasUp: false, isHorizontal: true))
        model.apply(home)
        let next = try bitmap(ModeHUDView(model: model, usesNativeGlass: false))
        XCTAssertNotEqual(first.representation(using: .png, properties: [:]), next.representation(using: .png, properties: [:]))
        XCTAssertEqual(model.pointerFocus, home.pointerFocus)
        XCTAssertEqual(model.pointerFocus?.adjustment?.isHeld, true)
        model.hudAnimations = true
        XCTAssertEqual(WandCardLook(model, cell: card), original)
        XCTAssertEqual(model.wandTrailIntensity, 2)
        XCTAssertTrue(model.smoothHUDSelection && model.wandNatureTrail && model.calmHUDScenes && model.wandTrailEffects)
        XCTAssertEqual(model.pointerFocus, home.pointerFocus)
        model.wandTrailIntensity = 0
        model.hudAnimations = false
        model.resetAfterHide()
        model.apply(page(.chrome))
        XCTAssertFalse(model.hudAnimations)
        model.hudAnimations = true
        XCTAssertFalse(model.wandTrailEffects)
    }

    @MainActor
    func testRealivyHomeUsesTheSameTargetsAndThirteenDistinctLandscapes() throws {
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let art = try XCTUnwrap(WandHomeScenes(url: repo.appendingPathComponent("Resources/Realivy.png")))
        let snapshot = page(.chrome)
        let home = try XCTUnwrap(snapshot.wandRadialLayout)
        let cells = [try XCTUnwrap(home.center)] + home.ring
        let scenes = try cells.map { try XCTUnwrap(art.scene(for: $0, in: home)) }
        XCTAssertEqual(cells.count, 13)
        XCTAssertEqual(Set(scenes.map { ObjectIdentifier($0) }).count, cells.count)
        for (cell, image) in zip(cells, scenes) {
            XCTAssertTrue(image === art.scene(for: cell, in: home))
            XCTAssertEqual(image.width, image.height)
            XCTAssertGreaterThanOrEqual(image.width, 300)
        }
        let close = try cells.map { try XCTUnwrap(art.scene(for: $0, in: home, calm: true)) }
        XCTAssertEqual(Set(close.map { ObjectIdentifier($0) }).count, cells.count)
        for (index, crop) in close.enumerated() {
            let cell = cells[index]
            XCTAssertTrue(crop === art.scene(for: cell, in: home, calm: true))
            XCTAssertTrue(scenes[index] === art.scene(for: cell, in: home, calm: false))
            XCTAssertEqual(crop.width, crop.height)
            XCTAssertLessThan(crop.width, scenes[index].width)
            XCTAssertGreaterThanOrEqual(crop.width, 160)
        }
        for child in home.outer {
            XCTAssertNil(art.scene(for: child.cell, in: home, calm: true))
        }
        for child in home.outer { XCTAssertNil(art.scene(for: child.cell, in: home)) }
        let other = WandRadialLayout(center: .modeExit, ring: WandRingOrder.codex)
        for cell in other.cells {
            XCTAssertNil(art.scene(for: cell, in: other))
            XCTAssertNil(art.scene(for: cell, in: other, calm: true))
        }
        XCTAssertNil(WandHomeScenes(url: repo.appendingPathComponent("Resources/missing.png")))
        let model = ModeHUDViewModel(source: .wand)
        model.apply(snapshot)
        func draw(_ enabled: Bool) throws -> NSBitmapImageRep {
            model.wandHUDBackgrounds = enabled
            return try bitmap(WandRadialWheel(model: model, reduceMotion: true, usesNativeGlass: false, homeScenes: art))
        }
        let flat = try draw(false)
        let island = try draw(true)
        XCTAssertEqual(island.size, flat.size)
        model.calmHUDScenes = true
        let closeUp = try draw(true)
        XCTAssertEqual(island.size, closeUp.size)
        XCTAssertNotEqual(closeUp.representation(using: .png, properties: [:]), island.representation(using: .png, properties: [:]))
        let noNature = try draw(false)
        XCTAssertEqual(noNature.representation(using: .png, properties: [:]), flat.representation(using: .png, properties: [:]))
        model.calmHUDScenes = false
        XCTAssertFalse(model.wandNatureTrail)
        let detailedAgain = try draw(true)
        XCTAssertEqual(detailedAgain.representation(using: .png, properties: [:]), island.representation(using: .png, properties: [:]))
        XCTAssertEqual(model.wandRadialLayout, home)
        if let directory = ProcessInfo.processInfo.environment["WAND_RADIAL_VISUAL_OUTPUT"] {
            let output = URL(fileURLWithPath: directory)
            try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
            let context = try XCTUnwrap(CGContext(data: nil, width: 48, height: 16, bitsPerComponent: 8,
                bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            let ivy = try XCTUnwrap(WandIvyArt(try XCTUnwrap(context.makeImage()),
                scanURL: repo.appendingPathComponent("Resources/Hedera.jpg")))
            let canopy = try XCTUnwrap(ivy.canopy(count: home.ring.count))
            model.calmHUDScenes = true
            var results = Set<Data>()
            for pictures in [true, false] {
                model.wandHUDBackgrounds = pictures
                for leaves in [true, false] {
                    model.wandNatureTrail = leaves
                    let result = try bitmap(WandRadialWheel(model: model, reduceMotion: true,
                        usesNativeGlass: false, homeScenes: art, canopyPreview: canopy)
                        .padding(.horizontal, WandWheelMetrics.panelPadding + WandWheelMetrics.sideRoom)
                        .padding(.vertical, WandWheelMetrics.panelPadding))
                    let data = try XCTUnwrap(result.representation(using: .png, properties: [:]))
                    results.insert(data)
                    try data.write(to: output.appendingPathComponent("home-\(pictures)-\(leaves).png"))
                    XCTAssertEqual(model.wandRadialLayout, home)
                }
            }
            XCTAssertEqual(results.count, 4)
            model.wandNatureTrail = true
            model.wandHUDBackgrounds = true
            for (name, cell) in [("center", PhysicalCell.switchApp), ("copy", .clipboardWheelControl),
                                 ("highlight", .youtubeScrubWheelControl)] {
                var selected = page(.codex)
                selected.pointerFocus = .init(cell: cell)
                model.apply(selected)
                for calm in [false, true] {
                    model.calmHUDScenes = calm
                    let proof = try bitmap(WandRadialWheel(model: model, reduceMotion: true,
                        usesNativeGlass: false, homeScenes: art, canopyPreview: canopy)
                        .padding(.horizontal, WandWheelMetrics.panelPadding + WandWheelMetrics.sideRoom)
                        .padding(.vertical, WandWheelMetrics.panelPadding))
                    let data = try XCTUnwrap(proof.representation(using: .png, properties: [:]))
                    try data.write(to: output.appendingPathComponent(name + (calm ? "-calm.png" : "-original.png")))
                }
            }
            model.apply(snapshot)
            model.calmHUDScenes = false
        }
        model.wandNatureTrail = false
        let again = try draw(false)
        XCTAssertEqual(flat.representation(using: .png, properties: [:]) == again.representation(using: .png, properties: [:]), true)
        XCTAssertFalse(flat.representation(using: .png, properties: [:]) == island.representation(using: .png, properties: [:]))
        XCTAssertEqual(model.wandRadialLayout, home)
    }

    @MainActor
    func testTheOpeningHUDShowsTheAppAcrossTheWholeCentreAndChangesNothingElse() throws {
        let model = ModeHUDViewModel(source: .wand)
        model.apply(page(.chrome))
        let usual = try bitmap(ModeHUDView(model: model, usesNativeGlass: false))
        model.wandSwitchPreview = tileIcon
        let opening = try bitmap(ModeHUDView(model: model, usesNativeGlass: false))
        XCTAssertEqual(opening.size, usual.size)
        XCTAssertTrue(model.wandCardContains(.zero), "still the Switch App card")

        func colour(_ bitmap: NSBitmapImageRep, angle: Double, radius: CGFloat) throws -> NSColor {
            let x = CGFloat(bitmap.pixelsWide) / 2 + CGFloat(cos(angle)) * radius
            let y = WandWheelMetrics.panelPadding + WandWheelMetrics.wheelSize / 2 + CGFloat(sin(angle)) * radius
            return try XCTUnwrap(bitmap.colorAt(x: Int(x), y: Int(y))?.usingColorSpace(.sRGB))
        }
        func assertSame(_ a: NSColor, _ b: NSColor, _ message: String) {
            XCTAssertEqual(a.redComponent, b.redComponent, accuracy: 0.02, message)
            XCTAssertEqual(a.greenComponent, b.greenComponent, accuracy: 0.02, message)
            XCTAssertEqual(a.blueComponent, b.blueComponent, accuracy: 0.02, message)
            XCTAssertEqual(a.alphaComponent, b.alphaComponent, accuracy: 0.02, message)
        }
        let band = (WandWheelMetrics.innerRadius + WandWheelMetrics.outerRadius) / 2
        for step in 0..<16 {
            let angle = Double(step) * .pi / 8
            // The middle, half way out, and just inside the border.
            for radius in [0, WandWheelMetrics.centerRadius / 2, WandWheelMetrics.centerRadius - 12] {
                let app = try colour(opening, angle: angle, radius: radius)
                XCTAssertGreaterThan(app.redComponent - app.greenComponent, 0.6, "step \(step), radius \(radius)")
                XCTAssertGreaterThan(app.alphaComponent, 0.99)
            }
            assertSame(try colour(opening, angle: angle, radius: band),
                       try colour(usual, angle: angle, radius: band), "the ring is untouched at step \(step)")
        }

        // An opening that ends without a tap gets the usual centre back.
        model.wandSwitchPreview = nil
        let after = try bitmap(ModeHUDView(model: model, usesNativeGlass: false))
        for step in 0..<16 {
            let angle = Double(step) * .pi / 8
            assertSame(try colour(after, angle: angle, radius: 60), try colour(usual, angle: angle, radius: 60), "words are back")
        }
    }

    func testOnlyHomesCentreCanShowTheApp() {
        let model = ModeHUDViewModel(source: .wand)
        model.wandSwitchPreview = tileIcon
        model.apply(page(.chrome))
        XCTAssertNotNil(WandCardLook(model, cell: .switchApp).switchPreview)
        XCTAssertNil(WandCardLook(model, cell: .modeExit).switchPreview)
        for open in [2, 9, 12] {
            model.apply(page(.chrome, open: [open]))
            XCTAssertNil(WandCardLook(model, cell: .switchApp).switchPreview, "page \(open)")
        }
    }

    func testThePreviousAppIsNamedOnlyWhenItIsCertain() {
        let alive: Set<String> = ["A", "B", "C"]
        XCTAssertNil(WandRecentApplications(saved: []).switchTarget(front: "A", running: alive), "no history")
        var recent = WandRecentApplications(saved: ["B", "C"])
        _ = recent.record("A", running: alive)
        XCTAssertNil(recent.switchTarget(front: "A", running: alive), "B is only remembered from before launch")
        _ = recent.record("C", running: alive)
        XCTAssertEqual(recent.switchTarget(front: "C", running: alive), "A")
        XCTAssertNil(recent.switchTarget(front: "B", running: alive), "another app is in front")
        XCTAssertNil(recent.switchTarget(front: nil, running: alive))
        XCTAssertNil(recent.switchTarget(front: "C", running: ["B", "C"]), "A quit, and B is not certain")
        _ = recent.record("B", running: alive)
        XCTAssertEqual(recent.switchTarget(front: "B", running: alive), "C")
        XCTAssertEqual(recent.switchTarget(front: "B", running: ["A", "B"]), "A", "macOS skips an app that quit too")
        XCTAssertNil(recent.switchTarget(front: "B", running: ["B"]), "nothing to switch to")
    }

    func testAMissingIconNeverShowsADifferentApp() {
        var looked: [String] = []
        let provider = WorkspaceModeHUDAppIconProvider(
            fileExists: { _ in false },
            applicationURLForBundleIdentifier: {
                looked.append($0)
                return $0 == "B" ? nil : URL(fileURLWithPath: "/Applications/\($0).app")
            },
            iconForFile: { _ in NSImage(size: NSSize(width: 32, height: 32)) }
        )
        var running: [String: ModeHUDAppBackdrop] = [:]
        for id in ["A", "B", "C"] { running[id] = ModeHUDAppBackdrop(bundleIdentifier: id, applicationPath: nil) }
        var recent = WandRecentApplications(saved: [])
        for id in ["C", "B", "A"] { _ = recent.record(id, running: Set(running.keys)) }
        XCTAssertNil(provider.switchTargetIcon(in: recent, front: "A", running: running))
        XCTAssertEqual(looked, ["B"], "C was never considered")
        running["B"] = nil
        XCTAssertNotNil(provider.switchTargetIcon(in: recent, front: "A", running: running))
        XCTAssertEqual(looked, ["B", "C"])
        XCTAssertNil(provider.switchTargetIcon(), "no workspace, no guess")
    }
}

/// Ethan (2026-10-31): Zoom replaces Brightness directly outside Utility.
final class WandZoomSecondLayerGeometryTests: XCTestCase {
    func testZoomUsesSecondLayerAndFitsTheFixedFrame() throws {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        let layout = coordinator.wandRadialLayout
        let utility = try XCTUnwrap(layout.ringIndex(of: .modePickerEntry))
        XCTAssertEqual(layout.outerIndices(ofRing: utility, layer: 1).map { layout.outer[$0].cell }, [.wandZoom])
        XCTAssertTrue(layout.outerIndices(ofRing: utility, layer: 2).isEmpty)
        XCTAssertNil(layout.outerIndex(of: .wandBrightness))
        let geometry = WandWheelGeometry(layout: layout)
        let wedge = geometry.outerWedge(at: try XCTUnwrap(layout.outerIndex(of: .wandZoom)))
        XCTAssertEqual(wedge.inner, WandWheelMetrics.outerLayerInner)
        XCTAssertEqual(wedge.outer, wedge.inner + WandWheelMetrics.thinOuterHeight)
        let pose = WandCardLift.transform(WandCardLift.pose(for: .outer(layout.outerIndex(of: .wandZoom)!), lifted: true, in: geometry),
                                          size: geometry.size)
        for point in wedge.expanded(by: WandWheelMetrics.focusOutset).outline(step: 4) {
            let lifted = CGPoint(x: point.x + geometry.center.x, y: point.y + geometry.center.y).applying(pose)
            XCTAssertTrue((0...geometry.size).contains(lifted.x) && (0...geometry.size).contains(lifted.y),
                          "lifted and outlined, Zoom stays inside the fixed wheel frame")
        }
    }
}

/// Ethan (2026-10-31): Select all's Backspace and Copy outer layers fit the
/// fixed wheel frame, lifted and outlined.
final class WandUtilityOuterGeometryTests: XCTestCase {
    func testSelectAllOuterLayersFitTheFixedFrame() throws {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        coordinator.handle(.init(action: .select, source: .wand, physicalCell: .modePickerEntry, phase: .press))
        coordinator.handle(.init(action: .select, source: .wand, physicalCell: .modePickerEntry, phase: .release))
        let layout = coordinator.wandRadialLayout
        let geometry = WandWheelGeometry(layout: layout)
        for cell in [PhysicalCell.wandBackspace, .wandCopy] {
            let index = try XCTUnwrap(layout.outerIndex(of: cell))
            let pose = WandCardLift.transform(WandCardLift.pose(for: .outer(index), lifted: true, in: geometry), size: geometry.size)
            for point in geometry.outerWedge(at: index).expanded(by: WandWheelMetrics.focusOutset).outline(step: 4) {
                let lifted = CGPoint(x: point.x + geometry.center.x, y: point.y + geometry.center.y).applying(pose)
                XCTAssertTrue((0...geometry.size).contains(lifted.x) && (0...geometry.size).contains(lifted.y), "\(cell)")
            }
        }
        let copy = geometry.outerWedge(at: try XCTUnwrap(layout.outerIndex(of: .wandCopy)))
        let backspace = geometry.outerWedge(at: try XCTUnwrap(layout.outerIndex(of: .wandBackspace)))
        XCTAssertGreaterThan(copy.inner, backspace.outer, "Copy sits beyond Backspace")
    }
}
