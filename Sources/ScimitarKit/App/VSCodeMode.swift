// Shared VS Code actions and source-owned gesture classification. Karabiner
// supplies exact-device edges; Better Git owns review and Git effects. — GPT-6.1 Sol
import Foundation

public enum VSCodeModeAction: String, CaseIterable, Equatable, Sendable {
    case closeTab
    case find
    case previousChange
    case nextChange
    case stageAndNext
    case toggleTerminal
    case commandPalette
    case peekDefinition
    case interruptTerminal

    public var cell: PhysicalCell {
        switch self {
        case .closeTab: return PhysicalCell(rawValue: 3)!
        case .find: return PhysicalCell(rawValue: 1)!
        case .previousChange: return PhysicalCell(rawValue: 5)!
        case .nextChange: return PhysicalCell(rawValue: 8)!
        case .stageAndNext: return PhysicalCell(rawValue: 9)!
        case .toggleTerminal: return PhysicalCell(rawValue: 4)!
        case .commandPalette: return PhysicalCell(rawValue: 7)!
        case .peekDefinition: return PhysicalCell(rawValue: 11)!
        case .interruptTerminal: return .interruptTerminal
        }
    }

    public var title: String {
        switch self {
        case .closeTab: return "Close tab"
        case .find: return "Find"
        case .previousChange: return "Previous · Eyes"
        case .nextChange: return "Next · Eyes"
        case .stageAndNext: return "Stage + Next / Undo Stage ×2"
        case .toggleTerminal: return "Toggle Terminal"
        case .commandPalette: return "Command Palette"
        case .peekDefinition: return "Peek Definition"
        case .interruptTerminal: return "Interrupt terminal"
        }
    }

    /// The same Better Git command pairs used by the ordinary VS Code layer.
    /// Keeping the gesture semantics here means the automatic and manually
    /// selected VS Code pages cannot drift from their own HUD copy.
    public var singlePressCommand: VSCodeModeCommand {
        switch self {
        case .closeTab: return .closeTab
        case .find: return .find
        case .previousChange: return .previousChange
        case .nextChange: return .nextChange
        case .stageAndNext: return .stageAndNext
        case .toggleTerminal: return .toggleTerminal
        case .commandPalette: return .commandPalette
        case .peekDefinition: return .peekDefinition
        case .interruptTerminal: return .interruptTerminal
        }
    }

    public var doublePressCommand: VSCodeModeCommand? {
        switch self {
        case .previousChange: return .stageAndPrevious
        case .nextChange: return .stageAndNext
        case .stageAndNext: return .undoLastStageAndAdvance
        case .closeTab, .find,
             .toggleTerminal, .commandPalette, .peekDefinition,
             .interruptTerminal:
            return nil
        }
    }

    public var accent: RGBColor {
        switch self {
        case .closeTab:
            return RGBColor(red: 86, green: 156, blue: 255)
        case .find, .commandPalette, .peekDefinition:
            return RGBColor(red: 255, green: 190, blue: 62)
        case .previousChange, .nextChange:
            return RGBColor(red: 0, green: 168, blue: 255)
        case .stageAndNext:
            return RGBColor(red: 72, green: 215, blue: 112)
        case .toggleTerminal:
            return RGBColor(red: 183, green: 128, blue: 255)
        case .interruptTerminal:
            return TerminalMode.interruptAccent
        }
    }

    public var hudControlStatus: ModeHUDControlStatus {
        .normal
    }

    public static func action(for cell: PhysicalCell) -> VSCodeModeAction? {
        allCases.first { $0.cell == cell }
    }
}

/// Semantic commands emitted by both VS Code mode journeys. The app shell is
/// the only layer that translates these into macOS key codes.
public enum VSCodeModeCommand: String, Equatable, Sendable {
    case beginNextChangeHold
    case beginPreviousChangeHold
    case beginNextEyesHold
    case beginPreviousEyesHold
    case finishNextChangeHold
    case finishPreviousChangeHold
    case cancelNavigationHold
    case cancelMouseHoldAndUndo
    case cancelMouseHold
    case releaseNavigationClick
    case stageHoldReady
    case stageHoldClear
    case closeTab
    case find
    case previousChange
    case nextChange
    case stageAndPrevious
    case stageAndNext
    case undoLastStageAndAdvance
    case toggleTerminal
    case commandPalette
    case peekDefinition
    case interruptTerminal
    case navigateBack
    case navigateForward
}

/// Exact-device navigation edges on the existing user-command socket. The
/// down-selected route is repeated on release, not reselected from a new page
/// or capability lease. No dynamic timestamp is claimed to be raw HID time.
/// — GPT-6.1 Sol
public struct VSCodeNavigationCommand: Codable, Equatable, Sendable {
    public enum Event: String, Codable, Sendable { case press, release, cancel }
    public enum Scope: String, Codable, Sendable { case defaultLayer, enteredVSCode }
    public static let commandName = "agentic_mouse_vscode_navigation"
    public static let immediateEyesUndoCapability = "explicit-mouse-undo-v1"
    public static let immediateEyesCancelCapability = "explicit-mouse-cancel-v1"
    public static let releaseClickCapability = "release-click-navigation-v1"
    public static let immediateEyesCapabilities: Set<String> = [
        "atomic-default-eyes-begin-v2", immediateEyesUndoCapability, immediateEyesCancelCapability,
    ]
    public static let releaseClickCapabilities = immediateEyesCapabilities.union([releaseClickCapability])
    public let command: String
    public let source: MouseSource
    public let direction: VSCodeStagePreviewDirection
    public let event: Event
    public let scope: Scope
    public let initialEyes: Bool

    public init(source: MouseSource, direction: VSCodeStagePreviewDirection,
                event: Event, scope: Scope, initialEyes: Bool) {
        command = Self.commandName
        self.source = source; self.direction = direction; self.event = event
        self.scope = scope; self.initialEyes = initialEyes
    }

    public static func decode(_ data: Data) throws -> Self {
        let decoded = try JSONDecoder().decode(Self.self, from: data)
        guard decoded.command == commandName, decoded.source.isPhysicalAdapter else {
            throw DecodingError.dataCorrupted(.init(codingPath: [],
                debugDescription: "unexpected physical navigation command"))
        }
        return decoded
    }

    public var action: VSCodeModeAction {
        direction == .next ? .nextChange : .previousChange
    }

    /// The native preference owns behavior; the raw Karabiner variant is only
    /// release-pairing evidence when its asynchronous route flag is behind.
    public func startsInEyes(hasTapNavigation: Bool) -> Bool { initialEyes || !hasTapNavigation }
}

/// Persists the legacy single-tap option, off for new and migrated users unless
/// explicitly enabled. Both mice and both VS Code journeys read this one value.
/// — GPT-6.1 Sol
public final class VSCodeNavigationPreferences {
    public static let tapNavigationKey = "hasVSCodeTapNavigation"
    private let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    public var hasTapNavigation: Bool {
        get { defaults.bool(forKey: Self.tapNavigationKey) }
        set { defaults.set(newValue, forKey: Self.tapNavigationKey) }
    }
}

/// Captures routing identity without duplicating the classifier's timer or
/// stage/Undo state. The generation is local to the receiving owner. — GPT-6.1 Sol
public struct VSCodePhysicalHoldContext: Equatable, Sendable {
    public let generation: UInt64
    public let press: VSCodeNavigationCommand
    public let inputTime: TimeInterval
    public let startsInEyes: Bool

    public func matches(_ command: VSCodeNavigationCommand) -> Bool {
        press.source == command.source && press.direction == command.direction
            // Cancel comes from a second physical button in the current page;
            // it must still cancel the captured owner after Default↔VS Code.
            // Release instead echoes the down-selected route and begin variant.
            // Found and fixed by GPT-6.1 Sol.
            && (command.event == .cancel
                || (press.scope == command.scope && press.initialEyes == command.initialEyes))
    }
}

/// The shell's current input boundary, kept pure so device-loss ordering can
/// be replayed without disconnecting a real mouse or touching a Git index.
public struct VSCodePhysicalHoldAdmission {
    public let hasSessionAccess: Bool
    public let hasAccessibility: Bool
    public let hasOriginalForegroundTarget: Bool
    public let hasSourceDevice: Bool
    public init(hasSessionAccess: Bool, hasAccessibility: Bool,
                hasOriginalForegroundTarget: Bool, hasSourceDevice: Bool) {
        self.hasSessionAccess = hasSessionAccess; self.hasAccessibility = hasAccessibility
        self.hasOriginalForegroundTarget = hasOriginalForegroundTarget; self.hasSourceDevice = hasSourceDevice
    }
    public var allowsInput: Bool {
        hasSessionAccess && hasAccessibility && hasOriginalForegroundTarget && hasSourceDevice
    }
    /// Unplugging must not orphan an already accepted review. The shell still
    /// proves the original receiver activation/kernel identity for cancel-only;
    /// an absent device can never begin, finish, Undo or move the wheel.
    /// Found by Claude Opus 5.5; fixed by GPT-6.1 Sol.
    public var allowsCapturedCancellation: Bool {
        hasSessionAccess && hasAccessibility && hasOriginalForegroundTarget
    }
}

/// Owns navigation holds and the separate Stage button's existing double click.
/// Physical Eyes begins immediately by default; the old tap/200 ms distinction
/// is optional. The wand retains its existing timed contract. Better Git owns
/// all selection, staging and Undo data. — GPT-6.1 Sol
public final class VSCodeModeGestureClassifier {
    private struct PendingPress {
        let action: VSCodeModeAction
        let pressedAt: TimeInterval
        let emit: (VSCodeModeCommand) -> Void
    }

    private let clock: MonotonicClock
    private let scheduler: TickScheduler
    private let doubleClickInterval: TimeInterval
    private var pending: PendingPress?
    private var heldNavigation: (action: VSCodeModeAction, pressedAt: TimeInterval,
                                 hasTapNavigation: Bool, hasReleaseClickNavigation: Bool)?
    private var hasHoldInteraction = false
    private var undoChordConsumed = false
    private var stageHoldReady = false
    private var stageRangeWheelArmed = false
    private var stageRangeNavigationChordDown = false
    private var adjacentPreviewChordDown: PhysicalCell?
    private let stageRangePreviewNavigationEnabled: Bool
    public var onStageHoldReadyChange: ((Bool) -> Void)?
    public var onStageRangeWheelReadyChange: ((Bool) -> Void)?
    public var onStageRangeNavigationChange: ((Bool) -> Void)?
    // Legacy opt-in keeps only tap/hold classification. Unrelated typing does
    // not cancel this native timer; no global keyboard observation is added.
    // Ethan retired this delay from the default path. — GPT-6.1 Sol
    public static let stageHoldThreshold: TimeInterval = 0.20
    private var navigationGeneration: UInt64 = 0
    private var physicalInputFloor: TimeInterval = 0
    private var lastPhysicalTerminalTime: TimeInterval?
    private var isCancelling = false
    private var scheduleGeneration: UInt64 = 0
    private var physicalAdmission: (() -> Bool)?
    private var physicalEmitter: ((VSCodeModeCommand, VSCodePhysicalHoldContext) -> Void)?
    private var physicalCancellation: ((VSCodePhysicalHoldContext) -> Void)?
    private var hasCancelledReceiver = false
    public private(set) var physicalHoldContext: VSCodePhysicalHoldContext?

    public var isStageHoldReady: Bool { stageHoldReady }
    public var canDeliverPhysicalHold: Bool {
        physicalHoldContext != nil && physicalAdmission?() == true
    }

    /// Old queued wheel/Play input cannot retire or act on a newer hold.
    public func acceptsPhysicalInput(at inputTime: TimeInterval, maxAge: TimeInterval) -> Bool {
        guard let context = physicalHoldContext, inputTime.isFinite else { return false }
        let age = clock.now - inputTime
        return inputTime >= context.inputTime && age >= 0 && age < maxAge
    }

    /// Ethan's "click on key up" applies only to an untouched physical hold.
    /// Observed wheel/Play/mode input consumes that click even if output fails;
    /// old input and another source cannot label this captured generation.
    @discardableResult
    public func notePhysicalHoldInteraction(source: MouseSource, at inputTime: TimeInterval) -> Bool {
        guard let context = physicalHoldContext, context.press.source == source, inputTime.isFinite,
              inputTime >= context.inputTime, inputTime <= clock.now else { return false }
        hasHoldInteraction = true
        return true
    }

    @discardableResult
    public func emitPhysicalCommand(_ command: VSCodeModeCommand) -> Bool {
        guard let context = physicalHoldContext, canDeliverPhysicalHold,
              let physicalEmitter else { return false }
        physicalEmitter(command, context)
        return true
    }

    public var isStageRangeNavigationActive: Bool {
        stageRangeWheelArmed && stageRangeNavigationChordDown
    }

    public init(
        clock: MonotonicClock,
        scheduler: TickScheduler,
        doubleClickInterval: TimeInterval = 0.3,
        stageRangePreviewNavigationEnabled: Bool = VSCodeModeFeatureFlags.stageRangePreviewNavigation
    ) {
        self.clock = clock
        self.scheduler = scheduler
        self.doubleClickInterval = max(0.15, doubleClickInterval)
        self.stageRangePreviewNavigationEnabled = stageRangePreviewNavigationEnabled
    }

    /// Refactor of the existing handleNavigation owner for physical Default and
    /// entered VS Code edges. Capture admission on down; terminal edges retain
    /// that owner across benign page changes, while the live target/session
    /// closure and input epoch reject stale releases. — GPT-6.1 Sol
    @discardableResult
    public func handlePhysicalNavigation(
        _ command: VSCodeNavigationCommand, inputTime: TimeInterval,
        hasTapNavigation: Bool, hasReleaseClickNavigation: Bool = false,
        allowed: @escaping () -> Bool,
        cancel receiverCancel: ((VSCodePhysicalHoldContext) -> Void)? = nil,
        emit: @escaping (VSCodeModeCommand, VSCodePhysicalHoldContext) -> Void
    ) -> Bool {
        guard command.source.isPhysicalAdapter, inputTime.isFinite,
              inputTime >= physicalInputFloor, inputTime <= clock.now else { return false }
        switch command.event {
        case .press:
            guard allowed() else { return false }
            if let terminal = lastPhysicalTerminalTime, inputTime <= terminal { return false }
            if let previous = physicalHoldContext {
                // A repeated down is not evidence of another physical press,
                // even after a page or capability variant changed.
                if previous.press.source == command.source && previous.press.direction == command.direction { return true }
                // Close the replaced transaction before capturing another one.
                // A late release for its other direction cannot finish this hold.
                let wasReady = stageHoldReady
                cancelCapturedReceiverHold()
                clearStageHoldFeedback()
                heldNavigation = nil
                // The deliberate adjacent Undo already sent the terminal clear.
                // A replacement must not send it again. Found by Gemini 4 Neon. Fixed by GPT-6.2 Astra. — GPT-6.2 Astra
                if !wasReady && !undoChordConsumed { onStageHoldReadyChange?(false) }
            }
            let context = VSCodePhysicalHoldContext(
                generation: navigationGeneration &+ 1, press: command, inputTime: inputTime,
                startsInEyes: command.startsInEyes(hasTapNavigation: hasTapNavigation))
            physicalHoldContext = context
            physicalAdmission = allowed
            physicalEmitter = emit
            physicalCancellation = receiverCancel
            hasCancelledReceiver = false
            handleNavigation(action: command.action, phase: .press, inputTime: inputTime,
                             hasTapNavigation: hasTapNavigation, initialEyes: context.startsInEyes,
                             hasReleaseClickNavigation: hasReleaseClickNavigation) {
                emit($0, context)
            }
            return true
        case .release, .cancel:
            guard let context = physicalHoldContext, context.matches(command),
                  inputTime >= context.inputTime else { return false }
            guard canDeliverPhysicalHold else { cancel(); return false }
            if command.event == .cancel {
                let cell = PhysicalCell(rawValue: command.direction == .next ? 7 : 4)!
                // Keep the old deliberate quick Undo without scheduling a
                // default timer. Inspect elapsed time only on this second input;
                // the ordinary quick owner release never requests Undo.
                // Better Git's explicit source-owned adapter is required at BEGIN.
                // Found by GPT-6.1 Sol (Better Git owner). Fixed by GPT-6.1 Sol.
                let explicitUndo = heldNavigation?.hasTapNavigation == false
                    && inputTime - context.inputTime < Self.stageHoldThreshold
                return handleUndoChord(cell: cell, explicitQuickUndo: explicitUndo) {
                    _ = self.emitPhysicalCommand($0)
                }
            }
            handleNavigation(action: command.action, phase: .release, inputTime: inputTime) {
                _ = self.emitPhysicalCommand($0)
            }
            lastPhysicalTerminalTime = inputTime
            physicalHoldContext = nil
            physicalAdmission = nil
            physicalEmitter = nil
            physicalCancellation = nil
            return true
        }
    }

    public func handlePress(
        action: VSCodeModeAction,
        emit: @escaping (VSCodeModeCommand) -> Void
    ) {
        if physicalHoldContext != nil { hasHoldInteraction = true }
        // Unrelated entered-page actions are independent of the held physical
        // owner. Its partner/cancel inputs have already been consumed upstream.
        // Found by Claude Opus 5.5; fixed by GPT-6.1 Sol.
        if physicalHoldContext == nil {
            heldNavigation = nil
            undoChordConsumed = false
            clearStageHoldFeedback()
        }
        guard let doubleCommand = action.doublePressCommand else {
            commitPendingSinglePress()
            emit(action.singlePressCommand)
            return
        }

        if let pending {
            let isSameGesture = pending.action == action
                && clock.now - pending.pressedAt <= doubleClickInterval
            if isSameGesture {
                self.pending = nil
                reschedule()
                emit(doubleCommand)
                return
            }
            commitPendingSinglePress()
        }

        pending = PendingPress(action: action, pressedAt: clock.now, emit: emit)
        reschedule()
    }

    /// Decide on release using socket-ingress timing, never the delayed main-thread clock.
    public func handleNavigation(
        action: VSCodeModeAction,
        phase: ModePickerCommand.Phase,
        inputTime: TimeInterval,
        hasTapNavigation: Bool = true,
        initialEyes: Bool = false,
        hasReleaseClickNavigation: Bool = false,
        emit: @escaping (VSCodeModeCommand) -> Void
    ) {
        guard action == .nextChange || action == .previousChange else { return }
        switch phase {
        case .press:
            guard heldNavigation?.action != action else { return }
            commitPendingSinglePress()
            clearStageHoldFeedback()
            navigationGeneration &+= 1
            let generation = navigationGeneration
            heldNavigation = (action, inputTime, hasTapNavigation, hasReleaseClickNavigation)
            hasHoldInteraction = false
            undoChordConsumed = false
            emit(initialEyes
                ? (action == .nextChange ? .beginNextEyesHold : .beginPreviousEyesHold)
                : (action == .nextChange ? .beginNextChangeHold : .beginPreviousChangeHold))
            guard heldNavigation != nil, navigationGeneration == generation else { return }
            // Ethan retired the tap delay by default: start Eyes on down and
            // never start a timer in this branch. His later "on key up" request
            // adds one step on an untouched physical release; interacted holds
            // still finish their marked set through the existing receiver owner.
            // Found by Claude Opus 5.5 + GPT-6.1 Sol. Fixed by GPT-6.1 Sol.
            if !hasTapNavigation {
                markStageHoldReady()
                return
            }
            reschedule()
        case .release:
            guard let held = heldNavigation, held.action == action else { return }
            heldNavigation = nil
            reschedule()
            setStageRangeNavigationMode(false)
            adjacentPreviewChordDown = nil
            let consumed = undoChordConsumed
            undoChordConsumed = false
            guard !consumed else {
                clearStageHoldFeedback()
                return
            }
            guard inputTime >= held.pressedAt else {
                disarmStageRangeWheel()
                finishStageHoldTransaction()
                return
            }
            let isHold = !held.hasTapNavigation
                || inputTime - held.pressedAt >= Self.stageHoldThreshold
            disarmStageRangeWheel()
            if !held.hasTapNavigation && held.hasReleaseClickNavigation && !hasHoldInteraction {
                emit(.releaseNavigationClick)
            } else {
                emit(isHold
                    ? (action == .nextChange ? .finishNextChangeHold : .finishPreviousChangeHold)
                    : .cancelNavigationHold)
            }
            finishStageHoldTransaction()
        }
    }

    private func markStageHoldReady() {
        guard let held = heldNavigation, !undoChordConsumed else { return }
        let generation = navigationGeneration
        stageHoldReady = true
        reschedule()
        onStageHoldReadyChange?(true)
        guard navigationGeneration == generation,
              heldNavigation?.pressedAt == held.pressedAt,
              heldNavigation?.action == held.action, stageHoldReady,
              !undoChordConsumed else { return }
        stageRangeWheelArmed = true
        onStageRangeWheelReadyChange?(true)
    }

    /// Holding Next + Enter, or Previous + Copy, consumes both buttons and undoes once.
    public func handleUndoChord(cell: PhysicalCell, explicitQuickUndo: Bool = false,
                                emit: (VSCodeModeCommand) -> Void) -> Bool {
        guard let held = heldNavigation,
              (held.action == .nextChange && cell.rawValue == 7)
                || (held.action == .previousChange && cell.rawValue == 4)
        else { return false }
        guard !undoChordConsumed else { return true }
        undoChordConsumed = true // Waiting until release to stage lets Undo consume even an already-long hold. Repeated long holds must stage independently, never undo. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
        reschedule()
        disarmStageRangeWheel()
        if explicitQuickUndo {
            emit(.cancelMouseHoldAndUndo)
        } else {
            emit(.cancelNavigationHold)
            emit(.undoLastStageAndAdvance)
        }
        finishStageHoldTransaction()
        return true
    }

    /// The adjacent button enables wheel review only while it remains held
    /// alongside the navigation owner. Consume early presses too, so they
    /// cannot open Keys or run Stage + Next.
    public func handleAdjacentPreviewChord(
        cell: PhysicalCell,
        phase: ModePickerCommand.Phase
    ) -> (handled: Bool, direction: VSCodeStagePreviewDirection?) {
        switch phase {
        case .press:
            guard let held = heldNavigation, !undoChordConsumed,
                  (held.action == .nextChange && cell.rawValue == 9)
                    || (held.action == .previousChange && cell.rawValue == 6)
            else { return (false, nil) }
            guard adjacentPreviewChordDown != cell else { return (true, nil) }
            if physicalHoldContext != nil { hasHoldInteraction = true }
            adjacentPreviewChordDown = cell
            if stageRangePreviewNavigationEnabled { setStageRangeNavigationMode(true) }
            return (true, stageHoldReady && stageRangeNavigationChordDown
                ? (held.action == .nextChange ? .next : .previous)
                : nil)
        case .release:
            guard adjacentPreviewChordDown == cell else { return (false, nil) }
            adjacentPreviewChordDown = nil
            if stageRangePreviewNavigationEnabled { setStageRangeNavigationMode(false) }
            return (true, nil)
        }
    }

    /// While a navigation hold owns the stage-range wheel, physical cell 9 is
    /// a momentary modifier for preview navigation. Consuming both phases here
    /// prevents its normal Stage + Next / double-click Undo gesture from
    /// firing, while leaving the selected batch and release staging intact.
    public func handleStageRangeNavigationChord(
        action: VSCodeModeAction,
        phase: ModePickerCommand.Phase
    ) -> Bool {
        guard stageRangePreviewNavigationEnabled else { return false }
        guard action == .stageAndNext else { return false }
        return handleAdjacentPreviewChord(cell: action.cell, phase: phase).handled
    }

    public func commitPendingSinglePress() {
        guard let pending else { reschedule(); return }
        self.pending = nil
        reschedule()
        pending.emit(pending.action.singlePressCommand)
    }

    public func cancelPendingPress() {
        pending = nil
        reschedule()
    }

    // The existing Stage-button double click and optional hold threshold share
    // one scheduler. Neither input can replace the other's pending deadline.
    private func reschedule() {
        scheduleGeneration &+= 1
        let token = scheduleGeneration
        scheduler.stop()
        let navigationDeadline = heldNavigation.flatMap {
            $0.hasTapNavigation && !stageHoldReady && !undoChordConsumed
                ? $0.pressedAt + Self.stageHoldThreshold : nil
        }
        let clickDeadline = pending.map { $0.pressedAt + doubleClickInterval }
        guard let deadline = [navigationDeadline, clickDeadline].compactMap({ $0 }).min() else { return }
        scheduler.start(interval: max(0.001, deadline - clock.now)) { [weak self] in
            guard let self, self.scheduleGeneration == token else { return }
            // A ManualTickScheduler firing represents arrival at that deadline;
            // DispatchTickScheduler cannot deliver before its scheduled deadline.
            let firedAt = max(self.clock.now, deadline)
            if let due = navigationDeadline, due <= firedAt {
                if self.physicalHoldContext != nil && !self.canDeliverPhysicalHold {
                    self.cancel()
                    return
                }
                self.markStageHoldReady()
            }
            guard self.physicalHoldContext == nil || self.canDeliverPhysicalHold else {
                self.cancel()
                return
            }
            if let due = clickDeadline, due <= firedAt { self.commitPendingSinglePress() }
            else { self.reschedule() }
        }
    }

    private func cancelCapturedReceiverHold() {
        guard let context = physicalHoldContext, !undoChordConsumed,
              !hasCancelledReceiver else { return }
        hasCancelledReceiver = true
        physicalCancellation?(context)
    }

    public func cancel() {
        guard !isCancelling else { return }
        isCancelling = true
        defer { isCancelling = false }
        // F15 is a release boundary, not a general receiver cancellation. A
        // captured shell callback independently admits only non-Git cleanup.
        // Found by Claude Opus 5.5; fixed by GPT-6.1 Sol.
        cancelCapturedReceiverHold()
        navigationGeneration &+= 1
        physicalInputFloor = max(physicalInputFloor, clock.now)
        let hadPhysicalHold = physicalHoldContext != nil
        let wasReady = stageHoldReady
        clearStageHoldFeedback()
        if hadPhysicalHold && !wasReady && !undoChordConsumed { onStageHoldReadyChange?(false) }
        pending = nil
        heldNavigation = nil
        hasHoldInteraction = false
        undoChordConsumed = false
        stageRangeNavigationChordDown = false
        adjacentPreviewChordDown = nil
        physicalHoldContext = nil
        physicalAdmission = nil
        physicalEmitter = nil
        physicalCancellation = nil
        reschedule()
    }

    private func clearStageHoldFeedback() {
        setStageRangeNavigationMode(false)
        adjacentPreviewChordDown = nil
        disarmStageRangeWheel()
        guard stageHoldReady else { reschedule(); return }
        stageHoldReady = false
        onStageHoldReadyChange?(false)
        reschedule()
    }

    /// F15 is the release transaction boundary Better Git uses to distinguish
    /// a short F14 from the adjacent-cancel F14/F16 sequence. Emit it after the
    /// final release command even when the hold never reached readiness.
    private func finishStageHoldTransaction() {
        disarmStageRangeWheel()
        stageHoldReady = false
        stageRangeNavigationChordDown = false
        onStageHoldReadyChange?(false)
        reschedule()
    }

    private func disarmStageRangeWheel() {
        setStageRangeNavigationMode(false)
        guard stageRangeWheelArmed else { return }
        stageRangeWheelArmed = false
        onStageRangeWheelReadyChange?(false)
    }

    private func setStageRangeNavigationMode(_ active: Bool) {
        let wasActive = isStageRangeNavigationActive
        stageRangeNavigationChordDown = active
        let isActive = isStageRangeNavigationActive
        if wasActive != isActive { onStageRangeNavigationChange?(isActive) }
    }
}

public enum VSCodeModeFeatureFlags {
    /// Companion 0.1.2 still needs an attended extension restart. Keep ordinary
    /// Option-F12 working until that separate activation is authorized and done.
    public static let peekSourcePreservation = false

    /// An adjacent press toggles wheel review until the navigation owner releases.
    public static let stageRangePreviewNavigation = true
}

/// A Default-layer adjacent tap toggles between preview and range selection.
/// The stage owner starts in preview mode and controls its lifetime.
public struct VSCodeStagePreviewModifierCommand: Codable, Equatable, Sendable {
    public static let commandName = "agentic_mouse_vscode_stage_preview_modifier"

    public enum Event: String, Codable, Equatable, Sendable {
        case toggle
    }

    public let command: String
    public let source: MouseSource
    public let event: Event

    public init(source: MouseSource, event: Event = .toggle) {
        command = Self.commandName
        self.source = source
        self.event = event
    }

    public static func decode(_ data: Data) throws -> Self {
        let decoded = try JSONDecoder().decode(Self.self, from: data)
        guard decoded.command == commandName else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: [], debugDescription: "unexpected user-command namespace"
            ))
        }
        return decoded
    }
}

public final class VSCodeStagePreviewModifierState {
    public enum CleanupReason {
        case ownerRelease
        case cancellation
    }

    private var activeSources = Set<MouseSource>()
    private var initializedDefaultSources = Set<MouseSource>()

    public init() {}

    @discardableResult
    public func setActive(_ active: Bool, for source: MouseSource) -> Bool {
        if active {
            return activeSources.insert(source).inserted
        }
        return activeSources.remove(source) != nil
    }

    /// Enables Eyes for the shared physical-mouse hold, including the VS Code
    /// page that composes it. Other active app pages keep their own controls.
    @discardableResult
    public func activateDefaultForReadyStage(
        source: MouseSource,
        appSpecificModeActive: Bool
    ) -> Bool {
        guard !appSpecificModeActive,
              initializedDefaultSources.insert(source).inserted else { return false }
        _ = setActive(true, for: source)
        return true
    }

    /// Ignores adjacent taps until the same source owns a ready stage range.
    /// Returns the new state when a toggle is accepted.
    public func handle(
        _ command: VSCodeStagePreviewModifierCommand,
        whileStageRangeActive: Bool
    ) -> Bool? {
        guard whileStageRangeActive else { return nil }
        switch command.event {
        case .toggle:
            let active = !isActive(for: command.source)
            _ = setActive(active, for: command.source)
            return active
        }
    }

    public func isActive(for source: MouseSource) -> Bool {
        activeSources.contains(source)
    }

    /// Clears the local latch and returns whether Better Git needs a mode-off
    /// request. On normal owner release, Better Git must retain Eyes until its
    /// release transaction excludes the final previewed file, then clear it.
    @discardableResult
    public func clear(source: MouseSource, reason: CleanupReason = .cancellation) -> Bool {
        let wasActive = activeSources.remove(source) != nil
        initializedDefaultSources.remove(source)
        return wasActive && reason == .cancellation
    }

    public func clearAll() {
        activeSources.removeAll()
        initializedDefaultSources.removeAll()
    }
}

/// Source-owned, one-step Better Git preview navigation from a Default-layer
/// adjacent button. The extension keeps the active stage selection intact.
public struct VSCodeStagePreviewCommand: Codable, Equatable, Sendable {
    public static let commandName = "agentic_mouse_vscode_stage_preview"

    public let command: String
    public let source: MouseSource
    public let direction: VSCodeStagePreviewDirection

    public init(source: MouseSource, direction: VSCodeStagePreviewDirection) {
        command = Self.commandName
        self.source = source
        self.direction = direction
    }

    public static func decode(_ data: Data) throws -> Self {
        let decoded = try JSONDecoder().decode(Self.self, from: data)
        guard decoded.command == commandName else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: [], debugDescription: "unexpected user-command namespace"
            ))
        }
        return decoded
    }
}

/// Exact-device wheel press during an existing physical-mouse review hold. — GPT-6.1 Sol
public struct VSCodeStagePreviewPlayCommand: Codable, Equatable, Sendable {
    public let command: String
    public let source: MouseSource

    public static func decode(_ data: Data) throws -> Self {
        let value = try JSONDecoder().decode(Self.self, from: data)
        guard value.command == "agentic_mouse_vscode_stage_preview_play", value.source != .wand else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "unexpected review Play command"))
        }
        return value
    }
}

public enum VSCodeMode {
    public static func undoHint(source: MouseSource) -> String {
        let previousPartner = PhysicalCell(rawValue: 4)!.printedSide(on: source)!
        let nextPartner = PhysicalCell(rawValue: 7)!.printedSide(on: source)!
        return "Undo: hold 5 + \(previousPartner) or 8 + \(nextPartner)"
    }

    public static let accent = RGBColor(red: 0, green: 168, blue: 255)
    public static let cursorHistoryWheelCell = PhysicalCell(rawValue: 6)!

    public static let definition = AppSpecificModeDefinition(
        title: "VS Code mode",
        footerTitle: "VS Code mode",
        accent: accent,
        legend: PhysicalCell.all.map { cell in
            if cell.isAppSpecificModeExit {
                return ModeHUDLegendItem(
                    cell: cell,
                    actionTitle: "Exit VS Code mode",
                    accent: accent
                )
            }
            if let control = WheelChordControl.appSpecificControl(for: .vsCode, cell: cell) {
                return ModeHUDLegendItem(
                    cell: cell,
                    gesture: control.hudGesture,
                    accent: control.hudAccent,
                    controlStatus: control.hudControlStatus
                )
            }
            if let action = VSCodeModeAction.action(for: cell) {
                return ModeHUDLegendItem(
                    cell: cell,
                    actionTitle: action.title,
                    accent: action.accent,
                    controlStatus: action.hudControlStatus
                )
            }
            return ModeHUDLegendItem(
                cell: cell,
                actionTitle: "Spare",
                accent: RGBColor(red: 118, green: 126, blue: 142)
            )
        }
    )
}
