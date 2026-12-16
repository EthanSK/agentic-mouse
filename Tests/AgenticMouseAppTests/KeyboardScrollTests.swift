@testable import AgenticMouseApp
import AppKit
import CodexNativeControls
import ScimitarUI
import XCTest

final class KeyboardScrollTests: XCTestCase {
    func testOwnershipAndExclusions() {
        var options = KeyboardScrollPreferences()
        XCTAssertTrue(options.enabled && options.accelerate && options.speedSteps)
        for id in ["com.openai.codex", "com.ethansk.VoiceInkPlusPlus", "com.apple.loginwindow", "", nil] {
            XCTAssertFalse(options.allows(id))
        }
        XCTAssertTrue(options.allows("com.example.editor"))
        options.excludedApps.insert("com.example.editor")
        XCTAssertFalse(options.allows("com.example.editor"))
        XCTAssertTrue(options.allows("com.example.browser"))
        options.enabled = false
        XCTAssertFalse(options.allows("com.example.browser"))
    }

    @MainActor func testSettingsSurviveRelaunchAndDoNotInstallATapWhileLocked() throws {
        let domain = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let controller = KeyboardScrollController(defaults: defaults)
        var expected = controller.options
        expected.excludedApps.insert("com.example.app")
        expected.speedSteps = false
        expected.accelerate = false
        controller.save(expected)
        controller.update(allowed: false)
        XCTAssertFalse(controller.listening)
        expected.enabled = false
        controller.save(expected)
        let reopened = KeyboardScrollController(defaults: defaults)
        XCTAssertEqual(reopened.options, expected)
        reopened.update(allowed: true)
        XCTAssertFalse(reopened.listening)
    }

    func testFocusedPaneWinsAndNoAmbiguousFallback() {
        let frame = CGRect(x: -1000, y: 100, width: 1000, height: 800)
        let left = CGRect(x: -1000, y: 160, width: 495, height: 720)
        let right = left.offsetBy(dx: 505, dy: 0)
        XCTAssertEqual(KeyboardScrollTarget.region(in: frame, focused: left, samples: [right]), left)
        XCTAssertNil(KeyboardScrollTarget.region(in: frame, focused: nil, samples: [left, right, left]))
        XCTAssertNil(KeyboardScrollTarget.region(in: frame, focused: .zero, samples: []))
        let sidebar = CGRect(x: -1000, y: 100, width: 120, height: 800)
        XCTAssertEqual(KeyboardScrollTarget.region(in: frame, focused: nil, samples: [sidebar, right]), right)
        XCTAssertEqual(KeyboardScrollTarget.region(in: frame, focused: frame.insetBy(dx: -8, dy: -12),
                                                    samples: []), frame)
    }

    // No posting. Exercise the same real Quartz events the session tap receives. — GPT-6.3 Astra
    func testTypingNavigationAndFastRepeat() throws {
        let both: CGEventFlags = [.maskCommand, ArrowScroll.leftCommand, ArrowScrollKeys.rightCommand]
        var keys = ArrowScrollKeys(bothCommands: true)
        func feed(_ key: CGKeyCode, _ ms: UInt64, _ down: Bool = true,
                  flags: CGEventFlags, same: Bool = true, repeating: Bool = false) throws -> Bool {
            let event = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down))
            event.flags = flags
            event.timestamp = ms * 1_000_000
            event.setIntegerValueField(.keyboardEventAutorepeat, value: repeating ? 1 : 0)
            return keys.handle(down ? .keyDown : .keyUp, event) {
                .init(time: Double(ms) / 1000, continuesTarget: same)
            }
        }
        for key: CGKeyCode in [1, 13, 0, 2, 123, 124, 36, 53] {
            XCTAssertFalse(try feed(key, 0, flags: both))
            XCTAssertFalse(try feed(key, 1, false, flags: []))
        }
        for flags in [[], [.maskCommand, .init(rawValue: 8)], [.maskCommand, .init(rawValue: 16)],
                      both.union(.maskShift)] as [CGEventFlags] {
            XCTAssertFalse(try feed(125, 2, flags: flags))
        }
        XCTAssertTrue(try feed(125, 100, flags: both))
        XCTAssertEqual(keys.motion.tier.multiplier, 1)
        XCTAssertNil(keys.motion.step(at: 0.1))
        XCTAssertTrue(try feed(125, 180, false, flags: both))
        XCTAssertTrue(try feed(125, 300, flags: both))
        XCTAssertEqual(keys.motion.tier.multiplier, 2.5)
        XCTAssertTrue(try feed(125, 350, flags: both, repeating: true))
        for i in 1...90 { _ = keys.motion.step(at: 0.3 + Double(i) / 60) }
        XCTAssertEqual(keys.motion.reachedTier.multiplier, 2.5)
        XCTAssertTrue(try feed(125, 1800, false, flags: both))
        XCTAssertTrue(try feed(125, 1910, flags: both))
        XCTAssertEqual(keys.motion.tier.multiplier, 3.5)
        XCTAssertTrue(try feed(125, 1930, false, flags: both))
        XCTAssertTrue(try feed(125, 2000, flags: both, same: false))
        XCTAssertEqual(keys.motion.tier.multiplier, 1)
    }
}
