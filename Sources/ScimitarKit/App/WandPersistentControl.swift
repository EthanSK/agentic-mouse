import Foundation
import CoreFoundation

/// A parked outline and a separate native press/release lifecycle. The wand
/// never fabricates Corsair input: it uses the same coordinator under its own source.
public struct WandPersistentCommand: Equatable {
    /// `activate` is a HUD button tap on the outlined card. `choose` is the
    /// release of a HUD button hold on it: the same action, except a wheel card
    /// enters dotted mode and home Switch App is armed for the next hold.
    /// `toggleReview` is the receiver's short HUD button double click while a review
    /// mode is selected: it flips Review changes ⇄ Stage files and nothing else.
    public enum Phase: String { case open, appSpecific, hover, navigate, qualify, motion, park, press, release, activate, choose, dismiss, exitReview, toggleReview }
    public let phase: Phase
    public let id: String
    public let sequence: Int
    public let offset: WandAngularOffset
    /// Cumulative normal HIGH mouse output for this held gesture. Only Switch App uses it.
    public let mouseX: Double?
    /// Only the Receiver knows whether both physical buttons are still down.
    /// A parked HUD, a held virtual button and a dedicated key cannot opt in.
    public struct GesturePair: Equatable {
        public let run: Int
        public let sent: TimeInterval
        public init(run: Int, sent: TimeInterval) { self.run = run; self.sent = sent }
    }
    public let gesturePair: GesturePair?
    /// Acknowledges exactly the adjustable card the user just let go of.
    /// Old Receivers and the off trial keep the original dotted lock.
    public let resumeAdjustment: String?
    public static let maximumMouseX: Double = 7_200_000
    public init(_ phase: Phase, id: String, sequence: Int = 0, x: Double = 0, y: Double = 0, mouseX: Double? = nil, resumeAdjustment:String? = nil, gesturePair:GesturePair? = nil) {
        self.phase = phase; self.id = id; self.sequence = sequence
        self.offset = .init(x:x,y:y)
        self.mouseX = mouseX
        self.resumeAdjustment = resumeAdjustment
        self.gesturePair = gesturePair
    }
    public static func decodeIfPresent(_ data: Data) throws -> Self? {
        guard let value = try? JSONSerialization.jsonObject(with:data) as? [String:Any],
              value["command"] as? String == "agentic_mouse_wand_control" else { return nil }
        guard data.count <= 512, Set(value.keys).isSubset(of:["command","version","phase","id","seq","x","y","mouseX","resumeAdjustment","gestureRun","gestureSent"]),
              let v = value["version"] as? NSNumber, CFGetTypeID(v) != CFBooleanGetTypeID(), v.doubleValue == 1,
              let phase = Phase(rawValue:value["phase"] as? String ?? ""),
              let id = value["id"] as? String, WandSelectionCommand.isValidGestureIdentifier(id),
              let seq = value["seq"] as? NSNumber, CFGetTypeID(seq) != CFBooleanGetTypeID(),
              seq.doubleValue >= 0, seq.doubleValue <= Double(Int32.max), seq.doubleValue.rounded() == seq.doubleValue
        else { throw WandSelectionCommandError.invalidField("persistent control") }
        func number(_ key: String) throws -> Double {
            guard let raw = value[key] else { return 0 }
            guard let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(), n.doubleValue.isFinite,
                  abs(n.doubleValue) <= 7200 else { throw WandSelectionCommandError.invalidField(key) }
            return n.doubleValue
        }
        var mouseX: Double?
        if let raw=value["mouseX"] {
            guard phase == .motion, let n=raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
                  n.doubleValue.isFinite, abs(n.doubleValue) <= maximumMouseX
            else { throw WandSelectionCommandError.invalidField("mouseX") }
            mouseX=n.doubleValue
        }
        var pair: GesturePair?
        if value["gestureRun"] != nil || value["gestureSent"] != nil {
            guard phase == .navigate || phase == .motion,
                  let run = value["gestureRun"] as? NSNumber, CFGetTypeID(run) != CFBooleanGetTypeID(),
                  (1...Double(Int32.max)).contains(run.doubleValue), run.doubleValue.rounded() == run.doubleValue,
                  let sent = value["gestureSent"] as? NSNumber, CFGetTypeID(sent) != CFBooleanGetTypeID(),
                  sent.doubleValue.isFinite, sent.doubleValue >= 0
            else { throw WandSelectionCommandError.invalidField("gestureRun") }
            pair = .init(run: run.intValue, sent: sent.doubleValue)
        }
        let resume=value["resumeAdjustment"] as? String
        if value["resumeAdjustment"] != nil {
            guard phase == .hover,let resume,WandSelectionCommand.isValidGestureIdentifier(resume)
            else {throw WandSelectionCommandError.invalidField("resumeAdjustment")}
        }
        return try .init(phase,id:id,sequence:seq.intValue,x:number("x"),y:number("y"),mouseX:mouseX,resumeAdjustment:resume,gesturePair:pair)
    }
}

/// The wand's three buttons (Ethan, 2026-10-30): the HUD button (previously
/// "Middle"), the mouse button (previously "Bottom") and the speech button
/// (previously "Top"); double-clicking the speech button was "double Top".
/// The receiver's wire phases below keep their names.
///
/// Ethan's wand HUD ("hotbar"; he calls its cards widgets, wedges or menu
/// triggers), final 2026-10-29 rules:
///
/// * Holding the HUD button shows the HUD and moves the outline; releasing uses the
///   outlined card. How the HUD was opened decides what happens next
///   (2026-12-23). Hold from closed, steer to a one-press card, release: it
///   acts once and the HUD goes away. Hold from closed and release on the
///   centre: the HUD stays open, and one-press cards then repeat until a
///   double click. Both HUD keys (home and Current app) work this way. This
///   replaces the 2026-10-30 rule only for that opening hold. A card that
///   opens a page (submenu, app page, Back) enters it once and stays open in
///   wedge selection: unheld motion moves the outline and never operates a card.
/// * Adjustable cards (Zoom, Volume, Spaces, Mission Control, ...) are held
///   only. Ethan: "if it's something that requires like swipes of the wand,
///   then let's make it so it only is registering my action while I'm
///   holding the HUD button down. And then when I release it, it stops."
///   Holding the HUD button on one adjusts it at once along its own axis; a click or
///   a still held release selects it (dots). While dotted and the HUD button is up,
///   wand motion does nothing, so the wand can be reset; the next hold
///   adjusts it again with a listening glow; a tap leaves dotted mode. The
///   card's press is only sent with the first actual step and is released
///   with the HUD button, so a hold without movement never fires its click action.
///   Values (Zoom, Volume, Brightness, Speed, Effort) step continuously;
///   one-action controls (Mission Control, Spaces, Pin) act once per quick
///   swipe and re-arm after the wand settles, only while held.
/// * Home YouTube −5s (Ethan, 2026-12-31): "once active stays selected until
///   we click off". The first click or still hold rewinds once and selects it;
///   a hold that slides seeks in five-second steps and selects it too. While
///   selected, free motion and touch never move the outline, a hold scrubs,
///   a still hold does nothing, and a short click only lets go.
/// * Switch App is Ethan's exception. A tap switches once. The hold that
///   opens the HUD from closed only aims. In an already open home HUD, a
///   fresh hold on Switch App (also after aiming away and back, or Back)
///   chooses apps: Command goes down with its first step or once the hold
///   qualifies, left/right steps directly, release switches and closes.
/// * The outer layer (`WandOuterLayer`) holds ordinary one-press quick
///   actions one reach further out on their parent's wedge.
/// * Time alone never acts, and lost or late datagrams never act on a new
///   page: terminals carry their own identity, a new unheld stream or press
///   finishes a held gesture whose park was lost, and a held press with no
///   telemetry for a second is released.
/// * Ordinary actions no longer hide the HUD, so the journey bookmark
///   (`WandJourneyBookmark`) is only taken when Screenshot parks it, which
///   happens on home. Double-click dismissal, lock and teardown forget it.
///
/// | HUD state                 | HUD button up (unheld)     | HUD button held                      |
/// |---------------------------|----------------------------|--------------------------------------|
/// | opened by this hold       | (not open yet)             | aims; release acts once and closes   |
/// | wedge selection, ordinary | moves the outline          | aims; release uses the card          |
/// | wedge selection, wheel    | moves the outline          | adjusts it; release stops            |
/// | dotted (selected) wheel   | nothing (reset the wand)   | adjusts it with a listening glow     |
/// | open home, on Switch App  | moves the outline          | chooses apps; release switches       |
public final class WandPersistentController {
    public var nearestOnReach = true
    public static let followUpLinger: TimeInterval = 2
    /// Unit conversion, not a second sensitivity curve: at the reference HIGH
    /// gain, the existing seven-degree detent spans 604.8 mouse counts. The
    /// receiver owns Ethan's live mouse gain/response and excludes the mouse button's LOW lane.
    private static let switchAppReferenceGain: Double = 86.4
    /// Ethan: "the sensitivity of switching app is not fast enough" and it
    /// should "correlate with overall sensitivity". HIGH mouse counts already
    /// carry the receiver's live gain; this fixed 1.5x chooser boost keeps that
    /// single setting in charge without speeding up the pointer or HUD aiming.
    private static let switchAppSensitivity: Double = 1.5
    /// Ethan wants shorter wrist travel between cards. Scale each new step
    /// only while choosing. Scaling the absolute offset would jump on a settings
    /// change and scaling every gesture would also speed up Zoom and Switch App.
    private var aimScale = 1.0
    public func setHUDAimPercent(_ percent: Int) {
        guard (50...200).contains(percent) else { return }
        aimScale = Double(percent) / 100
    }

    public var onAdjustStep: ((WheelChordDirection)->Bool)?
    /// Lets a held one-action wheel control act again after a fresh swipe.
    public var onAdjustRearm: (()->Void)?
    public var onDirectionalStep: ((WandDirectionalStep)->Bool)?
    // Ethan wants a green blip when the outline actually changes item.
    // The navigator owns the result, including fan-outs and dead zones.
    public var onHighlight: ((String, Int) -> Void)?
    private var lastHighlight: TimeInterval?
    public var onUse: ((PhysicalCell, Bool)->Void)?
    // The outline under the button at release owns this action. Motion
    // from the next free hover must not redirect a delayed tap or Close.
    private var releaseTarget: (cell:PhysicalCell,generation:UInt64)?
    public var onSwitchAppStep: ((WheelChordDirection)->Bool)?
    /// Home is about to open for a press whose tap would switch app. Called
    /// first, so the HUD's very first frame can already show which app.
    public var onWillOpenHome: (()->Void)?
    /// A tap from closed has just asked macOS to switch app.
    public var onQuickSwitch: (()->Void)?
    public var appGestures: ((AppSpecificTarget) -> [WandGestureBinding])?
    public var sendGesture: ((AppSpecificTarget, WandGestureAction) -> Bool)?
    public var gestureFeedback: ((ModeHUDFeedback) -> Void)?

    /// Don't let a change of app turn a half-stroke into someone else's command.
    public func cancelAppGestures() {
        guard hold?.gesture != nil else { return }
        hold?.gesture = nil
        hold?.consumedGesture = true
    }

    private struct Gesture {
        let app: AppSpecificTarget
        let bindings: [WandGestureBinding]
        var recognizer = WandAppGestureRecognizer()
        // Count is per action. Remember any successful send through a regrip
        // or a subsequent refused command, for this opening hold only.
        var didSend = false
        var run: Int?
        var lastID: String?
        var count = 0
    }
    public var onContext: ((Bool)->Void)?
    private let target: WandModeControlling
    private let scheduler: TickScheduler
    private let clock: MonotonicClock
    private let allowed: ()->Bool
    private struct Hold {
        let id:String
        var sequence:Int
        var last:WandAngularOffset = .zero
        var received:TimeInterval
        var navigation:WandRadialNavigator?
        var passiveNavigation=false
        var gesture: Gesture?
        var consumedGesture = false
        var overMomentaryCard=false
        // A fresh press owns the selected 2× immediately. Crossing it on
        // the way to YouTube Volume still works. On that reach, capture only
        // after a qualified hold settles, never on the first crossing.
        var ownsMomentaryCard=false
        var momentarySample: TimeInterval?
        var restingAt: WandAngularOffset?
        var restingSamples=0

        mutating func trackMomentaryRest() {
            guard overMomentaryCard, qualified else {
                restingAt=nil;restingSamples=0;return
            }
            if let rest=restingAt, hypot(last.x-rest.x,last.y-rest.y) < 0.12 {
                restingSamples += 1
                if restingSamples >= 2 { ownsMomentaryCard=true }
            } else {
                restingAt=last;restingSamples=0
            }
        }
        var qualified=false
        var directional:WandDirectionalAdjustment?
        let cell:PhysicalCell
        let pageGeneration:UInt64
        /// A held adjustment (wheel card) or the held Switch App chooser.
        var adjusting=false
        /// The wheel control being adjusted; nil for the Switch App chooser.
        var control:WheelChordControl?
        /// The card's press (or Command) has been sent; released with the HUD button.
        var pressed=false
        /// Started on a dotted card: release keeps it dotted.
        var fromDotted=false
        /// The receiver's mouse-button-held `press`/`release` lane: pressed at once,
        /// ended by `release`, never followed by activate/choose.
        var legacy=false
        var tracker = WandAdjustDetentTracker()
        /// One-action controls (Mission Control, Spaces, Pin): swipe, settle, swipe.
        var swipe = WandSwipeDetector()
        var sentSteps=0
        var netSteps=0
        var lastStepWasUp:Bool?
        enum SwitchMetric { case angle, mouse }
        var switchMetric:SwitchMetric?
        var lastMouseX:Double?
        var held:Bool { !passiveNavigation }
        var aimEscapeAxis: WandAdjustAxis? {
            if adjusting { return control?.wandAxis ?? .horizontal }
            return nil
        }
    }
    /// The selected (dotted) card. Nothing is pressed while it waits.
    private struct ArmedCard: Equatable {
        let cell:PhysicalCell
        // The centre and directional controls don't have a mouse wheel.
        var locksAim: Bool {
            control != nil || cell == .wandLevels || cell == .wandArrows
                || cell == .wandYouTubeVolume || cell == .youtubeScrubWheelControl
        }
        let control:WheelChordControl?
        let pageGeneration:UInt64
    }
    /// A held gesture that ended without any step: its activate (tap) or
    /// choose (held release) decides what the card does.
    private struct PendingTerminal {
        let card:ArmedCard
        let fromDotted:Bool
    }
    private var hold:Hold?
    private var armed:ArmedCard?
    private var pending:PendingTerminal?
    /// A held gesture that already operated its card: its activate/choose is done.
    private var consumeNextTerminal=false
    /// The next press is the one that opened the HUD from closed: it aims.
    private var openingPress=false
    /// The current or last gesture opened the HUD from closed. A quick tap
    /// like that on home Switch App is the fast app switch, so it still
    /// hides the HUD it only flashed; nothing was chosen from an open HUD.
    private var gestureOpenedHUD=false
    /// The opening hold still owes its release. Its first terminal takes this,
    /// so a later release whose own press was lost can never close a HUD that
    /// Ethan deliberately left open.
    /// Ethan usually follows Select All with Space. A released opening
    /// hold should act once and leave him on the same card for that next step.
    /// The same rule drives the tiny arc and the action, including Utility.
    public var keepFollowUpsOpen = false
    public var showingFollowUps: Bool { keepFollowUpsOpen && openingHoldUnfinished && isOpen }
    private var openingHoldUnfinished=false
    /// Home is open for a press that has not ended, so a tap still switches
    /// app wherever the outline is. False once that press has been used.
    public var openingTapSwitchesApp: Bool {
        isOpen && target.isWandHome && (openingPress || (gestureOpenedHUD && openingHoldUnfinished))
    }
    /// The opening press reopened a remembered submenu: its tap only showed
    /// it, so a double click from closed still dismisses without acting.
    private var tapOnlyReopened=false
    private var concealedUntil:TimeInterval?
    /// The submenu an ordinary action hid; the next open returns there.
    /// Double-click dismissal, lock and teardown forget it.
    private var journeyBookmark:WandJourneyBookmark?
    private var lastFinished:String?
    /// The last applied review toggle; a duplicate datagram never flips back.
    private var recentReviewToggles:[String]=[]
    private var selected:PhysicalCell = .switchApp
    private var ownsHUD=false
    // Screenshot aiming outlives the hidden HUD; keep its receiver lease fresh.
    private var screenshotInteractionActive=false
    /// The Keys page generation on which a repeatable key kept the HUD open.
    private var repeatKeysGeneration:UInt64?
    /// Ethan's "Double-click to exit" reminder: only while an open Keys page is
    /// repeating keys. Any page change, close or reopen ends it.
    public var repeatKeysHintVisible:Bool {
        guard isOpen, let generation=repeatKeysGeneration else { return false }
        return target.page == .keys && !target.isWandHome && target.pageGeneration == generation
    }
    public private(set) var pinnedReviewCell: PhysicalCell?
    public var selectedReviewMode: String? {
        // Normal pointer reports carry context too. Ask macOS about the
        // editor only when a review selection could be active.
        guard let mode = pinnedReviewCell?.wandReviewMode, target.wandReviewAvailable else { return nil }
        return mode
    }
    public func clearReviewSelection() { pinnedReviewCell=nil;target.setWandReviewSelection(nil);if !isOpen && concealedUntil == nil {scheduler.stop()};onContext?(isOpen) }
    public var isOpen:Bool { ownsHUD && target.isActive }
    /// The selected (dotted) card, or armed Switch App.
    public private(set) var releasedAdjustmentID:String?
    private var adjustedOnHold=false
    public var armedCell:PhysicalCell? { isOpen ? armed?.cell : nil }
    /// True while a completed action's HUD is hidden and its mode lingers.
    public var isConcealed:Bool { concealedUntil != nil }
    public var reviewMode: String? {
        guard isOpen, target.isWandHome, let current = hold, current.navigation == nil, !current.adjusting,
              let mode = current.cell.wandReviewMode,
              target.wandRadialLayout.contains(current.cell) else { return nil }
        return mode
    }
    public var focusedCell:PhysicalCell? { isOpen ? target.pointerFocus?.cell ?? selected : nil }
    /// True only while a real HUD button hold is choosing apps on home Switch App.
    /// Derived, never stored, so aiming, armed-but-unheld Switch App, wheel
    /// cards, child pages (cell 11 is Zoom there), dismiss, lock, page change
    /// and stale telemetry all read false.
    public var switchAppAdjusting:Bool {
        guard isOpen, allowed(), target.isWandHome, let current=hold,
              current.adjusting, current.control == nil, current.navigation == nil,
              current.cell == .switchApp, target.pageGeneration == current.pageGeneration,
              clock.now-current.received <= 1 else { return false }
        return true
    }
    public init(target:WandModeControlling,scheduler:TickScheduler,clock:MonotonicClock,
                allowed:@escaping ()->Bool = {true}) {
        self.target=target;self.scheduler=scheduler;self.clock=clock;self.allowed=allowed
    }
    private func clearGesture() {
        adjustedOnHold=false;releasedAdjustmentID=nil
        if hold?.overMomentaryCard == true {target.setWandHeldCard(nil,at:clock.now)}
        releaseTarget=nil;hold=nil;armed=nil;pending=nil;consumeNextTerminal=false;openingPress=false;gestureOpenedHUD=false;openingHoldUnfinished=false;tapOnlyReopened=false
    }
    public func reset(reason:ModePickerExitReason = .shuttingDown) {
        pinnedReviewCell=nil;target.setWandReviewSelection(nil)
        clearGesture();concealedUntil=nil;ownsHUD=false;screenshotInteractionActive=false;repeatKeysGeneration=nil;journeyBookmark=nil;scheduler.stop()
        if target.isActive {target.exit(reason:reason)}
        onContext?(false)
    }
    private func dismissHUD() {
        releaseHeldPress();clearGesture();ownsHUD=false;repeatKeysGeneration=nil;journeyBookmark=nil
        if target.isActive {target.exit(reason:.userRequested)}
        if pinnedReviewCell == nil && !screenshotInteractionActive {scheduler.stop()} else {startWatchdog()}
    }

    public func handle(_ command:WandPersistentCommand) {
        handle(command, received: clock.now)
    }

    public func handle(_ command:WandPersistentCommand, received:TimeInterval) {
        guard allowed() else {reset(reason:.systemSleep);return}
        if ownsHUD && !target.isActive {ownsHUD=false;clearGesture();if pinnedReviewCell == nil && !screenshotInteractionActive {scheduler.stop()}}
        defer {onContext?(isOpen)}
        if [.open,.appSpecific,.navigate,.press,.dismiss].contains(command.phase) {
            adjustedOnHold=false;releasedAdjustmentID=nil
        }
        // Ethan's double click while in review mode: switch to the other mode.
        if command.phase == .toggleReview {
            toggleReview(id:command.id)
            return
        }
        if concealedUntil != nil {
            switch command.phase {
            case .open, .appSpecific, .exitReview: finishConcealment()
            case .navigate, .press:
                // The receiver had not yet seen the close: this hold opens a
                // fresh HUD rather than steering the hidden one.
                finishConcealment();openHome();openingPress=true
            case .dismiss:
                // Ethan's double click dismisses properly: the next open starts at home.
                journeyBookmark=nil
                return
            case .hover, .qualify, .motion, .park, .release, .activate, .choose, .toggleReview:
                // Already hidden. Stale input from the finished hold never acts.
                return
            }
        }
        // The HUD button exits the independent review lane without opening another HUD.
        if command.phase == .exitReview {
            clearReviewSelection();releaseHeldPress();clearGesture();ownsHUD=false;repeatKeysGeneration=nil
            if target.isActive {target.exit(reason:.userRequested)}
            scheduler.stop();onContext?(false);return
        }
        if command.phase == .dismiss {
            dismissHUD()
            return
        }
        // Only the very next navigate belongs to the press that opened the
        // HUD; anything else first means that press is already over.
        if [.hover,.activate,.choose,.press].contains(command.phase) {openingPress=false}
        if command.phase == .activate || command.phase == .choose {
            guard isOpen, command.id != lastFinished else {return}
            lastFinished=command.id
            // Ethan wants to move on from Copy / Paste without a separate
            // unlock. The HUD, not the Receiver, knows which control was used.
            // Tapping in the stay-open HUD and letting go after a hold both
            // finish a selection. Neither should trap the next touch.
            let page=target.pageGeneration
            releasedAdjustmentID=nil
            defer {
                let card=liveArmedCard()
                // Offering this ID lets the next touch unlock the card, so an
                // item that waits for a click must never publish one.
                if isOpen, page==target.pageGeneration,
                   adjustedOnHold || card?.locksAim == true,
                   card.map(waitsForClick) != true {
                    releasedAdjustmentID=command.id
                }
                adjustedOnHold=false
            }
            // Only a held release closes; a tap keeps its own existing rules.
            let closesAfterUse=command.phase == .choose && openingHoldUnfinished
            openingHoldUnfinished=false
            // A held gesture whose park datagram was lost ends here first.
            if let current=hold, current.held {hold=nil;endHold(current);guard isOpen else {return}}
            // Ethan: "tap hard ... pause, tap hard again" must quick-switch
            // and close both times. An opening tap can jolt the live outline
            // onto a neighbouring card, but the receiver's classified tap
            // still means Switch App. Do not delay aiming to hide the jolt:
            // a genuine hold's `choose` still uses its immediately live card.
            // A fresh hover can start while the release is in transit. Discard
            // that old navigator as well as using the item at button-up.
            if hold?.passiveNavigation == true { hold=nil }
            let released=releaseTarget
            releaseTarget=nil
            if let released, released.generation != target.pageGeneration { return }
            if command.phase == .activate, gestureOpenedHUD, target.isWandHome {
                consumeNextTerminal=false
                use(.switchApp,tap:true)
                return
            }
            // Ethan (2026-11-01): "if I'm holding it, it shouldn't" unlock.
            // An adjustment already used this press, even when it was brief
            // enough for the receiver to call its release a tap. Consume that
            // terminal first: adjusting and unlocking must never both happen.
            if consumeNextTerminal {consumeNextTerminal=false;pending=nil;return}
            // A plain tap still "delocks" the selected wedge. It also works
            // when its earlier navigation packet was lost, without pressing
            // the card again. This supersedes unlocking after a used step.
            if command.phase == .activate, let card=liveArmedCard(), card.locksAim {
                armed=nil;pending=nil;consumeNextTerminal=false;hold=nil
                keepOutline(after:card.cell,generation:card.pageGeneration)
                return
            }
            // Only a held release gets here. The first use already rewound, so
            // resting on the selected card keeps it without rewinding again.
            if let card=liveArmedCard(), waitsForClick(card) {
                showDotted(card)
                return
            }
            if let ended=pending {pending=nil;finishPending(ended,tap:command.phase == .activate);return}
            let cell=released?.cell ?? target.pointerFocus?.cell ?? selected
            guard target.wandRadialLayout.contains(cell) else { return }
            if target.isWandHome,cell.wandReviewMode != nil,target.wandReviewAvailable {
                pinnedReviewCell = pinnedReviewCell == cell ? nil : cell
                target.setWandReviewSelection(pinnedReviewCell)
                // Ethan calls these eyes mode and whole-file bang mode.
                hold=nil;armed=nil;ownsHUD=false
                if target.isActive {target.exit(reason:.userRequested)}
                startWatchdog();return
            }
            if tapOnlyReopened {
                tapOnlyReopened=false
                if command.phase == .activate {return}
            }
            use(cell, tap:command.phase == .activate, closesHUD:closesAfterUse)
            return
        }
        if command.phase == .appSpecific {
            // Ethan wants Home to change into Current app in place. Cancel
            // the old aim without choosing its last card. Release Command
            // if we already sent it, but never click a pending wheel card.
            let onHome = isOpen && target.isWandHome
            if let old = hold {
                lastFinished = old.id
                if onHome && old.pressed && old.control == nil && old.cell == .switchApp {
                    releasePress(old)
                }
            }
            clearGesture()
            if target.isActive && !onHome {target.exit(reason:.userRequested)}
            target.handle(.init(action:.openAppSpecific,source:.wand,physicalCell:.frontmostAppModeSelector,phase:.press),inputTime:clock.now)
            ownsHUD=target.isActive
            selected=WandSelectionController.startCell(for:target.page)
            if ownsHUD {openingPress=true;target.setPointerFocus(.init(cell:selected));startWatchdog()}
            return
        }
        if command.phase == .open {
            if !target.isActive {openHome();openingPress=true}
            ownsHUD=target.isActive
            if ownsHUD {startWatchdog()}
            return
        }
        // A physical press is the hold that shows the HUD, even if the
        // receiver still believed an earlier session was open.
        if !isOpen, command.phase == .navigate, command.id != lastFinished, hold?.id != command.id {openHome();openingPress=true}
        guard isOpen else {return}
        switch command.phase {
        case .hover:
            // Unheld wand motion. In wedge selection it aims (never operating
            // a card); on a dotted card it does nothing, so the wand resets.
            guard command.id != lastFinished else { return }
            if let current=hold, current.id == command.id { return }
            // `hover` only streams while the HUD button is up: a held gesture still
            // open here lost its park. Finish it as its park would have.
            if let current=hold, current.held {
                hold=nil;lastFinished=current.id
                endHold(current)
                guard isOpen else { break }
            }
            if let resume=command.resumeAdjustment, resume==releasedAdjustmentID {
                // Return to passive aiming. This must never itself perform an
                // action, re-send a wheel step or select a neighbouring card.
                releasedAdjustmentID=nil
                if let card=liveArmedCard(),card.locksAim {
                    armed=nil;keepOutline(after:card.cell,generation:card.pageGeneration)
                }
            }
            if let card=liveArmedCard(), card.locksAim {hold=nil;showDotted(card);break}
            selected=target.pointerFocus?.cell ?? selected
            hold=Hold(id:command.id,sequence:command.sequence,last:command.offset,received:clock.now,
                      navigation:WandRadialNavigator(layout:target.wandRadialLayout,start:selected),
                      passiveNavigation:true,cell:selected,pageGeneration:target.pageGeneration)
        case .navigate, .press:
            guard command.id != lastFinished else {return}
            if hold?.id == command.id {return}
            // An earlier gesture whose terminal never arrived does nothing more.
            releaseTarget=nil;pending=nil;consumeNextTerminal=false
            let opening=openingPress;openingPress=false
            gestureOpenedHUD=opening
            openingHoldUnfinished=opening
            if !opening {tapOnlyReopened=false}
            // A physical hold supersedes an unheld stream without operating it.
            if hold?.passiveNavigation == true { hold=nil }
            // A new physical press proves the old release was lost. A lost
            // aim holds nothing; a lost adjustment is let go first.
            if let stale=hold {
                hold=nil
                if stale.pressed {releasePress(stale)}
                if stale.overMomentaryCard {target.setWandHeldCard(nil,at:clock.now)}
            }
            selected=target.pointerFocus?.cell ?? selected
            if command.phase == .press, target.isWandHome, selectedReviewMode != nil, let pinned=pinnedReviewCell {selected=pinned}
            guard command.phase == .navigate else {
                let locked=liveArmedCard().flatMap { waitsForClick($0) ? $0 : nil }
                armed=nil
                if target.setWandHeldCard(selected,at:clock.now) {
                    var current=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                                     navigation:nil,cell:selected,pageGeneration:target.pageGeneration)
                    current.overMomentaryCard=true;current.ownsMomentaryCard=true
                    current.legacy=true;hold=current
                    break
                }
                if target.isWandHome, selected == .youtubeScrubWheelControl || selected == .wandYouTubeVolume {
                    var current=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                                     navigation:nil,cell:selected,pageGeneration:target.pageGeneration)
                    current.directional=WandDirectionalAdjustment(cell:selected,home:true,page:target.page)
                    if let locked, locked.cell == selected {armed=locked;current.fromDotted=true}
                    current.legacy=true;hold=current
                    if selected == .wandYouTubeVolume { showVolumeHold() }
                    break
                }
                // Operating the outlined card like a held mouse button: a
                // wheel card adjusts and Switch App chooses with motion.
                if target.isWandHome, selected == .switchApp {
                    var current=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                                     navigation:nil,cell:.switchApp,pageGeneration:target.pageGeneration)
                    current.adjusting=true;current.legacy=true
                    pressSwitchApp(&current);hold=current;showAdjustment(current)
                    break
                }
                if selected.wandReviewMode == nil, let control=target.wandAdjustableControl(for:selected) {
                    var current=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                                     navigation:nil,cell:selected,pageGeneration:target.pageGeneration)
                    current.adjusting=true;current.control=control;current.legacy=true
                    if pressCard(&current,control) {hold=current;showAdjustment(current)}
                    break
                }
                hold=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                          navigation:nil,cell:selected,pageGeneration:target.pageGeneration)
                if selected.wandReviewMode == nil {
                    target.handle(.init(action:.select,source:.wand,physicalCell:selected,phase:.press),inputTime:clock.now)
                    keepOutline(after:selected,generation:target.pageGeneration)
                }
                break
            }
            // Holding a dotted card listens and adjusts it.
            if let card=liveArmedCard(), let control=card.control {
                beginAdjust(command,cell:card.cell,control:control,fromDotted:true)
                break
            }
            if !opening, let adjustment=WandDirectionalAdjustment(cell:selected,home:target.isWandHome,page:target.page) {
                var current=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                                 navigation:nil,cell:selected,pageGeneration:target.pageGeneration)
                current.fromDotted=liveArmedCard()?.locksAim == true
                current.directional=adjustment
                hold=current
                if selected == .wandYouTubeVolume { showVolumeHold() }
                else { target.setPointerFocus(.init(cell:selected,isArmed:true)) }
                break
            }
            // Ethan: on an already open home HUD, a fresh hold on Switch App
            // chooses apps, also after aiming away and back or Back. The hold
            // that opened the HUD from closed only aims.
            if !opening, target.isWandHome, selected == .switchApp {
                armed=nil
                var current=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                                 navigation:nil,cell:.switchApp,pageGeneration:target.pageGeneration)
                current.adjusting=true;hold=current;showAdjustment(current)
                break
            }
            armed=nil
            // A held HUD button on an adjustable wheel card in wedge selection adjusts it.
            if !opening, let control=target.wandAdjustableControl(for:selected) {
                beginAdjust(command,cell:selected,control:control,fromDotted:false)
                break
            }
            var aiming=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                            navigation:WandRadialNavigator(layout:target.wandRadialLayout,start:selected),
                            cell:selected,pageGeneration:target.pageGeneration)
            if selected != .wandSpeed {aiming.overMomentaryCard=target.setWandHeldCard(selected,at:clock.now)}
            aiming.ownsMomentaryCard = !opening && (aiming.overMomentaryCard || (target.isWandHome && selected == .wandSpeed))
            if opening, let pair = command.gesturePair, let app = target.wandGestureApp,
               let bindings = appGestures?(app), !bindings.isEmpty {
                var gesture = Gesture(app: app, bindings: bindings, run: pair.run)
                if (0...0.16).contains(clock.now - pair.sent) {
                    _ = gesture.recognizer.move(to: .zero, at: pair.sent, bindings: bindings)
                }
                aiming.gesture = gesture
            }
            hold=aiming
        case .qualify:
            guard var current=hold, current.held, current.id == command.id, command.sequence > current.sequence else { return }
            if command.sequence - current.sequence != 1 { current.gesture?.recognizer.reset() }
            current.sequence=command.sequence;current.received=clock.now
            current.qualified=true
            if selected == .wandSpeed, current.navigation != nil {
                current.overMomentaryCard=target.setWandHeldCard(selected,at:clock.now)
            }
            if current.overMomentaryCard { current.momentarySample=received }
            // A held Switch App chooser opens the system switcher once the
            // hold qualifies; an aiming hold just keeps its heartbeat.
            if current.adjusting, current.control == nil, !current.pressed, target.isWandHome,
               target.pageGeneration == current.pageGeneration {
                pressSwitchApp(&current)
                showAdjustment(current)
            }
            hold=current
        case .motion:
            guard var current=hold,current.id == command.id,command.sequence > current.sequence else {return}
            if current.cell.wandReviewMode != nil && !target.wandRadialLayout.contains(current.cell) {
                hold=nil;target.setPointerFocus(.init(cell:target.wandRadialLayout.center ?? .switchApp));return
            }
            // The Receiver can be silent when the hand is still. A pause
            // on 2× also counts as settling, without a timer or a delayed
            // press. Use socket time so a slow redraw never locks a sweep.
            if current.overMomentaryCard, current.qualified, let prior=current.momentarySample,
               command.sequence-current.sequence == 1, (0.16...1).contains(received-prior) {
                current.ownsMomentaryCard=true
            }
            let contiguous = command.sequence == current.sequence + 1
            let dx=command.offset.x-current.last.x,dy=command.offset.y-current.last.y
            current.sequence=command.sequence;current.last=command.offset;current.received=clock.now
            // While 2× is down, consume movement and renew its heartbeat
            // without steering. Nothing is replayed on lift or recontact.
            if current.ownsMomentaryCard {
                hold=current
                return
            }
            if current.gesture != nil {
                trackAppGesture(command, contiguous: contiguous, hold: &current)
            }
            if current.consumedGesture { hold = current; return }
            // If the system switcher hasn't started, a predominantly vertical
            // stroke can still aim out of the centre. Never cancel an active
            // switch or steal an already committed slider/seek step.
            if current.navigation == nil, !current.qualified, !current.legacy, !current.pressed, !current.fromDotted,
               current.sentSteps == 0, let axis = current.aimEscapeAxis {
                let along = axis == .horizontal ? command.offset.x : command.offset.y
                let across = axis == .horizontal ? command.offset.y : command.offset.x
                if abs(across) >= WandSwipeDetector.swipeDegrees,
                   abs(across) > 2 * abs(along), abs(along) < WandSwipeDetector.swipeDegrees {
                    current.navigation=WandRadialNavigator(layout:target.wandRadialLayout,start:current.cell)
                    current.adjusting=false;current.control=nil;current.directional=nil
                }
            }
            if var direction=current.directional {
                guard target.pageGeneration == current.pageGeneration else {hold=nil;return}
                let steps=direction.move(dx:dx,dy:dy,received:received)
                current.directional=direction
                for step in steps {
                    // A failed action must not be reinterpreted as a click.
                    current.sentSteps += 1
                    current.netSteps += step.positive ? 1 : -1
                    current.lastStepWasUp = !step.positive
                    guard onDirectionalStep?(step) == true else { continue }
                    if current.cell == .wandArrows {
                        repeatKeysGeneration=current.pageGeneration
                    }
                    // Select on the step that worked, not on release, so a
                    // lost park cannot turn the next click into a rewind.
                    if afterUse(current.cell) == .staySelected {
                        armed=ArmedCard(cell:current.cell,control:nil,pageGeneration:current.pageGeneration)
                    }
                }
                target.setPointerFocus(.init(cell:current.cell,adjustment:.init(pull:direction.progress,
                    netSteps:current.netSteps,sentSteps:current.sentSteps,lastStepWasUp:current.lastStepWasUp,
                    isHorizontal:direction.isHorizontal,isHeld:true)))
                hold=current
                return
            }
            if var nav=current.navigation {
                // The wheel can change under a live hold (VS Code review cards
                // appear or disappear). Re-seat on the same card, never jump.
                let layout=target.wandRadialLayout
                if nav.layout != layout, let reseated=WandRadialNavigator(
                    layout:layout,start:layout.contains(selected) ? selected : layout.center ?? .switchApp) {
                    nav=reseated
                }
                let redirected = hold?.navigation == nil
                let previous = nav.focusedCell
                nav.nearestOnReach = nearestOnReach
                nav.apply(deltaX:(redirected ? command.offset.x:dx) * aimScale,
                          deltaY:(redirected ? command.offset.y:dy) * aimScale)
                current.navigation=nav;selected=nav.focusedCell
                if current.held {
                    current.overMomentaryCard=target.setWandHeldCard(selected == .wandSpeed && !current.qualified ? nil : selected,at:clock.now)
                    current.momentarySample=current.overMomentaryCard ? received : nil
                    current.trackMomentaryRest()
                }
                target.setPointerFocus(armedPresentation(nav.pointerFocus))
                if selected != previous, focusedCell == selected, !screenshotInteractionActive,
                   let onHighlight {
                    let now = clock.now
                    // Drop old frames and jitter. Never schedule a trailing
                    // flash or let feedback change selection or aim timing.
                    if (0...0.12).contains(now - received),
                       lastHighlight.map({ now - $0 >= 0.145 }) ?? true {
                        lastHighlight = now
                        onHighlight(command.id, command.sequence)
                    }
                }
            } else if current.adjusting, current.control == nil {
                guard target.pageGeneration == current.pageGeneration, target.isWandHome else {break}
                // The system switcher is horizontal: moving right selects the next app.
                let delta=switchAppDelta(command,angleDelta:dx,hold:&current)
                var steps=current.tracker.apply(deltaY:-delta)
                if !current.pressed, let first=steps.first {
                    // Command-Tab itself highlights the next app (a rightward
                    // step, `.physicalUp` here). Moving left first steps back
                    // past the current app to the last one.
                    pressSwitchApp(&current)
                    steps.removeFirst()
                    if first == .physicalDown {steps.insert(contentsOf:[.physicalDown,.physicalDown],at:0)}
                }
                for step in steps where current.pressed && onSwitchAppStep?(step.wheelDirection) == true {
                    current.sentSteps += 1;current.netSteps += step == .physicalUp ? 1 : -1
                    current.lastStepWasUp=step == .physicalUp
                }
                if target.isActive {showAdjustment(current)}
            } else if current.adjusting, let control=current.control {
                guard adjustable(current,control) else {break}
                // The control's own axis: left/right for Spaces, scrolling,
                // tabs and history; up/down for values.
                let travel=control.wandTravel(dx:dx,dy:dy)
                var directions:[(positive:Bool,rearm:Bool)]=[]
                if control.isWandSwipeAction {
                    if let positive=current.swipe.sample(travel:travel,now:clock.now) {directions=[(positive,true)]}
                } else {
                    directions=current.tracker.apply(deltaY:travel).map {($0 == .physicalDown,false)}
                }
                for step in directions {
                    if !current.pressed {
                        guard pressCard(&current,control) else {break}
                    }
                    if step.rearm {onAdjustRearm?()}
                    if onAdjustStep?(control.wandDirection(positive:step.positive)) == true {
                        current.sentSteps += 1;current.netSteps += step.positive ? -1 : 1
                        current.lastStepWasUp = !step.positive
                    }
                }
                if target.isActive, current.adjusting {showAdjustment(current)}
            }
            hold=current
        case .park, .release:
            guard let current=hold,current.id == command.id,command.sequence > current.sequence else {return}
            hold=nil;lastFinished=current.id
            if current.legacy, current.directional != nil {
                // Centre-button operation has no separate choose packet.
                // An unused hold on the inner YouTube wedge rewinds once.
                // On the selected wedge an unused press lets go instead, unless
                // the Receiver already qualified it as a real hold.
                let unused=command.phase == .release && current.sentSteps == 0
                let locked=liveArmedCard().flatMap { waitsForClick($0) ? $0 : nil }
                if let locked, !unused || current.qualified {
                    showDotted(locked)
                } else if locked != nil {
                    armed=nil
                    keepOutline(after:current.cell,generation:current.pageGeneration)
                } else if unused, current.cell == .youtubeScrubWheelControl,
                          target.pageGeneration == current.pageGeneration, target.isWandHome {
                    use(current.cell,tap:true)
                } else {keepOutline(after:current.cell,generation:current.pageGeneration)}
            } else {endHold(current)}
        case .open, .appSpecific, .activate, .choose, .dismiss, .exitReview, .toggleReview:break
        }
        if !target.isActive {ownsHUD=false;clearGesture();if pinnedReviewCell == nil && concealedUntil == nil && !screenshotInteractionActive {scheduler.stop()}}
    }

    private func trackAppGesture(_ command: WandPersistentCommand, contiguous: Bool, hold current: inout Hold) {
        guard var gesture = current.gesture else { return }
        guard current.pageGeneration == target.pageGeneration, target.wandGestureApp == gesture.app,
              current.navigation != nil else {
            current.gesture = nil
            current.consumedGesture = true
            return
        }
        defer { current.gesture = gesture }
        guard let pair = command.gesturePair, (0...0.16).contains(clock.now - pair.sent) else {
            gesture.recognizer.reset()
            gesture.run = nil
            return
        }
        if !contiguous || pair.run != gesture.run {
            gesture.recognizer.reset()
            gesture.run = pair.run
        }
        guard let binding = gesture.recognizer.move(to: command.offset, at: pair.sent, bindings: gesture.bindings),
              let action = binding.action else { return }
        if current.overMomentaryCard {
            target.setWandHeldCard(nil, at: clock.now)
            current.overMomentaryCard = false
        }
        // Once recognised, neither release may also choose an outlined card.
        // This applies on failure too. A refused command is never replayed.
        current.consumedGesture = true
        if gesture.lastID != action.id { gesture.lastID = action.id; gesture.count = 0 }
        if sendGesture?(gesture.app, action) == true {
            gesture.didSend = true
            gesture.count += 1
            let count = gesture.count == 1 ? "" : " ×\(gesture.count)"
            gestureFeedback?(.init(message: "\(action.title) sent\(count)", tone: .informational))
        } else {
            gestureFeedback?(.init(message: "Couldn’t send \(action.title)", tone: .notConfirmed))
        }
    }

    // MARK: Held gestures

    /// The HUD button went down on an adjustable card: listen. Nothing is pressed
    /// until the first actual step.
    private func beginAdjust(_ command:WandPersistentCommand,cell:PhysicalCell,control:WheelChordControl,fromDotted:Bool) {
        var current=Hold(id:command.id,sequence:command.sequence,received:clock.now,
                         navigation:nil,cell:cell,pageGeneration:target.pageGeneration)
        current.adjusting=true;current.control=control;current.fromDotted=fromDotted
        armed=fromDotted ? ArmedCard(cell:cell,control:control,pageGeneration:target.pageGeneration) : nil
        hold=current
        showAdjustment(current)
    }

    private func adjustable(_ current:Hold,_ control:WheelChordControl)->Bool {
        guard target.isActive, target.pageGeneration == current.pageGeneration else {return false}
        return current.pressed ? target.activeWheelControl == control : target.wandAdjustableControl(for:current.cell) == control
    }

    /// The card's own press, sent with its first step.
    private func pressCard(_ current:inout Hold,_ control:WheelChordControl)->Bool {
        target.handle(.init(action:.select,source:.wand,physicalCell:current.cell,phase:.press),inputTime:clock.now)
        guard target.isActive, target.pageGeneration == current.pageGeneration, target.activeWheelControl == control else {
            // It was not that wheel after all: undo the press and stop listening.
            if target.isActive, target.pageGeneration == current.pageGeneration {
                target.handle(.init(action:.select,source:.wand,physicalCell:current.cell,phase:.release),inputTime:clock.now)
            }
            current.adjusting=false
            return false
        }
        current.pressed=true
        return true
    }

    private func pressSwitchApp(_ current:inout Hold) {
        target.handle(.init(action:.select,source:.wand,physicalCell:.switchApp,phase:.press),inputTime:clock.now)
        current.pressed=true
    }

    private func releasePress(_ current:Hold) {
        guard current.pressed, target.isActive, target.pageGeneration == current.pageGeneration else {return}
        target.handle(.init(action:.select,source:.wand,physicalCell:current.cell,phase:.release),inputTime:clock.now)
    }

    /// Any press a held gesture still owns is let go before teardown.
    private func releaseHeldPress() {
        if let current=hold, current.pressed {releasePress(current)}
    }

    /// A gesture's stream ended (its park, or proof that it was lost).
    private func endHold(_ current:Hold) {
        if current.consumedGesture {
            // Ethan opens Current app just to cycle speed. Repeat while held,
            // close on the final release, and never choose the outlined card.
            // Dropping one key only stops recognition. A refused dispatch or
            // changed page has no right to close a different HUD.
            if let gesture = current.gesture, gesture.didSend, isOpen,
               target.pageGeneration == current.pageGeneration, target.wandGestureApp == gesture.app {
                dismissHUD()
                return
            }
            if current.overMomentaryCard { target.setWandHeldCard(nil, at: clock.now) }
            consumeNextTerminal = true
            releaseTarget = nil
            pending = nil
            return
        }
        if current.held && !current.legacy && current.sentSteps>0 &&
            (current.directional != nil || current.control != nil) {adjustedOnHold=true}
        if current.directional != nil {
            guard current.pageGeneration == target.pageGeneration else {consumeNextTerminal=true;return}
            consumeNextTerminal=current.sentSteps>0
            if !consumeNextTerminal {releaseTarget=(current.cell,current.pageGeneration)}
            if let card=liveArmedCard(), card.locksAim { showDotted(card) }
            else { keepOutline(after:current.cell,generation:current.pageGeneration) }
            return
        }
        if current.overMomentaryCard {
            consumeNextTerminal=true
            target.setWandHeldCard(nil,at:clock.now)
            keepOutline(after:selected,generation:current.pageGeneration)
            return
        }
        if current.passiveNavigation {
            keepOutline(after:selected,generation:current.pageGeneration)
            return
        }
        if current.legacy, current.adjusting || current.control != nil {
            // A mouse-button-held operation ends with its own release; the HUD stays.
            releasePress(current)
            if current.control != nil, current.sentSteps > 0 {
                finishAdjustment(current)
            } else {
                keepOutline(after:current.cell,generation:current.pageGeneration)
            }
            return
        }
        if current.adjusting, current.control == nil {
            // Switch App: a chooser that pressed Command switches and closes.
            if current.pressed {
                releasePress(current)
                consumeNextTerminal=true
                // Unchanged by the 2026-10-30 stay-open rule: the held chooser's
                // release switches and closes.
                if target.isActive, target.pageGeneration == current.pageGeneration {conceal()}
                consumeNextTerminal=true
            } else {
                pending=PendingTerminal(card:ArmedCard(cell:.switchApp,control:nil,pageGeneration:current.pageGeneration),fromDotted:false)
                keepOutline(after:.switchApp,generation:current.pageGeneration)
            }
            return
        }
        if current.adjusting, let control=current.control {
            releasePress(current)
            let card=ArmedCard(cell:current.cell,control:control,pageGeneration:current.pageGeneration)
            if current.sentSteps > 0 {
                // Release stops; the gesture's own click or held release is done.
                consumeNextTerminal=true
                finishAdjustment(current)
            } else if current.pressed, control == .clipboard {
                // A blocked copy or paste isn't a click, even on a quick release.
                consumeNextTerminal = true
                if current.fromDotted { select(card) }
                else { keepOutline(after: current.cell, generation: current.pageGeneration) }
            } else {
                pending=PendingTerminal(card:card,fromDotted:current.fromDotted)
                if current.fromDotted {armed=card;showDotted(card)}
                else {keepOutline(after:current.cell,generation:current.pageGeneration)}
            }
            return
        }
        // Only the legacy `press` path holds an ordinary card's press here; a
        // wheel hold that turned out not to be a wheel already let go.
        if current.navigation == nil, current.control == nil, current.cell.wandReviewMode == nil,
           target.pageGeneration == current.pageGeneration, target.isActive {
            target.handle(.init(action:.select,source:.wand,physicalCell:current.cell,phase:.release),inputTime:clock.now)
        }
        if let focused=current.navigation?.focusedCell {
            selected=focused
            if !current.legacy { releaseTarget=(focused,current.pageGeneration) }
        }
        keepOutline(after:current.navigation?.focusedCell ?? current.cell,generation:current.pageGeneration)
    }

    /// Ethan sets this per HUD item. A shared slot on a different page
    /// does not make a command repeatable. Only accepted steps count.
    private enum AfterUse {
        case resumeAim, staySelected, asBefore
    }

    /// Home YouTube −5s lets go only on a short click. Wheel cards that stay
    /// selected still honour the Receiver's explicit resume-on-touch.
    private func waitsForClick(_ card: ArmedCard) -> Bool {
        card.control == nil && afterUse(card.cell) == .staySelected
    }

    private func afterUse(_ cell: PhysicalCell, control: WheelChordControl? = nil) -> AfterUse {
        switch control {
        case .clipboard: return .resumeAim        // Copy or paste, then aim for Enter.
        case .codexChatHistory: return .staySelected
        case nil where target.isWandHome && cell == .youtubeScrubWheelControl: return .staySelected
        default: return .asBefore
        }
    }

    private func finishAdjustment(_ current: Hold) {
        guard target.isActive, target.pageGeneration == current.pageGeneration,
              let control = current.control, target.wandAdjustableControl(for: current.cell) == control else { return }
        let result = afterUse(current.cell, control: control)
        if result == .staySelected || (result == .asBefore && current.fromDotted) {
            // A tap unlocks the dots. A matching resume-on-touch still opts out.
            select(ArmedCard(cell: current.cell, control: control, pageGeneration: current.pageGeneration))
        } else {
            armed = nil
            keepOutline(after: current.cell, generation: current.pageGeneration)
        }
    }

    /// A held gesture that never stepped: a tap or a still held release.
    private func finishPending(_ ended:PendingTerminal,tap:Bool) {
        guard target.isActive, target.pageGeneration == ended.card.pageGeneration else {return}
        guard let control=ended.card.control else {
            // Switch App: a tap switches once; a still held release arms it.
            use(.switchApp,tap:tap)
            return
        }
        guard target.wandAdjustableControl(for:ended.card.cell) == control else {return}
        if ended.fromDotted {
            // A tap on a dotted card leaves dotted mode; a held release keeps it.
            if tap {armed=nil;keepOutline(after:ended.card.cell,generation:ended.card.pageGeneration)}
            else {armed=ended.card;showDotted(ended.card)}
            return
        }
        use(ended.card.cell,tap:tap)
    }

    // MARK: Review lane

    /// Flips the pinned review card through the same selection path the home
    /// cards use. Requires a live selection with VS Code frontmost. It sends
    /// no wheel, commit or staging command; the receiver's context change
    /// owns ending any pending review session.
    private func toggleReview(id:String) {
        guard !recentReviewToggles.contains(id), target.wandReviewAvailable,
              let pinned=pinnedReviewCell, pinned.wandReviewMode != nil else { return }
        recentReviewToggles.append(id)
        if recentReviewToggles.count > 64 { recentReviewToggles.removeFirst() }
        pinnedReviewCell = pinned == .wandReviewChanges ? .wandReviewFiles : .wandReviewChanges
        target.setWandReviewSelection(pinnedReviewCell)
        startWatchdog()
    }

    // MARK: Using the outlined card

    /// A click: the card's ordinary press and release. An adjustable card
    /// without its own click action is selected (dots) instead; Switch App
    /// switches once.
    // Ethan: a single-click card does the same thing on tap and on
    // hold → aim → release. Close is just such a card. Use the same pair
    // once, and never send its up into a newly opened page.
    // `closesHUD` is only true for the release of the hold that opened the HUD.
    // Everything that needs more input (the centre, dots, a new page) returns
    // or stays open below, so this needs no second list of one-press cards.
    private func use(_ cell:PhysicalCell,tap:Bool,closesHUD:Bool=false) {
        let generation=target.pageGeneration
        armed=nil;pending=nil
        onUse?(cell,tap)
        if !tap, isOpeningCentre(cell), target.isWandHome || gestureOpenedHUD {
            armed=ArmedCard(cell:cell,control:nil,pageGeneration:generation)
            hold=nil
            target.setPointerFocus(.init(cell:cell,isArmed:true))
            return
        }
        if cell == .wandLevels || cell == .wandArrows || cell == .wandYouTubeVolume {
            let card=ArmedCard(cell:cell,control:nil,pageGeneration:generation)
            armed=card
            showDotted(card)
            return
        }
        if let control=target.wandAdjustableControl(for:cell), !control.hasWandClickAction {
            select(ArmedCard(cell:cell,control:control,pageGeneration:generation))
            return
        }
        target.handle(.init(action:.select,source:.wand,physicalCell:cell,phase:.press),inputTime:clock.now)
        guard target.isActive else { return }
        if target.pageGeneration == generation {
            target.handle(.init(action:.select,source:.wand,physicalCell:cell,phase:.release),inputTime:clock.now)
        }
        finishAction(cell,generation:generation,closesHUD:closesHUD)
    }

    /// Select an adjustable card: dots, nothing pressed, waiting for a hold.
    private func select(_ card:ArmedCard) {
        armed=card;hold=nil
        showDotted(card)
    }

    /// Ethan (2026-10-30): "Single clicking any HUD item, I don't want it to
    /// ever dismiss the HUD ... so then I can just select as many times as I
    /// want." In a HUD that was already open, a completed action, whether a
    /// tap or a hold-steer-release, keeps it open on the same card; a page
    /// change stays open on its new page. Only a double click (or Close, lock,
    /// teardown) closes it.
    /// Ethan (2026-12-23), for the hold that opened it: "click and hold, move
    /// it to the single click HUD item you want to press, and then let go on
    /// it ... it should just dismiss the HUD afterwards instead of you having
    /// to double click each time." To repeat Space or Enter, he first lets go
    /// on the centre, which leaves the HUD open.
    /// A quick tap from closed on home Switch App stays the fast app switch
    /// and parks the HUD. Screenshots have a dedicated physical key.
    private func finishAction(_ cell:PhysicalCell,generation:UInt64,closesHUD:Bool) {
        guard target.isActive else {return}
        if target.pageGeneration != generation {
            keepOutline(after:cell,generation:generation)
            return
        }
        if target.isWandHome, cell == .switchApp, gestureOpenedHUD {
            if target.wandAccepted(cell) {onQuickSwitch?()}
            conceal()
            return
        }
        // Hide rather than exit at once: Codex and VS Code finish some actions
        // just after the release. A refused action keeps the HUD open, because
        // hiding it would also hide the reason. The 2× lock lives only as long
        // as this mode, so closing here would switch it straight off again.
        // Draw to Text hands the pointer to the writing pad even on a
        // parked HUD. Never leave both surfaces listening for the next press.
        let staysSelected = afterUse(cell) == .staySelected
        let stayOpen = staysSelected || (keepFollowUpsOpen && cell.wandAwaitsNextAction)
        if (closesHUD && !stayOpen) || cell == .wandHandwriting, cell != .wandSpeed, target.wandAccepted(cell) {
            conceal()
            // This closes like a double click, so the next open starts at home.
            journeyBookmark=nil
            return
        }
        // Arrows, Space and Backspace repeat: the Keys exit hint shows; any
        // other action ends it.
        repeatKeysGeneration = target.page == .keys && !target.isWandHome
            && KeysModeAction.action(for:cell,source:.wand)?.keepsWandHUDOpen == true ? generation : nil
        if staysSelected, target.wandAccepted(cell) {
            // The opening hold is over. If the next click's press is lost, its
            // tap must still let go here rather than quick-switch apps.
            gestureOpenedHUD=false
            select(ArmedCard(cell:cell,control:nil,pageGeneration:generation))
            return
        }
        keepOutline(after:cell,generation:generation)
    }

    // The opening hold points at the centre before any choice. On the
    // current app page that card is Back. Only a later press should use it.
    private func isOpeningCentre(_ cell: PhysicalCell) -> Bool {
        if target.isWandHome {return cell == .switchApp}
        return target.page == .appSpecific && cell == target.wandRadialLayout.center
    }

    private func liveArmedCard() -> ArmedCard? {
        guard let card=armed else {return nil}
        // A page change or frontmost-app retarget clears the selection.
        guard target.pageGeneration == card.pageGeneration,
              card.control == nil ? (isOpeningCentre(card.cell) || (card.locksAim && target.wandRadialLayout.contains(card.cell)))
                                  : target.wandAdjustableControl(for:card.cell) == card.control else {
            armed=nil
            return nil
        }
        return card
    }

    /// Reuse the existing detent hysteresis, feedback and six-step packet cap.
    /// The first HIGH sample and every metric transition only rebase; a stale
    /// cumulative value must never jump across apps when RAW resumes or stops.
    private func switchAppDelta(_ command:WandPersistentCommand,angleDelta:Double,hold:inout Hold)->Double {
        if let mouseX=command.mouseX {
            defer {hold.switchMetric = .mouse;hold.lastMouseX=mouseX}
            guard hold.switchMetric == .mouse, let previous=hold.lastMouseX else {
                hold.tracker=WandAdjustDetentTracker()
                return 0
            }
            return (mouseX-previous)/Self.switchAppReferenceGain * Self.switchAppSensitivity
        }
        defer {hold.switchMetric = .angle;hold.lastMouseX=nil}
        if hold.switchMetric == .mouse {
            hold.tracker=WandAdjustDetentTracker()
            return 0
        }
        return angleDelta * Self.switchAppSensitivity
    }

    /// Dots on a selected card, HUD button up: nothing listens.
    private func showVolumeHold() {
        target.setPointerFocus(.init(cell:.wandYouTubeVolume,adjustment:.init(isHorizontal:false,isHeld:true)))
    }

    private func showDotted(_ card:ArmedCard) {
        guard target.isActive else {return}
        selected=card.cell
        let horizontal=card.control.map{$0.wandAxis == .horizontal} ?? (card.cell != .wandYouTubeVolume)
        target.setPointerFocus(.init(cell:card.cell,adjustment:.init(isHorizontal:horizontal,isHeld:false)))
    }

    /// A held adjustment: listening glow, arrows and ratchet progress.
    private func showAdjustment(_ current:Hold) {
        let horizontal=current.control.map{$0.wandAxis == .horizontal} ?? true
        var pull=current.control?.isWandSwipeAction == true ? current.swipe.progress : current.tracker.progress
        var lastUp=current.lastStepWasUp
        if current.control == nil {
            // Switch App's tracker runs inverted (right = next app); show the
            // arrows on the side the wand actually moves.
            pull = -pull;lastUp=lastUp.map{!$0}
        }
        target.setPointerFocus(.init(cell:current.cell,adjustment:.init(pull:pull,
            netSteps:current.netSteps,sentSteps:current.sentSteps,lastStepWasUp:lastUp,isHorizontal:horizontal,isHeld:true)))
    }

    private func openHome() {
        selected = .switchApp
        armed=nil;pending=nil;consumeNextTerminal=false
        repeatKeysGeneration=nil
        // A remembered submenu opens instead of home, and its tap only shows it.
        if journeyBookmark == nil {onWillOpenHome?()}
        target.enterWandHome(source:.wand,pointerFocus:.init(cell:selected))
        // Ethan: "when I reopen the HUD, it should still be in that submenu.
        // If I double click the HUD button, then that dismisses it properly".
        if let mark=journeyBookmark {
            journeyBookmark=nil
            if target.isActive, target.restoreWandJourney(mark) {
                selected=target.pointerFocus?.cell ?? WandSelectionController.startCell(for:target.page)
                tapOnlyReopened=true
            }
        }
        ownsHUD=target.isActive
        if ownsHUD {startWatchdog()}
    }

    /// Hide the HUD for a completed action; keep the mode for its follow-up.
    private func conceal() {
        journeyBookmark=target.isWandHome ? nil : target.wandJourneyBookmark()
        clearGesture();ownsHUD=false;repeatKeysGeneration=nil
        target.concealWandHUD()
        concealedUntil=clock.now+Self.followUpLinger
        startWatchdog()
    }

    private func finishConcealment() {
        concealedUntil=nil
        if target.isActive {target.exit(reason:.userRequested)}
    }

    private func keepOutline(after cell:PhysicalCell,generation:UInt64) {
        guard target.isActive else {return}
        selected = target.pageGeneration == generation ? cell
            : target.pointerFocus?.cell ?? (target.isWandHome ? .switchApp : WandSelectionController.startCell(for:target.page))
        target.setPointerFocus(armedPresentation(.init(cell:selected)))
    }

    /// The opening centre keeps its dots when the outline returns to it.
    private func armedPresentation(_ focus:ModeHUDPointerFocus) -> ModeHUDPointerFocus {
        guard focus.adjustment == nil, let card=armed, card.control == nil, card.cell == focus.cell,
              isOpeningCentre(card.cell), target.pageGeneration == card.pageGeneration else { return focus }
        return .init(cell:focus.cell,isArmed:true,pullX:focus.pullX,pullY:focus.pullY,aim:focus.aim)
    }
    public func refreshContext(screenshotActive:Bool = false) {
        screenshotInteractionActive=screenshotActive
        if screenshotActive { startWatchdog() }
        else if !isOpen && concealedUntil == nil && pinnedReviewCell == nil { scheduler.stop() }
        onContext?(isOpen)
    }
    private func startWatchdog() {
        guard !scheduler.isRunning else {return}
        scheduler.start(interval:0.25) {[weak self] in self?.tick()}
    }
    private func tick() {
        guard allowed() else {reset(reason:.systemSleep);return}
        if let until=concealedUntil {
            guard clock.now >= until else {
                if screenshotInteractionActive { onContext?(isOpen) }
                return
            }
            finishConcealment()
        }
        guard isOpen else {ownsHUD=false;clearGesture();if pinnedReviewCell == nil && !screenshotInteractionActive {scheduler.stop()};onContext?(false);return}
        // A healthy hold has no duration limit. Only missing telemetry expires it.
        if let current=hold, current.held, clock.now-current.received > 1 {
            reset(reason:.deviceLost);return
        }
        onContext?(true)
    }
}


extension PhysicalCell {
    /// Opt in actions with an immediate follow-up here. Page transitions,
    /// persistent modes and adjustments already own separate release rules.
    public var wandAwaitsNextAction: Bool {
        switch self {
        case .wandSelectAll: return true
        default: return false
        }
    }
}
