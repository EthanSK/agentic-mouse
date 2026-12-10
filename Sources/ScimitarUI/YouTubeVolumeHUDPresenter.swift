// Shows the physical mice's held YouTube volume control using the existing
// click-through HUD panel. AppDelegate owns its input lifecycle. — GPT-6.1 Sol
import AppKit
import ScimitarKit
import SwiftUI

/// A speaker at the top-left of each display, independent of whether the
/// full Default legend is open. Arrows describe sent steps, never a guessed level. — GPT-6.1 Sol
@MainActor
public final class YouTubeVolumeHUDPresenter: NSObject {
    private var sources: Set<MouseSource> = []
    private var panels: [HUDPanel] = []
    private var views: [NSHostingView<YouTubeVolumeHUDView>] = []
    private let screenFrames: () -> [CGRect]
    private let present: (NSPanel) -> Void
    private(set) var feedback = YouTubeVolumeHUDFeedback()

    public override convenience init() {
        self.init(screenFrames: { NSScreen.screens.map(\.visibleFrame) },
                  present: { $0.orderFrontRegardless() })
    }

    init(screenFrames: @escaping () -> [CGRect], present: @escaping (NSPanel) -> Void) {
        self.screenFrames = screenFrames
        self.present = present
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(displaysChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    public func setHeld(_ held: Bool, for source: MouseSource) {
        guard source.isPhysicalAdapter else { return }
        if held {
            guard sources.insert(source).inserted else { return }
        } else {
            guard sources.remove(source) != nil else { return }
        }
        feedback = .init()
        render()
    }

    public func recordStep(for source: MouseSource, action: YouTubeVolumeAction, sent: Bool) {
        guard sources.contains(source) else { return }
        feedback = .init(isIncreasing: action.percentagePoints > 0, sent: sent, revision: feedback.revision &+ 1)
        render()
    }

    public func hideAll() {
        sources.removeAll()
        feedback = .init()
        render()
    }

    var isVisible: Bool { !panels.isEmpty }
    var panelFrames: [CGRect] { panels.map(\.frame) }
    var panelCannotTakeInput: Bool { panels.allSatisfy { !$0.canBecomeKey && !$0.canBecomeMain && $0.ignoresMouseEvents } }

    @objc private func displaysChanged() { render() }

    private func render() {
        let frames = sources.isEmpty ? [] : screenFrames()
        while panels.count > frames.count {
            panels.removeLast().orderOut(nil)
            views.removeLast()
        }
        for (index, visibleFrame) in frames.enumerated() {
            let size = CGSize(width: min(238, max(1, visibleFrame.width - 24)), height: min(60, visibleFrame.height))
            let frame = CGRect(x: visibleFrame.minX + min(12, max(0, visibleFrame.width - size.width)),
                y: max(visibleFrame.minY, visibleFrame.maxY - size.height - 12), width: size.width, height: size.height)
            let view = YouTubeVolumeHUDView(feedback: feedback)
            if index < panels.count {
                panels[index].setFrame(frame, display: true)
                views[index].rootView = view
            } else {
                let panel = HUDPanel(contentRect: frame)
                let hosting = NSHostingView(rootView: view)
                panel.contentView = hosting
                panels.append(panel)
                views.append(hosting)
                present(panel)
            }
        }
    }
}

/// Only actual dispatch is shown; the current volume percentage is owned by
/// the player and is not available in the relative-step notification. — GPT-6.1 Sol
struct YouTubeVolumeHUDFeedback: Equatable {
    var isIncreasing: Bool?
    var sent = true
    var revision = 0

    var symbol: String {
        guard sent else { return "exclamationmark.circle" }
        guard let isIncreasing else { return "arrow.up.arrow.down" }
        return isIncreasing ? "arrow.up" : "arrow.down"
    }
}

struct YouTubeVolumeHUDView: View {
    let feedback: YouTubeVolumeHUDFeedback

    var body: some View {
        HStack(spacing: 12) {
            speaker
            Text("YouTube Volume").font(.system(size: 17, weight: .semibold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.7)
            Image(systemName: feedback.symbol).font(.system(size: 17, weight: .semibold))
                .foregroundStyle(feedback.sent ? Color.primary : Color.orange)
                .frame(width: 20)
        }
        .padding(.horizontal, 14).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var speaker: some View {
        if #available(macOS 14, *) {
            Image(systemName: "speaker.wave.2.fill").font(.system(size: 23))
                .symbolEffect(.bounce, value: feedback.revision)
        } else {
            Image(systemName: "speaker.wave.2.fill").font(.system(size: 23))
        }
    }
}
