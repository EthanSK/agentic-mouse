import AppKit
import ScimitarKit
@testable import ScimitarUI
import XCTest

/// Ethan (2026-12-24): the centre says to touch the pad "after like a second or
/// two ... if you haven't done anything", without being "annoying in your face".
/// — Claude Opus 5.6
final class WandTouchHintTests: XCTestCase {
    /// A hand-turned clock, so nothing here waits for real time.
    private final class Bench {
        var time: TimeInterval = 100
        var free = true
        var shown: [Bool] = []
        private var pending: [(at: TimeInterval, item: DispatchWorkItem)] = []
        private(set) var scheduled = 0
        lazy var hint = WandTouchHint(
            now: { [unowned self] in self.time },
            later: { [unowned self] delay, item in
                self.scheduled += 1
                self.pending.append((self.time + delay, item))
            },
            canShow: { [unowned self] in self.free },
            show: { [unowned self] in self.shown.append($0) })

        var waiting: Int { pending.filter { !$0.item.isCancelled }.count }

        func pass(_ seconds: TimeInterval) {
            let end = time + seconds
            while let index = pending.indices.filter({ pending[$0].at <= end }).min(by: { pending[$0].at < pending[$1].at }) {
                let next = pending.remove(at: index)
                time = max(time, next.at)
                if !next.item.isCancelled { next.item.perform() }
            }
            time = end
        }
    }

    func testItAppearsOnceAfterAQuietWaitThenLeavesByItself() {
        let bench = Bench()
        XCTAssertTrue((1...2).contains(WandTouchHint.wait), "a second or two")
        bench.hint.setNeeded(true)
        bench.pass(WandTouchHint.wait - 0.05)
        XCTAssertEqual(bench.shown, [], "never straight away")
        bench.pass(0.1)
        XCTAssertEqual(bench.shown, [true])
        bench.pass(WandTouchHint.stay)
        XCTAssertEqual(bench.shown, [true, false])
        bench.pass(3600)
        XCTAssertEqual(bench.shown, [true, false], "an HUD left open on purpose is not nagged")
        XCTAssertEqual(bench.waiting, 0, "and it does nothing while idle")
    }

    func testATouchOrAnyActionRemovesItAtOnce() {
        let bench = Bench()
        bench.hint.setNeeded(true)
        bench.pass(2)
        bench.hint.setNeeded(false)
        XCTAssertEqual(bench.shown, [true, false])
        XCTAssertEqual(bench.waiting, 0)
        bench.hint.setNeeded(true)
        bench.pass(2)
        bench.hint.somethingHappened()
        XCTAssertEqual(bench.shown, [true, false, true, false])
        bench.pass(2)
        XCTAssertEqual(bench.shown.last, true, "a fresh quiet wait may show it again")
        bench.hint.clear()
        XCTAssertEqual(bench.shown.last, false, "closing the HUD removes it")
        XCTAssertEqual(bench.waiting, 0)
    }

    func testMovementKeepsItAwayWithoutWorkForEveryPacket() {
        let bench = Bench()
        bench.hint.setNeeded(true)
        for _ in 0..<1040 { bench.pass(1 / 104); bench.hint.somethingHappened() }
        XCTAssertEqual(bench.shown, [], "ten seconds of movement")
        XCTAssertLessThan(bench.scheduled, 20, "one wait at a time, however fast the packets come")
        XCTAssertLessThanOrEqual(bench.waiting, 1)
        bench.pass(WandTouchHint.wait + 0.1)
        XCTAssertEqual(bench.shown, [true], "timed from the last movement")
    }

    func testItStaysAwayWhenNothingNeedsATouchOrTheCentreIsBusy() {
        let bench = Bench()
        bench.hint.somethingHappened()
        bench.pass(10)
        XCTAssertEqual(bench.scheduled, 0, "no signal from the Receiver, no work at all")
        bench.free = false
        bench.hint.setNeeded(true)
        bench.pass(10)
        XCTAssertEqual(bench.shown, [])
        XCTAssertEqual(bench.waiting, 0)
        bench.free = true
        bench.hint.somethingHappened()
        bench.pass(2)
        XCTAssertEqual(bench.shown, [true])
    }

    // MARK: Drawn

    private func home() throws -> ModeHUDSnapshot {
        let hud = RecordingModeHUDPresenter()
        let coordinator = ModePickerCoordinator(lease: WandModeLease(), hud: hud, scheduler: ManualTickScheduler(),
                                                log: Log(category: "test", sink: NullLogSink()))
        coordinator.enterWandHome(source: .wand, pointerFocus: ModeHUDPointerFocus(cell: .switchApp))
        return try XCTUnwrap(hud.snapshots.last)
    }

    func testTheWordsFitWhereTheCaptionWas() throws {
        let snapshot = try home(), layout = try XCTUnwrap(snapshot.wandRadialLayout)
        let cards = Dictionary(snapshot.legend.map { ($0.cell, WandRadialWheel.entry(for: $0, in: layout)) }, uniquingKeysWith: { a, _ in a })
        let room = try XCTUnwrap(WandWheelPlan.plan(for: WandWheelGeometry(layout: layout), cards: cards).center?.text).label.room
        let base = NSFont.systemFont(ofSize: WandTouchHintLabel.size, weight: .bold)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: WandTouchHintLabel.size) } ?? base
        let hand = try XCTUnwrap(NSImage(systemSymbolName: WandTouchHintLabel.symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: WandTouchHintLabel.size, weight: .bold)))
        XCTAssertLessThanOrEqual(WandCardTypography.width(ModeHUDCopy.wandTouchHint, font: font) + 5 + hand.size.width, room,
                                 "read at full size from the sofa")
        XCTAssertGreaterThan(WandTouchHintLabel.size, WandCardTypography.captionSize)
    }

    func testClosingTheHUDForgetsTheWords() throws {
        let model = ModeHUDViewModel(source: .wand)
        model.apply(try home())
        XCTAssertFalse(model.wandShowsTouchHint)
        model.wandShowsTouchHint = true
        model.resetAfterHide()
        XCTAssertFalse(model.wandShowsTouchHint)
    }
}
