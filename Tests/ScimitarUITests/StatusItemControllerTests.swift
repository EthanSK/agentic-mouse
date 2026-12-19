import AppKit
import ScimitarKit
@testable import ScimitarUI
import XCTest

final class StatusItemControllerTests: XCTestCase {
    @MainActor
    func testMenuBarButtonNeverRegistersAHoverLabelAcrossModeChanges() throws {
        // Use an unattached native button so the test never touches the real menu bar.
        for icon in [NSImage(size: NSSize(width: 22, height: 18)), nil] {
            let button = NSStatusBarButton(frame: .zero)
            for mode in [nil, "Utility", "Keys", nil, nil] {
                let state = StatusItemController.Status(isModeActive: mode != nil, activeModeName: mode)
                StatusItemController.configureButton(button, gridIcon: icon, status: state)
                XCTAssertNil(button.toolTip)
                let image = try XCTUnwrap(button.image)
                XCTAssertEqual(image.accessibilityDescription, mode.map { "\($0) active" } ?? "Agentic Mouse")
                XCTAssertEqual(button.accessibilityLabel(), image.accessibilityDescription)
                XCTAssertEqual(button.contentTintColor, mode == nil ? nil : .controlAccentColor)
                if let mode {
                    let hint = try XCTUnwrap(button.accessibilityHelp())
                    XCTAssertTrue(hint.contains(mode))
                    for source in [MouseSource.corsair, .razer] {
                        let number = try XCTUnwrap(PhysicalCell.modeExit.printedSide(on: source))
                        XCTAssertTrue(hint.contains("\(number)"))
                    }
                } else {
                    XCTAssertNil(button.accessibilityHelp())
                }
            }
        }
    }
}
