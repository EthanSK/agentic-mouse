import AppKit
import Combine
import ScimitarKit

/// Ethan's keyboard scrolling settings are independent of either mouse profile. — GPT-6.3 Astra
public struct KeyboardScrollPreferences: Codable, Equatable {
    public var enabled = true
    public var accelerate = true
    public var speedSteps = true
    public var excludedApps = Set<String>()
    private var useFocusedArea: Bool?
    public var followsPointer: Bool {
        get { useFocusedArea != true }
        set { useFocusedArea = newValue ? nil : true }
    }
    // Keep the original saved choices readable when adding the optional
    // left Command shortcut for Karabiner W/S. — GPT-6.3 Astra
    private var allowLeftCommand: Bool?
    public var acceptsLeftCommand: Bool {
        get { allowLeftCommand == true }
        set { allowLeftCommand = newValue ? true : nil }
    }

    public init() {}

    public func allows(_ bundleID: String?) -> Bool {
        guard enabled, let bundleID, !bundleID.isEmpty else { return false }
        // Model Bar owns keyboard scrolling while Codex or Agent Flow has the keyboard.
        switch bundleID {
        case "com.openai.codex", "com.ethansk.VoiceInkPlusPlus", "com.apple.loginwindow",
             "com.apple.ScreenSaver.Engine": return false
        default: return !excludedApps.contains(bundleID)
        }
    }
}

/// One runtime snapshot feeds the app window. It contains safe status values,
/// never device identifiers, passwords, command payloads or environment data.
public struct AgenticMouseControlSnapshot {
    public var setup = AgenticMouseSetupSnapshot()
    public var sessionReady = false
    public var sessionLeaseFailed = false
    public var accessibilityGranted = false
    public var commandsReady = false
    public var wheelReady = false
    public var corsairConnected = false
    public var corsairButtonTransportReady = false
    public var razerConnected = false
    public var recovery = "unknown"
    public var hasLaunchAtLogin = true
    public var isChangingLogin = false
    public var needsRecoveryAttention: Bool { hasLaunchAtLogin && recovery != "enabled" }
    public var icue = "unknown"
    public var icueInstalled = false
    public var passwordConfigured = false
    public var hasVSCodeTapNavigation = false
    public var keyboardScroll = KeyboardScrollPreferences()
    public var keyboardScrollUnavailable = false
    public var stayRecovery = "Checking…"
    public var stayRecoverySetupTitle = "Set up…"
    public var hasStayRecoveryPermission = false
    public var corsairLegend = false
    public var razerLegend = false
    public var corsairMode: String?
    public var razerMode: String?
    public var corsairAccent: ScimitarKit.RGBColor?
    public var razerAccent: ScimitarKit.RGBColor?
    public var warnings: [String] = []
    public var version = AgenticMouseVersion.displayString()

    public init() {}

    public enum Health: Equatable { case paused, working, attention, unavailable }
    public var health: Health {
        if setup.connection == .checking || setup.connection == .unavailable { return .attention }
        if setup.blockingIssue != nil { return .unavailable }
        if sessionLeaseFailed { return .unavailable }
        if !sessionReady { return .paused }
        if !accessibilityGranted || !commandsReady || !wheelReady { return .unavailable }
        if (!corsairConnected && !razerConnected) || needsRecoveryAttention
            || (corsairConnected && !corsairButtonTransportReady) { return .attention }
        return .working
    }

    public var headline: String {
        switch health {
        case .paused: return "Paused"
        case .working: return "Working"
        case .attention: return "Needs attention"
        case .unavailable: return "Not working"
        }
    }

    public var issue: String? {
        if let issue = setup.blockingIssue { return issue }
        if sessionLeaseFailed { return "Karabiner command connection failed; retrying" }
        if !sessionReady { return "Move the pointer to start" }
        if !accessibilityGranted { return "Accessibility is off" }
        if !commandsReady { return "Mouse commands unavailable" }
        if !wheelReady { return "Wheel actions unavailable" }
        if corsairConnected && !corsairButtonTransportReady { return "Corsair buttons need iCUE Virtual Device" }
        if needsRecoveryAttention { return "Keep running: \(recovery)" }
        if !corsairConnected && !razerConnected { return "No mouse connected" }
        return nil
    }

    public var summary: String {
        if let issue { return issue }
        if corsairConnected && razerConnected { return "Corsair and Razer connected" }
        return corsairConnected ? "Corsair connected" : "Razer connected"
    }
}

@MainActor
public final class AgenticMouseControlState: ObservableObject {
    @Published public var snapshot = AgenticMouseControlSnapshot()
    @Published public var setupVisible = false
    @Published public var setupBusy = false
    @Published public var setupMessage: String?
    @Published public var setupTestSource: MouseSource?
    @Published public var setupTestPassed: MouseSource?
    @Published public var stayRecoverySetupBusy = false
    private var setupTestStartedAt: TimeInterval = 0
    public var onCheckSetup: () -> Void = {}
    public var onOpenKarabiner: () -> Void = {}
    public var onOpenICUE: () -> Void = {}
    public var onOpenDriverSettings: () -> Void = {}
    public var onSelectProfile: (String) -> Void = { _ in }
    public var onInstallRules: () -> Void = {}
    public var onBeginButtonTest: (MouseSource) -> Void = { _ in }
    public var onLegend: (MouseSource) -> Void = { _ in }
    public var onExitMode: (MouseSource) -> Void = { _ in }
    public var onSetPassword: () -> Void = {}
    public var onClearPassword: () -> Void = {}
    public var onSetVSCodeTapNavigation: (Bool) -> Void = { _ in }
    public var onSetKeyboardScroll: (KeyboardScrollPreferences) -> Void = { _ in }
    public var onSetUpStayRecovery: () -> Void = {}
    public var onReload: () -> Void = {}
    public var onSetLaunchAtLogin: (Bool) -> Void = { _ in }
    public var onLoginItems: () -> Void = {}
    public var onAccessibility: () -> Void = {}
    public var onRevealConfiguration: () -> Void = {}
    public init() {}

    public func beginButtonTest(source: MouseSource, at time: TimeInterval) {
        setupTestStartedAt = time
        setupTestPassed = nil
        setupTestSource = source
    }

    public func recordButtonTest(source: MouseSource, inputTime: TimeInterval, hudShown: Bool) {
        guard setupTestSource == source, inputTime >= setupTestStartedAt, hudShown else { return }
        setupTestPassed = source
        setupTestSource = nil
    }
}

/// The guide reports prerequisites separately from the app's command socket.
/// Unknown vendor state stays unknown, including on older Karabiner releases. — GPT-6.1 Sol
public struct AgenticMouseSetupSnapshot: Equatable {
    public enum Connection: Equatable {
        case checking, missing, unavailable, serviceStopped, permissions
        case driverApproval, driverDisconnected, virtualKeyboardUnavailable, driverVersionMismatch, restartRequired
        case configurationError, ready
    }
    public var connection: Connection = .checking
    public var karabinerInstalled = false
    public var backgroundReady: Bool?
    public var accessGranted: Bool?
    public var driverApproved: Bool?
    public var driverReady: Bool?
    public var keyboardReady: Bool?
    public var corsairDriverApproved: Bool?
    public var corsairDriverInstalled: Bool?
    public var corsairDriverAwaitingApproval = false
    public var profiles: [String] = []
    public var selectedProfile: String?
    public var profilesWithRules: [String] = []
    public var rulesCurrent = false
    public var configurationReadable = true
    public init() {}

    public var blockingIssue: String? {
        switch connection {
        case .checking: return "Checking Karabiner…"
        case .missing: return "Install Karabiner-Elements"
        case .unavailable: return "Cannot verify Karabiner setup"
        case .serviceStopped: return "Open Karabiner to finish setup"
        case .permissions: return "Karabiner needs permission"
        case .driverApproval: return "Approve the Karabiner driver"
        case .driverDisconnected: return "Karabiner driver is disconnected"
        case .virtualKeyboardUnavailable: return "Karabiner keyboard is not ready"
        case .driverVersionMismatch: return "Karabiner driver needs updating"
        case .restartRequired: return "Karabiner needs a Mac restart"
        case .configurationError: return "Karabiner configuration needs attention"
        case .ready: break
        }
        guard configurationReadable else { return "Cannot read Karabiner configuration" }
        guard let selectedProfile else { return "Choose a Karabiner profile" }
        if !rulesCurrent {
            return profilesWithRules.contains(selectedProfile)
                ? "Update Agentic Mouse rules"
                : (profilesWithRules.isEmpty ? "Add Agentic Mouse rules" : "Agentic Mouse rules are in another profile")
        }
        return nil
    }

    public var guidance: String {
        switch connection {
        case .checking: return "Checking Karabiner's services, permissions and driver."
        case .missing: return "Karabiner routes the side buttons to Agentic Mouse. Install it, then open it to finish setup."
        case .unavailable: return "The Karabiner setup check is unavailable or incomplete. Open Karabiner and follow its setup notice, then check again."
        case .serviceStopped: return "Karabiner's background services are not ready. Open Karabiner and follow its setup notice."
        case .permissions: return "Allow the access requested by Karabiner. Agentic Mouse also needs its own Accessibility permission."
        case .driverApproval: return "Enable .Karabiner-VirtualHIDDevice-Manager under System Settings → General → Login Items & Extensions → Driver Extensions. Follow any restart request shown by macOS."
        case .driverDisconnected: return "The driver is enabled but not connected. Open Karabiner for repair guidance. A ready command connection does not mean the driver is working."
        case .virtualKeyboardUnavailable: return "Karabiner's driver is connected, but its virtual keyboard is not ready. Open Karabiner and follow its setup notice."
        case .driverVersionMismatch: return "Open Karabiner and follow its driver update instructions."
        case .restartRequired: return "macOS reports a pending Karabiner driver change. Save your work, then restart your Mac when convenient."
        case .configurationError: return "Open Karabiner to review its configuration warning. Existing mappings have not been changed."
        case .ready:
            if !configurationReadable { return "Check access to ~/.config/karabiner/karabiner.json. No settings have been changed." }
            if !rulesCurrent { return "Choose the profile you want to use, then add the complete Agentic Mouse rules. Other mappings and devices are preserved." }
            return "Karabiner is ready. Check your mouse setup, then test a real side button."
        }
    }
}
