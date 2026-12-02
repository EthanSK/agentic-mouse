import AppKit
import ScimitarKit
import SwiftUI
import XCTest
@testable import ScimitarUI

/// Fresh-profile UI fixtures keep all mutation callbacks inert and use the
/// owning guide, without Ethan's profile, permissions or vendor settings. — GPT-6.1 Sol
final class AgenticMouseSetupReferenceTests: XCTestCase {
    private var guide: String {
        get throws {
            let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                .deletingLastPathComponent().deletingLastPathComponent()
            return try String(contentsOf: root.appendingPathComponent("docs/SETUP-GUIDE.md"), encoding: .utf8)
        }
    }

    func testGuideSeparatesConditionalWindowsProgrammingFromMacRuntime() throws {
        let reference = AgenticMouseSetupReference(mapData: nil, guideText: try guide)
        let razer = try XCTUnwrap(reference.topics.first { $0.title == "Razer: Windows setup" })
        let text = razer.paragraphs.joined(separator: "\n")
        XCTAssertTrue(text.contains("If the keys already match, skip Windows"))
        XCTAssertTrue(text.contains("On-Board Memory"))
        XCTAssertTrue(text.contains("Exit Synapse, reconnect to the Mac"))
        XCTAssertTrue(text.contains("DPI and polling are your choice"))
        XCTAssertNil(reference.map)
        XCTAssertTrue(reference.topics.contains { $0.title.hasPrefix("Chrome:") })
        XCTAssertTrue(reference.topics.contains { $0.title.hasPrefix("VS Code:") })
    }

    func testNativeExportSchemaKeepsMirroredLabelsWheelDirectionsAndKeypadDetails() throws {
        let data = Data(#"{"sources":{"razer":{"modes":{"keys":{"title":"Keys mode","controls":[{"printed":7,"title":"Next track","wheel":{"up":"Previous track","down":"Next track"}}]},"keypad":{"title":"Keypad mode","controls":[{"printed":1,"title":"ABC","keypad":{"cycle":["a","b","c"],"digit":"2","holdCaption":"hold: 2"}}]}},"defaults":{}}}}"#.utf8)
        let reference = AgenticMouseSetupReference(mapData: data, guideText: try guide)
        let source = try XCTUnwrap(reference.map?.sources["razer"])
        XCTAssertEqual(source.modes["keys"]?.controls.first?.printed, 7)
        XCTAssertEqual(source.modes["keys"]?.controls.first?.wheel?.up, "Previous track")
        XCTAssertEqual(source.modes["keypad"]?.controls.first?.keypad?.cycle, ["a", "b", "c"])
    }

    @MainActor
    func testEveryFirstRunPageRendersWithNoProfileOrPermissionsAndNoWrites() throws {
        let state = AgenticMouseControlState()
        state.onSelectProfile = { _ in XCTFail("Rendering must not select a live profile") }
        state.onInstallRules = { XCTFail("Rendering must not install rules") }
        state.onBeginButtonTest = { _ in XCTFail("Rendering must not manufacture physical input") }
        state.onAccessibility = { XCTFail("Rendering must not request permission") }
        state.onOpenDriverSettings = { XCTFail("Rendering must not open Settings") }
        let reference = AgenticMouseSetupReference(mapData: nil, guideText: try guide)
        for source in MouseSource.allCases {
            for step in 1...5 {
                let view = AgenticMouseSetupView(state: state, initialStep: step,
                    initialMouse: source, reference: reference).frame(width: 600, height: 720)
                let renderer = ImageRenderer(content: view)
                let image = try XCTUnwrap(renderer.nsImage, "\(source) page \(step)")
                XCTAssertEqual(image.size.width, 600)
                XCTAssertEqual(image.size.height, 720)
            }
        }
        XCTAssertNil(state.snapshot.setup.selectedProfile)
        XCTAssertTrue(state.snapshot.setup.profiles.isEmpty)
        XCTAssertNil(state.setupTestPassed)
    }
}
