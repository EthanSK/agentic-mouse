import AppKit
import CodexNativeControls
import ScimitarKit

/// A wheel belongs to one foreground window and one region. Never warp the pointer
/// or choose the window underneath it. Only read roles and geometry. — GPT-6.3 Astra
struct KeyboardScrollTarget: Equatable {
    let window: CGWindowID
    let bounds: CGRect
    let region: CGRect
    var viewport: AXUIElement?

    // In Codex the middle of a web area can land in a different chat.
    // Keep the exact composer, pane and verified point for the whole hold. — GPT-6.3 Astra
    var composer: AXUIElement?
    var anchor: CGPoint?
    var point: CGPoint { anchor ?? CGPoint(x: region.midX, y: region.midY) }

    // Keep the original wheel point during a hold. Scrolling can resize a web
    // area, and a transient missing area must not select the whole window.
    // A new window, different pane or lost anchor cancels. — GPT-6.3 Astra
    func proof(from fresh: Self?, age: TimeInterval = 0) -> ArrowScrollHold.Proof {
        guard let fresh else { return .unavailable }
        guard fresh.window == window, fresh.bounds == bounds else { return .changed }
        guard age >= 0, age < Self.freshFor else { return .unavailable }
        guard anchor == fresh.anchor, composer == fresh.composer else { return .changed }
        switch (viewport, fresh.viewport) {
        case let (old?, new?):
            return CFEqual(old, new) && fresh.region.contains(point) ? .same : .changed
        case (nil, nil): return region == fresh.region ? .same : .changed
        case (_?, nil): return .unavailable
        case (nil, _?): return fresh.region.contains(point) ? .same : .changed
        }
    }

    static let freshFor: TimeInterval = 0.25

    // A focused scroll pane wins, even in a split view. Without one, favour a
    // single main viewport and decline two equally plausible panes. — GPT-6.3 Astra
    static func region(in window: CGRect, focused: CGRect?, samples: [CGRect]) -> CGRect? {
        func visible(_ frame: CGRect) -> CGRect? {
            let clipped = window.intersection(frame)
            return clipped.width >= 60 && clipped.height >= 48 ? clipped : nil
        }
        if let focused, let result = visible(focused) { return result }
        var choices: [CGRect] = []
        for frame in samples.compactMap(visible) where !choices.contains(frame) { choices.append(frame) }
        func area(_ rect: CGRect) -> CGFloat { rect.width * rect.height }
        choices.sort { area($0) > area($1) }
        // Some apps paint the entire document themselves. Scroll the middle
        // of the confirmed content window if it exposes no scroll panes. A
        // failed clip or two plausible panes must still refuse. — GPT-6.3 Astra
        guard let first = choices.first else {
            guard focused == nil, samples.isEmpty, window.width >= 160, window.height >= 140 else { return nil }
            return window
        }
        guard choices.count == 1 || area(first) > area(choices[1]) * 1.4 else { return nil }
        return first
    }

    static func resolve(pid: pid_t) -> Self? {
        let codex = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == CodexMode.bundleIdentifier
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.06)
        let focus: AXUIElement? = CodexAX.attribute(app, kAXFocusedUIElementAttribute)
        if let focus, CodexAX.string(focus, kAXSubroleAttribute) == kAXSecureTextFieldSubrole { return nil }
        let owner: AXUIElement? = focus.flatMap { CodexAX.attribute($0, kAXWindowAttribute) }
        let focusedWindow: AXUIElement? = CodexAX.attribute(app, kAXFocusedWindowAttribute)
        let candidates = visibleWindows(pid: pid)
        guard let window = focusedWindow ?? owner else {
            return codex ? nil : soleWindow(candidates)
        }
        if let owner, !CFEqual(owner, window) { return nil }
        AXUIElementSetMessagingTimeout(window, 0.06)
        guard CodexAX.role(window) == kAXWindowRole,
              ![kAXDialogSubrole, kAXSystemDialogSubrole].contains(CodexAX.string(window, kAXSubroleAttribute)),
              CodexAX.attribute(window, kAXModalAttribute) as Bool? != true,
              let frame = rect(window), frame.width >= 100, frame.height >= 80,
              let id = candidates.first(where: { matches($0.bounds, frame) })?.window else { return nil }
        if codex {
            return conversation(app: app, pid: pid, window: window, frame: frame, id: id)
        }
        let focused = focus.flatMap { scrollAncestor($0, window: window) }
        var samples: [Viewport] = []
        if focused == nil {
            // Hit-test the content rather than walking a long document. — GPT-6.3 Astra
            for x: CGFloat in [0.5, 0.28, 0.72] {
                var hit: AXUIElement?
                guard AXUIElementCopyElementAtPosition(app, Float(frame.minX + x * frame.width),
                    Float(frame.midY), &hit) == .success, let hit else { continue }
                if let region = scrollAncestor(hit, window: window) { samples.append(region) }
            }
        }
        guard let region = region(in: frame, focused: focused?.frame, samples: samples.map(\.frame)) else { return nil }
        let matched = focused ?? samples.first { $0.frame.intersection(frame) == region }
        return .init(window: id, bounds: frame, region: region, viewport: matched?.element)
    }

    // Ask Codex for its own focused composer even with Agent Flow's floating
    // editor in front. This runs only on the resolver queue in focused mode.
    private static func conversation(app: AXUIElement, pid: pid_t, window: AXUIElement,
                                     frame: CGRect, id: CGWindowID) -> Self? {
        guard let pane = CodexComposerFocus.conversation(in: window),
              let input = CodexComposerFocus.input(in: pane),
              CodexComposerFocus.hasInternalFocus(input, pid: pid),
              CodexAX.attribute(input, kAXExpandedAttribute) as Bool? != true,
              let bounds = rect(pane), let draft = rect(input) else { return nil }
        for point in ArrowScroll.anchors(window: frame, pane: bounds, input: draft) {
            var hit: AXUIElement?
            guard AXUIElementCopyElementAtPosition(app, Float(point.x), Float(point.y), &hit) == .success
                else { continue }
            for _ in 0..<48 {
                guard let node = hit else { break }
                if CFEqual(node, pane) {
                    return .init(window: id, bounds: frame, region: bounds, viewport: pane,
                                 composer: input, anchor: point)
                }
                AXUIElementSetMessagingTimeout(node, 0.02)
                let role = CodexAX.role(node)
                if role.isEmpty || ["AXWindow", "AXWebArea", "AXScrollArea"].contains(role) { break }
                hit = CodexAX.parent(node)
            }
        }
        return nil
    }

    private typealias Viewport = (frame: CGRect, element: AXUIElement)
    private static func scrollAncestor(_ start: AXUIElement, window: AXUIElement) -> Viewport? {
        var current: AXUIElement? = start
        for _ in 0..<32 {
            guard let node = current, !CFEqual(node, window) else { return nil }
            AXUIElementSetMessagingTimeout(node, 0.06)
            let role = CodexAX.role(node)
            if [kAXScrollAreaRole, "AXWebArea", kAXTableRole, kAXOutlineRole, kAXListRole].contains(role),
               let frame = rect(node), frame.width >= 60, frame.height >= 48,
               let owner: AXUIElement = CodexAX.attribute(node, kAXWindowAttribute), CFEqual(owner, window) {
                return (frame, node)
            }
            current = CodexAX.parent(node)
        }
        return nil
    }

    private static func rect(_ element: AXUIElement) -> CGRect? {
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let position: AXValue = CodexAX.attribute(element, kAXPositionAttribute),
              let dimensions: AXValue = CodexAX.attribute(element, kAXSizeAttribute),
              AXValueGetValue(position, .cgPoint, &origin),
              AXValueGetValue(dimensions, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    static func soleWindow(_ windows: [Self]) -> Self? {
        guard windows.count == 1, let only = windows.first,
              only.bounds.width >= 160, only.bounds.height >= 140 else { return nil }
        return only
    }

    private static func matches(_ rect: CGRect, _ frame: CGRect) -> Bool {
        abs(frame.minX - rect.minX) < 2 && abs(frame.minY - rect.minY) < 2 &&
            abs(frame.width - rect.width) < 2 && abs(frame.height - rect.height) < 2
    }

    private static func visibleWindows(pid: pid_t) -> [Self] {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                       kCGNullWindowID) as? [[String: Any]] else { return [] }
        return windows.compactMap { row in
            guard row[kCGWindowOwnerPID as String] as? pid_t == pid,
                  row[kCGWindowLayer as String] as? Int == 0,
                  let raw = row[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: raw),
                  let number = row[kCGWindowNumber as String] as? CGWindowID,
                  number > 0, !rect.isEmpty else { return nil }
            return Self(window: number, bounds: rect, region: rect)
        }
    }
}

extension ArrowScroll {
    /// A tall summary panel can cover the entire right margin. Prefer the gutter
    /// between the message rail and transcript, and check the actual hit before
    /// sending any wheel events. Found with Claude Fable 5.2 and fixed by GPT-6.3 Astra.
    static func anchors(window: CGRect, pane: CGRect, input: CGRect) -> [CGPoint] {
        guard window.insetBy(dx: -1, dy: -1).contains(pane), pane.width >= 120,
              !input.isEmpty, pane.contains(CGPoint(x: input.midX, y: input.midY)),
              input.minY - pane.minY >= 100 else { return [] }
        let y = (pane.minY + input.minY) / 2
        var columns = [min(pane.maxX - 20, input.maxX + 16)]
        if input.minX - pane.minX >= 80 { columns.append(input.minX - 16) }
        // Narrow panes may have no spare gutter.
        columns.append(pane.minX + pane.width / 3)
        return columns.map { CGPoint(x: $0, y: y) }.filter { pane.contains($0) && window.contains($0) }
    }
}
