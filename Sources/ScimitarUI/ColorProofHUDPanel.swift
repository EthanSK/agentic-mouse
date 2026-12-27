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
    private let model: ModeHUDViewModel
    private let source: MouseSource
    private let configuration: AppConfiguration.HUDConfiguration
    private let scaleStore: HUDScaleStore
    private let placementStore: HUDPlacementStore
    private var placementObservation: AnyCancellable?
    private let workspaceNotificationCenter: NotificationCenter
    private var scaleObservation: AnyCancellable?
    private var wandPlacementAnchor: WandHUDPlacement.Anchor?
    private var wandMovable = false
    private let dropKey = "wand.hud.drop.v1"
    private lazy var wandDrop: WandHUDPlacement.Drop? = UserDefaults.standard.data(forKey:dropKey)
        .flatMap {try? JSONDecoder().decode(WandHUDPlacement.Drop.self,from:$0)}
    private var problemDismissWorkItem: DispatchWorkItem?
    private var feedbackDismissWorkItem: DispatchWorkItem?
    private var delayedScreenReconcileWorkItem: DispatchWorkItem?
    private var delayedSpaceReattachWorkItem: DispatchWorkItem?
    private var screenshotRecoveryWorkItem: DispatchWorkItem?
    private var appSwitchWorkItem: DispatchWorkItem?
    /// The next `hide` belongs to an app switch, so it leaves the flash behind.
    private var flashesAppSwitchOnHide = false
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
        delayedScreenReconcileWorkItem?.cancel()
        delayedSpaceReattachWorkItem?.cancel()
        screenshotRecoveryWorkItem?.cancel()
        appSwitchWorkItem?.cancel()
        NotificationCenter.default.removeObserver(self)
        workspaceNotificationCenter.removeObserver(self)
    }

    /// Whether the HUD itself is showing. The app switch flash is not the HUD:
    /// by then it has closed, and nothing may report into it.
    public var isVisible: Bool { !isFlashingAppSwitch && panels.values.contains { $0.panel.isVisible } }
    private(set) var isFlashingAppSwitch = false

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
        guard source == .wand, wandMovable, !isFlashingAppSwitch else {return []}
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
                  let screen = panel.screen, self.panels.values.contains(where: {$0.panel === panel}) else {return}
            if reset {
                self.wandDrop = nil
                UserDefaults.standard.removeObject(forKey:self.dropKey)
                self.wandPlacementAnchor = nil
            } else {
                let drop = WandHUDPlacement.Drop(origin:panel.frame.origin, size:panel.frame.size, visible:screen.visibleFrame)
                self.wandDrop = drop
                if let data = try? JSONEncoder().encode(drop) { UserDefaults.standard.set(data,forKey:self.dropKey) }
            }
            self.reconcilePanels(show:true)
        }
    }

    public func setSmoothHUDSelection(_ enabled: Bool) {
        guard source == .wand, model.smoothHUDSelection != enabled else { return }
        model.smoothHUDSelection = enabled
    }

    public func setWandNatureTrail(_ enabled: Bool) {
        guard source == .wand, model.wandNatureTrail != enabled else { return }
        model.wandNatureTrail = enabled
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
        flashesAppSwitchOnHide = false
        clearAppSwitchFlash()
        if source == .wand { touchHint.somethingHappened() }
        model.apply(snapshot)
        displayScope = snapshot.showsOnAllDisplays ? .all : .target
        updatePanelAppearance(for: snapshot)
        reconcilePanels(show: true)
        scheduleSettledScreenReconciliation()
    }

    public func update(_ snapshot: ModeHUDSnapshot) {
        guard snapshot.source == source else { return }
        let focusOnly = model.apply(snapshot)
        displayScope = snapshot.showsOnAllDisplays ? .all : .target
        updatePanelAppearance(for: snapshot)
        // Rotating the wand changes only an overlay. Repositioning/orderFront
        // on every sample remeasures SwiftUI mid-animation and shakes the HUD.
        if isVisible && !(source == .wand && focusOnly) { reconcilePanels(show: true) }
    }

    // MARK: App switch flash

    /// How long to wait for macOS to bring the app forward, and how long its
    /// icon then stays. Together they end well before the wand controller's
    /// two-second linger, so nothing here outlives the switch.
    static let appSwitchWait: TimeInterval = 0.5
    static let appSwitchHold: TimeInterval = 0.6

    /// A tap of the HUD button from closed switches app and hides the HUD in
    /// the same turn. That one hide keeps the panel for a moment to show the
    /// app. It delays nothing: the switch is already sent, and opening the HUD
    /// again replaces the flash at once.
    public func flashAppSwitchOnHide() {
        guard source == .wand, model.isActive, isVisible, model.problem == nil else { return }
        flashesAppSwitchOnHide = true
    }

    /// macOS brought an app forward. This is the confirmation the flash waits
    /// for; the recent-apps history has usually loaded the icon already.
    public func appDidActivate(_ app: NSRunningApplication?) {
        guard isFlashingAppSwitch, let backdrop = appIconProvider.switcherBackdrop(for: app) else { return }
        showSwitchedApp(icon: appIconProvider.icon(for: backdrop))
    }

    /// The latest app wins, so quick repeated switches end on the right one.
    /// An app without an icon ends the flash instead of leaving another's.
    func showSwitchedApp(icon: NSImage?) {
        guard isFlashingAppSwitch else { return }
        guard let icon else { endAppSwitchFlash(); return }
        model.wandAppSwitch = WandAppSwitch(icon: icon)
        endAppSwitchFlash(after: Self.appSwitchHold)
    }

    private func beginAppSwitchFlash() {
        isFlashingAppSwitch = true
        model.wandAppSwitch = WandAppSwitch()
        // Only a picture now: clicks pass through, and nothing appears on hover.
        for instance in panels.values {
            HUDScaleHoverCoordinator.shared.unregister(hudPanel: instance.panel)
            instance.panel.onWandDrop = nil
        }
        endAppSwitchFlash(after: Self.appSwitchWait)
    }

    private func endAppSwitchFlash(after delay: TimeInterval) {
        appSwitchWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.endAppSwitchFlash() }
        appSwitchWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    /// The picture stays in the model: macOS fades these windows out, and
    /// clearing it now would bring the whole wheel back for that fade.
    private func endAppSwitchFlash() {
        appSwitchWorkItem?.cancel()
        appSwitchWorkItem = nil
        guard isFlashingAppSwitch else { return }
        isFlashingAppSwitch = false
        // These panels gave up their controls, so none is reused.
        discardPanels()
        displayScope = .target
    }

    /// Before anything else is drawn, the wheel gets its place back.
    private func clearAppSwitchFlash() {
        endAppSwitchFlash()
        if model.wandAppSwitch != nil { model.wandAppSwitch = nil }
    }

    public func hide() {
        let flashes = flashesAppSwitchOnHide
        flashesAppSwitchOnHide = false
        problemDismissWorkItem?.cancel()
        feedbackDismissWorkItem?.cancel()
        delayedScreenReconcileWorkItem?.cancel()
        delayedSpaceReattachWorkItem?.cancel()
        screenshotRecoveryWorkItem?.cancel()
        if source == .wand { touchHint.clear() }
        model.resetAfterHide()
        if flashes {
            beginAppSwitchFlash()
            return
        }
        endAppSwitchFlash()
        discardPanels()
        displayScope = .target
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
        clearAppSwitchFlash()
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
        wandPlacementAnchor = nil
        guard isVisible else { return }
        reconcilePanels(show: true)
        scheduleSettledScreenReconciliation()
    }

    @objc private func activeSpaceDidChange(_ notification: Notification) {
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
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.isVisible else { return }
            self.reconcilePanels(show: true)
        }
        delayedScreenReconcileWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    private func reconcilePanels(show: Bool) {

        let screens = targetScreens()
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
            if show { instance.panel.orderFrontRegardless() }
        }
    }

    @discardableResult
    private func discardPanels(onlyStalePanels: Bool = false) -> Bool {
        let keys = panels.compactMap { key, instance in
            !onlyStalePanels || !instance.panel.isVisible || !panelIsOnActiveSpace(instance.panel)
                ? key : nil
        }
        if !onlyStalePanels || keys.count == panels.count { wandPlacementAnchor = nil }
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
        if source == .wand, wandMovable, let drop = wandDrop {
            frame = drop.frame(size:size,visible:visible)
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
