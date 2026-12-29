import AppKit
import ScimitarKit
import SwiftUI
@testable import ScimitarUI
import XCTest

/// The animated backgrounds behind the wand's notices and hovered HUD cards.
/// Set WAND_MOTIF_OUTPUT to a directory to keep a contact sheet of every motif
/// and real HUD pages with a hovered card, all as their finished pictures.
@MainActor
final class WandMotifBackdropTests: XCTestCase {
    private let pill = CGSize(width: 320, height: 60)

    /// Built and started without a window, so nothing appears on screen.
    private func made(_ content: WandMotifContent, size: CGSize, animates: Bool = true) -> WandMotifView {
        let view = WandMotifView(frame: NSRect(origin: .zero, size: size))
        view.show(content, animates: animates)
        view.refresh()
        view.play()
        return view
    }

    private func page(_ frontmost: AppSpecificTarget?, open: [Int] = [], focus: PhysicalCell? = nil) throws -> ModeHUDSnapshot {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.resolveFrontmostApp = {
            FrontmostAppModeContext(target: frontmost, displayName: frontmost?.displayName ?? "Finder",
                                    bundleIdentifier: frontmost?.bundleIdentifier)
        }
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        for raw in open {
            let cell = PhysicalCell(rawValue: raw)!
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .press))
            coordinator.handle(.init(action: .select, source: .wand, physicalCell: cell, phase: .release))
        }
        var snapshot = try XCTUnwrap(hud.snapshots.last)
        if let focus { snapshot.pointerFocus = ModeHUDPointerFocus(cell: focus) }
        return snapshot
    }

    func testEveryMotifDrawsVisibleMarksAtBothShapes() {
        for motif in WandMotif.allCases {
            for reach: CGFloat in [1, 3.5, 12] {
                let marks = motif.marks(reach: reach)
                XCTAssertFalse(marks.isEmpty, motif.rawValue)
                XCTAssertLessThan(marks.count, 60, "\(motif) stays cheap to build")
                for mark in marks {
                    XCTAssertFalse(mark.path.boundingBoxOfPath.isNull, motif.rawValue)
                    XCTAssertTrue((0.05...1).contains(mark.opacity), "\(motif): the finished picture is visible")
                    XCTAssertGreaterThan(mark.beats, 0)
                    XCTAssertEqual(mark.dash.count % 2, 0)
                }
            }
        }
    }

    func testMotionIsFiniteAndEveryCycleReturnsToTheFinishedPicture() throws {
        for motif in WandMotif.allCases {
            let view = made(.pill(motif), size: pill)
            XCTAssertEqual(view.plays, 1)
            var moving = 0
            for shape in view.shapes {
                for key in shape.animationKeys() ?? [] {
                    let motion = try XCTUnwrap(shape.animation(forKey: key) as? CAKeyframeAnimation)
                    moving += 1
                    XCTAssertTrue(motion.repeatCount.isFinite)
                    XCTAssertLessThan(motion.duration * Double(motion.repeatCount), 30, "\(motif) \(key) comes to rest")
                    let values = try XCTUnwrap(motion.values as? [CGFloat])
                    if key == "life.opacity" {
                        XCTAssertEqual(try XCTUnwrap(values.first), CGFloat(shape.opacity), accuracy: 0.001)
                        XCTAssertEqual(try XCTUnwrap(values.last), CGFloat(shape.opacity), accuracy: 0.001)
                    }
                    if key.contains("scale") { XCTAssertEqual(try XCTUnwrap(values.last), 1, accuracy: 0.001) }
                    if key.hasPrefix("enter.x") || key.hasPrefix("enter.y") { XCTAssertEqual(values.last, 0) }
                }
            }
            XCTAssertGreaterThan(moving, 0, motif.rawValue)
            view.stop()
            XCTAssertTrue(view.shapes.allSatisfy { ($0.animationKeys() ?? []).isEmpty })
        }
    }

    func testTheSameContentNeverRebuildsOrRestarts() {
        let view = made(.pill(.creatingChat), size: pill)
        let first = view.shapes.first
        for _ in 0..<20 {
            view.show(.pill(.creatingChat), animates: true)
            view.refresh()
        }
        XCTAssertEqual(view.builds, 1)
        XCTAssertEqual(view.plays, 1)
        XCTAssertTrue(view.shapes.first === first)
        view.show(.pill(.reviewStatus), animates: true)
        view.refresh()
        XCTAssertEqual(view.builds, 2, "a different notice draws its own motif")
    }

    func testReduceMotionKeepsTheFinishedPictureStill() {
        let view = made(.pill(.problem), size: pill, animates: false)
        XCTAssertEqual(view.plays, 0)
        XCTAssertFalse(view.shapes.isEmpty)
        XCTAssertTrue(view.shapes.allSatisfy { ($0.animationKeys() ?? []).isEmpty && $0.opacity > 0 })
        XCTAssertNil(view.stage.animationKeys())
    }

    func testBackdropIsClippedAndNeverTakesInput() throws {
        let view = made(.pill(.stageStatus), size: pill)
        let outline = try XCTUnwrap((view.stage.mask as? CAShapeLayer)?.path)
        XCTAssertEqual(outline.boundingBoxOfPath.width, pill.width, accuracy: 0.01)
        XCTAssertEqual(outline.boundingBoxOfPath.height, pill.height, accuracy: 0.01)
        XCTAssertFalse(outline.contains(CGPoint(x: 1, y: 1)), "the capsule's corner stays clear")
        XCTAssertNil(view.hitTest(NSPoint(x: 160, y: 30)))
        XCTAssertFalse(view.isAccessibilityElement())
    }

    func testEveryNoticeHasItsOwnMotif() {
        let contents: [WandIndicatorContent] = [.review("changes"), .review("files"), .creatingChat, .repeatKeysHint]
        let tones: [ModeHUDFeedback.Tone] = [.confirmed, .informational, .notConfirmed]
        let motifs = contents.map { WandMotif.notice(for: $0) } + tones.map { WandMotif.notice(for: $0) } + [.problem]
        XCTAssertEqual(Set(motifs).count, 8)
        XCTAssertTrue(motifs.allSatisfy(\.isNotice))
    }

    func testCardsResolveFromWhatTheyDoNotTheirNumber() throws {
        func motif(_ cell: PhysicalCell, _ snapshot: ModeHUDSnapshot) throws -> WandMotif {
            .card(for: try XCTUnwrap(snapshot.legend.first { $0.cell == cell }))
        }
        let home = try page(nil), utility = try page(nil, open: [12])
        XCTAssertEqual(try motif(.switchApp, home), .switcher)
        XCTAssertEqual(try motif(.zoomWheelControl, utility), .zoom, "the same cell 11 zooms in Utility")
        XCTAssertEqual(try motif(.modePickerEntry, home), .dial)
        XCTAssertEqual(try motif(.wandPlayPause, home), .equalizer)
        XCTAssertEqual(try motif(.wandUndo, home), .undo)
        XCTAssertEqual(try motif(.clipboardWheelControl, home), .clipboard)
        XCTAssertEqual(try motif(.modeExit, home), .close)
        XCTAssertEqual(try motif(.wandHandwriting, home), .create)
        XCTAssertEqual(try motif(.youtubeScrubWheelControl, home), .equalizer)
        XCTAssertEqual(try motif(.keysModeEntry, home), .keys)
        // Exercise the real legends. A cell can change purpose with the app.
        let appPages = try AppSpecificTarget.allCases.map { try page($0, open: [2]) }
        for snapshot in [home, utility, try page(nil, open: [9])] + appPages {
            let layout = try XCTUnwrap(snapshot.wandRadialLayout)
            for item in snapshot.legend where layout.contains(item.cell) {
                XCTAssertNotEqual(WandMotif.card(for: item), .pulse, item.displayTitle(on: .wand))
                XCTAssertFalse(WandMotif.card(for: item).isNotice)
            }
        }
    }

    func testCardContentFollowsTheCardShapeAndIgnoresAim() throws {
        let layout = try XCTUnwrap(try page(nil).wandRadialLayout)
        let geometry = WandWheelGeometry(layout: layout)
        func ring() -> WandMotifContent {
            .card(.zoom, shape: .wedge(WandWedgeShape(wedge: geometry.wedge(at: 2))), frame: geometry.bounds(at: 2),
                  wheelCenter: geometry.center, textRotation: 0, ink: .white)
        }
        XCTAssertEqual(ring(), ring())
        let size = geometry.bounds(at: 2).size
        let clip = ring().clip.path(in: size)
        XCTAssertTrue(CGRect(origin: .zero, size: size).insetBy(dx: -1.5, dy: -1.5).contains(clip.boundingBoxOfPath))
        XCTAssertTrue(clip.contains(try XCTUnwrap(ring().place).centre), "the motif is centred inside its own card")
        // A thin outer band puts the motif at both ends, clear of its words.
        let undo = try XCTUnwrap(layout.outerIndex(of: .wandUndo))
        let band = WandMotifContent.card(.undo, shape: .wedge(WandWedgeShape(wedge: geometry.outerWedge(at: undo))),
                                         frame: geometry.outerBounds(at: undo), wheelCenter: geometry.center, textRotation: 0.3, ink: .white)
        XCTAssertGreaterThan(try XCTUnwrap(band.place).reach, 1.6)
        XCTAssertEqual(band.quiet, 1)
    }

    // MARK: Switch App

    private func switcher(_ icon: NSImage?) -> WandMotifContent {
        let radius = WandWheelMetrics.centerRadius
        return .card(.switcher, shape: .disc(WandCenterDiscShape(radius: radius)),
                     frame: CGRect(x: 0, y: 0, width: radius * 2, height: radius * 2),
                     wheelCenter: CGPoint(x: radius, y: radius), textRotation: 0, ink: .white, appIcon: icon)
    }

    private func icon() -> NSImage {
        NSImage(size: NSSize(width: 64, height: 64), flipped: false) { NSColor.red.setFill(); $0.fill(); return true }
    }

    /// Ethan (2026-12-24): "just like an app icon being switched back and
    /// forth", like the row Command-Tab shows.
    func testSwitchAppStepsBetweenTheRealAppAndTheNextOne() throws {
        let content = switcher(icon()), side = WandWheelMetrics.centerRadius * 2
        let view = made(content, size: CGSize(width: side, height: side))
        let pictures = view.shapes.flatMap { $0.sublayers ?? [] }
        XCTAssertEqual(pictures.count, 1, "without history, only the current app gets an icon")
        XCTAssertNotNil(pictures.first?.contents)
        XCTAssertEqual(pictures.first?.transform.m22, -1, "upright on the turned-over stage")
        let frame = try XCTUnwrap(view.shapes.last?.animation(forKey: "life.transform.translation.x") as? CAKeyframeAnimation)
        let places = try XCTUnwrap(frame.values as? [CGFloat])
        XCTAssertEqual(places.first, 0)
        XCTAssertEqual(places.last, 0)
        XCTAssertEqual(try XCTUnwrap(places.max()), WandMotif.Switcher.spacing * WandWheelMetrics.centerRadius, accuracy: 0.01,
                       "it lands exactly on the next app")
        // Without an icon the same tile is drawn plainly, never left empty.
        let plain = made(switcher(nil), size: CGSize(width: side, height: side))
        XCTAssertEqual(plain.shapes.count, view.shapes.count)
        XCTAssertTrue(plain.shapes.allSatisfy { ($0.sublayers ?? []).isEmpty && ($0.fillColor != nil || $0.strokeColor != nil) })
        // Reduce Motion keeps the finished row still.
        let still = made(content, size: CGSize(width: side, height: side), animates: false)
        XCTAssertTrue(still.shapes.allSatisfy { ($0.animationKeys() ?? []).isEmpty })
    }

    func testLastTwoRunningAppsKeepTheirOrderAcrossRestart() {
        let alive: Set<String> = ["A", "B", "C", "D"]
        var recent = WandRecentApplications(saved: ["A", "B", "A", "C", "D", ""])
        XCTAssertEqual(recent.previous(excluding: "A", running: alive), ["B", "C"])
        XCTAssertFalse(recent.record("A", running: alive))
        XCTAssertFalse(recent.record("unavailable", running: alive))
        XCTAssertTrue(recent.record("C", running: alive))
        let restored = WandRecentApplications(saved: recent.identifiers)
        XCTAssertEqual(restored.previous(excluding: "C", running: alive), ["A", "B"])
        XCTAssertEqual(restored.previous(excluding: "C", running: ["B", "C", "D"]), ["B", "D"])
        XCTAssertEqual(restored.previous(excluding: "C", running: ["C"]), [])
        XCTAssertEqual(WandRecentApplications(saved: []).previous(excluding: nil, running: alive), [])
    }

    func testSwitchAppRendersThreeRealIconsWithoutRebuildingOnAim() {
        let icons = [icon(), icon(), icon()]
        var content = switcher(icons[0])
        content.previousAppIcons = [icons[1], icons[2]]
        let marks = content.motif.marks(reach: 1).filter { $0.appSlot != nil }
        XCTAssertEqual(marks.map(\.appSlot), [0, 1, 2])
        for (index, mark) in marks.enumerated() { XCTAssertTrue(content.icon(for: mark) === icons[index]) }
        let side = WandWheelMetrics.centerRadius * 2
        for animates in [false, true] {
            let view = made(content, size: CGSize(width: side, height: side), animates: animates)
            let pictures = view.shapes.flatMap { $0.sublayers ?? [] }
            XCTAssertEqual(pictures.filter { $0.contents != nil }.count, 3)
            view.show(content, animates: animates)
            view.refresh()
            XCTAssertEqual(view.builds, 1)
            var other = content
            other.previousAppIcons.reverse()
            view.show(other, animates: animates)
            view.refresh()
            XCTAssertEqual(view.builds, 2)
        }
    }

    func testOnlyADifferentAppRedrawsTheSwitcher() {
        let first = icon(), side = WandWheelMetrics.centerRadius * 2
        let view = made(switcher(first), size: CGSize(width: side, height: side))
        for _ in 0..<20 { view.show(switcher(first), animates: true); view.refresh() }
        XCTAssertEqual(view.builds, 1, "aiming never decodes or restarts it")
        view.show(switcher(icon()), animates: true)
        view.refresh()
        XCTAssertEqual(view.builds, 2)
        XCTAssertNil(WandMotifContent.card(.zoom, shape: .disc(WandCenterDiscShape(radius: 100)), frame: CGRect(x: 0, y: 0, width: 200, height: 200),
                                           wheelCenter: CGPoint(x: 100, y: 100), textRotation: 0, ink: .white, appIcon: first).appIcon)
    }

    func testTheAppRowStaysInsideTheCentreAndClearOfItsWords() throws {
        let row = WandMotif.Switcher.self, radius = WandWheelMetrics.centerRadius
        XCTAssertLessThan(hypot(row.panel.width / 2, row.y + row.panel.height / 2), 1, "every corner is on the disc")
        XCTAssertGreaterThan(row.spacing - row.frame / 2, row.tile / 2, "the frame never touches the next app")
        let home = try page(.chrome), layout = try XCTUnwrap(home.wandRadialLayout)
        let cards = Dictionary(home.legend.map { ($0.cell, WandRadialWheel.entry(for: $0, in: layout)) }, uniquingKeysWith: { a, _ in a })
        let words = try XCTUnwrap(WandWheelPlan.plan(for: WandWheelGeometry(layout: layout), cards: cards).center?.text)
        let lowest = try XCTUnwrap(words.rows.map(\.maxY).max())
        XCTAssertLessThan(lowest, (row.y - row.panel.height / 2) * radius, "the row starts below the last word")
    }

    func testInkStaysOnTheReadableSideOfTheWords() {
        let blue = WandMotifInk(fill: RGBColor(red: 0, green: 80, blue: 200), foregroundIsDark: false)
        XCTAssertGreaterThan(blue.blue, blue.red, "keeps the card's own hue under white words")
        XCTAssertEqual(WandMotifInk(fill: RGBColor(red: 250, green: 120, blue: 40), foregroundIsDark: true), .white)
        let pale = WandMotifInk(fill: RGBColor(red: 250, green: 240, blue: 120), foregroundIsDark: true)
        XCTAssertLessThan(pale.red, 0.6, "white would vanish on a pale card")
    }

    func testRenderMotifSheetForVisualInspection() throws {
        guard let folder = ProcessInfo.processInfo.environment["WAND_MOTIF_OUTPUT"] else { throw XCTSkip("opt-in visual artifact") }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        func save(_ content: some View, _ name: String) throws {
            let renderer = ImageRenderer(content: content)
            renderer.scale = 2
            let bitmap = try XCTUnwrap(NSBitmapImageRep(data: XCTUnwrap(renderer.nsImage?.tiffRepresentation)))
            try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                .write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
        }
        let cards = WandMotif.allCases.filter { !$0.isNotice }, notices = WandMotif.allCases.filter(\.isNotice)
        try save(VStack(alignment: .leading, spacing: 14) {
            ForEach(0..<(cards.count + 5) / 6, id: \.self) { row in
                HStack(spacing: 14) {
                    ForEach(cards[(row * 6)..<min(cards.count, row * 6 + 6)], id: \.self) { motif in
                        VStack {
                            WandMotifStill(content: WandMotifContent(motif: motif, ink: .init(red: 0.6, green: 0.88, blue: 1), clip: .rounded(16),
                                                                     place: WandMotifContent.Place(centre: CGPoint(x: 75, y: 75), unit: 66),
                                                                     quiet: 1, beats: 6))
                                .frame(width: 150, height: 150)
                                .background(Color(red: 0.05, green: 0.2, blue: 0.4), in: RoundedRectangle(cornerRadius: 16))
                            Text(motif.rawValue).foregroundStyle(.white)
                        }
                    }
                }
            }
        }.padding(24).background(Color(white: 0.12)), "motifs-cards")
        try save(VStack(spacing: 14) {
            ForEach(notices, id: \.self) { motif in
                WandMotifStill(content: .pill(motif)).frame(width: 360, height: 60)
                    .background(Color(red: 0.1, green: 0.4, blue: 0.6), in: Capsule())
                    .overlay(Text(motif.rawValue).foregroundStyle(.white))
            }
        }.padding(24).background(Color(white: 0.12)), "motifs-notices")
        for (name, open) in [("home", [Int]()), ("keys", [9]), ("utility", [12]), ("app", [2])] {
            let layout = try XCTUnwrap(try page(.chrome, open: open).wandRadialLayout)
            for (index, cell) in layout.cells.enumerated() {
                let model = ModeHUDViewModel(source: .wand)
                model.apply(try page(.chrome, open: open, focus: cell))
                // One of each result message and the failure banner, across the first pages.
                if index < 3 { model.feedback = ModeHUDFeedback(message: "Copied", tone: [.confirmed, .informational, .notConfirmed][index]) }
                if index == 3 { model.problem = "Couldn’t send this step" }
                try save(ModeHUDView(model: model, usesNativeGlass: false).environment(\.colorScheme, .dark).background(Color(white: 0.11)),
                         "\(name)-\(index)")
            }
        }
    }
}
