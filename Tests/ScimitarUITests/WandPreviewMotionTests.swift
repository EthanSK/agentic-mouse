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

    private func checkPreview(reduceMotion: Bool) throws {
        let legend = DefaultMapLegend.snapshot(source: .wand).legend
        let layout = WandRadialLayout.wandMenu(legend: legend, page: .modes, isHome: true)
        let center = try XCTUnwrap(layout.center)
        var navigator = try XCTUnwrap(WandRadialNavigator(layout: layout, start: center))
        let last = layout.ring.count - 1
        let model = ModeHUDViewModel(source: .wand)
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
        let host = NSHostingView(rootView: PreviewProbe(model: model, geometry: WandWheelGeometry(layout: layout),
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
    }
}

private final class PreviewTrace {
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
    let geometry: WandWheelGeometry
    let reduceMotion: Bool
    let trace: PreviewTrace

    var body: some View {
        if let focus = model.pointerFocus, let slot = geometry.slot(for: focus.cell) {
            let wedge = geometry.focusWedge(for: slot, angle: model.wandFocusAngle)
            WandLiquidMorphOutline(progress: slot == .center ? 0 : 1, angle: wedge.centerAngle,
                                   pullX: focus.pullX, pullY: focus.pullY,
                                   wedge: wedge.expanded(by: WandWheelMetrics.focusOutset),
                                   discRadius: WandWheelMetrics.centerRadius + WandWheelMetrics.focusOutset)
                .stroke(Color.white)
                .transaction { trace.record(focus, animated: $0.animation != nil) }
                .wandNavigationMotion(focus: focus, reduceMotion: reduceMotion)
        }
    }
}
