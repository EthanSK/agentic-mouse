@testable import AgenticMouseApp
import CoreGraphics
import ScimitarKit
import XCTest

final class WandHeldKeysTests: XCTestCase {
    private func packet(_ steps: Int, sent: Double = 10) -> Data {
        Data(#"{"command":"agentic_mouse_wand_switch","version":1,"steps":\#(steps),"origin":110,"sent":\#(sent)}"#.utf8)
    }

    func testClosedHUDUsesOneCommandSessionForTheWholeTapRun() throws {
        for n in [2, 3, 4, 7, 64] {
            var batches = [[WandHeldKeys.Event]]()
            let keys = WandHeldKeys { batches.append($0); return true }
            let request = try XCTUnwrap(WandAppSwitch(packet(n)))
            XCTAssertTrue(keys.switchApps(request, now: 10.01, frontmost: 110))
            XCTAssertFalse(keys.switchApps(request, now: 10.02, frontmost: 110))
            keys.release()
            XCTAssertEqual(batches.count, 1)
            let batch = try XCTUnwrap(batches.first)
            XCTAssertEqual(batch.count, n * 2 + 2)
            XCTAssertEqual(batch.first, .modifier(keyCode: 55, flags: .maskCommand, at: 0))
            XCTAssertEqual(batch.last, .modifier(keyCode: 55, flags: [], at: Double(batch.count - 1) / 10_000))
            for i in 1...2*n {
                XCTAssertEqual(batch[i], .key(keyCode: 48, flags: .maskCommand,
                    isDown: i % 2 == 1, at: Double(i) / 10_000))
            }
            XCTAssertFalse(keys.hasHeldKey)
        }
    }

    func testClosedHUDDropsStaleInvalidAndCompetingRequests() throws {
        var calls = 0
        let keys = WandHeldKeys { _ in calls += 1; return true }
        for n in [0, 1, 65, -1] { XCTAssertNil(WandAppSwitch(packet(n))) }
        let request = try XCTUnwrap(WandAppSwitch(packet(2)))
        let valid = String(decoding: packet(2), as: UTF8.self)
        for field in ["true", "0", "2", "null"] {
            XCTAssertNil(WandAppSwitch(Data(valid.replacingOccurrences(of: #""version":1"#, with: #""version":"# + field).utf8)))
        }
        XCTAssertFalse(keys.switchApps(request, now: 9.99, frontmost: 110))
        XCTAssertFalse(keys.switchApps(request, now: 10.16, frontmost: 110))
        XCTAssertFalse(keys.switchApps(request, now: 10.1, frontmost: 117))
        XCTAssertFalse(keys.switchApps(request, now: 10.1, frontmost: 110))
        XCTAssertEqual(calls, 0)
        keys.handle(page: .modes, home: true, cell: .switchApp, phase: .press)
        XCTAssertFalse(keys.switchApps(try XCTUnwrap(WandAppSwitch(packet(3, sent: 11))), now: 11, frontmost: 110))
        XCTAssertTrue(keys.isSwitchAppHeld)
        keys.release()
        XCTAssertEqual(calls, 2)
        let unavailable = WandHeldKeys { _ in false }
        XCTAssertFalse(unavailable.switchApps(request, now: 10, frontmost: 110))
        XCTAssertFalse(unavailable.hasHeldKey)
    }

    func testSwitchAppContextOwnershipRequiresAcceptedPressAndClearsOnRelease() {
        var accepts = false
        let keys = WandHeldKeys { _ in accepts }
        XCTAssertFalse(keys.isSwitchAppHeld)
        keys.handle(page: .modes, home: true, cell: .switchApp, phase: .press)
        XCTAssertFalse(keys.isSwitchAppHeld, "failed native output must not enable receiver loops")
        accepts = true
        keys.handle(page: .modes, home: true, cell: .switchApp, phase: .press)
        XCTAssertTrue(keys.isSwitchAppHeld)
        keys.handle(page: .modes, home: true, cell: .switchApp, phase: .release)
        XCTAssertFalse(keys.isSwitchAppHeld)
        keys.handle(page: .keys, home: false, cell: PhysicalCell(rawValue: 2)!, phase: .press)
        XCTAssertFalse(keys.isSwitchAppHeld, "Shift in Keys is a different key owner")
        keys.handle(page: .modes, home: true, cell: .switchApp, phase: .press)
        XCTAssertTrue(keys.isSwitchAppHeld)
        keys.release()
        XCTAssertFalse(keys.isSwitchAppHeld, "teardown also ends the advertised key ownership")
    }
    func testSwitchAppStepsInBothDirectionsOnlyWhileCommandIsOwned() {
        var batches:[[SyntheticKeyboardChordPoster.Event]]=[]
        let keys=WandHeldKeys {batches.append($0);return true}
        XCTAssertFalse(keys.switchAppStep(.down))
        keys.handle(page:.modes,home:true,cell:.switchApp,phase:.press)
        XCTAssertTrue(keys.switchAppStep(.down))
        XCTAssertEqual(batches.last?.map(\.keyCode),[48,48])
        XCTAssertTrue(batches.last!.allSatisfy{$0.flags == .maskCommand})
        XCTAssertTrue(keys.switchAppStep(.up))
        XCTAssertEqual(batches.last?.map(\.keyCode),[56,48,48,56])
        XCTAssertEqual(batches.last?.last?.flags,.maskCommand)
        keys.release()
        XCTAssertEqual(batches.last?.last?.flags,[])
        XCTAssertFalse(keys.switchAppStep(.down))
    }
    func testSwitchAppRetainsCommandUntilReleaseAndDoesNotRepeat() {
        var batches:[[SyntheticKeyboardChordPoster.Event]]=[]
        let keys=WandHeldKeys { batches.append($0);return true }
        let cell=PhysicalCell.switchApp
        XCTAssertTrue(keys.handle(page:.modes,home:true,cell:cell,phase:.press))
        XCTAssertEqual(batches.count,1)
        XCTAssertEqual(batches[0].map(\.type),[.flagsChanged,.keyDown,.keyUp])
        XCTAssertTrue(batches[0].allSatisfy{$0.flags.contains(.maskCommand)})
        keys.handle(page:.modes,home:true,cell:cell,phase:.press)
        XCTAssertEqual(batches.count,1)
        keys.handle(page:.modes,home:true,cell:cell,phase:.release)
        XCTAssertEqual(batches.count,2)
        XCTAssertEqual(batches[1].first?.keyCode,55)
        XCTAssertEqual(batches[1].first?.flags,[])
        keys.release();XCTAssertEqual(batches.count,2)
    }
    func testShiftKeepsItsRealDownUpLifetime() {
        var batches:[[SyntheticKeyboardChordPoster.Event]]=[]
        let keys=WandHeldKeys {batches.append($0);return true}
        keys.handle(page:.keys,home:false,cell:PhysicalCell(rawValue:2)!,phase:.press)
        XCTAssertEqual(batches.last?.first?.flags,.maskShift)
        keys.release()
        XCTAssertEqual(batches.last?.first?.flags,[])
        XCTAssertFalse(keys.handle(page:.keys,home:false,cell:PhysicalCell(rawValue:7)!,phase:.press))
        XCTAssertFalse(keys.handle(page:.modes,home:true,cell:PhysicalCell(rawValue:1)!,phase:.press))
    }
    /// Wand Enter is plain Enter, exactly as on the mice: no held Command.
    func testWandHomeEnterIsNotAHeldCommandChord() {
        var batches:[[SyntheticKeyboardChordPoster.Event]]=[]
        let keys=WandHeldKeys {batches.append($0);return true}
        XCTAssertFalse(keys.handle(page:.modes,home:true,cell:PhysicalCell(rawValue:7)!,phase:.press))
        XCTAssertFalse(keys.handle(page:.modes,home:true,cell:PhysicalCell(rawValue:7)!,phase:.release))
        XCTAssertTrue(batches.isEmpty,"Enter goes through the ordinary home action, never Command")
    }
}
