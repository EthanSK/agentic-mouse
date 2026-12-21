@testable import AgenticMouseApp
import AppKit
import ScimitarUI
import XCTest

final class KeyboardScrollTests: XCTestCase {
    func testCompatibilityWithRightCommandMappedToArrow() throws {
        let old = Data(#"{"enabled":true,"speedSteps":true,"accelerate":false,"excludedApps":["com.example.skip"]}"#.utf8)
        var options = try JSONDecoder().decode(KeyboardScrollPreferences.self, from: old)
        XCTAssertFalse(options.acceptsLeftCommand)
        XCTAssertTrue(options.followsPointer)
        options.followsPointer = false
        XCTAssertFalse(try JSONDecoder().decode(KeyboardScrollPreferences.self,
            from: JSONEncoder().encode(options)).followsPointer)
        options.followsPointer = true
        let down = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 125, keyDown: true))
        down.flags = [.maskCommand, ArrowScroll.leftCommand]
        var keys = options.makeScrollKeys()
        XCTAssertFalse(keys.handle(.keyDown, down) { .init(time: 0, continuesTarget: false) })
        XCTAssertFalse(keys.stillHeld(flags: down.flags, isDown: { _ in true }))
        down.flags.insert(ArrowScrollKeys.rightCommand)
        XCTAssertTrue(keys.handle(.keyDown, down) { .init(time: 0, continuesTarget: false) })
        let mapped: (CGKeyCode) -> Bool = { $0 == 125 || $0 == 55 }
        XCTAssertTrue(keys.stillHeld(flags: down.flags, isDown: mapped))
        down.flags.remove(ArrowScrollKeys.rightCommand)
        XCTAssertFalse(keys.stillHeld(flags: down.flags, isDown: mapped))
        options.acceptsLeftCommand = true
        let saved = try JSONDecoder().decode(KeyboardScrollPreferences.self, from: JSONEncoder().encode(options))
        XCTAssertEqual(saved, options)
        XCTAssertFalse(saved.allows("com.example.skip"))
        XCTAssertTrue(saved.allows("com.openai.codex"))
        XCTAssertFalse(saved.accelerate)
        keys = saved.makeScrollKeys()
        XCTAssertTrue(keys.handle(.keyDown, down) { .init(time: 0, continuesTarget: false) })
        XCTAssertTrue(keys.stillHeld(flags: down.flags, isDown: mapped))
        XCTAssertFalse(keys.stillHeld(flags: down.flags, isDown: { $0 != 125 }))
        XCTAssertFalse(keys.stillHeld(flags: down.flags, isDown: { $0 != 55 }))
        XCTAssertFalse(keys.stillHeld(flags: [.maskCommand, .maskShift], isDown: { _ in true }))
        XCTAssertEqual(keys.motion.step(at: 1.0 / 60), -20)
        for i in 2...30 { _ = keys.motion.step(at: Double(i) / 60) }
        XCTAssertEqual(keys.motion.reachedTier.multiplier, 1_200.0 / 1_440 + 0.5, accuracy: 0.001)
        XCTAssertEqual(keys.motion.step(at: 31.0 / 60.0), -32)
        down.flags = [.maskCommand, ArrowScrollKeys.rightCommand]
        XCTAssertFalse(keys.handle(.keyDown, down) { .init(time: 1, continuesTarget: false) })
    }

    func testOpaqueMainWindowAndAmbiguity() {
        let frame = CGRect(x: 100, y: 240, width: 820, height: 500)
        let candidate = KeyboardScrollTarget(window: 71, bounds: frame, region: frame)
        XCTAssertEqual(KeyboardScrollTarget.region(in: frame, focused: nil, samples: []), frame)
        XCTAssertEqual(KeyboardScrollTarget.soleWindow([candidate])?.point, CGPoint(x: 510, y: 490))
        XCTAssertNil(KeyboardScrollTarget.soleWindow([]))
        XCTAssertNil(KeyboardScrollTarget.soleWindow([candidate, candidate]))
        XCTAssertNil(KeyboardScrollTarget.region(in: .zero, focused: nil, samples: []))
    }

    func testOwnershipAndExclusions() {
        var options = KeyboardScrollPreferences()
        XCTAssertTrue(options.enabled && options.accelerate && options.speedSteps)
        for id in ["com.openai.codex", "com.ethansk.VoiceInkPlusPlus"] {
            XCTAssertTrue(options.allows(id))
            options.excludedApps.insert(id)
            XCTAssertFalse(options.allows(id))
            options.excludedApps.remove(id)
        }
        for id in ["com.apple.loginwindow", "com.apple.ScreenSaver.Engine", "", nil] {
            XCTAssertFalse(options.allows(id))
        }
        XCTAssertTrue(options.allows("com.example.editor"))
        options.excludedApps.insert("com.example.editor")
        XCTAssertFalse(options.allows("com.example.editor"))
        XCTAssertTrue(options.allows("com.example.browser"))
        options.enabled = false
        XCTAssertFalse(options.allows("com.example.browser"))
    }

    func testFocusedChatCannotDriftToAnotherComposerOrWheelPoint() {
        let frame = CGRect(x: 0, y: 0, width: 1200, height: 750)
        let target = KeyboardScrollTarget(window: 71, bounds: frame, region: frame,
            viewport: AXUIElementCreateApplication(712), composer: AXUIElementCreateApplication(713),
            anchor: CGPoint(x: 920, y: 240))
        XCTAssertEqual(target.proof(from: target), .same)
        var moved = target
        moved.anchor = CGPoint(x: 400, y: 240)
        XCTAssertEqual(target.proof(from: moved), .changed)
        moved = target
        moved.composer = AXUIElementCreateApplication(714)
        XCTAssertEqual(target.proof(from: moved), .changed)
    }

    func testHeldPageAcceptsResizedSameViewportWithoutChangingAim() {
        let window = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let content = CGRect(x: 10, y: 125, width: 980, height: 645)
        let view = AXUIElementCreateApplication(713)
        let page = KeyboardScrollTarget(window: 7, bounds: window, region: content, viewport: view)
        let resized = KeyboardScrollTarget(window: 7, bounds: window, region: content.insetBy(dx: 0, dy: -8), viewport: view)
        XCTAssertNotEqual(page, resized)
        XCTAssertEqual(page.proof(from: resized), .same)
        XCTAssertEqual(page.proof(from: resized, age: 0.249), .same)
        XCTAssertEqual(page.proof(from: resized, age: 0.25), .unavailable)
        XCTAssertEqual(page.proof(from: resized, age: 0.4), .unavailable)
        let fallback = KeyboardScrollTarget(window: 7, bounds: window, region: window)
        XCTAssertEqual(fallback.proof(from: page), .same)
        XCTAssertEqual(fallback.proof(from: .init(window: 7, bounds: window,
            region: CGRect(x: 0, y: 0, width: 200, height: 800), viewport: view)), .changed)
        XCTAssertEqual(page.proof(from: .init(window: 8, bounds: window, region: content, viewport: view)), .changed)
        XCTAssertEqual(page.proof(from: .init(window: 7, bounds: window, region: content,
                                              viewport: AXUIElementCreateApplication(714))), .changed)
        XCTAssertEqual(page.proof(from: .init(window: 7, bounds: window,
            region: CGRect(x: 0, y: 125, width: 300, height: 645), viewport: view)), .changed)
        XCTAssertEqual(page.proof(from: .init(window: 7, bounds: window, region: window)), .unavailable)
        XCTAssertEqual(page.proof(from: nil), .unavailable)
    }

    func testPageReadStallNeverRestartsAfterReleaseOrChangesPane() {
        let box = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let page = KeyboardScrollTarget(window: 7, bounds: box, region: box)
        var hold = ArrowScrollHold()
        XCTAssertEqual(hold.check(page.proof(from: nil), at: 0.85, released: false), .pause)
        XCTAssertEqual(hold.check(page.proof(from: nil), at: 1.25, released: false), .pause)
        var released = hold
        var switched = hold
        XCTAssertEqual(released.check(page.proof(from: page), at: 1.33, released: true), .stop)
        XCTAssertEqual(switched.check(page.proof(from: .init(window: 8, bounds: box, region: box)),
                                      at: 1.33, released: false), .stop)
        XCTAssertEqual(hold.check(page.proof(from: page), at: 1.33, released: false), .resume)
    }

    @MainActor func testSettingsSurviveRelaunchAndDoNotInstallATapWhileLocked() throws {
        let domain = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let controller = KeyboardScrollController(defaults: defaults)
        var expected = controller.options
        expected.excludedApps.insert("com.example.app")
        expected.followsPointer = false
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
        expected.enabled = true
        reopened.save(expected)
        XCTAssertEqual(KeyboardScrollController(defaults: defaults).options, expected)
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
    func testPointerShortcutFollowsScrollSettingsAndPreservesNormalArrows() throws {
        let both: CGEventFlags = [.maskCommand, ArrowScroll.leftCommand, ArrowScrollKeys.rightCommand]
        for code: CGKeyCode in [123, 124, 125, 126] {
            var checks = 0
            let pointer = PointerArrowScroll(speedSteps: true, accelerates: true) {
                checks += 1
                return nil // Refuse before scheduling anything in another app.
            }
            let arrow = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true))
            for flags: CGEventFlags in [[], [.maskCommand, ArrowScroll.leftCommand], both.union(.maskShift)] {
                arrow.flags = flags
                XCTAssertFalse(pointer.handle(.keyDown, arrow))
            }
            XCTAssertEqual(checks, 0)
            arrow.flags = both
            XCTAssertFalse(pointer.handle(.keyDown, arrow))
            XCTAssertEqual(checks, 1)
        }
    }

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
        XCTAssertEqual(keys.motion.tier.multiplier, 1_200.0 / 1_440)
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
        XCTAssertEqual(keys.motion.tier.multiplier, 1_200.0 / 1_440)
    }
}
