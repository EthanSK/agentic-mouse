import AppKit
import Combine
import ScimitarKit
import SwiftUI

/// On the Wand's touch pad a second D2 press is a native selection drag.
/// Both downs deliberately carry clickCount 1. Pair only stationary releases
/// delivered to this same panel, leaving macOS click counts elsewhere alone.
struct WandPanelClicks {
    // Ethan: a little shake while double-clicking must not move the HUD.
    // Use the same four-point radius as Receiver's panel pickup. Measuring
    // from the original grab avoids delaying the first deliberate movement.
    static let tolerance: CGFloat = 4

    private var tap: (time: TimeInterval, point: CGPoint, source: Int64?)?
    private var press: (time: TimeInterval, point: CGPoint, source: Int64?, count: Int, repeatTap: Bool)?

    mutating func down(at point: CGPoint, time: TimeInterval, source: Int64?, count: Int) {
        let follows = tap.map {
            count == 1 && source == $0.source && time >= $0.time + 0.03 && time <= $0.time + 0.30 &&
                hypot(point.x - $0.point.x, point.y - $0.point.y) <= Self.tolerance
        } ?? false
        tap = nil
        press = (time, point, source, count, follows)
    }

    mutating func resetOnRelease(at point: CGPoint, time: TimeInterval, moved: Bool) -> Bool {
        defer { press = nil }
        guard let press, !moved, time >= press.time,
              hypot(point.x - press.point.x, point.y - press.point.y) <= Self.tolerance else { return false }
        // The second down establishes the pair. Just like a native double
        // click it may stay down until release, unless it turns into a drag.
        if press.count == 2 || press.repeatTap { return true }
        guard press.count == 1, time < press.time + 0.22 else { return false }
        tap = (time, point, press.source)
        return false
    }
}

/// A reference panel that can never steal focus.
///
/// Every one of these is load-bearing:
///
///  * `.nonactivatingPanel` — showing it does not activate this process, so the
///    app the user is typing into stays frontmost and keeps its insertion point.
///  * `canBecomeKey`/`canBecomeMain` return `false` — the panel cannot become
///    the key window even if something tries to make it so, so the text caret
///    never moves.
///  * Mouse events pass through by default. Only a movable Wand panel
///    handles a drag or a double-click, without changing key status.
///  * `hidesOnDeactivate = false` and `.canJoinAllSpaces` — it stays visible
///    while the user works in another app or another Space, which is the entire
///    point.
///  * `orderFrontRegardless()`, never `makeKeyAndOrderFront(_:)`.
final class HUDPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = true
        hidesOnDeactivate = false
        isMovableByWindowBackground = false
        ignoresMouseEvents = true

        // Above normal windows and full-screen apps, below the menu bar's own
        // panels so it never covers a system alert.
        level = .statusBar
        collectionBehavior = [
            .canJoinAllSpaces,
            .canJoinAllApplications, // The legend can render correctly but remain hidden in another app's macOS window set. Join every app set so this system overlay stays visible without activation. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
            .stationary,
            .fullScreenAuxiliary,
            .ignoresCycle
        ]

        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        animationBehavior = .utilityWindow
    }

    // Ethan wants to pick up the Wand HUD without focusing it. Keep the
    // exact grab point in the window and handle the matching up locally.
    // The other mouse panels continue to pass everything through.
    // A bounding rectangle covers a lot of desktop between and outside the
    // wedges. Only the actual Wand cards accept a grab or a double-click.
    var wandHit: ((CGPoint) -> Bool)?
    func updateWandHit(at pointer: CGPoint) {
        guard onWandDrop != nil, grab == nil else { return }
        let hit = frame.contains(pointer) && (wandHit?(CGPoint(x:pointer.x-frame.minX,y:frame.maxY-pointer.y)) ?? true)
        if ignoresMouseEvents == hit { ignoresMouseEvents = !hit }
    }
    func cancelWandGrab() { grab = nil; clicks = WandPanelClicks() }
    var onWandDrop: ((_ reset: Bool) -> Void)? {
        didSet { ignoresMouseEvents = onWandDrop == nil || wandHit != nil; cancelWandGrab() }
    }
    private var clicks = WandPanelClicks()
    private var grab: (offset: NSPoint, origin: NSPoint, moved: Bool)?
    var movingWand: Bool { grab != nil }
    override func sendEvent(_ event: NSEvent) {
        guard let finish = onWandDrop else { super.sendEvent(event); return }
        switch event.type {
        case .leftMouseDown:
            // The second press may be the start of a tap-then-hold drag.
            // Ethan only wants a reset after a stationary double-click.
            clicks.down(at: convertPoint(toScreen: event.locationInWindow), time: event.timestamp,
                        source: event.cgEvent?.getIntegerValueField(.eventSourceUnixProcessID),
                        count: event.clickCount)
            grab = (event.locationInWindow, frame.origin, false)
        case .leftMouseDragged:
            guard let grab else { return }
            let p = convertPoint(toScreen: event.locationInWindow)
            let next = NSPoint(x:p.x - grab.offset.x, y:p.y - grab.offset.y)
            if grab.moved || hypot(next.x - grab.origin.x, next.y - grab.origin.y) > WandPanelClicks.tolerance {
                self.grab?.moved = true
                if next != frame.origin { setFrameOrigin(next) }
            }
        case .leftMouseUp:
            let completed = grab
            grab = nil
            if let completed {
                let reset = clicks.resetOnRelease(at: convertPoint(toScreen: event.locationInWindow),
                                                  time: event.timestamp, moved: completed.moved)
                if completed.moved || reset { finish(reset) }
            }
            updateWandHit(at:NSEvent.mouseLocation)
        case .rightMouseDown, .otherMouseDown:
            clicks = WandPanelClicks()
            super.sendEvent(event)
        default: super.sendEvent(event)
        }
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    /// Keep an already visible close/resize control above a newly raised
    /// legend. Ordinary pointer movement no longer reorders either window.
    func showWithControl(_ control: HUDScaleControlPanel) {
        orderFrontRegardless()
        if control.isVisible { control.orderFrontRegardless() }
    }
    /// Belt and braces: even an explicit request is refused.
    override func makeKey() {}
    override func makeKeyAndOrderFront(_ sender: Any?) { orderFrontRegardless() }
}

/// Places and drives the HUD panel.
///
/// Not actor-annotated on purpose: every call arrives on the main queue (the
/// coordinator's tick scheduler and the input callbacks both run there), and
/// keeping it non-isolated lets it satisfy the plain `HUDPresenting` protocol
/// that the hardware-free tests use.
public final class AppKitHUDPresenter: NSObject, HUDPresenting {
    private struct PanelInstance {
        let panel: HUDPanel
        let hostingView: ScaledHUDHostingView<HUDView>
        let scaleControlPanel: HUDScaleControlPanel
    }

    public var onCloseRequested:(()->Void)?
    private var panels: [ObjectIdentifier: PanelInstance] = [:]
    private let model: HUDViewModel
    private let source: MouseSource
    private let configuration: AppConfiguration.HUDConfiguration
    private let scaleStore: HUDScaleStore
    private let placementStore: HUDPlacementStore
    private var placementObservation: AnyCancellable?
    private let workspaceNotificationCenter: NotificationCenter
    private var scaleObservation: AnyCancellable?
    private var wandPlacementAnchor: WandHUDPlacement.Anchor?
    private var problemDismissWorkItem: DispatchWorkItem?
    private var delayedSpaceReattachWorkItem: DispatchWorkItem?
    private let panelIsOnActiveSpace: (NSPanel) -> Bool

    public init(
        source: MouseSource,
        configuration: AppConfiguration.HUDConfiguration = .init(),
        scaleStore: HUDScaleStore = .shared,
        placementStore: HUDPlacementStore = .shared,
        workspaceNotificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
        panelIsOnActiveSpace: @escaping (NSPanel) -> Bool = { $0.isOnActiveSpace }
    ) {
        self.source = source
        self.model = HUDViewModel(source: source)
        self.configuration = configuration
        self.scaleStore = scaleStore
        self.placementStore = placementStore
        self.workspaceNotificationCenter = workspaceNotificationCenter
        self.panelIsOnActiveSpace = panelIsOnActiveSpace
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
        delayedSpaceReattachWorkItem?.cancel()
        NotificationCenter.default.removeObserver(self)
        workspaceNotificationCenter.removeObserver(self)
    }

    public var isVisible: Bool { panels.values.contains { $0.panel.isVisible } }

    public func show(_ snapshot: HUDSnapshot) {
        guard snapshot.source == source else { return }
        model.apply(snapshot)
        reconcilePanels(show: true)
    }

    public func update(_ snapshot: HUDSnapshot) {
        guard snapshot.source == source else { return }
        model.apply(snapshot)
        if isVisible { reconcilePanels(show: true) }
    }

    public func hide() {
        problemDismissWorkItem?.cancel()
        delayedSpaceReattachWorkItem?.cancel()
        // The model must be told the mode is over, not just the window.
        // `flashProblem`'s dismissal asks `model.isActive` whether it is safe to
        // order the panel out; leaving a stale `true` here would strand a
        // failure message on screen indefinitely, because `hide()` is followed
        // by `flashProblem()` on every failure exit.
        model.isActive = false
        discardPanels()
    }

    /// Shows a short-lived explanation when the mode could not be entered.
    /// Uses the same non-activating panel, so a refusal cannot steal focus
    /// either.
    public func flashProblem(_ message: String) {
        model.problem = message
        reconcilePanels(show: true)

        problemDismissWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.model.problem = nil
            if !self.model.isActive { self.discardPanels() }
        }
        problemDismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: work)
    }

    // MARK: - Panel plumbing

    @objc private func screenParametersDidChange(_ notification: Notification) {
        wandPlacementAnchor = nil
        guard isVisible else { return }
        reconcilePanels(show: true)
    }

    @objc private func activeSpaceDidChange(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.model.isActive else { return }
            // Ethan's Space-switch "flash": healthy join-all-Spaces panels
            // must keep their window and SwiftUI state, not fade out and reopen.
            self.reconcilePanels(show: true)
            self.scheduleSettledSpaceReattachment()
        }
    }

    /// Cached panels can remain attached to a stale Space even while AppKit
    /// reports them visible. After a Space transition repair only stale panels;
    /// healthy displays retain their windows. Hidden models remain hidden.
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
        let view = HUDView(
            model: model,
            showsTapProgressRing: configuration.showsTapProgressRing
        )
        let hosting = ScaledHUDHostingView(
            rootView: view,
            scale: CGFloat(scaleStore.scale)
        )
        let size = hosting.fittingSize
        let panel = HUDPanel(contentRect: NSRect(origin: .zero, size: size))
        panel.contentView = hosting
        panel.alphaValue = CGFloat(configuration.opacity)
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

    private func reconcilePanels(show: Bool) {

        let screens = NSScreen.screens
        let targetKeys = Set(screens.map(ObjectIdentifier.init))
        for key in panels.keys.filter({ !targetKeys.contains($0) }) {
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
    }

    private func position(_ instance: PanelInstance, on screen: NSScreen) {
        let visible = screen.visibleFrame
        // `problem` conditionally inserts a banner. Force SwiftUI/AppKit to
        // settle that published change before measuring, or the first failure
        // message can be positioned with the smaller pre-banner size.
        instance.hostingView.layoutSubtreeIfNeeded()
        let size = instance.hostingView.fittingSize
        let margin = CGFloat(configuration.margin)

        let frame: NSRect
        if source == .wand {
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
}
