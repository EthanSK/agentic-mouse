import AppKit
@testable import ScimitarUI
import XCTest

final class WandHUDPlacementTests:XCTestCase {
    let screen=NSRect(x:-1728,y:612,width:1728,height:1090)
    let size=NSSize(width:500,height:300)

    func testEachDisplayRestoresItsOwnDropAndResetAcrossReconnection() throws {
        let suite = "WandHUDPlacementTests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let old = WandHUDPlacement.Drop(origin: NSPoint(x: -1170, y: 775), size: size, visible: screen)
        defaults.set(try JSONEncoder().encode(old), forKey: "wand.hud.drop.v1")
        var positions = WandHUDPlacement.Positions(defaults: defaults)
        XCTAssertEqual(positions.drop(on: "laptop"), old)
        XCTAssertEqual(positions.drop(on: "external"), old)
        let raised = WandHUDPlacement.Drop(origin: NSPoint(x: -510, y: 1350), size: size, visible: screen)
        positions.set(raised, on: "external")
        XCTAssertEqual(positions.drop(on: "laptop"), old)
        positions.set(nil, on: "laptop")
        let restored = WandHUDPlacement.Positions(defaults: defaults)
        XCTAssertNil(restored.drop(on: "laptop"))
        XCTAssertEqual(restored.drop(on: "external"), raised)
        XCTAssertEqual(restored.drop(on: "disconnected"), old)
        let moved = NSRect(x: 200, y: -900, width: 1200, height: 840)
        let actual = try XCTUnwrap(restored.drop(on: "external")).frame(
            size: NSSize(width: 700, height: 420), visible: moved)
        XCTAssertTrue(moved.contains(actual))
        XCTAssertEqual(actual.minX, 200 + 500 * raised.x, accuracy: 0.01)
        XCTAssertEqual(actual.minY, -900 + 420 * raised.y, accuracy: 0.01)
    }

    func testNewScreenWithoutLegacyDropUsesRecorderAnchor() throws {
        let suite = "WandHUDPlacementTests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var positions = WandHUDPlacement.Positions(defaults: defaults)
        let drop = WandHUDPlacement.Drop(origin: screen.origin, size: size, visible: screen)
        positions.set(drop, on: "first")
        XCTAssertNil(positions.drop(on: "second"))
        XCTAssertNil(positions.drop(on: nil))
        positions.set(drop, on: "second")
        positions.set(nil, on: "first")
        XCTAssertNil(positions.drop(on: "first"))
        XCTAssertEqual(positions.drop(on: "second"), drop)
        let recorder = NSRect(x: screen.midX - 150, y: screen.minY + 25, width: 300, height: 95)
        let anchor = WandHUDPlacement.Anchor { [recorder] }
        XCTAssertEqual(anchor.frame(size: size, visible: screen).minY, recorder.maxY + 12)
    }

    func testDraggedPositionIsRestoredAndConstrainedAfterScaling() throws {
        let origin = NSPoint(x:screen.midX-size.width/2,y:screen.midY-size.height/2)
        let drop = WandHUDPlacement.Drop(origin:origin,size:size,visible:screen)
        XCTAssertEqual(drop.frame(size:size,visible:screen).origin,origin)
        let saved = try JSONDecoder().decode(WandHUDPlacement.Drop.self,from:JSONEncoder().encode(drop))
        let second = NSRect(x:-1200,y:90,width:1200,height:1050)
        XCTAssertEqual(saved.frame(size:size,visible:second).midX,second.midX)
        let edge = WandHUDPlacement.Drop(origin:NSPoint(x:-3000,y:2500),size:size,visible:second)
        let bigger = edge.frame(size:NSSize(width:720,height:610),visible:second)
        XCTAssertEqual(bigger.maxY,second.maxY)
        XCTAssertEqual(bigger.minX,second.minX)
    }

    func testStationaryOnPadPairIsLocalToTheSamePanelAndPointerSource() {
        var laptop = WandPanelClicks(), external = WandPanelClicks()
        let p = NSPoint(x: -1110, y: 750)
        func tap(_ clicks: inout WandPanelClicks, _ t: Double, _ point: NSPoint, source: Int64 = 10,
                 held: Double = 0.05, dragged: Bool = false) -> Bool {
            clicks.down(at: point, time: t, source: source, count: 1)
            return clicks.resetOnRelease(at: point, time: t + held, moved: dragged)
        }
        XCTAssertFalse(tap(&laptop, 1, p))
        XCTAssertFalse(tap(&external, 1.1, p))
        XCTAssertTrue(tap(&laptop, 1.2, NSPoint(x: p.x + 3, y: p.y)))
        XCTAssertFalse(tap(&laptop, 1.3, p), "A third tap cannot reuse the second")
        XCTAssertFalse(tap(&external, 1.3, p, source: 20))
        XCTAssertFalse(tap(&laptop, 2, p))
        XCTAssertFalse(tap(&laptop, 2.2, NSPoint(x: p.x + 5, y: p.y)))
        XCTAssertFalse(tap(&laptop, 3, p))
        XCTAssertTrue(tap(&laptop, 3.2, p, held: 0.4), "A stationary second hold is still a pair")
        XCTAssertFalse(tap(&laptop, 3.7, p))
        XCTAssertFalse(tap(&laptop, 3.9, p, dragged: true))
        XCTAssertFalse(tap(&laptop, 4.1, p))
        XCTAssertFalse(tap(&laptop, 5, p, held: 0.4))
        XCTAssertFalse(tap(&laptop, 5.5, p), "A long first hold cannot prime a pair")
        XCTAssertFalse(tap(&laptop, 5.86, p), "Do not pair a fresh tap more than 300 ms after release")
    }

    @MainActor
    func testWandPanelToleratesSmallSlipsUntilTheSecondRelease() throws {
        let panel = HUDPanel(contentRect: NSRect(x: 140, y: 160, width: 420, height: 400))
        let start = panel.frame.origin
        var drops = [Bool]()
        panel.onWandDrop = { drops.append($0) }
        var time = 1.0
        func send(_ kind: NSEvent.EventType, x: CGFloat = 90, y: CGFloat = 90,
                  count: Int = 1, after seconds: Double = 0.01) throws {
            time += seconds
            let event = try XCTUnwrap(NSEvent.mouseEvent(with: kind, location: NSPoint(x: x, y: y),
                modifierFlags: [], timestamp: time, windowNumber: panel.windowNumber, context: nil,
                eventNumber: 0, clickCount: count, pressure: 0))
            panel.sendEvent(event)
        }
        // A touch-pad pair can arrive as counts 1, 1 and a third down
        // as 3. Include a short and two longer second holds from the report.
        for (first, second) in [(0.088, 0.119), (0.095, 0.552), (0.136, 0.929)] {
            drops.removeAll()
            try send(.leftMouseDown, after: 1)
            try send(.leftMouseDragged, x: 93, y: 92)
            try send(.leftMouseUp, x: 92, after: first - 0.01)
            try send(.leftMouseDown, x: 96, after: 0.12)
            try send(.leftMouseDragged, x: 92)
            try send(.leftMouseDragged, x: 99)
            XCTAssertTrue(drops.isEmpty)
            try send(.leftMouseUp, x: 99, after: second - 0.02)
            XCTAssertEqual(drops, [true])
            try send(.leftMouseDown, count: 3, after: 0.06)
            try send(.leftMouseUp, count: 3, after: 0.06)
            XCTAssertEqual(drops, [true], "One reset for the entire 1/1/3 sequence")
            XCTAssertEqual(panel.frame.origin, start)
        }
        // The ordinary mouse count follows the same movement rule.
        drops.removeAll()
        try send(.leftMouseDown, count: 2, after: 1)
        try send(.leftMouseDragged, x: 93, count: 2)
        try send(.leftMouseDragged, x: 87, count: 2)
        try send(.leftMouseUp, count: 2)
        XCTAssertEqual(drops, [true])
        try send(.leftMouseDown, count: 2, after: 1)
        try send(.leftMouseUp, x: 95, count: 2)
        XCTAssertEqual(drops, [true], "A displaced release alone cannot reset the HUD")
        for repeated in [false, true] {
            if repeated {
                try send(.leftMouseDown, after: 1)
                try send(.leftMouseUp)
            }
            try send(.leftMouseDown, after: 0.12)
            try send(.leftMouseDragged, x: 94)
            XCTAssertEqual(panel.frame.origin, start)
            try send(.leftMouseDragged, x: 95)
            XCTAssertEqual(panel.frame.origin.x, start.x + 5, "The first intentional report moves all five points")
            try send(.leftMouseDragged, x: 85)
            try send(.leftMouseUp, after: 0.55)
            XCTAssertEqual(panel.frame.origin, start)
            XCTAssertEqual(drops.last, false, "A drag returning to the anchor is still a drag")
        }
        XCTAssertEqual(drops, [true, false, false])
        XCTAssertFalse(panel.isKeyWindow || panel.isVisible)
    }

    @MainActor
    func testWandPanelDragDoesNotFocusOrEmitAnAction() throws {
        let panel = HUDPanel(contentRect:NSRect(x:140,y:160,width:420,height:400))
        let start = panel.frame.origin
        XCTAssertTrue(panel.ignoresMouseEvents)
        var drops = [Bool]()
        panel.onWandDrop = {drops.append($0)}
        XCTAssertFalse(panel.ignoresMouseEvents)
        panel.wandHit = { p in p.x > 40 && p.y > 40 }
        panel.updateWandHit(at:NSPoint(x:start.x+18,y:start.y+80))
        XCTAssertTrue(panel.ignoresMouseEvents,"Transparent margins leave the desktop its double click")
        panel.updateWandHit(at:NSPoint(x:start.x+90,y:start.y+90))
        XCTAssertFalse(panel.ignoresMouseEvents)
        func send(_ type:NSEvent.EventType, _ x:Double, _ y:Double, _ n:Int = 1, at time:Double = 0) throws {
            let event = try XCTUnwrap(NSEvent.mouseEvent(with:type, location:NSPoint(x:x,y:y),
                modifierFlags:[],timestamp:time,windowNumber:panel.windowNumber,context:nil,
                eventNumber:0,clickCount:n,pressure:0))
            panel.sendEvent(event)
        }
        try send(.leftMouseDown,90,90)
        panel.updateWandHit(at:.zero)
        XCTAssertFalse(panel.ignoresMouseEvents,"A drag keeps its up even outside the card")
        try send(.leftMouseDragged,91,90)
        XCTAssertEqual(panel.frame.origin,start)
        try send(.leftMouseDragged,140,135)
        try send(.leftMouseUp,90,90)
        XCTAssertEqual(panel.frame.origin,NSPoint(x:start.x+50,y:start.y+45))
        try send(.leftMouseDown,90,90);try send(.leftMouseUp,90,90)
        try send(.leftMouseDown,90,90,2);try send(.leftMouseUp,90,90,2)
        XCTAssertEqual(drops,[false,true])
        let next=panel.frame.origin
        try send(.leftMouseDown,90,90,2)
        XCTAssertEqual(drops,[false,true], "The second down cannot recenter the panel")
        try send(.leftMouseDragged,50,130,2)
        XCTAssertEqual(panel.frame.origin,NSPoint(x:next.x-40,y:next.y+40))
        try send(.leftMouseUp,90,90,2)
        XCTAssertEqual(drops,[false,true,false])
        try send(.leftMouseDown,90,90,2)
        try send(.leftMouseDragged,95,90,2)
        try send(.leftMouseDragged,85,90,2)
        try send(.leftMouseUp,90,90,2)
        XCTAssertEqual(drops.last,false,"Dragging back to the start must not count as a reset")
        // The touch pad sends two single counts. A moving second press
        // still moves from its original grab point without a reset.
        drops = []
        try send(.leftMouseDown,90,90,at:1);try send(.leftMouseUp,90,90,at:1)
        try send(.leftMouseDown,90,90,at:1.12)
        XCTAssertTrue(drops.isEmpty)
        try send(.leftMouseUp,90,90,at:1.22)
        XCTAssertEqual(drops,[true])
        let before = panel.frame.origin
        try send(.leftMouseDown,90,90,at:2);try send(.leftMouseUp,90,90,at:2)
        try send(.leftMouseDown,90,90,at:2.12)
        try send(.leftMouseDragged,111,77,at:2.14)
        try send(.leftMouseUp,90,90,at:2.16)
        XCTAssertEqual(panel.frame.origin,NSPoint(x:before.x+21,y:before.y-13))
        XCTAssertEqual(drops,[true,false])
        try send(.leftMouseDown,90,90,at:3);try send(.leftMouseUp,90,90,at:3)
        panel.cancelWandGrab()
        try send(.leftMouseDown,90,90,at:3.12);try send(.leftMouseUp,90,90,at:3.17)
        XCTAssertEqual(drops,[true,false], "A reused or hidden panel forgets the previous tap")
        XCTAssertFalse(panel.canBecomeKey || panel.canBecomeMain || panel.isVisible)
        panel.onWandDrop = nil
        XCTAssertTrue(panel.ignoresMouseEvents)
    }

    func testIdleHUDUsesBottomCentre() {
        let r=WandHUDPlacement.frame(size:size,visible:screen,recorderFrames:[])
        XCTAssertEqual(r.midX,screen.midX)
        XCTAssertEqual(r.minY,screen.minY+12)
    }
    func testHUDClearsActualRecorderGeometry() {
        let recorder=NSRect(x:screen.midX-200,y:screen.minY+30,width:400,height:130)
        let r=WandHUDPlacement.frame(size:size,visible:screen,recorderFrames:[recorder])
        XCTAssertEqual(r.minY,recorder.maxY+12)
        XCTAssertFalse(r.intersects(recorder))
        XCTAssertEqual(r.midX,screen.midX)
    }
    func testOtherScreenAndNonoverlappingPanelsDoNotMoveHUD() {
        let unrelated=[NSRect(x:0,y:0,width:400,height:150),
            NSRect(x:screen.minX,y:screen.minY,width:100,height:100)]
        let r=WandHUDPlacement.frame(size:size,visible:screen,recorderFrames:unrelated)
        XCTAssertEqual(r.minY,screen.minY+12)
    }
    func testHighestOverlappingPanelWinsAndTopIsClamped() {
        let panels=[NSRect(x:screen.midX-100,y:screen.minY,width:200,height:60),
            NSRect(x:screen.midX-100,y:screen.minY+30,width:200,height:180)]
        let r=WandHUDPlacement.frame(size:size,visible:screen,recorderFrames:panels)
        XCTAssertEqual(r.minY,panels[1].maxY+12)
        let tall=WandHUDPlacement.frame(size:NSSize(width:500,height:1000),visible:screen,recorderFrames:panels)
        XCTAssertEqual(tall.maxY,screen.maxY)
    }
    func testVisibleSessionDoesNotFollowRecorderStartupWindowChanges() {
        var frames: [NSRect] = []
        var reads = 0
        let anchor = WandHUDPlacement.Anchor {
            reads += 1
            return frames
        }
        let initial = anchor.frame(size:size,visible:screen)
        // Agent Flow's transparent host appears, then its compact state changes.
        frames = [NSRect(x:screen.midX-270,y:screen.minY+24,width:540,height:430)]
        XCTAssertEqual(anchor.frame(size:size,visible:screen),initial)
        frames = [NSRect(x:screen.midX-200,y:screen.minY+24,width:400,height:97)]
        XCTAssertEqual(anchor.frame(size:size,visible:screen),initial)
        XCTAssertEqual(reads,1)
        let reopened = WandHUDPlacement.Anchor { frames }
        XCTAssertEqual(reopened.frame(size:size,visible:screen).minY,frames[0].maxY+12)
    }

    func testAnchoredClearanceSurvivesTemporaryRecorderDisappearance() {
        var frames = [NSRect(x:screen.midX-200,y:screen.minY+24,width:400,height:97)]
        let anchor = WandHUDPlacement.Anchor { frames }
        let initial = anchor.frame(size:size,visible:screen)
        frames = []
        XCTAssertEqual(anchor.frame(size:size,visible:screen),initial)
        XCTAssertEqual(WandHUDPlacement.Anchor { frames }.frame(size:size,visible:screen).minY,screen.minY+12)
    }

}
