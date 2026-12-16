import AppKit
import CodexNativeControls

/// A wheel belongs to one foreground window and one region. Never warp the pointer
/// or choose the window underneath it. Only read roles and geometry. — GPT-6.3 Astra
struct KeyboardScrollTarget: Equatable {
    let window: CGWindowID
    let bounds: CGRect
    let region: CGRect

    var point: CGPoint { CGPoint(x: region.midX, y: region.midY) }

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
        guard let first = choices.first else { return nil }
        guard choices.count == 1 || area(first) > area(choices[1]) * 1.4 else { return nil }
        return first
    }

    static func resolve(pid: pid_t) -> Self? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.06)
        guard let window: AXUIElement = CodexAX.attribute(app, kAXFocusedWindowAttribute),
              let frame = rect(window), frame.width >= 100, frame.height >= 80,
              CodexAX.role(window) == kAXWindowRole,
              CodexAX.string(window, kAXSubroleAttribute) != kAXDialogSubrole,
              let id = windowNumber(pid: pid, frame: frame) else { return nil }
        let focus: AXUIElement? = CodexAX.attribute(app, kAXFocusedUIElementAttribute)
        if let focus {
            if let owner: AXUIElement = CodexAX.attribute(focus, kAXWindowAttribute),
               !CFEqual(owner, window) { return nil }
            if CodexAX.string(focus, kAXSubroleAttribute) == kAXSecureTextFieldSubrole { return nil }
        }
        let focused = focus.flatMap { scrollAncestor($0, window: window) }
        var samples: [CGRect] = []
        if focused == nil {
            // Hit-test the content rather than walking a long document. — GPT-6.3 Astra
            for x: CGFloat in [0.5, 0.28, 0.72] {
                var hit: AXUIElement?
                guard AXUIElementCopyElementAtPosition(app, Float(frame.minX + x * frame.width),
                    Float(frame.midY), &hit) == .success, let hit else { continue }
                if let region = scrollAncestor(hit, window: window) { samples.append(region) }
            }
        }
        guard let region = region(in: frame, focused: focused, samples: samples) else { return nil }
        return .init(window: id, bounds: frame, region: region)
    }

    private static func scrollAncestor(_ start: AXUIElement, window: AXUIElement) -> CGRect? {
        var current: AXUIElement? = start
        for _ in 0..<32 {
            guard let node = current, !CFEqual(node, window) else { return nil }
            AXUIElementSetMessagingTimeout(node, 0.06)
            let role = CodexAX.role(node)
            if [kAXScrollAreaRole, "AXWebArea", kAXTableRole, kAXOutlineRole, kAXListRole].contains(role),
               let frame = rect(node), frame.width >= 60, frame.height >= 48,
               let owner: AXUIElement = CodexAX.attribute(node, kAXWindowAttribute), CFEqual(owner, window) {
                return frame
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

    private static func windowNumber(pid: pid_t, frame: CGRect) -> CGWindowID? {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                       kCGNullWindowID) as? [[String: Any]] else { return nil }
        for row in windows {
            guard row[kCGWindowOwnerPID as String] as? pid_t == pid,
                  row[kCGWindowLayer as String] as? Int == 0,
                  let raw = row[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: raw),
                  abs(frame.minX - rect.minX) < 2, abs(frame.minY - rect.minY) < 2,
                  abs(frame.width - rect.width) < 2, abs(frame.height - rect.height) < 2 else { continue }
            return row[kCGWindowNumber as String] as? CGWindowID
        }
        return nil
    }
}
