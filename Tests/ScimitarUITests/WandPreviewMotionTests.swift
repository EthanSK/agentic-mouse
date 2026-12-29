import AppKit
import ScimitarKit
import SwiftUI
@testable import ScimitarUI
import XCTest

/// Exercise the SwiftUI modifier with the navigator's actual focus packets.
/// Observe the transaction for each packet, independent of the display refresh rate.
@MainActor
final class WandPreviewMotionTests: XCTestCase {
    func testPreviewRetargetsAcrossTwelveAndBackWithoutChangingSelection() throws {
        try checkPreview(reduceMotion: false)
    }

    func testReduceMotionKeepsPreviewAndSelectionImmediate() throws {
        try checkPreview(reduceMotion: true)
    }

    func testSmoothingKeepsTheCardAndPageTransitionsIndependent() throws {
        try checkPreview(reduceMotion: false, smooth: true)
        try checkPreview(reduceMotion: true, smooth: true)
    }

    func testVisualSettingCannotChangeTheFirstReachOrParkedCardAt125Percent() throws {
        for opening in [WandPersistentCommand.Phase.open, .appSpecific] {
            for phase in [WandPersistentCommand.Phase.navigate, .hover] {
                let clock = ManualClock(now: 100)
                let hud = RecordingModeHUDPresenter()
                let target = ModePickerCoordinator(lease: WandModeLease(), hud: hud,
                    scheduler: ManualTickScheduler(), log: Log(category: "test", sink: NullLogSink()))
                target.resolveFrontmostApp = {
                    FrontmostAppModeContext(target: .codex, displayName: "Codex", bundleIdentifier: "com.openai.codex")
                }
                let control = WandPersistentController(target: target, scheduler: ManualTickScheduler(), clock: clock)
                control.setHUDAimPercent(125)
                let direct = ModeHUDViewModel(source: .wand), smooth = ModeHUDViewModel(source: .wand)
                XCTAssertFalse(direct.smoothHUDSelection)
                smooth.smoothHUDSelection = true
                control.handle(.init(opening, id: "show-menu"))
                control.handle(.init(phase, id: "select-item"))
                let layout = target.wandRadialLayout
                let center = try XCTUnwrap(layout.center)
                let angle = layout.sectorWidth / 2 + 2.0 * .pi / 180
                let next = try XCTUnwrap(layout.nearestIndex(toAngle: angle))
                // A bend just outside the top wedge. Both displays must see
                // the new target on the exact packet that reached the ring.
                for (i, command) in [
                    WandPersistentCommand(.motion, id: "select-item", sequence: 1, y: -4.1),
                    .init(.motion, id: "select-item", sequence: 2, x: 4.5 * sin(angle), y: -4.5 * cos(angle)),
                    .init(.park, id: "select-item", sequence: 3)
                ].enumerated() {
                    control.handle(command)
                    let snapshot = try XCTUnwrap(hud.snapshots.last)
                    let expected = i == 0 ? center : layout.ring[next]
                    XCTAssertEqual(control.focusedCell, expected)
                    for model in [direct, smooth] {
                        model.apply(snapshot)
                        XCTAssertEqual(model.pointerFocus?.cell, expected)
                        XCTAssertEqual(model.pointerFocus, target.pointerFocus)
                    }
                    XCTAssertEqual(direct.wandFocusAngle, smooth.wandFocusAngle)
                }
            }
        }
    }

    private func checkPreview(reduceMotion: Bool, smooth: Bool = false) throws {
        // The plain default legend has no outer cards, so add home's Undo.
        let legend = DefaultMapLegend.snapshot(source: .wand).legend
            + [.init(cell: .wandUndo, actionTitle: "Undo", accent: .init(red: 65, green: 201, blue: 122))]
        let layout = WandRadialLayout.wandMenu(legend: legend, page: .modes, isHome: true)
        let center = try XCTUnwrap(layout.center)
        var navigator = try XCTUnwrap(WandRadialNavigator(layout: layout, start: center))
        let last = layout.ring.count - 1
        let model = ModeHUDViewModel(source: .wand)
        model.smoothHUDSelection = smooth
        var snapshot = ModeHUDSnapshot(isActive: true, modeTitle: "Default mode", source: .wand, selection: nil,
                                       legend: legend, accent: DefaultMapLegend.accent, footerTitle: "Default mode")
        snapshot.wandRadialLayout = layout
        func aim(_ index: Int, reach: Double) {
            let direction = layout.direction(at: index)
            let distance = reach * navigator.tuning.reachDegrees
            navigator.apply(deltaX: direction.x * distance - navigator.positionX,
                            deltaY: direction.y * distance - navigator.positionY)
            snapshot.pointerFocus = navigator.pointerFocus
            model.apply(snapshot)
        }

        aim(last, reach: 0.9)
        let trace = PreviewTrace()
        let host = NSHostingView(rootView: PreviewProbe(model: model, pointer: model.pointer,
                                                       geometry: WandWheelGeometry(layout: layout),
                                                        reduceMotion: reduceMotion, trace: trace))
        // On the macOS 15 runner, a detached hosting view produced no
        // transactions on layout. Mount and measure the initial pose, then
        // wait for each focus update before submitting the next packet.
        let panel = HUDPanel(contentRect: NSRect(x: 0, y: 0, width: 820, height: 820))
        defer { panel.close() }
        panel.contentView = host
        if ProcessInfo.processInfo.environment["AGENTIC_MOUSE_ALLOW_VISIBLE_UI_TESTS"] == "1" {
            panel.orderFrontRegardless()
        }
        _ = host.fittingSize
        host.layoutSubtreeIfNeeded()

        func observe(_ focus: ModeHUDPointerFocus?, line: UInt = #line) throws -> Bool {
            let target = try XCTUnwrap(focus, line: line)
            host.layoutSubtreeIfNeeded()
            if trace.focus != target {
                let arrived = XCTestExpectation(description: "SwiftUI rendered the current Wand focus")
                trace.onRender = { if $0 == target { arrived.fulfill() } }
                defer { trace.onRender = nil }
                wait(for: [arrived], timeout: 2)
            }
            XCTAssertEqual(trace.focus, target, line: line)
            return try XCTUnwrap(trace.animated, line: line)
        }

        func check(_ index: Int, reach: Double, changesTarget: Bool, line: UInt = #line) {
            aim(index, reach: reach)
            let onCenter = reach < 1
            XCTAssertEqual(model.pointerFocus?.cell, onCenter ? center : layout.ring[index], line: line)
            XCTAssertEqual(model.pointerFocus?.aim, onCenter ? layout.ring[index] : nil, line: line)
            XCTAssertEqual(try observe(model.pointerFocus, line: line), changesTarget && !reduceMotion, line: line)
        }

        check(0, reach: 0.9, changesTarget: true)
        check(last, reach: 0.88, changesTarget: true)
        check(0, reach: 0.89, changesTarget: true)
        check(0, reach: 0.91, changesTarget: false)
        check(0, reach: 1.1, changesTarget: true)
        check(last, reach: 1.1, changesTarget: true)
        check(last, reach: 0.2, changesTarget: true)

        func put(_ focus: ModeHUDPointerFocus, glides: Bool, line: UInt = #line) {
            snapshot.pointerFocus = focus
            model.apply(snapshot)
            XCTAssertEqual(try observe(model.pointerFocus, line: line), glides && !reduceMotion, line: line)
        }
        // A movement ends while the outline leans: it glides to rest on the
        // same card. Tiny live changes around rest never restart its spring.
        let card = layout.ring[2]
        put(.init(cell: card, pullX: 0.9), glides: true)
        put(.init(cell: card), glides: true)
        put(.init(cell: card, pullX: 0.08), glides: false)
        put(.init(cell: card), glides: false)

        // The highlight can interpolate within one card. Its logical focus
        // and the longer card-to-card transition stay on the original packet.
        trace.pullSamples.removeAll()
        put(.init(cell: card, pullX: 0.85), glides: false)
        XCTAssertEqual(model.pointerFocus?.pullX, 0.85)
        for _ in 0..<12 {
            RunLoop.main.run(until: .init(timeIntervalSinceNow: 0.012))
            host.layoutSubtreeIfNeeded()
        }
        XCTAssertEqual(trace.pullSamples.contains { $0 > 0.01 && $0 < 0.84 }, smooth && !reduceMotion,
                       "live stretch samples: \(trace.pullSamples)")

        // Straight home from an outer card, even if a footer word changes in
        // the same update. A different page is still a cut.
        let outer = try XCTUnwrap(layout.outer.first).cell
        put(.init(cell: outer), glides: true)
        XCTAssertFalse(model.wandOutlineIsFar)
        snapshot.footerHint = "changed"
        put(.init(cell: center), glides: true)
        XCTAssertTrue(model.wandOutlineIsFar)
        snapshot.modeTitle = "Another page"
        put(.init(cell: card), glides: false)
        XCTAssertFalse(model.wandOutlineIsFar)
    }
}

private final class PreviewTrace {
    var pullSamples = [Double]()
    private(set) var focus: ModeHUDPointerFocus?
    private(set) var animated: Bool?
    var onRender: ((ModeHUDPointerFocus) -> Void)?

    func record(_ next: ModeHUDPointerFocus, animated: Bool) {
        guard next != focus else { return }
        focus = next
        self.animated = animated
        onRender?(next)
    }
}

private struct PreviewProbe: View {
    @ObservedObject var model: ModeHUDViewModel
    // Observe the same stream as WandRadialFocusLayer. Pulling within one
    // wedge no longer asks the surrounding wheel to redraw.
    @ObservedObject var pointer: ModeHUDViewModel.Pointer
    let geometry: WandWheelGeometry
    let reduceMotion: Bool
    let trace: PreviewTrace

    var body: some View {
        if let focus = pointer.focus, let slot = geometry.slot(for: focus.cell) {
            let wedge = geometry.focusWedge(for: slot, angle: model.wandFocusAngle)
            WandLivePull(focus: focus, smooth: model.smoothHUDSelection, reduceMotion: reduceMotion) { x, y in
                trace.pullSamples.append(x)
                return WandLiquidMorphOutline(progress: slot == .center ? 0 : 1, angle: wedge.centerAngle,
                                       pullX: x, pullY: y,
                                       wedge: wedge.expanded(by: WandWheelMetrics.focusOutset),
                                       discRadius: WandWheelMetrics.centerRadius + WandWheelMetrics.focusOutset)
                    .stroke(Color.white)
                    .transaction { trace.record(focus, animated: $0.animation != nil) }
                    .wandNavigationMotion(focus: focus, rests: model.wandOutlineRests, far: model.wandOutlineIsFar, reduceMotion: reduceMotion)
            }
        }
    }
}
