import AppKit
import ScimitarKit
@testable import ScimitarUI
import XCTest

final class StatusItemControllerTests: XCTestCase {
    private var iconURL: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../Resources/StatusIconTemplate.png").standardizedFileURL
    }

    @MainActor
    func testEclipseTemplateKeepsTheMouseWheelAndTwelveSeparateKeys() throws {
        let icon = try XCTUnwrap(StatusItemController.loadMenuBarIcon(from: iconURL))
        XCTAssertTrue(icon.isTemplate)
        XCTAssertEqual(icon.size, NSSize(width: 22, height: 18))
        let pixels = try XCTUnwrap(NSBitmapImageRep(data: Data(contentsOf: iconURL)))
        XCTAssertEqual(pixels.pixelsWide, 44)
        XCTAssertEqual(pixels.pixelsHigh, 36)
        guard pixels.pixelsWide == 44, pixels.pixelsHigh == 36 else { return }

        func opacity(_ x: Int, _ y: Int) throws -> CGFloat {
            try XCTUnwrap(pixels.colorAt(x: x, y: y)).alphaComponent
        }
        // The shell surrounds the wheel and keys, with clear space between
        // each row and column even when macOS tints the template. — GPT-6.3 Astra
        XCTAssertLessThan(try opacity(0, 0), 0.05)
        XCTAssertGreaterThan(try opacity(22, 1), 0.8)
        XCTAssertGreaterThan(try opacity(22, 7), 0.8)
        XCTAssertLessThan(try opacity(17, 7), 0.05)
        XCTAssertGreaterThan(try opacity(34, 20), 0.8)
        for y in [14, 19, 23, 28] {
            for x in [17, 22, 27] {
                XCTAssertGreaterThan(try opacity(x, y), 0.8)
            }
            for x in [19, 24] {
                XCTAssertLessThan(try opacity(x, y), 0.05)
            }
        }
        for y in [12, 16, 21, 25] {
            XCTAssertLessThan(try opacity(22, y), 0.05)
        }
    }

    @MainActor
    func testMenuBarButtonNeverRegistersAHoverLabelAcrossModeChanges() throws {
        // Use an unattached native button so the test never touches the real menu bar.
        for icon in [try XCTUnwrap(StatusItemController.loadMenuBarIcon(from: iconURL)), nil] {
            let button = NSStatusBarButton(frame: .zero)
            for mode in [nil, "Utility", "Keys", nil, nil] {
                let state = StatusItemController.Status(isModeActive: mode != nil, activeModeName: mode)
                StatusItemController.configureButton(button, mouseIcon: icon, status: state)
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
