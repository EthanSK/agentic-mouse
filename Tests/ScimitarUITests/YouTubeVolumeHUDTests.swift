// Tests the existing HUD panel's held-volume presentation without changing
// live mouse input or any media player. — GPT-6.1 Sol
import AppKit
import SwiftUI
import ScimitarKit
@testable import ScimitarUI
import XCTest

@MainActor
final class YouTubeVolumeHUDTests: XCTestCase {
    func testPhysicalHoldShowsSpeakerOnEveryDisplayAndReleaseHidesIt() {
        let screens = [CGRect(x: 0, y: 0, width: 1000, height: 800), CGRect(x: -800, y: 30, width: 800, height: 600)]
        var presented = 0
        let hud = YouTubeVolumeHUDPresenter(screenFrames: { screens }, present: { _ in presented += 1 })
        hud.setHeld(true, for: .corsair)
        XCTAssertEqual(presented, 2)
        XCTAssertTrue(hud.panelCannotTakeInput)
        for (frame, screen) in zip(hud.panelFrames, screens) {
            XCTAssertEqual(frame.minX, screen.minX + 12)
            XCTAssertEqual(frame.maxY, screen.maxY - 12)
            XCTAssertTrue(screen.contains(frame))
        }
        hud.recordStep(for: .corsair, action: .increaseFivePercent, sent: true)
        XCTAssertEqual(hud.feedback.symbol, "arrow.up")
        hud.recordStep(for: .corsair, action: .decreaseFivePercent, sent: true)
        XCTAssertEqual(hud.feedback.symbol, "arrow.down")
        XCTAssertEqual(presented, 2, "Ratchets update the existing panels without ordering more windows")
        hud.setHeld(false, for: .corsair)
        XCTAssertFalse(hud.isVisible)
        hud.recordStep(for: .corsair, action: .increaseFivePercent, sent: true)
        XCTAssertFalse(hud.isVisible, "A queued old step cannot resurrect the released HUD")
    }

    func testSourcesRemainIndependentAndWandCannotCreateVolumeHUD() {
        let hud = YouTubeVolumeHUDPresenter(screenFrames: { [.init(x: 0, y: 0, width: 500, height: 500)] }, present: { _ in })
        hud.setHeld(true, for: .wand)
        XCTAssertFalse(hud.isVisible)
        hud.setHeld(true, for: .razer); hud.setHeld(true, for: .corsair)
        hud.setHeld(false, for: .razer)
        XCTAssertTrue(hud.isVisible)
        hud.recordStep(for: .razer, action: .increaseFivePercent, sent: true)
        XCTAssertNil(hud.feedback.isIncreasing)
        hud.recordStep(for: .corsair, action: .decreaseFivePercent, sent: false)
        XCTAssertEqual(hud.feedback.symbol, "exclamationmark.circle")
        hud.hideAll()
        XCTAssertFalse(hud.isVisible)
    }

    func testRenderHeldVolumeStatesForVisualInspection() throws {
        guard let path = ProcessInfo.processInfo.environment["AGENTIC_MOUSE_VOLUME_HUD_RENDER"] else {
            throw XCTSkip("opt-in visual artifact")
        }
        let view = VStack(spacing: 12) {
            YouTubeVolumeHUDView(feedback: .init())
            YouTubeVolumeHUDView(feedback: .init(isIncreasing: true, revision: 1))
            YouTubeVolumeHUDView(feedback: .init(isIncreasing: false, revision: 2))
            YouTubeVolumeHUDView(feedback: .init(isIncreasing: false, sent: false, revision: 3))
        }.frame(width: 238, height: 276).padding(24).background(Color(white: 0.15))
        let renderer = ImageRenderer(content: view); renderer.scale = 2
        let image = try XCTUnwrap(renderer.nsImage)
        let representation = try XCTUnwrap(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        try XCTUnwrap(representation.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: path))
    }
}
