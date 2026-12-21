@testable import AgenticMouseApp
import ScimitarKit
import XCTest

@MainActor
final class ModeUtilityActionExecutorTests: XCTestCase {
    func testDispatcherWiresEveryNativeUtilityToItsRealExecutor() {
        var brightnessEvents: [(Int32, Bool)] = []
        var zoomEvents: [(CGKeyCode, CGEventFlags, Bool)] = []
        var spaceEvents: [DesktopSpaceActionExecutor.KeyEvent] = []
        var overviewEvents: [SystemOverviewActionExecutor.KeyEvent] = []
        let executor = ModeUtilityActionExecutor(
            brightness: DisplayBrightnessActionExecutor {
                brightnessEvents.append(($0, $1)); return true
            },
            zoom: ApplicationZoomActionExecutor {
                zoomEvents.append(($0, $1, $2)); return true
            },
            spaces: DesktopSpaceActionExecutor {
                spaceEvents.append(contentsOf: $0); return true
            },
            systemOverview: SystemOverviewActionExecutor {
                overviewEvents.append(contentsOf: $0); return true
            }
        )

        for action in [
            ModeUtilityAction.increaseDisplayBrightness,
            .decreaseDisplayBrightness,
            .zoomIn,
            .zoomOut,
            .moveToSpaceLeft,
            .moveToSpaceRight,
            .showDesktop,
            .missionControl,
            .showApplicationWindows,
        ] {
            guard case .success = executor.perform(action) else {
                return XCTFail("\(action) should reach its native executor")
            }
        }

        XCTAssertEqual(brightnessEvents.count, 4)
        XCTAssertEqual(zoomEvents.count, 4)
        XCTAssertEqual(spaceEvents.count, 8)
        XCTAssertEqual(overviewEvents.count, 10)
    }

    func testYouTubeRewindPostsOnlyTheBridgeNotificationPath() {
        var notifications: [YouTubeSeekAction] = []
        let executor = ModeUtilityActionExecutor(
            notifyYouTube: { action in
                notifications.append(action)
                return true
            }
        )

        guard case .success = executor.perform(.rewindYouTubeFiveSeconds) else {
            return XCTFail("YouTube bridge notification should succeed")
        }
        guard case .success = executor.performYouTubeSeek(.forwardFiveSeconds) else {
            return XCTFail("YouTube bridge forward notification should succeed")
        }
        XCTAssertEqual(notifications, [.backwardFiveSeconds, .forwardFiveSeconds])
        XCTAssertEqual(
            ModeUtilityActionExecutor.youtubeSeekBackwardFiveSecondsNotification.rawValue,
            "com.ethansk.agenticmouse.youtube.seekBackwardFiveSeconds"
        )
        XCTAssertEqual(
            ModeUtilityActionExecutor.youtubeSeekForwardFiveSecondsNotification.rawValue,
            "com.ethansk.agenticmouse.youtube.seekForwardFiveSeconds"
        )
    }

    func testYouTubeVolumePostsOnlyTheFixedFivePercentBridgeNotificationPath() {
        var notifications: [YouTubeVolumeAction] = []
        let executor = ModeUtilityActionExecutor(
            notifyYouTubeVolume: { action in
                notifications.append(action)
                return true
            }
        )

        guard case .success = executor.performYouTubeVolume(.increaseFivePercent),
              case .success = executor.performYouTubeVolume(.decreaseFivePercent)
        else { return XCTFail("both YouTube volume directions should reach the bridge") }
        XCTAssertEqual(notifications, [.increaseFivePercent, .decreaseFivePercent])
        XCTAssertEqual(
            ModeUtilityActionExecutor.youtubeVolumeIncreaseFivePercentNotification.rawValue,
            "com.ethansk.agenticmouse.youtube.volumeIncreaseFivePercent"
        )
        XCTAssertEqual(
            ModeUtilityActionExecutor.youtubeVolumeDecreaseFivePercentNotification.rawValue,
            "com.ethansk.agenticmouse.youtube.volumeDecreaseFivePercent"
        )

        let failed = ModeUtilityActionExecutor(notifyYouTubeVolume: { _ in false })
        guard case .failure(.youtubeBridgeNotificationFailed) =
            failed.performYouTubeVolume(.increaseFivePercent)
        else { return XCTFail("a failed YouTube volume notification should be surfaced") }
    }

    func testChromeTabHistoryPostsOnlyTheStrictBackForwardBridgeNotifications() {
        var notifications: [ChromeTabHistoryAction] = []
        let executor = ModeUtilityActionExecutor(
            notifyChromeTabHistory: { action in
                notifications.append(action)
                return true
            }
        )

        guard case .success = executor.performChromeTabHistory(.back),
              case .success = executor.performChromeTabHistory(.forward)
        else { return XCTFail("both Chrome tab-history directions should reach the bridge") }
        XCTAssertEqual(notifications, [.back, .forward])
        XCTAssertEqual(
            ModeUtilityActionExecutor.chromeTabHistoryBackNotification.rawValue,
            "com.ethansk.agenticmouse.chrome.tabHistoryBack"
        )
        XCTAssertEqual(
            ModeUtilityActionExecutor.chromeTabHistoryForwardNotification.rawValue,
            "com.ethansk.agenticmouse.chrome.tabHistoryForward"
        )

        let failed = ModeUtilityActionExecutor(notifyChromeTabHistory: { _ in false })
        guard case .failure(.chromeTabHistoryBridgeNotificationFailed) =
            failed.performChromeTabHistory(.back)
        else { return XCTFail("a failed Chrome tab-history notification should be surfaced") }
    }

    func testChromeWebsitePostsOnlyTheAllowListedWebsiteIdentifier() {
        var notifications: [ChromeWebsiteAction] = []
        let executor = ModeUtilityActionExecutor(
            notifyChromeWebsite: { action in
                notifications.append(action)
                return true
            }
        )

        for action in ChromeWebsiteAction.allCases {
            guard case .success = executor.performChromeWebsite(action) else {
                return XCTFail("\(action) should reach the Chrome website bridge")
            }
        }

        XCTAssertEqual(notifications, ChromeWebsiteAction.allCases)
        XCTAssertEqual(
            ModeUtilityActionExecutor.chromeWebsiteOpenNotification.rawValue,
            "com.ethansk.agenticmouse.chrome.openWebsite"
        )
        XCTAssertEqual(ModeUtilityActionExecutor.chromeWebsiteKey, "website")

        let failed = ModeUtilityActionExecutor(notifyChromeWebsite: { _ in false })
        guard case .failure(.chromeWebsiteBridgeNotificationFailed) =
            failed.performChromeWebsite(.youtube)
        else { return XCTFail("a failed Chrome website notification should be surfaced") }
    }

    func testYouTubeBridgeFailureIsReported() {
        let executor = ModeUtilityActionExecutor(notifyYouTube: { _ in false })

        guard case .failure(.youtubeBridgeNotificationFailed) =
            executor.perform(.rewindYouTubeFiveSeconds)
        else {
            return XCTFail("bridge notification failure should be surfaced")
        }
    }

    func testIntelligenceOnDemandPostsOneHardwareShapedOptionSpaceCycle() {
        var submitted: [[SyntheticKeyboardChordPoster.Event]] = []
        let executor = ModeUtilityActionExecutor(
            postKeyboardChord: { events in
                submitted.append(events)
                return true
            },
            accessibilityTrusted: { true }
        )

        guard case .success = executor.perform(.openIntelligenceOnDemand) else {
            return XCTFail("Intelligence on demand should post Option-Space")
        }
        XCTAssertEqual(submitted, [ModeUtilityActionExecutor.intelligenceOnDemandChord()])
        XCTAssertEqual(submitted[0].map(\.type), [.flagsChanged, .keyDown, .keyUp, .flagsChanged])
        XCTAssertEqual(submitted[0].map(\.keyCode), [58, 49, 49, 58])
        XCTAssertEqual(submitted[0].map(\.flags), [
            [.maskAlternate], [.maskAlternate], [.maskAlternate], [],
        ])
    }

    func testIntelligenceOnDemandFailsClosedWhenLockedUntrustedOrPostingFails() {
        let blocked = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("locked input must not post"); return true },
            accessibilityTrusted: { true },
            inputAllowed: { false }
        )
        guard case .failure(.intelligenceOnDemandInputBlocked) =
            blocked.perform(.openIntelligenceOnDemand)
        else { return XCTFail("locked input should reject Intelligence on demand") }

        let untrusted = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("untrusted input must not post"); return true },
            accessibilityTrusted: { false }
        )
        guard case .failure(.intelligenceOnDemandAccessibilityPermissionMissing) =
            untrusted.perform(.openIntelligenceOnDemand)
        else { return XCTFail("untrusted input should reject Intelligence on demand") }

        let failed = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in false },
            accessibilityTrusted: { true }
        )
        guard case .failure(.intelligenceOnDemandEventCreationFailed) =
            failed.perform(.openIntelligenceOnDemand)
        else { return XCTFail("failed Option-Space lifecycle should be surfaced") }
    }

    func testOrganizeWindowsPostsExactlyOneReservedStayShortcutCycle() {
        var submitted: [[SyntheticKeyboardChordPoster.Event]] = []
        let executor = ModeUtilityActionExecutor(
            postKeyboardChord: { events in
                submitted.append(events)
                return true
            },
            accessibilityTrusted: { true }
        )

        guard case .success = executor.perform(.organizeWindows) else {
            return XCTFail("Stay restore hotkey should be posted")
        }

        XCTAssertEqual(submitted.count, 1)
        XCTAssertEqual(submitted[0].map(\.keyCode), [59, 58, 55, 0, 0, 55, 58, 59])
        XCTAssertEqual(
            submitted[0].map(\.type),
            [
                .flagsChanged, .flagsChanged, .flagsChanged,
                .keyDown, .keyUp,
                .flagsChanged, .flagsChanged, .flagsChanged,
            ]
        )
        XCTAssertEqual(
            submitted[0].map(\.flags),
            [
                [.maskControl],
                [.maskControl, .maskAlternate],
                [.maskControl, .maskAlternate, .maskCommand],
                [.maskControl, .maskAlternate, .maskCommand],
                [.maskControl, .maskAlternate, .maskCommand],
                [.maskControl, .maskAlternate],
                [.maskControl],
                [],
            ]
        )
        XCTAssertEqual(
            submitted[0].map(\.timestampOffset),
            [0, 0.006, 0.012, 0.018, 0.044, 0.050, 0.056, 0.062]
        )
        XCTAssertEqual(ModeUtilityActionExecutor.stayRestoreKeyCode, 0)
        XCTAssertEqual(
            ModeUtilityActionExecutor.stayRestoreModifierFlags,
            [.maskControl, .maskAlternate, .maskCommand]
        )
    }

    func testOrganizeWindowsNeverEmitsEitherAgentFlowRecordingChord() {
        var submitted: [SyntheticKeyboardChordPoster.Event] = []
        let executor = ModeUtilityActionExecutor(
            postKeyboardChord: { submitted = $0; return true },
            accessibilityTrusted: { true }
        )
        guard case .success = executor.perform(.organizeWindows) else {
            return XCTFail("Stay restore hotkey should be posted")
        }

        let recordingChords: [CGEventFlags] = [
            [.maskControl, .maskAlternate, .maskShift],
            [.maskCommand, .maskAlternate, .maskShift],
        ]
        XCTAssertFalse(submitted.isEmpty)
        for event in submitted {
            XCTAssertFalse(event.flags.contains(.maskShift))
            XCTAssertFalse(recordingChords.contains(event.flags))
        }
    }

    func testOrganizeWindowsFailsClosedWhenLockedUntrustedOrPostingFails() {
        let blocked = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("locked input must not post Stay shortcut"); return true },
            accessibilityTrusted: { true },
            inputAllowed: { false }
        )
        guard case .failure(.organizeWindowsInputBlocked) =
            blocked.perform(.organizeWindows)
        else { return XCTFail("locked input should reject Stay restore") }

        let untrusted = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("untrusted input must not post Stay shortcut"); return true },
            accessibilityTrusted: { false }
        )
        guard case .failure(.organizeWindowsAccessibilityPermissionMissing) =
            untrusted.perform(.organizeWindows)
        else { return XCTFail("untrusted input should reject Stay restore") }

        let failed = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in false },
            accessibilityTrusted: { true }
        )
        guard case .failure(.organizeWindowsEventCreationFailed) =
            failed.perform(.organizeWindows)
        else { return XCTFail("failed Stay shortcut lifecycle should be surfaced") }
    }

    func testQuitAppPostsCommandQOnlyToTheResolvedFrontmostProcess() {
        var postedPIDs: [pid_t] = []
        var postedEvents: [SyntheticKeyboardChordPoster.Event] = []
        let executor = ModeUtilityActionExecutor(
            accessibilityTrusted: { true },
            quitApplicationTarget: {
                .init(processIdentifier: 4242, displayName: "Preview")
            },
            postQuitApplication: { pid, events in
                postedPIDs.append(pid)
                postedEvents = events
                return true
            }
        )

        guard case .success = executor.perform(.quitApp) else {
            return XCTFail("Quit App should target the resolved frontmost process")
        }
        XCTAssertEqual(postedPIDs, [4242])
        XCTAssertEqual(postedEvents, ModeUtilityActionExecutor.quitApplicationChord())
        XCTAssertEqual(postedEvents.map(\.type), [
            .flagsChanged, .keyDown, .keyUp, .flagsChanged,
        ])
        XCTAssertEqual(postedEvents.map(\.keyCode), [55, 12, 12, 55])
        XCTAssertEqual(postedEvents.map(\.flags), [
            [.maskCommand], [.maskCommand], [.maskCommand], [],
        ])
    }

    func testQuitAppFailsClosedWhenLockedUntrustedTargetlessOrPostingFails() {
        let blocked = ModeUtilityActionExecutor(
            accessibilityTrusted: { true },
            inputAllowed: { false },
            quitApplicationTarget: { XCTFail("locked input must not resolve a target"); return nil },
            postQuitApplication: { _, _ in XCTFail("locked input must not post"); return true }
        )
        guard case .failure(.quitAppInputBlocked) = blocked.perform(.quitApp) else {
            return XCTFail("locked input should reject Quit App")
        }

        let untrusted = ModeUtilityActionExecutor(
            accessibilityTrusted: { false },
            quitApplicationTarget: { XCTFail("untrusted input must not resolve a target"); return nil },
            postQuitApplication: { _, _ in XCTFail("untrusted input must not post"); return true }
        )
        guard case .failure(.quitAppAccessibilityPermissionMissing) =
            untrusted.perform(.quitApp)
        else { return XCTFail("untrusted input should reject Quit App") }

        let targetless = ModeUtilityActionExecutor(
            accessibilityTrusted: { true },
            quitApplicationTarget: { nil },
            postQuitApplication: { _, _ in XCTFail("missing target must not post"); return true }
        )
        guard case .failure(.quitAppTargetUnavailable) = targetless.perform(.quitApp) else {
            return XCTFail("Quit App should fail closed without a frontmost target")
        }

        let failed = ModeUtilityActionExecutor(
            accessibilityTrusted: { true },
            quitApplicationTarget: {
                .init(processIdentifier: 4242, displayName: "Preview")
            },
            postQuitApplication: { _, _ in false }
        )
        guard case .failure(.quitAppEventCreationFailed) = failed.perform(.quitApp) else {
            return XCTFail("failed Quit App delivery should be surfaced")
        }
    }

    func testQuitAppExcludesBothAgenticMouseProcesses() {
        XCTAssertTrue(ModeUtilityActionExecutor.isExcludedQuitTarget(
            bundleIdentifier: "com.ethan.agentic-mouse",
            processIdentifier: 42,
            currentProcessIdentifier: 42,
            mainBundleIdentifier: "com.ethan.agentic-mouse"
        ))
        XCTAssertTrue(ModeUtilityActionExecutor.isExcludedQuitTarget(
            bundleIdentifier: LaunchAtLoginController.supervisorBundleIdentifier,
            processIdentifier: 43,
            currentProcessIdentifier: 42,
            mainBundleIdentifier: "com.ethan.agentic-mouse"
        ))
        XCTAssertFalse(ModeUtilityActionExecutor.isExcludedQuitTarget(
            bundleIdentifier: "com.apple.Preview",
            processIdentifier: 44,
            currentProcessIdentifier: 42,
            mainBundleIdentifier: "com.ethan.agentic-mouse"
        ))
    }

    func testDevelopmentGestureTraceNeedsLocalOptInIsBoundedAndExpiresAcrossRelaunch() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        // Use the same epoch as the install receipt. Adding three hours to
        // an unconverted Date can land one floating-point step before expiry.
        // Found and fixed by GPT-6.3 Astra.
        let start = Date().timeIntervalSince1970
        let now = Date(timeIntervalSince1970: start)
        let seed = "123 \(start)\n"
        func load(_ age: TimeInterval = 0) -> DevelopmentGestureTrace? {
            DevelopmentGestureTrace(file: file, build: "123", now: now.addingTimeInterval(age))
        }
        XCTAssertNil(load())
        try seed.write(to: file, atomically: true, encoding: .utf8)
        let trace = try XCTUnwrap(load())
        for _ in 0..<131 { trace.record(.nextWindow, .sent, source: .corsair) }
        let bounded = try String(contentsOf: file, encoding: .utf8)
        XCTAssertEqual(bounded.split(separator: "\n").count, 129)
        XCTAssertTrue(bounded.hasSuffix("corsair nextWindow sent\n"))
        let restarted = try XCTUnwrap(load(10_799))
        let deadline = Date(timeIntervalSince1970: start + 10_800)
        restarted.expireIfNeeded(now: deadline.addingTimeInterval(-0.001))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        restarted.expireIfNeeded(now: deadline)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        trace.record(.nextWindow, .failed)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        try seed.write(to: file, atomically: true, encoding: .utf8)
        XCTAssertNil(load(10_801))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        try seed.write(to: file, atomically: true, encoding: .utf8)
        let cancelled = try XCTUnwrap(load())
        try FileManager.default.removeItem(at: file)
        cancelled.record(.spotifyUp, .sent)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testNextWindowPressPostsOneNativeCycleOnlyWhileFreshAndInDefault() throws {
        for source in MouseSource.allCases {
            let payload = #"{"command":"agentic_mouse_next_window","source":"\#(source.rawValue)","physical_cell":11}"#
            let command = try XCTUnwrap(NextWindowCommand.decode(Data(payload.utf8)))
            XCTAssertEqual(command.source, source)
            XCTAssertNil(command.action(inDefaultMode: false, inputAge: 0))
            XCTAssertNil(command.action(inDefaultMode: true, inputAge: 1))
            XCTAssertNil(command.action(inDefaultMode: true, inputAge: -1))
            XCTAssertEqual(command.settle, 0, "a click before the app chooser opens must not wait")
            let closing = payload.replacingOccurrences(of: "11}", with: #"11,"closes_chooser":true}"#)
            XCTAssertEqual(try XCTUnwrap(NextWindowCommand.decode(Data(closing.utf8))).settle, 0.06)
            // Delivery time is only a freshness guard.
            let action = try XCTUnwrap(command.action(inDefaultMode: true, inputAge: 0.2))
            XCTAssertEqual(action, .cycleCurrentAppWindows)
            var posts: [[SyntheticKeyboardChordPoster.Event]] = []
            let executor = ModeUtilityActionExecutor(postKeyboardChord: { posts.append($0); return true },
                                                     accessibilityTrusted: { true })
            try executor.perform(action, source: source).get()
            XCTAssertEqual(posts.count, 1)
            let events = try XCTUnwrap(posts.first)
            XCTAssertEqual(events.map(\.keyCode), [55, 50, 50, 55])
            XCTAssertEqual(events.map(\.flags), [[.maskCommand], [.maskCommand], [.maskCommand], []])
            for invalid in [payload.replacingOccurrences(of: "11", with: "8"),
                            payload.replacingOccurrences(of: source.rawValue, with: "wand"),
                            payload.replacingOccurrences(of: "next_window", with: "another_action")] {
                XCTAssertNil(NextWindowCommand.decode(Data(invalid.utf8)))
            }
        }
    }

    func testCommandShortcutsSendOneCycleAndRespectInputGates() {
        for (action, key) in [(ModeUtilityAction.selectAll, CGKeyCode(0)), (.save, CGKeyCode(1)), (.cycleCurrentAppWindows, CGKeyCode(50))] {
            var events: [SyntheticKeyboardChordPoster.Event] = []
            let executor = ModeUtilityActionExecutor(postKeyboardChord: { events = $0; return true }, accessibilityTrusted: { true })
            guard case .success = executor.perform(action) else { return XCTFail("shortcut failed") }
            XCTAssertEqual(events.map(\.keyCode), [55, key, key, 55])
            XCTAssertEqual(events.map(\.type), [.flagsChanged, .keyDown, .keyUp, .flagsChanged])
            XCTAssertEqual(events.map(\.flags), [[.maskCommand], [.maskCommand], [.maskCommand], []])
            let blocked = ModeUtilityActionExecutor(postKeyboardChord: { _ in XCTFail("blocked"); return true }, accessibilityTrusted: { true }, inputAllowed: { false })
            guard case .failure(.clipboardInputBlocked) = blocked.perform(action) else { return XCTFail("lock bypassed") }
            let untrusted = ModeUtilityActionExecutor(postKeyboardChord: { _ in XCTFail("untrusted"); return true }, accessibilityTrusted: { false })
            guard case .failure(.clipboardAccessibilityPermissionMissing) = untrusted.perform(action) else { return XCTFail("permission bypassed") }
        }
    }

    func testTabSendsOneUnmodifiedKeyCycleAndRespectsInputGates() {
        var events: [SyntheticKeyboardChordPoster.Event] = []
        let executor = ModeUtilityActionExecutor(
            postKeyboardChord: { events = $0; return true },
            accessibilityTrusted: { true }
        )

        guard case .success = executor.perform(.tab) else {
            return XCTFail("Tab shortcut failed")
        }
        XCTAssertEqual(events.map(\.keyCode), [48, 48])
        XCTAssertEqual(events.map(\.type), [.keyDown, .keyUp])
        XCTAssertEqual(events.map(\.flags), [[], []])

        let blocked = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("blocked"); return true },
            accessibilityTrusted: { true },
            inputAllowed: { false }
        )
        guard case .failure(.tabInputBlocked) = blocked.perform(.tab) else {
            return XCTFail("lock bypassed")
        }

        let untrusted = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("untrusted"); return true },
            accessibilityTrusted: { false }
        )
        guard case .failure(.tabAccessibilityPermissionMissing) = untrusted.perform(.tab) else {
            return XCTFail("permission bypassed")
        }

        let failed = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in false },
            accessibilityTrusted: { true }
        )
        guard case .failure(.tabEventCreationFailed) = failed.perform(.tab) else {
            return XCTFail("failed Tab events should be surfaced")
        }
    }

    func testClipboardActionsPostExactlyOneCommandKeyCycle() {
        var events: [SyntheticKeyboardChordPoster.Event] = []
        let executor = ModeUtilityActionExecutor(
            postKeyboardChord: { chord in
                events.append(contentsOf: chord)
                return true
            },
            accessibilityTrusted: { true }
        )

        for action in [ModeUtilityAction.copy, .paste] {
            guard case .success = executor.perform(action) else {
                return XCTFail("\(action) should post one Command key cycle")
            }
        }

        XCTAssertEqual(events.map(\.keyCode), [55, 8, 8, 55, 55, 9, 9, 55])
        XCTAssertEqual(
            events.map(\.type),
            [
                .flagsChanged, .keyDown, .keyUp, .flagsChanged,
                .flagsChanged, .keyDown, .keyUp, .flagsChanged,
            ]
        )
        XCTAssertEqual(
            events.map(\.flags),
            [
                [.maskCommand], [.maskCommand], [.maskCommand], [],
                [.maskCommand], [.maskCommand], [.maskCommand], [],
            ]
        )
    }

    func testClipboardActionsFailClosedWithSpecificErrors() {
        let blocked = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("blocked input must not post"); return true },
            accessibilityTrusted: { true },
            inputAllowed: { false }
        )
        guard case .failure(.clipboardInputBlocked) = blocked.perform(.copy) else {
            return XCTFail("locked input should reject Copy")
        }

        let untrusted = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in XCTFail("untrusted input must not post"); return true },
            accessibilityTrusted: { false }
        )
        guard case .failure(.clipboardAccessibilityPermissionMissing) =
            untrusted.perform(.paste)
        else { return XCTFail("untrusted input should reject Paste") }

        let failed = ModeUtilityActionExecutor(
            postKeyboardChord: { _ in false },
            accessibilityTrusted: { true }
        )
        guard case .failure(.clipboardEventCreationFailed) = failed.perform(.copy) else {
            return XCTFail("failed clipboard events should be surfaced")
        }
    }

    func testClipboardChordIsSubmittedAsOneAllOrNothingLifecycle() {
        var submitted: [[SyntheticKeyboardChordPoster.Event]] = []
        let executor = ModeUtilityActionExecutor(
            postKeyboardChord: { events in
                submitted.append(events)
                return false
            },
            accessibilityTrusted: { true }
        )

        guard case .failure(.clipboardEventCreationFailed) = executor.perform(.copy) else {
            return XCTFail("clipboard chord failure should be surfaced")
        }
        XCTAssertEqual(submitted.count, 1)
        XCTAssertEqual(submitted[0].map(\.type), [.flagsChanged, .keyDown, .keyUp, .flagsChanged])
    }

    func testMagnetWheelActionsSendTheConfiguredGlobalKeyboardShortcuts() {
        var chords: [[MagnetWindowActionExecutor.KeyEvent]] = []
        let executor = ModeUtilityActionExecutor(
            magnet: MagnetWindowActionExecutor {
                chords.append($0)
                return true
            },
            accessibilityTrusted: { true }
        )

        guard case .success = executor.perform(.moveWindowRightWithMagnet),
              case .success = executor.perform(.moveWindowLeftWithMagnet)
        else { return XCTFail("both configured Magnet commands should run") }

        XCTAssertEqual(chords.count, 2)
        XCTAssertEqual(
            chords[0],
            MagnetWindowActionExecutor.keyEvents(for: .moveWindowRightWithMagnet)
        )
        XCTAssertEqual(
            chords[1],
            MagnetWindowActionExecutor.keyEvents(for: .moveWindowLeftWithMagnet)
        )
    }

    func testMagnetShortcutIsACompletePhysicalControlOptionArrowLifecycle() {
        guard let events = MagnetWindowActionExecutor.keyEvents(
            for: .moveWindowRightWithMagnet
        ) else { return XCTFail("right shortcut should exist") }

        XCTAssertEqual(events.map(\.keyCode), [59, 58, 124, 124, 58, 59])
        XCTAssertEqual(
            events.map(\.type),
            [.flagsChanged, .flagsChanged, .keyDown, .keyUp, .flagsChanged, .flagsChanged]
        )
        XCTAssertEqual(events.map(\.timestampOffset), [0, 0.006, 0.012, 0.032, 0.038, 0.044])
        XCTAssertEqual(
            events.map(\.flags),
            [
                .maskControl,
                [.maskControl, .maskAlternate],
                [.maskControl, .maskAlternate, .maskSecondaryFn, .maskNumericPad],
                [.maskControl, .maskAlternate, .maskSecondaryFn, .maskNumericPad],
                .maskControl,
                [],
            ]
        )
    }

    func testMagnetWheelActionsFailClosedWithSpecificErrors() {
        let blocked = ModeUtilityActionExecutor(
            magnet: MagnetWindowActionExecutor(
                postChord: { _ in XCTFail("blocked input must not invoke Magnet"); return true },
                accessibilityTrusted: { true },
                inputAllowed: { false }
            ),
            accessibilityTrusted: { true },
            inputAllowed: { true }
        )
        guard case .failure(.magnetInputBlocked) =
            blocked.perform(.moveWindowRightWithMagnet)
        else { return XCTFail("locked input should reject Magnet") }

        let untrusted = ModeUtilityActionExecutor(
            magnet: MagnetWindowActionExecutor(
                postChord: { _ in XCTFail("untrusted input must not invoke Magnet"); return true },
                accessibilityTrusted: { false },
                inputAllowed: { true }
            ),
            accessibilityTrusted: { false }
        )
        guard case .failure(.magnetAccessibilityPermissionMissing) =
            untrusted.perform(.moveWindowLeftWithMagnet)
        else { return XCTFail("untrusted input should reject Magnet") }

        let failed = ModeUtilityActionExecutor(
            magnet: MagnetWindowActionExecutor { _ in false },
            accessibilityTrusted: { true }
        )
        guard case .failure(.magnetEventCreationFailed) =
            failed.perform(.moveWindowRightWithMagnet)
        else { return XCTFail("failed Magnet events should be surfaced") }
    }

    func testMagnetWedgeUsesBuiltInSnappingWithoutSynthesizingMagnetsShortcut() {
        var snapped: [WindowSnapDirection] = []
        let executor = ModeUtilityActionExecutor(
            magnet: MagnetWindowActionExecutor(
                postChord: { _ in XCTFail("built-in snapping must not synthesize Magnet's shortcut"); return true },
                accessibilityTrusted: { true },
                inputAllowed: { true },
                snapWindow: { side, _, _ in snapped.append(side); return true }
            ),
            accessibilityTrusted: { true }
        )

        guard case .success = executor.perform(.moveWindowLeftWithMagnet),
              case .success = executor.perform(.moveWindowRightWithMagnet)
        else { return XCTFail("both wedge directions should snap") }
        XCTAssertEqual(snapped, [.left, .right])
    }

    func testMagnetWedgeUsesMagnetsShortcutsWhenExplicitlySelected() {
        var chords: [[MagnetWindowActionExecutor.KeyEvent]] = []
        let executor = ModeUtilityActionExecutor(
            magnet: MagnetWindowActionExecutor(
                postChord: { chords.append($0); return true },
                accessibilityTrusted: { true },
                inputAllowed: { true },
                snapWindow: nil
            ),
            accessibilityTrusted: { true }
        )
        guard case .success = executor.perform(.moveWindowLeftWithMagnet),
              case .success = executor.perform(.moveWindowRightWithMagnet)
        else { return XCTFail("both explicitly selected Magnet directions should send a shortcut") }
        XCTAssertEqual(chords, [
            MagnetWindowActionExecutor.keyEvents(for: .moveWindowLeftWithMagnet)!,
            MagnetWindowActionExecutor.keyEvents(for: .moveWindowRightWithMagnet)!,
        ])
    }

    func testBuiltInSnappingKeepsTheLockAndAccessibilityGates() {
        let locked = MagnetWindowActionExecutor(
            postChord: { _ in XCTFail("locked"); return true },
            accessibilityTrusted: { true },
            inputAllowed: { false },
            snapWindow: { _, _, _ in XCTFail("locked input must not move windows"); return true }
        )
        guard case .failure(.inputBlocked) = locked.perform(.moveWindowLeftWithMagnet)
        else { return XCTFail("locked input should be rejected") }

        let untrusted = MagnetWindowActionExecutor(
            postChord: { _ in XCTFail("untrusted"); return true },
            accessibilityTrusted: { false },
            inputAllowed: { true },
            snapWindow: { _, _, _ in XCTFail("untrusted input must not move windows"); return true }
        )
        guard case .failure(.accessibilityPermissionMissing) = untrusted.perform(.moveWindowRightWithMagnet)
        else { return XCTFail("untrusted input should be rejected") }

        let nothingToMove = MagnetWindowActionExecutor(
            postChord: { _ in XCTFail("no silent Magnet fallback"); return true },
            accessibilityTrusted: { true },
            inputAllowed: { true },
            snapWindow: { _, _, _ in false }
        )
        guard case .failure(.eventCreationFailed) = nothingToMove.perform(.moveWindowRightWithMagnet)
        else { return XCTFail("a snap that could not start should be surfaced") }
    }

    func testSnapDirectionsArePinned() {
        XCTAssertEqual(MagnetWindowActionExecutor.snapDirection(for: .moveWindowLeftWithMagnet), .left)
        XCTAssertEqual(MagnetWindowActionExecutor.snapDirection(for: .moveWindowRightWithMagnet), .right)
        XCTAssertNil(MagnetWindowActionExecutor.snapDirection(for: .copy))
    }

    func testStoredPasswordUsesTheSecurityCheckedTextPath() {
        var invocationCount = 0
        let executor = ModeUtilityActionExecutor(
            typeStoredPassword: {
                invocationCount += 1
                return .success(())
            }
        )

        guard case .success = executor.perform(.pasteStoredPassword) else {
            return XCTFail("configured password should reach the secure text path")
        }
        XCTAssertEqual(invocationCount, 1)
    }

    func testStoredPasswordErrorsRemainSpecific() {
        let expected: [(KeysModeActionError, ModeUtilityActionError)] = [
            (.inputBlocked, .storedPasswordInputBlocked),
            (.accessibilityPermissionMissing, .storedPasswordAccessibilityPermissionMissing),
            (.passwordNotConfigured, .storedPasswordNotConfigured),
            (.eventCreationFailed, .storedPasswordEventCreationFailed),
        ]

        for (sourceError, expectedError) in expected {
            let executor = ModeUtilityActionExecutor(
                typeStoredPassword: { .failure(sourceError) }
            )
            guard case .failure(let actualError) = executor.perform(.pasteStoredPassword) else {
                return XCTFail("stored password failure should be preserved")
            }
            XCTAssertEqual(actualError, expectedError)
        }
    }
}
