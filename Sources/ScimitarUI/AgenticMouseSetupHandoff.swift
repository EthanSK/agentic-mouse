import AppKit
import SwiftUI

/// Ethan's Ask Agent prepares an editable request from the shipped originals.
/// Opening an app never pastes, submits, grants access or runs setup. — GPT-6.1 Sol
enum AgenticMouseSetupHandoff {
    struct PreparedRequest: Identifiable {
        let id = UUID()
        let text: String
    }

    struct Agent {
        let name: String
        let url: URL
    }

    @MainActor
    static func availableAgent(resolve: (String) -> URL? = NSWorkspace.shared.urlForApplication(withBundleIdentifier:)) -> Agent? {
        for (name, identifier) in [("Codex", "com.openai.codex"), ("Claude", "com.anthropic.claudefordesktop")] {
            if let url = resolve(identifier) { return Agent(name: name, url: url) }
        }
        return nil
    }

    static func request(snapshot: AgenticMouseControlSnapshot, reproduction: String, agentGuide: String) -> String? {
        guard let start = reproduction.range(of: "```text\n"),
              let end = reproduction.range(of: "\n```", range: start.upperBound..<reproduction.endIndex),
              !agentGuide.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let prompt = reproduction[start.upperBound..<end.lowerBound]
        let status = """
        Current Agentic Mouse setup status (\(snapshot.version)):
        Corsair connected: \(snapshot.corsairConnected)
        Razer connected: \(snapshot.razerConnected)
        Agentic Mouse Accessibility allowed: \(snapshot.accessibilityGranted)
        Karabiner profile selected: \(snapshot.setup.selectedProfile != nil)
        Complete runtime rules installed: \(snapshot.setup.rulesCurrent)
        Current blocker: \(snapshot.issue ?? "None reported")
        """
        return "\(prompt)\n\n\(status)\n\n--- docs/AGENT-SETUP.md ---\n\(agentGuide)\n\n--- docs/REPRODUCE.md ---\n\(reproduction)"
    }

    static func request(snapshot: AgenticMouseControlSnapshot, bundle: Bundle = .main) -> String? {
        guard let reproduceURL = bundle.url(forResource: "ReproduceGuide", withExtension: "md"),
              let agentURL = bundle.url(forResource: "AgentSetupGuide", withExtension: "md"),
              let reproduce = try? String(contentsOf: reproduceURL, encoding: .utf8),
              let guide = try? String(contentsOf: agentURL, encoding: .utf8) else { return nil }
        return request(snapshot: snapshot, reproduction: reproduce, agentGuide: guide)
    }
}

/// Only the explicit buttons copy text or open a resolved installed app;
/// keeping the request visible gives the user the final send decision. — GPT-6.1 Sol
struct AgenticMouseSetupHandoffView: View {
    @Environment(\.dismiss) private var dismiss
    @State var request: String
    let agent: AgenticMouseSetupHandoff.Agent?
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ask Agent").font(.title2.bold())
            Text("Review the request, copy it, then paste it into your agent. Nothing is sent automatically.")
                .foregroundStyle(.secondary)
            TextEditor(text: $request).font(.system(.body, design: .monospaced))
                .accessibilityLabel("Setup request").frame(minHeight: 220)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator))
            if let message { Text(message).font(.callout).foregroundStyle(.secondary) }
            if agent == nil {
                Text("No supported agent app found. Copy the request and open your agent.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            HStack {
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if let agent {
                    Button("Open \(agent.name)") {
                        if !NSWorkspace.shared.open(agent.url) {
                            message = "Could not open \(agent.name). Copy the request and open your agent."
                        }
                    }
                }
                Button("Copy request") {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    message = pasteboard.setString(request, forType: .string) ? "Request copied" : "Could not copy the request"
                }.keyboardShortcut("c", modifiers: [.command, .shift])
            }
        }.padding(22).frame(width: 540, height: 440)
    }
}
