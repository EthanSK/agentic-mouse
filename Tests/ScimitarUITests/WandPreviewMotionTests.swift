import AppKit
import ScimitarKit
import SwiftUI
@testable import ScimitarUI
import XCTest

/// Exercise the SwiftUI modifier with the navigator's actual focus packets.
/// Inspect transactions offscreen so neither refresh rate nor timing decides the result.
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
        host.frame = NSRect(x: 0, y: 0, width: 820, height: 820)
        host.layoutSubtreeIfNeeded()

        func check(_ index: Int, reach: Double, changesTarget: Bool, line: UInt = #line) {
            trace.animated = nil
            aim(index, reach: reach)
            let onCenter = reach < 1
            XCTAssertEqual(model.pointerFocus?.cell, onCenter ? center : layout.ring[index], line: line)
            XCTAssertEqual(model.pointerFocus?.aim, onCenter ? layout.ring[index] : nil, line: line)
            host.layoutSubtreeIfNeeded()
            XCTAssertEqual(trace.animated, changesTarget && !reduceMotion, line: line)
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
    var animated: Bool?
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
                .transaction { trace.animated = $0.animation != nil }
                .wandNavigationMotion(focus: focus, reduceMotion: reduceMotion)
        }
    }
}
