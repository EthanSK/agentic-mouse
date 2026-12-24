import Foundation
@testable import ScimitarKit
import XCTest

/// The Wand Receiver saying whether the open HUD waits for a touch.
final class WandTouchHintCommandTests: XCTestCase {
    private func decode(_ json: String) throws -> WandTouchHintCommand? {
        try WandTouchHintCommand.decodeIfPresent(Data(json.utf8))
    }

    func testBothAnswersDecodeAndNeverReachTheGestureCode() throws {
        for value in [true, false] {
            let packet = #"{"command":"agentic_mouse_wand_control","version":1,"phase":"touch","needed":\#(value)}"#
            XCTAssertEqual(try decode(packet), WandTouchHintCommand(needed: value))
            XCTAssertNil(try WandHUDAppearanceCommand.decodeIfPresent(Data(packet.utf8)))
            XCTAssertThrowsError(try WandPersistentCommand.decodeIfPresent(Data(packet.utf8)), "it is never a gesture")
        }
    }

    func testAMalformedPacketIsRefusedNotGuessed() {
        let start = #"{"command":"agentic_mouse_wand_control","phase":"touch","#
        for rest in [#""version":1}"#, #""version":1,"needed":1}"#, #""version":1,"needed":0}"#, #""version":1,"needed":"true"}"#,
                     #""version":1,"needed":null}"#, #""version":2,"needed":true}"#, #""version":true,"needed":true}"#,
                     #""needed":true}"#, #""version":1,"needed":true,"id":"abc-1-wand"}"#, #""version":1,"needed":true,"seq":1}"#] {
            XCTAssertThrowsError(try decode(start + rest), rest)
        }
    }

    func testEveryOtherPacketIsLeftForItsOwnDecoder() throws {
        for packet in [#"{"command":"agentic_mouse_wand_control","version":1,"phase":"motion","id":"hold-0001-wand","seq":4,"x":1.5,"y":0}"#,
                       #"{"command":"agentic_mouse_wand_control","version":1,"phase":"appearance","newColors":true}"#,
                       #"{"command":"something_else","version":1,"phase":"touch","needed":true}"#, "[]", "not json"] {
            XCTAssertNil(try decode(packet), packet)
        }
    }
}
