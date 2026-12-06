import AppKit
import Carbon
import XCTest
import ScimitarUI
@testable import AgenticMouseApp

final class AgenticMouseWindowTests: XCTestCase {
    @MainActor
    func testBackgroundReopenDoesNotCreateOrActivateSettings() throws {
        guard ProcessInfo.processInfo.environment["AGENTIC_MOUSE_ALLOW_VISIBLE_UI_TESTS"] == "1" else {
            throw XCTSkip("Reopen regression checks require an isolated desktop")
        }
        let app = NSApplication.shared
        guard !app.isActive else { throw XCTSkip("The test host must start in the background") }
        let previousPolicy = app.activationPolicy()
        app.setActivationPolicy(.accessory)
        defer { app.setActivationPolicy(previousPolicy) }
        let originalWindows = Set(app.windows.map(ObjectIdentifier.init))
        let frontmostPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let delegate = AppDelegate()
        defer {
            // Also clean up the deliberately broken pre-fix variant.
            app.windows.filter { !originalWindows.contains(ObjectIdentifier($0)) }.forEach { $0.close() }
        }
        for hasVisibleWindows in [false, true, false] {
            XCTAssertFalse(delegate.applicationShouldHandleReopen(app, hasVisibleWindows: hasVisibleWindows))
            XCTAssertEqual(app.activationPolicy(), .accessory)
        }
        XCTAssertEqual(Set(app.windows.map(ObjectIdentifier.init)), originalWindows)
        XCTAssertFalse(app.isActive)
        XCTAssertEqual(NSWorkspace.shared.frontmostApplication?.processIdentifier, frontmostPID)
    }

    @MainActor
    func testExplicitControlsOpenAndCloseReturnToBackgroundWithoutDestroyingTheWindow() throws {
        guard ProcessInfo.processInfo.environment["AGENTIC_MOUSE_ALLOW_VISIBLE_UI_TESTS"] == "1" else {
            throw XCTSkip("Dock lifecycle checks require an isolated desktop")
        }
        let app = NSApplication.shared
        let previousPolicy = app.activationPolicy()
        let controller = AgenticMouseWindowController(state: AgenticMouseControlState())
        defer {
            controller.window?.close()
            app.setActivationPolicy(previousPolicy)
        }
        app.setActivationPolicy(.accessory)
        let originalWindow = controller.window
        for _ in 0..<3 {
            controller.openWindow()
            XCTAssertEqual(app.activationPolicy(), .regular)
            XCTAssertTrue(controller.window?.isVisible == true)
            controller.window?.close()
            XCTAssertEqual(app.activationPolicy(), .accessory)
            XCTAssertFalse(controller.window?.isVisible == true)
            XCTAssertTrue(controller.window === originalWindow)
        }
    }

    @MainActor
    func testHidingControlsReturnsToBackgroundAndKeepsTheHUDVisible() throws {
        guard ProcessInfo.processInfo.environment["AGENTIC_MOUSE_ALLOW_VISIBLE_UI_TESTS"] == "1" else {
            throw XCTSkip("Dock/HUD lifecycle checks require an isolated desktop")
        }
        let app = NSApplication.shared
        let previousPolicy = app.activationPolicy()
        let controller = AgenticMouseWindowController(state: AgenticMouseControlState())
        let hud = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 60, height: 60),
                          styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        hud.ignoresMouseEvents = true
        defer {
            hud.close()
            controller.window?.close()
            app.setActivationPolicy(previousPolicy)
        }
        hud.orderFrontRegardless()
        controller.openWindow()
        controller.restoreLegendsAfterHide()
        XCTAssertEqual(app.activationPolicy(), .accessory)
        XCTAssertFalse(controller.window?.isVisible == true)
        XCTAssertTrue(hud.isVisible)
        XCTAssertTrue(hud.styleMask.contains(.nonactivatingPanel))
        XCTAssertTrue(hud.ignoresMouseEvents)
        XCTAssertFalse(app.isHidden)
    }

    func testOnlySystemQuitKeepsRecoveryRegistered() {
        XCTAssertFalse(AgenticMouseTerminationPolicy.isSystemQuit(reason: nil))
        XCTAssertFalse(AgenticMouseTerminationPolicy.isSystemQuit(reason: UInt32(kAEQuitApplication)))
        for reason in [kAEQuitAll, kAEShutDown, kAERestart, kAEReallyLogOut] {
            XCTAssertTrue(AgenticMouseTerminationPolicy.isSystemQuit(reason: UInt32(reason)))
        }
    }

    @MainActor
    func testNormalWindowCanCloseWithoutBeingDestroyed() {
        let previousPolicy = NSApplication.shared.activationPolicy()
        defer { NSApplication.shared.setActivationPolicy(previousPolicy) }
        let controller = AgenticMouseWindowController(state: AgenticMouseControlState())
        guard let window = controller.window else { return XCTFail("Missing app window") }
        XCTAssertFalse(window.styleMask.contains(.nonactivatingPanel))
        XCTAssertFalse(window.isReleasedWhenClosed)
        XCTAssertEqual(window.title, "Agentic Mouse")
        window.close()
        XCTAssertNotNil(controller.window)
        XCTAssertFalse(window.isVisible)
    }
}
