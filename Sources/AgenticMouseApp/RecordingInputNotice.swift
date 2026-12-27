import AppKit

/// Karabiner sends Primary directly to Agent Flow, including when Agentic Mouse
/// is busy. Its companion press can only explain an unreachable recording input.
/// A listening receiver owns all further decisions, including the unlock gate.
@MainActor
final class RecordingInputNotice {
    let notice = BlockedActionNotice()
    private var sessionStart: TimeInterval = 0

    private var updateExit: (pid: pid_t, time: TimeInterval)?
    private var observer: NSObjectProtocol?

    init() {
        observer = DistributedNotificationCenter.default().addObserver(
            forName: .init("com.ethansk.AgentFlow.updateExit.v1"), object: nil, queue: .main
        ) { [weak self] note in
            guard let raw = note.object as? String, let pid = Int32(raw), pid > 1,
                  let time = note.userInfo?["sentAt"] as? Double,
                  (0..<2).contains(Date().timeIntervalSince1970 - time),
                  NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == "com.ethansk.VoiceInkPlusPlus"
            else { return }
            MainActor.assumeIsolated { self?.updateExit = (pid, time) }
        }
    }

    deinit {
        if let observer { DistributedNotificationCenter.default().removeObserver(observer) }
    }

    static func matches(_ data: Data) -> Bool {
        guard data.count <= 256,
              let payload = try? JSONDecoder().decode([String: String].self, from: data),
              payload.count == 2, payload["command"] == "agentic_mouse_check_recording_input"
        else { return false }
        return payload["source"] == "corsair" || payload["source"] == "razer"
    }

    static func message(error: Int32?, running: Bool, launching: Bool, updateExitAge: TimeInterval? = nil) -> String? {
        guard let error else { return nil }
        if error == EACCES || error == EPERM {
            return "Agentic Mouse was denied access to Agent Flow. Try the keyboard shortcut."
        }
        if !running, let updateExitAge, (0..<30).contains(updateExitAge) {
            return "Agent Flow closed for an update. Press again after it reopens."
        }
        if !running { return "Open Agent Flow, then press the recording button again." }
        if launching { return "Agent Flow is starting. Press again when it’s open." }
        return "Agent Flow can’t receive mouse presses. Try the keyboard shortcut."
    }

    func reset() {
        sessionStart = ProcessInfo.processInfo.systemUptime
        updateExit = nil
        notice.reset()
    }

    func check(inputTime: TimeInterval) {
        let now = ProcessInfo.processInfo.systemUptime
        guard inputTime >= sessionStart, (0..<2).contains(now - inputTime) else { return }
        let path = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/VoiceInkPlusPlus/MouseInput/p.sock").path
        guard let error = KarabinerUserCommandReceiver.connectionError(at: path) else {
            updateExit = nil
            notice.recordingAvailable()
            return
        }
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.ethansk.VoiceInkPlusPlus")
            .filter { !$0.isTerminated }
        if apps.contains(where: { $0.processIdentifier != updateExit?.pid }) { updateExit = nil }
        guard let text = Self.message(error: error, running: !apps.isEmpty,
                                      launching: apps.count == 1 && !apps[0].isFinishedLaunching,
                                      updateExitAge: updateExit.map { Date().timeIntervalSince1970 - $0.time }) else { return }
        notice.show(text, recording: true)
    }
}

/// One quiet panel for explicit failures. A successful recording probe
/// must never dismiss a different action’s explanation.
struct BlockedActionFeedback {
    private var last: (message: String, recording: Bool, time: TimeInterval)?
    var isRecordingNotice: Bool { last?.recording == true }

    mutating func admit(_ text: String, recording: Bool, now: TimeInterval) -> Bool {
        if let last, last.message == text, last.recording == recording, now - last.time < 5 { return false }
        last = (text, recording, now)
        return true
    }
}

@MainActor
final class BlockedActionNotice {
    private var panel: NSPanel?
    private var feedback = BlockedActionFeedback()

    func recordingAvailable() {
        if feedback.isRecordingNotice { reset() }
    }

    func reset() {
        panel?.orderOut(nil)
        panel = nil
        feedback = BlockedActionFeedback()
    }

    func show(_ text: String, recording: Bool = false) {
        guard let screen = NSScreen.main,
              feedback.admit(text, recording: recording, now: ProcessInfo.processInfo.systemUptime) else { return }
        panel?.orderOut(nil)
        // A non-activating, click-through panel also works with notifications muted.
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.alignment = .center
        label.preferredMaxLayoutWidth = min(430, screen.visibleFrame.width - 72)
        let size = label.fittingSize
        label.frame = NSRect(origin: NSPoint(x: 18, y: 12), size: size)
        let frame = NSRect(x: screen.visibleFrame.midX - size.width / 2 - 18,
                           y: screen.visibleFrame.maxY - size.height - 54,
                           width: size.width + 36, height: size.height + 24)
        let notice = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        notice.ignoresMouseEvents = true
        notice.hidesOnDeactivate = false
        notice.level = .floating
        notice.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        notice.isOpaque = false
        notice.backgroundColor = .clear
        notice.hasShadow = true
        let background = NSVisualEffectView(frame: NSRect(origin: .zero, size: frame.size))
        background.material = .popover
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 14
        background.layer?.masksToBounds = true
        background.addSubview(label)
        notice.contentView = background
        panel = notice
        notice.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self, weak notice] in
            guard let self, let notice, self.panel === notice else { return }
            notice.orderOut(nil)
            self.panel = nil
        }
    }
}
