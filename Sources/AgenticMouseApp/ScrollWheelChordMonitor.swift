import ApplicationServices
import CoreGraphics
import Foundation
import ScimitarKit

/// Converts phase-free vertical wheel input into a two-way action while an
/// exact-device thumb-grid control is physically held. Continuous controls act
/// per accepted event; one-shot controls latch for the hold; discrete repeated
/// controls reject the short raw-event burst from one physical ratchet.
///
/// Quartz does not expose mouse identity on a CGEvent. Exact-device ownership
/// therefore comes from the held Karabiner press/release command. Gesture- or
/// momentum-phased trackpad events pass through unchanged. Karabiner may mark
/// a conventional ratchet as continuous, so phase-free detents remain valid.
/// Two simultaneously held source chords are consumed without guessing.
final class ScrollWheelChordMonitor {
    typealias StepHandler = (WheelChordStateMachine.Step, CGEventTimestamp?) -> Bool
    typealias ReleaseHandler = (WheelChordStateMachine.Release, TimeInterval) -> Void
    typealias YouTubeVolumeModifierReleaseHandler = (
        WheelChordStateMachine.YouTubeVolumeModifierRelease
    ) -> Void
    typealias YouTubeVolumeModifierChangeHandler = (_ source: MouseSource) -> Void
    typealias ProblemHandler = (MouseSource, String) -> Void
    typealias DiagnosticHandler = (_ source: MouseSource, _ message: String) -> Void
    typealias InputAllowed = () -> Bool

    private let state = WheelChordStateMachine()
    private let permission: AccessibilityPermissionChecking
    private let inputAllowed: InputAllowed
    private let log: Log
    private let runLoop: CFRunLoop
    private let diagnosticThrottle: WheelChordDiagnosticThrottle

    var onStep: StepHandler?
    var onYouTubeScrubWheelInput: ((_ source: MouseSource, _ isSeek: Bool) -> Void)?
    var onRelease: ReleaseHandler?
    var onYouTubeVolumeModifierRelease: YouTubeVolumeModifierReleaseHandler?
    var onYouTubeVolumeModifierChange: YouTubeVolumeModifierChangeHandler?
    var onProblem: ProblemHandler?
    var onDiagnostic: DiagnosticHandler?
    var onControlChange: ((_ source: MouseSource, _ control: WheelChordControl, _ inputTime: TimeInterval) -> Void)?
    var onClear: ((_ source: MouseSource, _ nextControl: WheelChordControl?) -> Void)?
    var isStagePreviewNavigationActive: ((_ source: MouseSource) -> Bool)?

    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    var isRunning: Bool {
        guard let tap, runLoopSource != nil else { return false }
        return CFMachPortIsValid(tap) && CGEvent.tapIsEnabled(tap: tap)
    }

    init(
        permission: AccessibilityPermissionChecking = AccessibilityPermission(),
        inputAllowed: @escaping InputAllowed,
        log: Log,
        diagnosticThrottle: WheelChordDiagnosticThrottle = .init(),
        runLoop: CFRunLoop = CFRunLoopGetMain()
    ) {
        self.permission = permission
        self.inputAllowed = inputAllowed
        self.log = log
        self.diagnosticThrottle = diagnosticThrottle
        self.runLoop = runLoop
    }

    // The owner's monitor = nil can release this object while that property
    // has an exclusive write. Final destruction must not call onClear back
    // into the owner; explicit stop() still performs normal control cleanup.
    // Found and fixed by GPT-6.1 Sol.
    deinit { invalidateEventTap() }

    func start() throws {
        if tap != nil || runLoopSource != nil {
            guard !isRunning else { return }
            stop()
        }
        guard permission.isTrusted else {
            throw InputTransportError.accessibilityPermissionMissing
        }
        let mask = CGEventMask(1 << CGEventType.scrollWheel.rawValue)
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let monitor = Unmanaged<ScrollWheelChordMonitor>
                    .fromOpaque(refcon)
                    .takeUnretainedValue()
                return monitor.handle(type: type, event: event)
            },
            userInfo: context
        ), let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0) else {
            throw InputTransportError.eventTapCreationFailed
        }

        CFRunLoopAddSource(runLoop, source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        tap = port
        runLoopSource = source
        log.info("wheel-chord event tap started")
    }

    func stop() {
        clearAll()
        invalidateEventTap()
    }

    /// Extraction of existing stop() resource cleanup, now also used by
    /// callback-free final destruction. — GPT-6.1 Sol
    private func invalidateEventTap() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(runLoop, runLoopSource, .commonModes)
        }
        tap = nil
        runLoopSource = nil
    }

    func setActive(
        _ control: WheelChordControl?,
        for source: MouseSource,
        inputTime: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) {
        guard let control else {
            finishHold(for: source, inputTime: inputTime)
            return
        }
        // Repeated F20/readiness for this one stage hold must not reset its
        // wheel progress or restore Eyes after an intentional adjacent toggle.
        if control == .vsCodeStageRange, state.activeControl(for: source) == control { return }
        if state.activeControl(for: source) != control { onClear?(source, control) }
        state.setActive(control, for: source)
        onControlChange?(source, control, inputTime)
        diagnosticThrottle.reset(source: source)
        emitDiagnostic(
            source: source,
            message: "\(controlLabel(control, source: source)) ARMED · 0 RATCHETS"
        )
    }

    /// Preserves the exact top-level control on release so an old command
    /// cannot finish a newer hold from the same mouse source.
    func handle(_ command: WheelChordCommand, inputTime: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        switch command.phase {
        case .press:
            setActive(command.control, for: command.source, inputTime: inputTime)
        case .release:
            finishHold(command.control, for: command.source, inputTime: inputTime)
        }
    }

    func handle(_ command: YouTubeVolumeModifierCommand) {
        let release = state.setYouTubeVolumeModifierActive(
            command.phase == .press,
            for: command.source
        )
        onYouTubeVolumeModifierChange?(command.source)
        if let release {
            onYouTubeVolumeModifierRelease?(release)
        }
    }

    private func finishHold(
        _ expectedControl: WheelChordControl? = nil,
        for source: MouseSource,
        inputTime: TimeInterval
    ) {
        guard let release = state.release(expectedControl, for: source) else { return }
        diagnosticThrottle.reset(source: source)
        log.info("\(controlLabel(release.control, source: source)) released")
        onRelease?(release, inputTime)
        if release.control == .youtubeScrub { onYouTubeVolumeModifierChange?(source) }
    }

    func clear(source: MouseSource) {
        onClear?(source, nil)
        state.clear(source: source)
        diagnosticThrottle.reset(source: source)
    }

    func clearAll() {
        for source in MouseSource.allCases { onClear?(source, nil) }
        state.clearAll()
        diagnosticThrottle.resetAll()
    }

    func activeControl(for source: MouseSource) -> WheelChordControl? {
        state.activeControl(for: source)
    }

    func didObserveWheelInput(_ control: WheelChordControl, for source: MouseSource) -> Bool {
        state.didObserveWheelInput(control, for: source)
    }

    func isYouTubeVolumeModifierActive(for source: MouseSource) -> Bool {
        state.isYouTubeVolumeModifierActive(for: source)
    }

    func isYouTubeForwardVolumeModifierActive(for source: MouseSource) -> Bool {
        state.isYouTubeForwardVolumeModifierActive(for: source)
    }

    func setYouTubeFollowupVolumeArmed(_ armed: Bool, for source: MouseSource) {
        let wasActive = state.isYouTubeVolumeModifierActive(for: source)
        state.setYouTubeFollowupVolumeArmed(armed, for: source)
        if wasActive != state.isYouTubeVolumeModifierActive(for: source) {
            onYouTubeVolumeModifierChange?(source)
        }
    }

    func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            log.notice("wheel-chord event tap was disabled by macOS; re-enabled")
            return Unmanaged.passUnretained(event)
        }
        guard type == .scrollWheel, inputAllowed() else {
            return Unmanaged.passUnretained(event)
        }

        let lineDelta = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
        let pointDelta = event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
        let fixedPointDelta = event.getIntegerValueField(.scrollWheelEventFixedPtDeltaAxis1)
        let delta = WheelChordDirection.effectiveVerticalDelta(
            lineDelta: lineDelta,
            pointDelta: pointDelta,
            fixedPointDelta: fixedPointDelta
        )
        let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        let scrollPhase = event.getIntegerValueField(.scrollWheelEventScrollPhase)
        let momentumPhase = event.getIntegerValueField(.scrollWheelEventMomentumPhase)
        let stagePreviewSource = state.soleActiveChord.flatMap { chord in
            isStagePreviewNavigationActive?(chord.source) == true ? chord.source : nil
        }
        let previousVolumeSources = Set(MouseSource.allCases.filter { state.isYouTubeVolumeModifierActive(for: $0) })
        let routing = state.route(
            verticalDelta: delta,
            isContinuous: isContinuous,
            scrollPhase: scrollPhase,
            momentumPhase: momentumPhase,
            stagePreviewSource: stagePreviewSource
        )
        // Restore speed before dispatch. A filtered duplicate is still movement
        // in the current seek burst. Ignore zero deltas even after prior scrolls.
        let seekSource: MouseSource?
        switch routing {
        case .consume(let step), .consumeDebounced(let step):
            seekSource = step.control == .youtubeScrub ? step.source : nil
        default:
            seekSource = nil
        }
        for source in MouseSource.allCases where delta != 0 && source.isPhysicalAdapter
            && state.didObserveWheelInput(.youtubeScrub, for: source) {
            // The first scroll activates the armed follow-up before dispatch,
            // so speed stops and the existing HUD updates together. — GPT-6.1 Sol
            if !previousVolumeSources.contains(source), state.isYouTubeVolumeModifierActive(for: source) {
                onYouTubeVolumeModifierChange?(source)
            }
            onYouTubeScrubWheelInput?(source, seekSource == source)
        }
        switch routing {
        case .passThrough:
            if let active = state.soleActiveChord,
               delta != 0 || scrollPhase != 0 || momentumPhase != 0 {
                emitWheelDiagnostic(
                    source: active.source,
                    message: "\(controlLabel(active.control, source: active.source)) · "
                        + rawSummary(
                            line: lineDelta,
                            point: pointDelta,
                            fixed: fixedPointDelta,
                            continuous: isContinuous,
                            scrollPhase: scrollPhase,
                            momentumPhase: momentumPhase
                        )
                        + " · PASSED THROUGH"
                )
            }
            return Unmanaged.passUnretained(event)
        case .consumeAmbiguous:
            for source in MouseSource.allCases where state.activeControl(for: source) != nil {
                onProblem?(source, "Release one mouse control before using the wheel")
            }
            return nil
        case .consumeInactiveDirection(let step):
            emitWheelDiagnostic(
                source: step.source,
                message: "\(controlLabel(step.control, source: step.source)) · "
                    + "\(ratchetCountLabel(step.detentCount)) · "
                    + rawSummary(
                        line: lineDelta,
                        point: pointDelta,
                        fixed: fixedPointDelta,
                        continuous: isContinuous,
                        scrollPhase: scrollPhase,
                        momentumPhase: momentumPhase
                    )
                    + " · \(step.direction == .up ? "UP" : "DOWN") "
                    + "CONSUMED · WHEEL DOWN REQUIRED"
            )
            return nil
        case .consumeAfterFirstHoldAction(let step):
            emitWheelDiagnostic(
                source: step.source,
                message: "\(controlLabel(step.control, source: step.source)) · "
                    + "\(ratchetCountLabel(step.detentCount)) · "
                    + rawSummary(
                        line: lineDelta,
                        point: pointDelta,
                        fixed: fixedPointDelta,
                        continuous: isContinuous,
                        scrollPhase: scrollPhase,
                        momentumPhase: momentumPhase
                    )
                    + " · \(step.direction == .up ? "UP" : "DOWN") "
                    + "CONSUMED · HOLD ALREADY ACTED"
            )
            return nil
        case .consumeDebounced(let step):
            emitWheelDiagnostic(
                source: step.source,
                message: "\(controlLabel(step.control, source: step.source)) · "
                    + "\(ratchetCountLabel(step.detentCount)) · "
                    + rawSummary(
                        line: lineDelta,
                        point: pointDelta,
                        fixed: fixedPointDelta,
                        continuous: isContinuous,
                        scrollPhase: scrollPhase,
                        momentumPhase: momentumPhase
                    )
                    + " · \(step.direction == .up ? "UP" : "DOWN") "
                    + "CONSUMED · DUPLICATE BURST"
            )
            return nil
        case .consume(let step):
            let routed = onStep?(step, event.timestamp) == true
            emitWheelDiagnostic(
                source: step.source,
                message: "\(controlLabel(step.control, source: step.source)) · "
                    + "\(ratchetCountLabel(step.detentCount)) · "
                    + rawSummary(
                        line: lineDelta,
                        point: pointDelta,
                        fixed: fixedPointDelta,
                        continuous: isContinuous,
                        scrollPhase: scrollPhase,
                        momentumPhase: momentumPhase
                    )
                    + " · \(step.direction == .up ? "UP" : "DOWN") "
                    + (routed ? "CONSUMED + ROUTED" : "ROUTE FAILED")
            )
            guard routed else {
                onProblem?(step.source, "\(step.control.actionTitle) wheel action could not be performed")
                return nil
            }
            return nil
        }
    }

    private func emitWheelDiagnostic(source: MouseSource, message: String) {
        guard diagnosticThrottle.shouldEmit(for: source) else { return }
        emitDiagnostic(source: source, message: message)
    }

    private func emitDiagnostic(source: MouseSource, message: String) {
        log.info("diagnostic: \(source.displayName): \(message)")
        onDiagnostic?(source, message)
    }

    private func controlLabel(
        _ control: WheelChordControl,
        source: MouseSource
    ) -> String {
        let cell = control.diagnosticCell
        let printed = cell.printedSide(on: source) ?? cell.rawValue
        return "\(control.actionTitle.uppercased()) B\(printed)"
    }

    private func ratchetCountLabel(_ count: Int) -> String {
        "\(count) \(count == 1 ? "RATCHET" : "RATCHETS")"
    }

    private func rawSummary(
        line: Int64,
        point: Int64,
        fixed: Int64,
        continuous: Bool,
        scrollPhase: Int64,
        momentumPhase: Int64
    ) -> String {
        "L\(line) P\(point) F\(fixed) C\(continuous ? 1 : 0) PH\(scrollPhase)/\(momentumPhase)"
    }

    static func horizontalWheelDelta(
        _ direction: WheelChordDirection,
        linesPerRatchet: Int
    ) -> Int32? {
        guard AppConfiguration.InputConfiguration.horizontalScrollLinesPerRatchetRange.contains(
            linesPerRatchet
        ) else {
            return nil
        }
        return direction.horizontalWheelDelta * Int32(linesPerRatchet)
    }

    static func postHorizontalWheel(
        _ direction: WheelChordDirection,
        linesPerRatchet: Int
    ) -> Bool {
        guard let horizontalDelta = horizontalWheelDelta(
            direction,
            linesPerRatchet: linesPerRatchet
        ) else {
            return false
        }
        guard let source = CGEventSource(stateID: .hidSystemState),
              let event = CGEvent(
                scrollWheelEvent2Source: source,
                units: .line,
                wheelCount: 2,
                wheel1: 0,
                wheel2: horizontalDelta,
                wheel3: 0
              ) else {
            return false
        }
        event.post(tap: .cghidEventTap)
        return true
    }
}
