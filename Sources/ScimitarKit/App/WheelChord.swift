import Foundation

/// A two-way action selected by holding one thumb-grid cell and moving that
/// same mouse's ratcheted wheel. Phase-free wheel events are consumed while a
/// chord is armed. Continuous controls act for every accepted event, one-shot
/// controls act once per physical hold, and discrete selectors reject the
/// short duplicate-event burst that one physical ratchet can produce.
public enum WheelChordControl: String, Codable, CaseIterable, Sendable {
    case screenshotPaste
    case horizontalScroll
    case youtubeScrub
    case youtubeVolume
    case brightness
    case zoom
    case clipboard
    case systemOverview
    case applicationWindows
    case cycleWindows
    case magnetWindow
    case windowWidth
    case windowHeight
    case chromeVSCodeLayout
    case spaces
    case mediaTracks
    case chromeTabs
    case spotifyVolume
    case spotifyUtilityVolume
    case vsCodeCursorHistory
    case vsCodeStageRange
    case codexReasoningEffort
    case codexResponseSpeed
    case codexChatHistory
    case codexPin
    case claudePin
    case claudeTabs
    case claudeEffort

    public var actionTitle: String {
        switch self {
        case .screenshotPaste: return "Paste screenshot"
        case .horizontalScroll: return "Horizontal Scroll"
        case .youtubeScrub: return "YouTube Scrub"
        case .youtubeVolume: return "YouTube Volume"
        case .brightness: return "Brightness"
        case .zoom: return "Zoom"
        case .clipboard: return "Copy / Paste"
        case .systemOverview: return "Mission / Desktop"
        case .applicationWindows, .cycleWindows: return ModeUtilityAction.showApplicationWindows.actionTitle
        case .windowWidth: return "Width"
        case .windowHeight: return "Height"
        case .chromeVSCodeLayout: return "Split Chrome / VS Code"
        // Ethan's "Window snapping" is built in; retain the existing transport ID. — GPT-6.1 Sol
        case .magnetWindow: return "Window snapping"
        case .spaces: return "Spaces"
        case .mediaTracks: return "Tracks"
        case .chromeTabs: return "Tabs"
        case .spotifyVolume: return "Volume"
        case .spotifyUtilityVolume: return "Spotify Volume"
        case .vsCodeCursorHistory: return "Cursor History"
        case .vsCodeStageRange: return "Stage Range"
        case .codexReasoningEffort: return "Reasoning Effort"
        case .codexResponseSpeed: return "Speed"
        case .codexChatHistory: return "Chats Selection"
        case .codexPin: return "Pin/Unpin"
        case .claudePin: return "Pin/Unpin"
        case .claudeEffort: return ClaudeModeAction.chooseEffort.title
        case .claudeTabs: return WheelChordControl.codexChatHistory.actionTitle
        }
    }

    public var hudAccent: RGBColor {
        switch self {
        case .screenshotPaste: return ModeHUDActionFamilyPalette.clipboard
        case .horizontalScroll: return ModeHUDActionFamilyPalette.horizontalScroll
        case .youtubeScrub, .youtubeVolume: return ModeHUDActionFamilyPalette.media
        case .brightness: return ModeHUDActionFamilyPalette.brightness
        case .zoom: return ModeHUDActionFamilyPalette.applicationZoom
        case .clipboard: return ModeHUDActionFamilyPalette.clipboard
        case .systemOverview: return ModeHUDActionFamilyPalette.systemOverview
        case .applicationWindows, .cycleWindows: return ModeHUDActionFamilyPalette.windowManagement
        case .chromeVSCodeLayout, .windowWidth, .windowHeight, .magnetWindow: return ModeHUDActionFamilyPalette.windowManagement
        case .spaces: return ModeHUDActionFamilyPalette.desktopSpaces
        case .mediaTracks: return ModeHUDActionFamilyPalette.media
        case .chromeTabs: return ModeHUDActionFamilyPalette.browserTabs
        case .spotifyVolume, .spotifyUtilityVolume: return ModeHUDActionFamilyPalette.media
        case .vsCodeCursorHistory, .vsCodeStageRange: return ModeHUDActionFamilyPalette.historyNavigation
        case .codexReasoningEffort, .claudeEffort: return ModeHUDActionFamilyPalette.reasoningEffort
        case .codexResponseSpeed: return CodexMode.accent
        case .codexChatHistory: return ModeHUDActionFamilyPalette.historyNavigation
        case .codexPin, .claudePin: return RGBColor(red: 255, green: 188, blue: 58)
        case .claudeTabs: return ModeHUDActionFamilyPalette.historyNavigation
        }
    }

    /// Repair markers follow the latest explicit physical report. A newly
    /// added or otherwise untested control remains normal; only an explicit
    /// unresolved failure report earns a repair marker.
    public var hudControlStatus: ModeHUDControlStatus {
        .normal
    }

    /// Utility deliberately spends one cell per two-way family. The opposite
    /// member of each former pair is now available for future actions.
    public var utilityCell: PhysicalCell? {
        switch self {
        case .brightness: return .brightnessWheelControl
        case .zoom: return .zoomWheelControl
        case .spaces: return .spacesWheelControl
        case .systemOverview: return .systemOverviewWheelControl
        case .applicationWindows: return nil
        case .cycleWindows: return nil
        case .spotifyUtilityVolume: return .applicationWindowsButton
        case .magnetWindow: return .magnetWheelControl
        case .chromeVSCodeLayout, .windowWidth, .windowHeight, .screenshotPaste, .clipboard, .horizontalScroll, .youtubeScrub, .youtubeVolume, .mediaTracks, .chromeTabs, .spotifyVolume,
             .vsCodeCursorHistory, .vsCodeStageRange, .codexReasoningEffort, .codexResponseSpeed, .codexChatHistory, .codexPin,
             .claudePin, .claudeTabs, .claudeEffort: return nil
        }
    }

    public static func utilityControl(for cell: PhysicalCell, source: MouseSource = .corsair) -> WheelChordControl? {
        if cell == .applicationWindowsButton && !source.isPhysicalAdapter { return nil }
        return allCases.first { $0.utilityCell == cell }
    }

    /// Ordinary-layer chords bypass runtime-mode state entirely. Exact-device
    /// Karabiner press/release commands arm these controls directly.
    public var topLevelCell: PhysicalCell? {
        switch self {
        case .screenshotPaste: return .screenshotToggle
        case .clipboard: return .clipboardWheelControl
        case .horizontalScroll: return .horizontalScrollWheelControl
        case .youtubeScrub: return .youtubeScrubWheelControl
        case .chromeVSCodeLayout, .windowWidth, .windowHeight, .brightness, .zoom, .spaces, .systemOverview, .applicationWindows, .cycleWindows, .youtubeVolume, .spotifyUtilityVolume,
             .magnetWindow, .mediaTracks, .chromeTabs, .spotifyVolume,
             .vsCodeCursorHistory, .vsCodeStageRange, .codexReasoningEffort, .codexResponseSpeed, .codexChatHistory, .codexPin,
             .claudePin, .claudeTabs, .claudeEffort: return nil
        }
    }

    public static func topLevelControl(for cell: PhysicalCell) -> WheelChordControl? {
        allCases.first { $0.topLevelCell == cell }
    }

    public var windowResizeAxis: WindowResizeAxis? {
        switch self {
        case .windowWidth: return .width
        case .windowHeight: return .height
        default: return nil
        }
    }

    public static func extraUtilitiesControl(for cell: PhysicalCell) -> WheelChordControl? {
        switch cell {
        case .applicationWindowsWheelControl: return .applicationWindows
        case .windowWidthWheelControl: return .windowWidth
        case .windowHeightWheelControl: return .windowHeight
        case .chromeVSCodeLayoutWheelControl: return .chromeVSCodeLayout
        default: return nil
        }
    }

    /// The shared dispatcher must validate the page that owns this control.
    /// The one-way App Exposé control belongs to Extra Utilities. — GPT-6.3 Astra
    public func isActiveUtilityRoute(
        page: ModePickerPage,
        activeControl: WheelChordControl?
    ) -> Bool {
        guard activeControl == self else { return false }
        if self == .applicationWindows {
            return page == .extraUtilities
        }
        return utilityCell != nil && page == .modes
    }

    public static func keysControl(for cell: PhysicalCell) -> WheelChordControl? {
        cell == .mediaTracksWheelControl ? .mediaTracks : nil
    }

    /// Stateful app controls resolve through the same canonical cell in both
    /// automatic and manually chosen app-specific journeys.
    public static func appSpecificControl(
        for target: AppSpecificTarget,
        cell: PhysicalCell
    ) -> WheelChordControl? {
        switch target {
        case .codex where cell == CodexMode.responseSpeedWheelCell:
            return .codexResponseSpeed
        case .claude where cell == ClaudeMode.pinToggleCell:
            return .claudePin
        case .codex where cell == CodexMode.reasoningEffortWheelCell:
            return .codexReasoningEffort
        case .codex where cell == CodexMode.chatHistoryWheelCell:
            return .codexChatHistory
        case .claude where cell == ClaudeModeAction.chooseEffort.cell:
            return .claudeEffort
        case .claude where cell == ClaudeMode.tabsWheelCell:
            return .claudeTabs
        case .chrome where ChromeModeAction.action(for: cell) == .cycleTabsWithWheel:
            return .chromeTabs
        case .spotify where cell == StandardAppMode.spotifyVolumeWheelCell:
            return .spotifyVolume
        case .vsCode where cell == VSCodeMode.cursorHistoryWheelCell:
            return .vsCodeCursorHistory
        default:
            return nil
        }
    }

    /// The canonical physical cell displayed in live wheel diagnostics. App-
    /// specific chords do not belong to the Utility or Default page, so they
    /// need their owning page's shared cell instead of falling through to B0.
    public var diagnosticCell: PhysicalCell {
        switch self {
        case .screenshotPaste, .horizontalScroll, .youtubeScrub, .clipboard:
            guard let topLevelCell else {
                preconditionFailure("top-level wheel control is missing its canonical cell")
            }
            return topLevelCell
        case .windowWidth: return .windowWidthWheelControl
        case .windowHeight: return .windowHeightWheelControl
        case .chromeVSCodeLayout: return .chromeVSCodeLayoutWheelControl
        case .youtubeVolume:
            return .youtubeScrubWheelControl // Holding Forward changes the existing YouTube Scrub wheel into Volume, so diagnostics still belong to the scrub control's physical cell; leaving this in the generic fallback crashed on the first volume ratchet because neither generic cell exists. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
        case .applicationWindows: return .applicationWindowsWheelControl
        case .cycleWindows: return .applicationWindowsButton
        case .brightness, .zoom, .systemOverview, .spotifyUtilityVolume, .magnetWindow, .spaces:
            guard let utilityCell else {
                preconditionFailure("Utility wheel control is missing its canonical cell")
            }
            return utilityCell
        case .chromeTabs:
            return ChromeModeAction.cycleTabsWithWheel.cell
        case .spotifyVolume:
            return StandardAppMode.spotifyVolumeWheelCell
        case .vsCodeCursorHistory:
            return VSCodeMode.cursorHistoryWheelCell
        case .vsCodeStageRange:
            return VSCodeModeAction.nextChange.cell
        case .codexPin:
            return CodexMode.screenshotPinWheelCell
        case .claudePin:
            return ClaudeMode.pinToggleCell
        case .codexReasoningEffort:
            return CodexMode.reasoningEffortWheelCell
        case .codexResponseSpeed:
            return CodexMode.responseSpeedWheelCell
        case .codexChatHistory:
            return CodexMode.chatHistoryWheelCell
        case .claudeEffort:
            return ClaudeModeAction.chooseEffort.cell
        case .claudeTabs:
            return ClaudeMode.tabsWheelCell
        case .mediaTracks:
            return .mediaTracksWheelControl
        }
    }

    /// Resolves the ordinary-layer system action without consulting Utility
    /// page state. Horizontal scrolling has its own wheel-event output path.
    public func topLevelSystemAction(
        for direction: WheelChordDirection
    ) -> ModeUtilityAction? {
        guard topLevelCell != nil, self == .clipboard else { return nil }
        return utilityAction(for: direction)
    }

    public func utilityAction(for direction: WheelChordDirection) -> ModeUtilityAction? {
        switch (self, direction) {
        case (.brightness, .up): return .decreaseDisplayBrightness
        case (.brightness, .down): return .increaseDisplayBrightness
        // Ethan pulls the wheel towards himself to bring the content closer.
        // With natural scrolling, that pull gives a positive Quartz delta (.up).
        case (.zoom, .up): return .zoomIn
        case (.zoom, .down): return .zoomOut
        case (.clipboard, .up): return .paste
        case (.clipboard, .down): return .copy
        case (.systemOverview, .up): return .missionControl
        case (.systemOverview, .down): return .showDesktop
        case (.applicationWindows, .up): return nil
        case (.applicationWindows, .down), (.cycleWindows, _): return .showApplicationWindows
        case (.magnetWindow, .up): return .moveWindowLeftWithMagnet
        case (.magnetWindow, .down): return .moveWindowRightWithMagnet
        case (.spaces, .up): return .moveToSpaceRight
        case (.spaces, .down): return .moveToSpaceLeft
        case (.chromeVSCodeLayout, _), (.windowWidth, _), (.windowHeight, _), (.screenshotPaste, _), (.horizontalScroll, _), (.youtubeScrub, _), (.youtubeVolume, _), (.mediaTracks, _), (.chromeTabs, _), (.spotifyVolume, _), (.spotifyUtilityVolume, _),
             (.vsCodeCursorHistory, _), (.vsCodeStageRange, _), (.codexReasoningEffort, _), (.codexResponseSpeed, _),
             (.codexChatHistory, _), (.codexPin, _), (.claudePin, _), (.claudeTabs, _), (.claudeEffort, _): return nil
        }
    }

    public func chromeTabHistoryAction(
        for direction: WheelChordDirection
    ) -> ChromeTabHistoryAction? {
        guard self == .chromeTabs else { return nil }
        return direction == .up ? .back : .forward // Chrome intentionally uses wheel up for older activation history and wheel down for newer history; do not infer its polarity from another wheel control. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
    }

    public func youtubeSeekAction(
        for direction: WheelChordDirection
    ) -> YouTubeSeekAction? {
        guard self == .youtubeScrub else { return nil }
        // `WheelChordDirection` names Quartz's normalized delta sign, not the
        // physical ratchet direction Ethan feels. On both accepted mice, a
        // physical upward ratchet reaches this resolver as `.down`. Keep this
        // inversion local to YouTube Scrub so physical up advances and
        // physical down returns without changing another wheel family.
        return direction == .down ? .forwardFiveSeconds : .backwardFiveSeconds
    }

    public func youtubeVolumeAction(
        for direction: WheelChordDirection
    ) -> YouTubeVolumeAction? {
        guard self == .youtubeVolume else { return nil }
        return direction == .down ? .increaseFivePercent : .decreaseFivePercent // Both accepted mice report a physical upward ratchet as `.down`, so keep standard wheel up = louder local to YouTube volume. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
    }

    public func spotifyVolumeAction(
        for direction: WheelChordDirection
    ) -> StandardAppModeAction? {
        guard self == .spotifyVolume || self == .spotifyUtilityVolume else { return nil }
        // Ethan's “up is down” affected both Spotify cards. Convert the
        // ratchet once so the shortcut, feedback and map agree. — GPT-6.3 Astra
        return StandardAppMode.spotifyVolumeAction(for: direction == physicalUpDirection ? .up : .down)
    }

    public func mediaTrackAction(for direction: WheelChordDirection) -> MediaTrackAction? {
        guard self == .mediaTracks else { return nil }
        return direction == .down ? .next : .previous // `WheelChordDirection` is the normalized Quartz sign: both accepted mice deliver a physical upward ratchet as `.down`, so keep the requested physical up = Next mapping local to media tracks. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
    }

    public func vsCodeCursorHistoryCommand(
        for direction: WheelChordDirection
    ) -> VSCodeModeCommand? {
        guard self == .vsCodeCursorHistory else { return nil }
        // Match the accepted shared held-wheel convention: physical wheel up
        // advances, while physical wheel down returns.
        return direction == .up ? .navigateForward : .navigateBack
    }

    public func vsCodeStageSelectionDirection(
        for direction: WheelChordDirection
    ) -> VSCodeStageSelectionDirection? {
        guard self == .vsCodeStageRange else { return nil }
        // Both accepted mice report a physical upward ratchet as `.down`.
        return direction == .down ? .up : .down
    }

    public func vsCodeStagePreviewDirection(
        for direction: WheelChordDirection
    ) -> VSCodeStagePreviewDirection? {
        guard self == .vsCodeStageRange else { return nil }
        // Both accepted mice report physical wheel down as `.up`. Match the
        // document direction: down advances to the next change, up returns to
        // the previous change.
        return direction == .up ? .next : .previous
    }

    public func codexResponseSpeedAction(for direction: WheelChordDirection) -> CodexResponseSpeedAction? {
        guard self == .codexResponseSpeed else { return nil }
        // Both accepted mice deliver physical wheel up as Quartz `.down`.
        // The embedded native engine sends one forward cycle in either direction.
        return direction == .down ? .increase : .decrease
    }

    public func codexReasoningEffortAction(
        for direction: WheelChordDirection
    ) -> CodexReasoningEffortAction? {
        guard self == .codexReasoningEffort else { return nil }
        // `WheelChordDirection` names Quartz's normalized delta sign, not the
        // physical ratchet direction Ethan feels. On both accepted mice, a
        // physical upward ratchet reaches this resolver as `.down`. Keep this
        // inversion local to Reasoning Effort; other wheel families have their
        // own physically accepted polarity contracts.
        return direction == .down ? .increase : .decrease
    }

    public func codexChatHistoryAction(
        for direction: WheelChordDirection
    ) -> CodexChatHistoryAction? {
        guard self == .codexChatHistory else { return nil }
        // Match the shared held-wheel navigation convention: wheel up moves
        // right/forward and wheel down moves left/back.
        return direction == .up ? .forward : .back
    }

    public func claudeTabDirection(for direction: WheelChordDirection) -> WheelChordDirection? {
        self == .claudeTabs ? direction : nil
    }

    /// Concise action copy for the shared HUD footer after the corresponding
    /// output route has actually accepted the request. Keep this semantic and
    /// source-independent so Corsair and Razer present the same result.
    public func feedbackActionTitle(for direction: WheelChordDirection) -> String? {
        if let action = utilityAction(for: direction) {
            return action.actionTitle
        }
        switch self {
        case .chromeVSCodeLayout:
            return nil // The native controller reports only verified window frames.
        case .windowWidth:
            return direction == .down ? "Width increased" : "Width decreased"
        case .windowHeight:
            return direction == .down ? "Height increased" : "Height decreased"
        case .screenshotPaste:
            return direction == .up ? "Paste screenshot" : nil
        case .horizontalScroll:
            return direction == .up ? "Scroll Right" : "Scroll Left"
        case .youtubeScrub:
            return youtubeSeekAction(for: direction) == .forwardFiveSeconds
                ? "YouTube +5 sec"
                : "YouTube −5 sec"
        case .youtubeVolume:
            return youtubeVolumeAction(for: direction) == .increaseFivePercent
                ? "YouTube Volume +5%"
                : "YouTube Volume −5%"
        case .chromeTabs:
            return chromeTabHistoryAction(for: direction) == .forward
                ? "Tab History Forward"
                : "Tab History Back"
        case .spotifyVolume, .spotifyUtilityVolume:
            return spotifyVolumeAction(for: direction)?.title
        case .mediaTracks:
            return mediaTrackAction(for: direction)?.actionTitle
        case .vsCodeCursorHistory:
            return vsCodeCursorHistoryCommand(for: direction) == .navigateForward
                ? "Cursor History Forward"
                : "Cursor History Back"
        case .vsCodeStageRange:
            return vsCodeStageSelectionDirection(for: direction) == .up
                ? "Stage Selection Up"
                : "Stage Selection Down"
        case .codexReasoningEffort:
            return codexReasoningEffortAction(for: direction) == .increase
                ? "Reasoning Effort Up"
                : "Reasoning Effort Down"
        case .codexResponseSpeed:
            return actionTitle // One native cycle for either physical direction; do not promise an increase/decrease.
        case .codexPin:
            return accepts(direction) ? "Pin/Unpin" : nil
        case .claudePin:
            return accepts(direction) ? "Pin/Unpin" : nil
        case .codexChatHistory:
            return codexChatHistoryAction(for: direction) == .forward
                ? "Chat Forward"
                : "Chat Back"
        case .claudeEffort:
            return direction == physicalUpDirection ? "Next option" : "Previous option"
        case .claudeTabs:
            return direction == .up ? "Chat Forward" : "Chat Back"
        case .applicationWindows:
            // The inactive direction is consumed without feedback. — GPT-6.3 Astra
            return nil
        case .brightness, .zoom, .clipboard, .systemOverview, .cycleWindows, .magnetWindow, .spaces:
            return nil
        }
    }

    public func hudFeedback(
        for direction: WheelChordDirection,
        detentCount: Int,
        outcome: WheelChordActionOutcome = .sent
    ) -> ModeHUDFeedback? {
        guard let actionTitle = feedbackActionTitle(for: direction) else { return nil }
        let count = max(1, detentCount)
        return ModeHUDFeedback(
            message: "\(actionTitle) \(outcome.copy) · \(count) "
                + (count == 1 ? "ratchet" : "ratchets"),
            tone: outcome.tone
        )
    }

    /// Some held-wheel controls deliberately reserve only one direction. The
    /// opposite detent remains consumed so the underlying page never scrolls,
    /// but it must not surface a false action-failed banner.
    public func accepts(_ direction: WheelChordDirection) -> Bool {
        if self == .screenshotPaste { return direction == .up } // Physical wheel down on both accepted mice.
        return self != .applicationWindows || direction == .down
    }

    /// The Quartz delta sign a physical upward ratchet produces for this
    /// family. These families normalize the physical ratchet to the opposite
    /// Quartz enum sign; keep that exception local as the runtime does. The
    /// website export and the HUD motion arrow both read this one table.
    public var physicalUpDirection: WheelChordDirection {
        // Ethan scrolls up for App Exposé. Keep the working negative delta and
        // describe that motion in the HUD and simulator. Found and fixed by GPT-6.3 Astra.
        switch self {
        case .windowWidth, .windowHeight, .chromeVSCodeLayout, .youtubeScrub, .codexResponseSpeed,
             .codexReasoningEffort, .claudeEffort, .vsCodeCursorHistory, .vsCodeStageRange, .codexPin, .claudePin,
             .screenshotPaste, .applicationWindows, .spotifyVolume, .spotifyUtilityVolume:
            return .down
        case .horizontalScroll, .youtubeVolume, .brightness, .zoom, .clipboard, .systemOverview,
             .cycleWindows, .magnetWindow, .spaces, .mediaTracks, .chromeTabs,
             .codexChatHistory, .claudeTabs:
            return .up
        }
    }

    /// Which physical directions act, derived from `accepts` so the arrow can
    /// never claim a direction the dispatcher consumes without an action.
    public var hudMotion: ModeHUDGesture.Motion {
        let up = accepts(physicalUpDirection)
        let down = accepts(physicalUpDirection == .up ? .down : .up)
        switch (up, down) {
        case (true, false): return .up
        case (false, true): return .down
        default: return .upDown
        }
    }

    public var utilityClickAction: ModeUtilityAction? {
        self == .cycleWindows ? .cycleCurrentAppWindows : nil
    }

    /// What a wheel-free click does. Claude opens its picker on press.
    /// Mirrors the app shell's wheel-chord release handling: Copy / Paste
    /// inserts a space, Tracks plays the next track, Screenshot captures and
    /// YouTube rewinds five seconds and Codex Speed cycles once. Other families only act while held.
    public var hudClickTitle: String? {
        switch self {
        case .claudeEffort: return actionTitle
        case .clipboard: return "Space"
        case .mediaTracks: return MediaTrackAction.next.actionTitle
        case .screenshotPaste: return "Screenshot"
        case .youtubeScrub: return "YouTube −5 sec"
        case .codexResponseSpeed: return "Cycle speed"
        case .cycleWindows: return utilityClickAction?.actionTitle
        case .horizontalScroll, .youtubeVolume, .brightness, .zoom, .systemOverview,
             .applicationWindows, .magnetWindow, .windowWidth, .windowHeight, .chromeVSCodeLayout,
             .spaces, .chromeTabs, .spotifyVolume, .spotifyUtilityVolume, .vsCodeCursorHistory, .vsCodeStageRange,
             .codexReasoningEffort, .codexChatHistory, .codexPin, .claudePin,
             .claudeTabs:
            return nil
        }
    }

    /// The held part of a card's title. Usually the family name; a few cards
    /// name it in their own page's vocabulary.
    public var hudHoldTitle: String {
        switch self {
        case .claudeEffort: return "Browse"
        case .screenshotPaste: return "Paste"
        // Holding also requests temporary 2× speed before any wheel input.
        case .youtubeScrub: return "Hold 2× / Scrub"
        case .chromeTabs: return ChromeModeAction.cycleTabsWithWheel.title
        default: return actionTitle
        }
    }

    /// The one gesture definition every HUD card for this family uses.
    public var hudGesture: ModeHUDGesture {
        ModeHUDGesture(
            click: hudClickTitle,
            hold: hudHoldTitle,
            motion: hudMotion,
            isAvailableOnWand: supportsWandAdjustment,
            wandMotion: wandHUDMotion
        )
    }

    /// The wand's arrow, from the one axis definition its movement and its
    /// adjustment arrows use: horizontal controls read ↔; vertical ones keep
    /// the wheel's arrow (including single-direction ↑ or ↓).
    public var wandHUDMotion: ModeHUDGesture.Motion {
        wandAxis == .horizontal ? .leftRight : hudMotion
    }

    /// One physical ratchet is not guaranteed to arrive as one Quartz event.
    /// Choose action cadence from semantics rather than treating each event as
    /// a new user request.
    public var dispatchPolicy: WheelChordDispatchPolicy {
        switch self {
        case .brightness, .zoom:
            return .everyAcceptedEvent
        case .systemOverview, .applicationWindows, .cycleWindows, .spaces, .codexPin, .claudePin, .screenshotPaste:
            return .oncePerHold
        case .clipboard:
            return .debounced(minimumInterval: 0.12)
        case .youtubeVolume:
            // Ethan asked for more sensitive video-volume scrolling. Accept
            // faster ratchets without multiplying the fixed ±5% player step;
            // the leading edge and reversal remain immediate. — GPT-6.1 Sol
            return .debounced(minimumInterval: 0.04)
        case .chromeVSCodeLayout, .windowWidth, .windowHeight, .horizontalScroll, .youtubeScrub, .mediaTracks, .chromeTabs, .spotifyVolume, .spotifyUtilityVolume, .codexChatHistory, .codexResponseSpeed, .claudeTabs, .claudeEffort:
            // Chats Selection deliberately uses this fixed leading-edge window:
            // collapse one detent's duplicate raw events, but do not let those
            // duplicates extend a quiet gap and swallow later ratchets.
            return .debounced(minimumInterval: 0.08)
        case .vsCodeCursorHistory, .vsCodeStageRange, .codexReasoningEffort:
            // Measure duplicate same-direction bursts from the latest raw
            // event rather than the last dispatched action. This reconstructs
            // one semantic step per physical ratchet while preserving an
            // intentional immediate direction reversal.
            return .coalescedRatchet(quietGap: 0.15)
        case .magnetWindow:
            return .debounced(minimumInterval: 0.15)
        }
    }
}

public enum MediaTrackAction: Equatable, Sendable {
    case next
    case previous

    public var actionTitle: String {
        switch self {
        case .next: return "Next Track"
        case .previous: return "Previous Track"
        }
    }
}

public enum YouTubeSeekAction: Equatable, Sendable {
    case backwardFiveSeconds
    case forwardFiveSeconds

    public var seconds: Int {
        switch self {
        case .backwardFiveSeconds: return -5
        case .forwardFiveSeconds: return 5
        }
    }
}

public enum YouTubeVolumeAction: Equatable, Sendable {
    case decreaseFivePercent
    case increaseFivePercent

    public var percentagePoints: Int {
        switch self {
        case .decreaseFivePercent: return -5
        case .increaseFivePercent: return 5
        }
    }
}

public enum CodexReasoningEffortAction: Equatable, Sendable {
    case increase
    case decrease

}

public enum CodexResponseSpeedAction: Equatable, Sendable {
    case increase
    case decrease
    case cancel

}

public enum CodexChatHistoryAction: Equatable, Sendable {
    case back
    case forward
}

public enum WheelChordActionOutcome: Equatable, Sendable {
    case sent
    case couldNotBeSent
    case couldNotBeQueued

    fileprivate var copy: String {
        switch self {
        case .sent: return "sent"
        case .couldNotBeSent: return "could not be sent"
        case .couldNotBeQueued: return "could not be queued"
        }
    }

    fileprivate var tone: ModeHUDFeedback.Tone {
        self == .sent ? .informational : .notConfirmed
    }
}

public enum WheelChordDispatchPolicy: Equatable, Sendable {
    /// Continuous values retain every accepted event so the held control still
    /// feels analogue. Discrete native scrolling reconstructs ratchets instead.
    case everyAcceptedEvent
    /// A press-plus-wheel gesture represents exactly one action. Later wheel
    /// events remain consumed until the physical control is released.
    case oncePerHold
    /// Discrete selectors may repeat during one hold, but only after the short
    /// duplicate burst associated with the prior physical ratchet has ended.
    case debounced(minimumInterval: TimeInterval)
    /// Reconstruct one ratchet from a same-direction burst by sliding the
    /// quiet window from every raw event. An immediate reversal remains a
    /// deliberate selection of the paired action.
    case coalescedRatchet(quietGap: TimeInterval)
}

public enum ChromeTabHistoryAction: Equatable, Sendable {
    case back
    case forward
}

public enum WheelChordDirection: Equatable, Sendable {
    case up
    case down

    /// Quartz line-wheel convention: positive primary-axis movement is up.
    public init?(verticalDelta: Int64) {
        guard verticalDelta != 0 else { return nil }
        self = verticalDelta > 0 ? .up : .down
    }

    /// Conventional mouse drivers normally populate the line delta, while a
    /// virtual pointing device may populate only the point or 16.16 fixed-
    /// point field. Direction needs only a sign, so prefer the most semantic
    /// line value and then fall back without scaling or accumulating pixels.
    public static func effectiveVerticalDelta(
        lineDelta: Int64,
        pointDelta: Int64,
        fixedPointDelta: Int64
    ) -> Int64 {
        if lineDelta != 0 { return lineDelta }
        if pointDelta != 0 { return pointDelta }
        return fixedPointDelta == 0 ? 0 : (fixedPointDelta > 0 ? 1 : -1)
    }

    /// The output polarity is intentionally inverted from the initial Quartz
    /// convention after Ethan's physical acceptance: wheel up moves right and
    /// wheel down moves left.
    public var horizontalWheelDelta: Int32 {
        switch self {
        case .up: return -1
        case .down: return 1
        }
    }
}

public enum VSCodeStageSelectionDirection: String, Equatable, Sendable {
    case up
    case down
}

public enum VSCodeStagePreviewDirection: String, Codable, Equatable, Sendable {
    case next
    case previous
}

/// Bounded per-source throttle for the temporary wheel trace shown in the HUD.
///
/// The action path never consults this object. Only diagnostic rendering is
/// rate-limited, so a noisy virtual pointer cannot flood SwiftUI or obscure the
/// useful routing verdict.
public final class WheelChordDiagnosticThrottle {
    private let clock: MonotonicClock
    private let minimumInterval: TimeInterval
    private var lastEmissionBySource: [MouseSource: TimeInterval] = [:]

    public init(
        clock: MonotonicClock = SystemMonotonicClock(),
        minimumInterval: TimeInterval = 0.125
    ) {
        self.clock = clock
        self.minimumInterval = max(0, minimumInterval)
    }

    public func shouldEmit(for source: MouseSource) -> Bool {
        let now = clock.now
        if let last = lastEmissionBySource[source], now - last < minimumInterval {
            return false
        }
        lastEmissionBySource[source] = now
        return true
    }

    public func reset(source: MouseSource) {
        lastEmissionBySource[source] = nil
    }

    public func resetAll() {
        lastEmissionBySource.removeAll()
    }
}

/// Pure state model kept outside the event tap so lifecycle, ambiguity, and
/// bounded routing can be tested without Accessibility or connected mice.
public final class WheelChordStateMachine {
    public struct Step: Equatable, Sendable {
        public let source: MouseSource
        public let control: WheelChordControl
        public let direction: WheelChordDirection
        /// One-based count of accepted wheel detents since this source chord
        /// was armed. It resets on every press/release lifecycle.
        public let detentCount: Int

        public init(
            source: MouseSource,
            control: WheelChordControl,
            direction: WheelChordDirection,
            detentCount: Int = 1
        ) {
            self.source = source
            self.control = control
            self.direction = direction
            self.detentCount = detentCount
        }
    }

    /// The completed physical hold. A plain click is a release whose lifetime
    /// contained no vertical wheel input; teardown clears state without
    /// producing this value, so lock, sleep, and reload cannot trigger it.
    public struct Release: Equatable, Sendable {
        public let source: MouseSource
        public let control: WheelChordControl
        public let didObserveWheelInput: Bool

        public init(
            source: MouseSource,
            control: WheelChordControl,
            didObserveWheelInput: Bool
        ) {
            self.source = source
            self.control = control
            self.didObserveWheelInput = didObserveWheelInput
        }
    }

    public struct YouTubeVolumeModifierRelease: Equatable, Sendable {
        public let source: MouseSource
        public let didUseVolumeWheel: Bool

        public init(source: MouseSource, didUseVolumeWheel: Bool) {
            self.source = source
            self.didUseVolumeWheel = didUseVolumeWheel
        }
    }

    public enum Routing: Equatable, Sendable {
        case passThrough
        case consume(Step)
        /// The held control deliberately does not own this wheel direction.
        /// Consume it without dispatching or presenting an error.
        case consumeInactiveDirection(Step)
        /// A one-shot held control already acted during this physical hold.
        /// Consume the later event without dispatching another shortcut.
        case consumeAfterFirstHoldAction(Step)
        /// A discrete control received another Quartz event too soon to be a
        /// distinct intentional ratchet. Consume it without dispatching.
        case consumeDebounced(Step)
        case consumeAmbiguous
    }

    private let clock: MonotonicClock
    private var activeBySource: [MouseSource: WheelChordControl] = [:]
    private var acceptedDetentCountBySource: [MouseSource: Int] = [:]
    private var didActBySource: [MouseSource: Bool] = [:]
    private var didObserveWheelInputBySource: [MouseSource: Bool] = [:]
    private var lastActionBySource: [MouseSource: (WheelChordDirection, TimeInterval)] = [:]
    private var youtubeVolumeModifierSources: Set<MouseSource> = []
    private var youtubeFollowupVolumeArmedSources: Set<MouseSource> = []
    private var didUseYouTubeVolumeBySource: [MouseSource: Bool] = [:]

    public init(clock: MonotonicClock = SystemMonotonicClock()) {
        self.clock = clock
    }

    public func setActive(
        _ control: WheelChordControl?,
        for source: MouseSource
    ) {
        let previous = activeBySource[source]
        guard let control else {
            _ = release(for: source)
            return
        }
        // P2 fixed (Codex): switching controls retires the second-click hold;
        // the independently held physical Forward modifier keeps its owner.
        if control != .youtubeScrub { youtubeFollowupVolumeArmedSources.remove(source) }
        activeBySource[source] = control
        if previous != control || acceptedDetentCountBySource[source] == nil {
            acceptedDetentCountBySource[source] = 0
            didActBySource[source] = false
            didObserveWheelInputBySource[source] = false
            lastActionBySource[source] = nil
        }
    }

    /// Wand only: a held one-action control (Mission Control, Spaces, Pin)
    /// may act again after a fresh deliberate swipe, without releasing it.
    /// Its wheel-input record stays, so the eventual release never clicks.
    /// The physical mice never call this and keep one action per hold.
    public func rearmHoldAction(for source: MouseSource) {
        guard activeBySource[source] != nil else { return }
        didActBySource[source] = false
    }

    public func setYouTubeVolumeModifierActive(
        _ active: Bool,
        for source: MouseSource
    ) -> YouTubeVolumeModifierRelease? {
        if active {
            if youtubeVolumeModifierSources.insert(source).inserted {
                didUseYouTubeVolumeBySource[source] = false
            }
            return nil
        }
        guard youtubeVolumeModifierSources.remove(source) != nil else { return nil }
        let release = YouTubeVolumeModifierRelease(
            source: source,
            didUseVolumeWheel: didUseYouTubeVolumeBySource[source] == true
        )
        didUseYouTubeVolumeBySource[source] = nil
        return release
    }

    /// A quick follow-up only arms volume. Ethan's repeated 2× holds stay ordinary
    /// until actual scrolling; Forward remains an independent explicit modifier. — GPT-6.1 Sol
    public func setYouTubeFollowupVolumeArmed(_ armed: Bool, for source: MouseSource) {
        if armed, source.isPhysicalAdapter, activeBySource[source] == .youtubeScrub {
            youtubeFollowupVolumeArmedSources.insert(source)
        } else {
            youtubeFollowupVolumeArmedSources.remove(source)
        }
    }

    public func isYouTubeForwardVolumeModifierActive(for source: MouseSource) -> Bool {
        youtubeVolumeModifierSources.contains(source)
    }

    /// Releases one source and returns its completed hold only when the
    /// optional expected control still owns that source. This prevents a stale
    /// release from ending a newer top-level chord.
    @discardableResult
    public func release(
        _ expectedControl: WheelChordControl? = nil,
        for source: MouseSource
    ) -> Release? {
        guard let control = activeBySource[source],
              expectedControl == nil || expectedControl == control
        else { return nil }
        let release = Release(
            source: source,
            control: control,
            didObserveWheelInput: didObserveWheelInputBySource[source] == true
        )
        clearActiveControl(source: source)
        return release
    }

    public func clear(source: MouseSource) {
        clearActiveControl(source: source)
        youtubeVolumeModifierSources.remove(source)
        didUseYouTubeVolumeBySource[source] = nil
    }

    private func clearActiveControl(source: MouseSource) {
        youtubeFollowupVolumeArmedSources.remove(source)
        activeBySource[source] = nil
        acceptedDetentCountBySource[source] = nil
        didActBySource[source] = nil
        didObserveWheelInputBySource[source] = nil
        lastActionBySource[source] = nil
    }

    public func clearAll() {
        activeBySource.removeAll()
        acceptedDetentCountBySource.removeAll()
        didActBySource.removeAll()
        didObserveWheelInputBySource.removeAll()
        lastActionBySource.removeAll()
        youtubeVolumeModifierSources.removeAll()
        youtubeFollowupVolumeArmedSources.removeAll()
        didUseYouTubeVolumeBySource.removeAll()
    }

    public func activeControl(for source: MouseSource) -> WheelChordControl? {
        activeBySource[source]
    }

    /// Reuse the same observed-input truth that suppresses ordinary release
    /// clicks, including failed, debounced, ambiguous and gesture scrolling.
    public func didObserveWheelInput(_ expectedControl: WheelChordControl, for source: MouseSource) -> Bool {
        activeBySource[source] == expectedControl && didObserveWheelInputBySource[source] == true
    }

    public func isYouTubeVolumeModifierActive(for source: MouseSource) -> Bool {
        // Use the existing wheel-input truth, not a second hold timer or a down
        // notification, to enter Volume. Found and fixed by GPT-6.1 Sol.
        youtubeVolumeModifierSources.contains(source)
            || (youtubeFollowupVolumeArmedSources.contains(source)
                && didObserveWheelInput(.youtubeScrub, for: source))
    }

    public var soleActiveChord: (source: MouseSource, control: WheelChordControl)? {
        guard activeBySource.count == 1,
              let (source, control) = activeBySource.first
        else { return nil }
        return (
            source,
            control == .youtubeScrub && isYouTubeVolumeModifierActive(for: source)
                ? .youtubeVolume
                : control
        )
    }

    public func route(
        verticalDelta: Int64,
        isContinuous: Bool,
        scrollPhase: Int64 = 0,
        momentumPhase: Int64 = 0,
        stagePreviewSource: MouseSource? = nil
    ) -> Routing {
        guard let direction = WheelChordDirection(verticalDelta: verticalDelta) else {
            return .passThrough
        }

        // Karabiner's VirtualHIDPointing can mark a conventional ratcheted
        // mouse wheel as continuous even though it carries no gesture or
        // momentum phase. Treat phase-bearing input as a trackpad gesture,
        // but accept phase-free detents so exact-device held chords work
        // through both physical mouse adapters.
        let isGestureScroll = isContinuous && (scrollPhase != 0 || momentumPhase != 0)
        // A held YouTube control must not become a rewind click after any
        // actual scroll input. Mark every armed source before pass-through or
        // ambiguity so a trackpad gesture or two-mouse conflict also fails
        // closed instead of adding an unexpected −5 seconds on release.
        for source in Array(activeBySource.keys) {
            didObserveWheelInputBySource[source] = true
        }
        guard !isGestureScroll else {
            return .passThrough
        }
        guard activeBySource.count == 1, let (source, armedControl) = activeBySource.first else {
            return activeBySource.isEmpty ? .passThrough : .consumeAmbiguous
        }
        let control: WheelChordControl
        if armedControl == .youtubeScrub && isYouTubeVolumeModifierActive(for: source) {
            control = .youtubeVolume
            didUseYouTubeVolumeBySource[source] = true
        } else {
            control = armedControl
        }
        let detentCount = acceptedDetentCountBySource[source, default: 0] + 1
        acceptedDetentCountBySource[source] = detentCount
        let step = Step(
            source: source,
            control: control,
            direction: direction,
            detentCount: detentCount
        )
        guard control.accepts(direction) else {
            return .consumeInactiveDirection(step)
        }
        // Ethan wants every ratchet while the same-source adjacent preview
        // button is held, even inside the ordinary range-selection quiet gap.
        // Keep the override local: all other wheel controls retain their policy.
        let isStagePreview = control == .vsCodeStageRange && stagePreviewSource == source
        if isStagePreview {
            // Returning to range selection starts a fresh quiet gap instead of
            // inheriting the last range ratchet from before preview navigation.
            lastActionBySource[source] = nil
        }
        switch isStagePreview ? .everyAcceptedEvent : control.dispatchPolicy {
        case .everyAcceptedEvent:
            break
        case .oncePerHold:
            guard didActBySource[source] != true else {
                return .consumeAfterFirstHoldAction(step)
            }
            didActBySource[source] = true
        case .debounced(let minimumInterval):
            let now = clock.now
            if let (lastDirection, lastActionTime) = lastActionBySource[source],
               lastDirection == direction,
               now - lastActionTime < max(0, minimumInterval) {
                return .consumeDebounced(step)
            }
            // A reversal selects the opposite half of the paired control and
            // is therefore intentional even inside the same quiet window.
            lastActionBySource[source] = (direction, now)
        case .coalescedRatchet(let quietGap):
            let now = clock.now
            if let (lastDirection, lastInputTime) = lastActionBySource[source],
               lastDirection == direction,
               now - lastInputTime < max(0, quietGap) {
                // Extend the quiet window from the latest raw event. A long
                // physical ratchet burst therefore cannot escape merely
                // because its first event is now old.
                lastActionBySource[source] = (direction, now)
                return .consumeDebounced(step)
            }
            // A reversal intentionally selects the opposite half of the pair
            // and therefore dispatches immediately.
            lastActionBySource[source] = (direction, now)
        }
        return .consume(step)
    }
}

/// Top-level exact-device ingress for ordinary Copy/Paste, Horizontal Scroll,
/// and YouTube Scrub chords. Spaces, Brightness, and Zoom use the Utility mode
/// press/release stream.
public struct WheelChordCommand: Equatable, Codable, Sendable {
    public static let commandName = "agentic_mouse_wheel_chord"

    public let command: String
    public let control: WheelChordControl
    public let source: MouseSource
    public let phase: ModePickerCommand.Phase
    /// Present only when this Default hold actually used the atomic Eyes begin.
    public let initialPreview: Bool?

    public init(
        control: WheelChordControl,
        source: MouseSource,
        phase: ModePickerCommand.Phase,
        initialPreview: Bool? = nil
    ) {
        command = Self.commandName
        self.control = control
        self.source = source
        self.phase = phase
        self.initialPreview = initialPreview
    }

    public static func decode(_ data: Data) throws -> WheelChordCommand {
        let decoded = try JSONDecoder().decode(WheelChordCommand.self, from: data)
        guard decoded.command == commandName,
              decoded.initialPreview == nil || (decoded.control == .vsCodeStageRange && decoded.phase == .press) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: [], debugDescription: "unexpected user-command namespace")
            )
        }
        return decoded
    }

    /// The ordinary-layer command socket accepts only controls that have a
    /// canonical top-level cell. Utility-only controls are armed through the
    /// active mode coordinator and must not cross this ingress boundary.
    public static func decodeTopLevel(_ data: Data) throws -> WheelChordCommand {
        let decoded = try decode(data)
        guard decoded.control.topLevelCell != nil || decoded.control == .vsCodeStageRange else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: [], debugDescription: "control has no top-level cell")
            )
        }
        return decoded
    }
}

public enum CodexPinAction: Equatable, Sendable {
    case pin
    case unpin
}
