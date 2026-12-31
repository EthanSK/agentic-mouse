import AppKit
import Combine
import ScimitarKit
import SwiftUI

/// Reusable presenter for runtime-mode legends and passive map reminders,
/// sharing the non-activating `HUDPanel` contract without changing multi-tap.
public final class AppKitModeHUDPresenter: NSObject, ModeHUDPresenting {
    private struct PanelInstance {
        let panel: HUDPanel
        let hostingView: ScaledHUDHostingView<ModeHUDView>
        let scaleControlPanel: HUDScaleControlPanel
    }

    private enum DisplayScope {
        case target
        case all
    }

    public var onCloseRequested:(()->Void)?
    private var panels: [ObjectIdentifier: PanelInstance] = [:]
    // A quick repeat reuses the measured SwiftUI hosts on the same screens.
    // The brief cache contains no active selection and owns no hover targets.
    private var parked: [ObjectIdentifier: PanelInstance] = [:]
    private var retireParked: DispatchWorkItem?
    static let warmWindow: TimeInterval = 5
    var parkedWandPanelCount: Int { parked.count }
    private let model: ModeHUDViewModel
    private let source: MouseSource
    private let configuration: AppConfiguration.HUDConfiguration
    private let scaleStore: HUDScaleStore
    private let placementStore: HUDPlacementStore
    private var placementObservation: AnyCancellable?
    private let workspaceNotificationCenter: NotificationCenter
    private var scaleObservation: AnyCancellable?
    private var wandPlacementAnchor: WandHUDPlacement.Anchor?
    private var resetAnchors: [ObjectIdentifier: WandHUDPlacement.Anchor] = [:]
    private var wandMovable = false
    private lazy var positions = WandHUDPlacement.Positions()
    private var problemDismissWorkItem: DispatchWorkItem?
    private var feedbackDismissWorkItem: DispatchWorkItem?
    private var delayedScreenReconcileWorkItem: DispatchWorkItem?
    private var delayedSpaceReattachWorkItem: DispatchWorkItem?
    private var screenshotRecoveryWorkItem: DispatchWorkItem?
    /// Waits for the opening `show`, which alone may put it on screen.
    var preparedSwitchPreview: NSImage?
    private let appIconProvider: WorkspaceModeHUDAppIconProvider
    private let panelIsOnActiveSpace: (NSPanel) -> Bool
    private var displayScope: DisplayScope = .target
    private var panelOpacity: CGFloat

    public init(
        source: MouseSource,
        configuration: AppConfiguration.HUDConfiguration = .init(),
        appIconProvider: WorkspaceModeHUDAppIconProvider = .init(),
        scaleStore: HUDScaleStore = .shared,
        placementStore: HUDPlacementStore = .shared,
        workspaceNotificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
        panelIsOnActiveSpace: @escaping (NSPanel) -> Bool = { $0.isOnActiveSpace }
    ) {
        self.source = source
        self.appIconProvider = appIconProvider
        self.model = ModeHUDViewModel(
            source: source,
            appIconProvider: appIconProvider
        )
        self.configuration = configuration
        self.scaleStore = scaleStore
        self.placementStore = placementStore
        self.workspaceNotificationCenter = workspaceNotificationCenter
        self.panelIsOnActiveSpace = panelIsOnActiveSpace
        self.panelOpacity = CGFloat(configuration.opacity)
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersDidChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        workspaceNotificationCenter.addObserver(
            self,
            selector: #selector(activeSpaceDidChange),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
        scaleObservation = scaleStore.$scale.dropFirst().sink { [weak self] scale in
            guard let self else { return }
            self.panels.values.forEach { $0.hostingView.setScale(CGFloat(scale)) }
            if self.isVisible { self.reconcilePanels(show: true) }
        }
        placementObservation = placementStore.$edge.combineLatest(placementStore.$topSpacing)
            .dropFirst().receive(on: RunLoop.main).sink { [weak self] _ in
                guard let self, self.source != .wand, self.isVisible else { return }
                self.reconcilePanels(show: true)
            }
    }

    deinit {
        retireParked?.cancel()
        delayedScreenReconcileWorkItem?.cancel()
        delayedSpaceReattachWorkItem?.cancel()
        screenshotRecoveryWorkItem?.cancel()
        NotificationCenter.default.removeObserver(self)
        workspaceNotificationCenter.removeObserver(self)
    }

    public var isVisible: Bool { panels.values.contains { $0.panel.isVisible } }

    /// Recolours an open wand HUD in place. It never opens, moves or resizes
    /// one, and the mouse HUDs ignore it.
    public func setWandMovable(_ enabled: Bool) {
        guard source == .wand, enabled != wandMovable else {return}
        wandMovable = enabled
        for instance in panels.values { installDrop(on:instance.panel) }
        if isVisible {reconcilePanels(show:true)}
    }

    // Receiver asks AppKit which window accepts the original press. Only
    // our live Wand panels qualify. Empty space still belongs to the desktop.
    public var movableWindowNumbers: [Int] {
        guard source == .wand, wandMovable else {return []}
        return panels.values.compactMap { $0.panel.isVisible ? $0.panel.windowNumber : nil }
    }

    private func installDrop(on panel: HUDPanel) {
        guard source == .wand, wandMovable else {panel.onWandDrop = nil; return}
        panel.wandHit = { [weak self] point in
            guard let self else { return false }
            let scale = CGFloat(self.scaleStore.scale)
            let local = CGPoint(x:point.x / scale - WandWheelMetrics.panelWidth / 2,
                                y:point.y / scale - WandWheelMetrics.panelPadding - WandWheelMetrics.wheelSize / 2)
            return self.model.wandCardContains(local)
        }
        panel.onWandDrop = { [weak self, weak panel] reset in
            guard let self, let panel, self.wandMovable,
                  let screen = panel.screen, self.panels.values.contains(where: { $0.panel === panel }) else { return }
            // Use the destination after a drag across screens, even when the
            // grabbed panel was originally one of several visible copies.
            if let display = WandHUDPlacement.displayKey(for: screen) {
                let drop = reset ? nil : WandHUDPlacement.Drop(
                    origin: panel.frame.origin, size: panel.frame.size, visible: screen.visibleFrame
                )
                self.positions.set(drop, on: display)
                if reset {
                    // Refresh recorder clearance on this screen only.
                    self.resetAnchors[ObjectIdentifier(screen)] = .init()
                }
            }
            self.reconcilePanels(show:true)
        }
    }

    public func setSmoothHUDSelection(_ enabled: Bool) {
        guard source == .wand, model.smoothHUDSelection != enabled else { return }
        model.smoothHUDSelection = enabled
    }

    public func setWandAnimations(_ enabled: Bool, transitions: Bool? = nil) {
        guard source == .wand, model.hudAnimations != enabled || model.hudTransitions != transitions else { return }
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            model.hudAnimations = enabled
            model.hudTransitions = transitions
        }
    }

    public func setCalmHUDScenes(_ enabled: Bool) {
        guard source == .wand, model.calmHUDScenes != enabled else { return }
        model.calmHUDScenes = enabled
    }

    public func setWandNatureTrail(_ enabled: Bool) {
        guard source == .wand, model.wandNatureTrail != enabled else { return }
        model.wandNatureTrail = enabled
    }

    public func setWandHUDBackgrounds(_ enabled: Bool) {
        guard source == .wand, model.wandHUDBackgrounds != enabled else { return }
        // Warm the existing scene atlas only for Home backgrounds, even with ivy off.
        if enabled { DispatchQueue.global(qos: .utility).async { _ = WandHomeScenes.installed } }
        model.wandHUDBackgrounds = enabled
    }

    public func setWandTrailIntensity(_ level: Int) {
        guard source == .wand, model.wandTrailIntensity != level else { return }
        model.wandTrailIntensity = level
    }

    public func setWandUsesNewColors(_ isOn: Bool) {
        guard source == .wand, model.wandUsesNewColors != isOn else { return }
        model.wandUsesNewColors = isOn
    }

    public func setWandShowingFollowUps(_ show: Bool) {
        guard source == .wand, model.wandShowingFollowUps != show else { return }
        model.wandShowingFollowUps = show
    }

    /// The Wand Receiver says whether the open HUD is waiting for a touch.
    public func setWandNeedsTouch(_ needed: Bool) {
        guard source == .wand else { return }
        touchHint.setNeeded(needed)
    }

    /// Any wand action restarts the quiet wait and removes the words at once.
    public func wandWasUsed() {
        guard source == .wand else { return }
        touchHint.somethingHappened()
    }

    private lazy var touchHint = WandTouchHint(
        canShow: { [weak self] in
            // Only where Ethan left it: open, with the selector still in the
            // middle and nothing being adjusted or reported.
            guard let self, self.isVisible, self.model.isActive, self.model.problem == nil,
                  let focus = self.model.pointerFocus, focus.adjustment == nil else { return false }
            return focus.cell == self.model.wandRadialLayout?.center
        },
        show: { [weak self] isOn in
            guard let self, self.model.wandShowsTouchHint != isOn else { return }
            self.model.wandShowsTouchHint = isOn
            guard isOn, NSWorkspace.shared.isVoiceOverEnabled else { return }
            NSAccessibility.post(element: NSApplication.shared, notification: .announcementRequested, userInfo: [
                .announcement: ModeHUDCopy.wandTouchHint,
                .priority: NSAccessibilityPriorityLevel.low.rawValue,
            ])
        }
    )

    public func show(_ snapshot: ModeHUDSnapshot) {
        guard snapshot.source == source else { return }
        if source == .wand {
            if !model.isActive { model.wandSwitchPreview = preparedSwitchPreview }
            preparedSwitchPreview = nil
            touchHint.somethingHappened()
        }
        model.apply(snapshot)
        displayScope = snapshot.showsOnAllDisplays ? .all : .target
        updatePanelAppearance(for: snapshot)
        reconcilePanels(show: true)
        scheduleSettledScreenReconciliation()
    }

    public func update(_ snapshot: ModeHUDSnapshot) {
        guard snapshot.source == source else { return }
        let focusOnly = model.apply(snapshot)
        // The diff also checked style, opacity inputs and screen scope.
        // Avoid window-server calls for every lean, even on other screens.
        if source == .wand && focusOnly { return }
        displayScope = snapshot.showsOnAllDisplays ? .all : .target
        updatePanelAppearance(for: snapshot)
        if isVisible { reconcilePanels(show: true) }
    }

    /// Ethan: "we can show that app icon just while the HUD is showing, that
    /// brief moment without having to extend it before it actually switches
    /// the app." Called just before the opening `show`; it opens nothing.
    public func prepareSwitchPreview() {
        guard source == .wand else { return }
        preparedSwitchPreview = appIconProvider.switchTargetIcon()
    }

    /// The opening press is over, or the answer changed, so an open HUD gets
    /// its Switch App words back. One already closing keeps its last picture.
    public func endSwitchPreview() {
        guard showsSwitchPreview else { return }
        model.wandSwitchPreview = nil
    }

    var showsSwitchPreview: Bool { model.isActive && model.wandSwitchPreview != nil }

    public func hide() {
        problemDismissWorkItem?.cancel()
        feedbackDismissWorkItem?.cancel()
        delayedScreenReconcileWorkItem?.cancel()
        delayedSpaceReattachWorkItem?.cancel()
        screenshotRecoveryWorkItem?.cancel()
        if source == .wand { touchHint.clear() }
        // Hide before resetting the live model. A hidden order-out must
        // not draw the closing page again or keep its animations running.
        if source == .wand, !panels.isEmpty, model.isActive {
            clearParked()
            for instance in panels.values {
                HUDScaleHoverCoordinator.shared.unregister(hudPanel: instance.panel)
                instance.panel.onWandDrop = nil
                instance.panel.orderOut(nil)
                instance.hostingView.isHidden = true
            }
            parked = panels
            panels.removeAll()
            wandPlacementAnchor = nil
            resetAnchors.removeAll()
            let work = DispatchWorkItem { [weak self] in self?.clearParked() }
            retireParked = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.warmWindow, execute: work)
        } else {
            discardPanels()
        }
        model.resetAfterHide()
        displayScope = .target
    }

    func clearParked() {
        retireParked?.cancel()
        retireParked = nil
        parked.removeAll()
    }

    public func reattachToCurrentSpaces() {
        guard model.isActive else { return }
        reattachPanelsToCurrentSpaces()
        scheduleSettledSpaceReattachment()
    }

    /// Screenshot completion usually leaves these join-all-Spaces panels in
    /// place. Keep their windows and SwiftUI animation state instead of
    /// discarding every visible HUD twice (the old post-screenshot flash).
    /// Retain the stale-Space repair, but only when a panel still needs it
    /// after the native overlay has settled. An explicitly hidden HUD stays hidden.
    public func recoverAfterScreenshot() {
        guard model.isActive else { return }
        screenshotRecoveryWorkItem?.cancel()
        reconcilePanels(show: true)
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.model.isActive else { return }
            guard self.panels.values.contains(where: {
                !$0.panel.isVisible || !self.panelIsOnActiveSpace($0.panel)
            }) else { return }
            self.reattachPanelsToCurrentSpaces()
        }
        screenshotRecoveryWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    public func flashProblem(_ message: String) {
        // Never beside a failure, which may be the switch itself.
        preparedSwitchPreview = nil
        if model.wandSwitchPreview != nil { model.wandSwitchPreview = nil }
        model.problem = message
        reconcilePanels(show: true)

        problemDismissWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.model.problem = nil
            if !self.model.isActive {
                self.discardPanels()
            }
        }
        problemDismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: work)
    }

    public func flashFeedback(_ feedback: ModeHUDFeedback) {
        guard model.isActive else { return } // A screenshot or asynchronous mode result can finish after the user closes the HUD; ignore it so feedback never resurrects an explicitly hidden panel. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
        model.feedback = feedback
        reconcilePanels(show: true)

        feedbackDismissWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.model.feedback = nil
            if !self.model.isActive {
                self.discardPanels()
            }
        }
        feedbackDismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: work)
    }

    @objc private func screenParametersDidChange(_ notification: Notification) {
        clearParked()
        wandPlacementAnchor = nil
        resetAnchors.removeAll()
        guard isVisible else { return }
        reconcilePanels(show: true)
        scheduleSettledScreenReconciliation()
    }

    @objc private func activeSpaceDidChange(_ notification: Notification) {
        clearParked()
        DispatchQueue.main.async { [weak self] in
            guard let self, self.model.isActive else { return }
            // Preserve healthy panels during the native Space transition.
            // Rebuilding them here and again after 500 ms caused a visible flash.
            self.reconcilePanels(show: true)
            self.scheduleSettledSpaceReattachment()
        }
    }

    /// Cached panels can remain fully rendered on a stale Space while AppKit
    /// still reports them visible. Explicit recovery can recreate all panels;
    /// normal Space changes repair only stale ones and retain healthy windows.
    /// The model's explicit open state is unchanged.
    /// (Original recovery: 01a03a49-d2a9-7d63-85c0-f74ef52aeeab.)
    private func reattachPanelsToCurrentSpaces(onlyStalePanels: Bool = false) {
        guard model.isActive else { return }
        if onlyStalePanels {
            guard discardPanels(onlyStalePanels: true) else { return }
        } else {
            discardPanels()
        }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.model.isActive else { return }
            self.reconcilePanels(show: true)
        }
    }

    private func scheduleSettledSpaceReattachment() {
        delayedSpaceReattachWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.model.isActive else { return }
            self.reattachPanelsToCurrentSpaces(onlyStalePanels: true)
        }
        delayedSpaceReattachWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    /// AppKit can publish screen-parameter changes before `NSScreen.screens`
    /// contains the final post-reconfiguration set. Reconcile once immediately
    /// and once after AppKit has settled so a late display is not omitted from
    /// a persistent all-display legend.
    private func scheduleSettledScreenReconciliation() {
        delayedScreenReconcileWorkItem?.cancel()
        // The Wand can have a full wheel on several displays. AppKit's
        // fittingSize and setFrame(display: true) otherwise redraw every
        // one half a second into an ordinary hold, even on a stable desk.
        let displays = source == .wand ? targetScreens().map(ScreenGeometry.init) : []
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.isVisible else { return }
            if !displays.isEmpty, self.panels.count == displays.count,
               self.targetScreens().map(ScreenGeometry.init) == displays,
               displays.allSatisfy({ display in
                   guard let item = self.panels[display.key] else { return false }
                   return item.panel.isVisible && self.panelIsOnActiveSpace(item.panel)
               }) { return }
            self.reconcilePanels(show: true)
        }
        delayedScreenReconcileWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    private struct ScreenGeometry: Equatable {
        let key: ObjectIdentifier
        let frame: NSRect
        let visible: NSRect
        let scale: CGFloat

        init(_ screen: NSScreen) {
            key = ObjectIdentifier(screen)
            frame = screen.frame
            visible = screen.visibleFrame
            scale = screen.backingScaleFactor
        }
    }

    private func reconcilePanels(show: Bool) {

        let screens = targetScreens()
        if source == .wand { WandHUDTiming.active?.panelCount(screens.count) }
        let targetKeys = Set(screens.map(ObjectIdentifier.init))

        let staleKeys = panels.keys.filter { !targetKeys.contains($0) }
        for key in staleKeys {
            guard let instance = panels.removeValue(forKey: key) else { continue }
            HUDScaleHoverCoordinator.shared.unregister(hudPanel: instance.panel)
            instance.scaleControlPanel.orderOut(nil)
            instance.panel.orderOut(nil)
        }

        for screen in screens {
            let instance = ensurePanel(for: screen)
            position(instance, on: screen)
            if show { instance.panel.showWithControl(instance.scaleControlPanel) }
        }
        if retireParked != nil { clearParked() }
    }

    @discardableResult
    private func discardPanels(onlyStalePanels: Bool = false) -> Bool {
        let keys = panels.compactMap { key, instance in
            !onlyStalePanels || !instance.panel.isVisible || !panelIsOnActiveSpace(instance.panel)
                ? key : nil
        }
        if !onlyStalePanels || keys.count == panels.count {
            wandPlacementAnchor = nil
            resetAnchors.removeAll()
        }
        for key in keys {
            guard let instance = panels.removeValue(forKey: key) else { continue }
            HUDScaleHoverCoordinator.shared.unregister(hudPanel: instance.panel)
            instance.scaleControlPanel.orderOut(nil)
            instance.panel.orderOut(nil)
        }
        return !keys.isEmpty
    }

    private func ensurePanel(for screen: NSScreen) -> PanelInstance {
        let key = ObjectIdentifier(screen)
        if let existing = panels[key] { return existing }
        if source == .wand, model.isActive, let cached = parked.removeValue(forKey: key) {
            cached.hostingView.setScale(CGFloat(scaleStore.scale))
            installDrop(on: cached.panel)
            applyPanelAppearance(to: cached.panel)
            cached.hostingView.isHidden = false
            HUDScaleHoverCoordinator.shared.register(hudPanel: cached.panel, controlPanel: cached.scaleControlPanel)
            panels[key] = cached
            return cached
        }

        let hosting = ScaledHUDHostingView(
            rootView: ModeHUDView(model: model),
            scale: CGFloat(scaleStore.scale)
        )
        let size = hosting.fittingSize
        let panel = HUDPanel(contentRect: NSRect(origin: .zero, size: size))
        panel.contentView = hosting
        installDrop(on:panel)
        applyPanelAppearance(to: panel)
        let scaleControlPanel = HUDScaleControlPanel(scaleStore: scaleStore) { [weak self] in
            self?.onCloseRequested?()
            self?.hide()
        }
        HUDScaleHoverCoordinator.shared.register(
            hudPanel: panel,
            controlPanel: scaleControlPanel
        )
        let instance = PanelInstance(
            panel: panel,
            hostingView: hosting,
            scaleControlPanel: scaleControlPanel
        )
        panels[key] = instance
        return instance
    }

    private func updatePanelAppearance(for snapshot: ModeHUDSnapshot) {
        panelOpacity = snapshot.presentationStyle.requiresOpaqueWindow
            ? CGFloat(1)
            : CGFloat(configuration.opacity)
        panels.values.forEach { applyPanelAppearance(to: $0.panel) }
    }

    private func applyPanelAppearance(to panel: HUDPanel) {
        panel.alphaValue = panelOpacity
        if #available(macOS 26.0, *) {
            // A window shadow would also shade the transparent gaps between buttons.
            panel.hasShadow = !model.isDefaultLegend
        }
    }

    private func position(_ instance: PanelInstance, on screen: NSScreen) {
        guard !instance.panel.movingWand else { return }
        instance.hostingView.layoutSubtreeIfNeeded()
        let size = instance.hostingView.fittingSize
        let visible = screen.visibleFrame
        let margin = CGFloat(configuration.margin)

        let frame: NSRect
        if source == .wand, wandMovable,
           let drop = positions.drop(on: WandHUDPlacement.displayKey(for: screen)) {
            frame = drop.frame(size:size,visible:visible)
        } else if source == .wand, let reset = resetAnchors[ObjectIdentifier(screen)] {
            frame = reset.frame(size: size, on: screen, margin: margin)
        } else if source == .wand {
            if wandPlacementAnchor == nil { wandPlacementAnchor = .init() }
            frame = wandPlacementAnchor!.frame(size: size, on: screen, margin: margin)
        } else {
            frame = placementStore.frame(source: source, size: size, visibleFrame: visible, margin: margin)
        }
        instance.panel.setFrame(frame, display: true)
        positionScaleControl(instance)
        HUDScaleHoverCoordinator.shared.refresh()
    }

    private func positionScaleControl(_ instance: PanelInstance) {
        let inset: CGFloat = 8
        let x: CGFloat
        switch AppConfiguration.HUDConfiguration.sourceCorner(for: source, edge: placementStore.edge) {
        case .topLeft, .bottomLeft:
            x = instance.panel.frame.minX + inset
        case .topRight, .bottomRight, .center, .bottomCenter:
            x = instance.panel.frame.maxX - HUDScaleControlPanel.size.width - inset
        }
        // Keep the size control on the fixed edge while resizing a top HUD. — GPT-6.1 Sol
        let y = source != .wand && placementStore.edge == .top
            ? instance.panel.frame.maxY - HUDScaleControlPanel.size.height - inset
            : instance.panel.frame.minY + inset
        instance.scaleControlPanel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func targetScreens() -> [NSScreen] {
        switch displayScope {
        case .all:
            return NSScreen.screens
        case .target:
            return targetScreen().map { [$0] } ?? []
        }
    }

    private func targetScreen() -> NSScreen? {
        guard configuration.followsPointerScreen else { return NSScreen.main }
        let location = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(location, $0.frame, false) } ?? NSScreen.main
    }
}
