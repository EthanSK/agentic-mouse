import AppKit
import ApplicationServices

/// Ethan's “chat underneath” is the next chat before Pin/Unpin reorders the
/// sidebar. Next Thread after the move would start in the new section.
/// Never guess by screen position or substitute a same-named destination.
/// — GPT-6.3 Astra
struct CodexPinNavigation {
    struct Row {
        let button: AXUIElement
        let title: String
        let selected: Bool
    }

    let window: AXUIElement
    let source: Row
    let destination: Row
    let wasPinned: Bool

    static func pair(in rows: [Row]) -> (Row, Row)? {
        guard let index = rows.firstIndex(where: \.selected),
              index + 1 < rows.count,
              rows.lastIndex(where: \.selected) == index,
              !rows[index].title.isEmpty, !rows[index + 1].title.isEmpty,
              rows.filter({ $0.title == rows[index].title }).count == 1 else { return nil }
        return (rows[index], rows[index + 1])
    }

    static func capture(pid: pid_t) -> CodexPinNavigation? {
        let deadline = ProcessInfo.processInfo.systemUptime + 0.18
        guard let window = focusedWindow(pid),
              let rows = rows(in: window, deadline: deadline),
              let (source, destination) = pair(in: rows),
              let pinned = pinState(source.button), pinState(destination.button) != nil,
              isSelected(source.button), focusedWindow(pid) == window,
              ProcessInfo.processInfo.systemUptime < deadline else { return nil }
        return Self(window: window, source: source, destination: destination, wasPinned: pinned)
    }

    func matches(_ rows: [Row], pinned: Bool) -> Bool {
        guard pinned != wasPinned, rows.filter(\.selected).count == 1,
              rows.filter({ $0.title == source.title }).count == 1,
              rows.contains(where: { $0.selected && $0.title == source.title }) else { return false }
        return rows.contains { !$0.selected && $0.button == destination.button && $0.title == destination.title }
    }

    /// Only the follow-up waits for confirmation. The shortcut is never
    /// repeated, even when Codex is slow or the sidebar is hidden. — GPT-6.3 Astra
    func advance(pid: pid_t, allowed: @MainActor () -> Bool) async {
        let deadline = ProcessInfo.processInfo.systemUptime + 0.65
        while !Task.isCancelled, ProcessInfo.processInfo.systemUptime < deadline {
            do { try await Task.sleep(for: .milliseconds(45)) } catch { return }
            guard await allowed(), !Task.isCancelled, Self.focusedWindow(pid) == window,
                  let rows = Self.rows(in: window, deadline: deadline) else { return }
            guard let current = rows.first(where: \.selected) else { continue }
            guard current.title == source.title else { return }
            guard let pinned = Self.pinState(current.button), pinned != wasPinned else { continue }
            guard matches(rows, pinned: pinned), Self.pinState(destination.button) != nil else { return }
            await MainActor.run {
                guard !Task.isCancelled, allowed(), Self.focusedWindow(pid) == window,
                      Self.isSelected(current.button),
                      Self.value(current.button, "AXTitle") as? String == source.title,
                      let targetWindow = Self.value(destination.button, "AXWindow"), CFEqual(targetWindow, window),
                      Self.value(destination.button, "AXTitle") as? String == destination.title,
                      Self.value(destination.button, "AXEnabled") as? Bool == true,
                      ProcessInfo.processInfo.systemUptime < deadline else { return }
                AXUIElementPerformAction(destination.button, kAXPressAction as CFString)
            }
            return
        }
    }

    private static func focusedWindow(_ pid: pid_t) -> AXUIElement? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.025)
        guard let window = value(app, "AXFocusedWindow"),
              CFGetTypeID(window) == AXUIElementGetTypeID() else { return nil }
        return (window as! AXUIElement)
    }

    private static func value(_ node: AXUIElement, _ key: String) -> CFTypeRef? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(node, key as CFString, &result) == .success else { return nil }
        return result
    }

    // Codex's sidebar buttons expose AXSelected=false even for the open
    // thread. Treat a missing or ambiguous emphasis marker as unknown. — GPT-6.3 Astra
    private static let emphasis = "[--color-text:var(--color-text-emphasis)]"

    private static func isSelected(_ button: AXUIElement) -> Bool {
        (value(button, "AXDOMClassList") as? [String])?.contains(emphasis) == true
    }

    private static func pinState(_ button: AXUIElement) -> Bool? {
        let children = value(button, "AXChildren") as? [AXUIElement] ?? []
        let actions = children.flatMap { [$0] + (value($0, "AXChildren") as? [AXUIElement] ?? []) }
            .filter { value($0, "AXRole") as? String == "AXButton" }
            .compactMap { value($0, "AXDescription") as? String }
            .filter { $0 == "Pin chat" || $0 == "Unpin chat" }
        return actions.count == 1 ? actions[0] == "Unpin chat" : nil
    }

    /// Read the rendered navigation lists in order, skipping conversation
    /// content and the controls inside each chat. Batch IPC per node to keep
    /// the button responsive even with many pinned chats. — GPT-6.3 Astra
    private static func rows(in window: AXUIElement, deadline: TimeInterval) -> [Row]? {
        let keys = ["AXSubrole", "AXRole", "AXDOMClassList", "AXTitle", "AXChildren"] as CFArray
        var pending = [(window, false, false)]
        var rows = [Row]()
        var remaining = 1200
        while let (node, navigation, list) = pending.popLast() {
            remaining -= 1
            var values: CFArray?
            guard remaining >= 0, ProcessInfo.processInfo.systemUptime < deadline,
                  AXUIElementCopyMultipleAttributeValues(node, keys, [], &values) == .success,
                  let fields = values as? [Any], fields.count == 5 else { return nil }
            let subrole = fields[0] as? String
            if subrole == "AXLandmarkMain" { continue }
            let inNavigation = navigation || subrole == "AXLandmarkNavigation"
            let inList = list || (inNavigation && subrole == "AXContentList")
            if inList, fields[1] as? String == "AXButton",
               let classes = fields[2] as? [String], classes.contains("sidebar-item") {
                rows.append(Row(button: node, title: fields[3] as? String ?? "", selected: classes.contains(emphasis)))
                continue
            }
            for child in (fields[4] as? [AXUIElement] ?? []).reversed() {
                pending.append((child, inNavigation, inList))
            }
        }
        return rows
    }
}
