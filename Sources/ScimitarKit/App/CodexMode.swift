import Foundation

public enum CodexModeAction: String, CaseIterable, Equatable, Sendable {
    case newTask
    case togglePin
    case pasteVoiceCommand
    case toggleVoiceMode
    case openSideChat
    case closeTab
    case pressEnter

    public var cell: PhysicalCell {
        switch self {
        case .newTask: return PhysicalCell(rawValue: 5)!
        case .togglePin: return CodexMode.pinToggleCell
        case .pasteVoiceCommand: return PhysicalCell(rawValue: 11)!
        case .toggleVoiceMode: return PhysicalCell(rawValue: 12)!
        case .openSideChat: return CodexMode.sideChatCell
        case .closeTab: return CodexMode.closeTabCell
        case .pressEnter: return PhysicalCell(rawValue: 7)!
        }
    }

    public var title: String {
        switch self {
        case .newTask: return "New chat"
        case .togglePin: return "Pin/Unpin"
        case .pasteVoiceCommand: return "Paste “\(CodexMode.voiceCommand)”"
        case .toggleVoiceMode: return "Voice mode"
        case .openSideChat: return "Open side chat"
        case .closeTab: return "⌘W Close tab"
        case .pressEnter: return "Enter"
        }
    }

    public var hudAccent: RGBColor {
        switch self {
        case .newTask: return RGBColor(red: 52, green: 150, blue: 255)
        case .togglePin: return RGBColor(red: 255, green: 188, blue: 58)
        case .pasteVoiceCommand: return RGBColor(red: 255, green: 72, blue: 137)
        case .toggleVoiceMode: return RGBColor(red: 29, green: 211, blue: 211)
        case .openSideChat: return RGBColor(red: 72, green: 189, blue: 255)
        case .closeTab: return RGBColor(red: 72, green: 189, blue: 255)
        case .pressEnter: return ModeHUDActionFamilyPalette.enter
        }
    }

    /// Controls whose newest physical report is still failed. Do not clear a
    /// marker for a source-only fix or an install; Ethan's later physical
    /// acceptance is the clearing boundary.
    public var hudControlStatus: ModeHUDControlStatus {
        .normal
    }

    /// “Corsair 6” and “Razer 4” name the same position. Once PhysicalCell has
    /// translated the printed number, the mouse cannot choose the action. — GPT-6.3 Astra
    public static func action(for cell: PhysicalCell) -> CodexModeAction? {
        allCases.first { $0.cell == cell }
    }
}

public enum CodexMode {
    // Ethan wants the wheel to quote the command next to Voice mode. Paste just the command and leave Enter to him. — GPT-6.3 Astra
    public static let voiceCommand = "/voice"

    // Ethan moved Close tab up to Razer 7 (Corsair 9) and Side chat to 8.
    // Chats Selection takes Side chat’s old position. The two native routes
    // in generate-karabiner.py read these same positions. — GPT-6.3 Astra
    public static let closeTabCell = PhysicalCell(rawValue: 9)!
    public static let sideChatCell = PhysicalCell(rawValue: 8)!
    public static let chatHistoryWheelCell = PhysicalCell(rawValue: 4)!
    public static let responseSpeedWheelCell = PhysicalCell(rawValue: 3)!
    public static let pinToggleCell = PhysicalCell(rawValue: 1)!
    public static let reasoningEffortWheelCell = PhysicalCell(rawValue: 6)!
    public static let screenshotPinWheelCell = pinToggleCell // Compatibility with the retired Codex wheel route.
    public static let bundleIdentifier = "com.openai.codex"
    public static let accent = RGBColor(red: 32, green: 128, blue: 255)

    public static let definition = AppSpecificModeDefinition(
        title: "Codex mode",
        footerTitle: "Codex mode",
        footerHint: nil,
        accent: accent,
        outlineWidth: 4.5,
        legend: PhysicalCell.all.map { cell in
            if cell.isAppSpecificModeExit {
                return ModeHUDLegendItem(
                    cell: cell,
                    actionTitle: "Exit Codex mode",
                    accent: accent,
                    appBackdrop: ModeHUDAppBackdrop(bundleIdentifier: bundleIdentifier)
                ).withWandTitle("Exit Codex mode")
            }
            if let control = WheelChordControl.appSpecificControl(for: .codex, cell: cell) {
                let item = ModeHUDLegendItem(
                    cell: cell,
                    gesture: control.hudGesture,
                    accent: control.hudAccent,
                    controlStatus: control.hudControlStatus
                )
                if control == .codexResponseSpeed, let cycle = control.hudClickTitle {
                    return item.withWandTitle(cycle)
                }
                return item
            }
            if let action = CodexModeAction.action(for: cell) {
                let item = ModeHUDLegendItem(
                    cell: cell,
                    actionTitle: action.title,
                    accent: action.hudAccent,
                    controlStatus: action.hudControlStatus
                )
                guard action == .closeTab else { return item }
                return item.withMouseHint(.init(
                    lines: ["Hold + wheel click → Reopen tab"],
                    spoken: "Release to close. Hold and click the wheel to reopen the last closed tab."
                ))
            }
            return ModeHUDLegendItem(
                cell: cell,
                actionTitle: "Spare",
                accent: RGBColor(red: 96, green: 108, blue: 120)
            )
        }
    )
}
