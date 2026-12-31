import AppKit
import Foundation
import ScimitarKit

/// Invokes a small allow-listed command inside VS Code through the companion
/// extension's supported URI handler. Cursor History deliberately bypasses
/// synthetic keyboard events: Electron can accept a posted event while never
/// resolving the intended keybinding, whereas the extension calls the built-in
/// VS Code command directly.
@MainActor
final class VSCodeCommandBridge {
    enum Action: String, Equatable {
        case cursorHistoryBack = "cursor-history/back"
        case cursorHistoryForward = "cursor-history/forward"
        case toggleTerminal = "terminal/toggle"

        var displayName: String {
            switch self {
            case .cursorHistoryBack, .cursorHistoryForward:
                return "Cursor History"
            case .toggleTerminal:
                return "Toggle Terminal"
            }
        }
    }

    struct BridgeError: Error, CustomStringConvertible, Equatable {
        let description: String
    }

    struct Target: Equatable {
        let processIdentifier: pid_t
        let applicationURL: URL
        let isActive: Bool
    }

    typealias TargetResolver = @MainActor () -> Target?
    typealias URLOpener = @MainActor (
        _ url: URL,
        _ applicationURL: URL,
        _ completion: @escaping (Error?) -> Void
    ) -> Void
    typealias Completion = @MainActor (Result<Void, BridgeError>) -> Void
    typealias InputAllowedProvider = @MainActor () -> Bool

    static let extensionIdentifier = "ethansk.agentic-mouse-vscode-bridge"
    static let betterGitExtensionIdentifier = "ethansk.better-git-vscode"
    static let targetBundleIdentifier = "com.microsoft.VSCode"

    private let targetResolver: TargetResolver
    private let openURL: URLOpener
    private let inputAllowed: InputAllowedProvider

    init(
        targetResolver: @escaping TargetResolver = VSCodeCommandBridge.resolveTarget,
        openURL: @escaping URLOpener = VSCodeCommandBridge.openInBackground,
        inputAllowed: @escaping InputAllowedProvider = { true }
    ) {
        self.targetResolver = targetResolver
        self.openURL = openURL
        self.inputAllowed = inputAllowed
    }

    func perform(
        _ action: Action,
        completion: @escaping Completion
    ) {
        guard let url = Self.url(for: action) else {
            completion(.failure(BridgeError(
                description: "Could not create the VS Code bridge request"
            )))
            return
        }
        perform(url: url, displayName: action.displayName, completion: completion)
    }

    /// A separate prefix is deliberate. Legacy handlers ignore query items on
    /// ordinary cursor history, so a guarded drag must never use that bare path.
    func performWandHistory(_ request: WandVSCodeHistoryRequest, admit: () -> Bool,
                            completion: @escaping Completion) {
        let action: Action = request.direction == .forward ? .cursorHistoryForward : .cursorHistoryBack
        var parts = URLComponents()
        parts.scheme = "vscode"
        parts.host = Self.extensionIdentifier
        parts.path = "/wand/\(action.rawValue)"
        parts.queryItems = [URLQueryItem(name: "id", value: request.id.uuidString),
                            URLQueryItem(name: "sentAt", value: String(request.sentAt)),
                            URLQueryItem(name: "viewportWidth", value: String(request.viewportWidth)),
                            URLQueryItem(name: "lineHeight", value: String(request.lineHeight))]
        guard let url = parts.url else { return }
        perform(url: url, displayName: action.displayName,
                accepts: { $0.processIdentifier == request.pid && admit() }, completion: completion)
    }

    func performStageSelection(
        _ direction: VSCodeStageSelectionDirection,
        source: MouseSource,
        wheelAtMs: Int64? = nil,
        completion: @escaping Completion
    ) {
        guard let url = Self.stageSelectionURL(direction: direction, source: source, wheelAtMs: wheelAtMs) else {
            completion(.failure(BridgeError(
                description: "Could not create the Better Git stage selection request"
            )))
            return
        }
        perform(url: url, displayName: "Stage Selection", completion: completion)
    }

    func performStagePreviewNavigation(
        _ direction: VSCodeStagePreviewDirection,
        source: MouseSource,
        wheelAtMs: Int64? = nil,
        completion: @escaping Completion
    ) {
        guard let url = Self.stagePreviewNavigationURL(direction: direction, source: source, wheelAtMs: wheelAtMs) else {
            completion(.failure(BridgeError(
                description: "Could not create the Better Git preview navigation request"
            )))
            return
        }
        perform(url: url, displayName: "Stage Preview Navigation", completion: completion)
    }

    func performStagePreviewPlay(
        _ packet: VSCodeStagePreviewPlayController.Packet,
        completion: @escaping Completion
    ) {
        guard let url = Self.stagePreviewPlayURL(packet) else {
            completion(.failure(BridgeError(description: "Could not create the Better Git preview navigation request")))
            return
        }
        perform(url: url, displayName: "Stage Preview Navigation", completion: completion)
    }

    func performStagePreviewMode(
        _ active: Bool,
        source: MouseSource,
        initial: Bool = false,
        completion: @escaping Completion
    ) {
        guard let url = Self.stagePreviewModeURL(active: active, source: source, initial: initial) else {
            completion(.failure(BridgeError(
                description: "Could not create the Better Git preview navigation request"
            )))
            return
        }
        perform(url: url, displayName: "Stage Preview Navigation", completion: completion)
    }

    private func perform(
        url: URL,
        displayName: String,
        accepts: (Target) -> Bool = { _ in true },
        completion: @escaping Completion
    ) {
        guard inputAllowed() else {
            completion(.failure(BridgeError(
                description: "Mouse commands are disabled while macOS is locked"
            )))
            return
        }
        guard let target = targetResolver() else {
            completion(.failure(BridgeError(description: "VS Code is not running")))
            return
        }
        guard target.isActive else {
            completion(.failure(BridgeError(
                description: "VS Code must be frontmost for \(displayName)"
            )))
            return
        }

        guard accepts(target) else { return }
        openURL(url, target.applicationURL) { error in
            // LaunchServices can finish on its private open queue; updating the HUD there crashes AppKit after the first wheel action. Always return bridge results on the main queue. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
            DispatchQueue.main.async {
                if let error {
                    completion(.failure(BridgeError(
                        description: "Could not reach the VS Code bridge: \(error.localizedDescription)"
                    )))
                } else {
                    completion(.success(()))
                }
            }
        }
    }

    static func url(for action: Action) -> URL? {
        URL(string: "vscode://\(extensionIdentifier)/\(action.rawValue)")
    }

    static func stageSelectionURL(
        direction: VSCodeStageSelectionDirection,
        source: MouseSource,
        wheelAtMs: Int64? = nil
    ) -> URL? {
        var components = URLComponents()
        components.scheme = "vscode"
        components.host = betterGitExtensionIdentifier
        components.path = "/mouse-stage-selection/\(direction.rawValue)"
        components.queryItems = stageReviewQuery(source: source, wheelAtMs: wheelAtMs)
        return components.url
    }

    static func stagePreviewNavigationURL(
        direction: VSCodeStagePreviewDirection,
        source: MouseSource,
        wheelAtMs: Int64? = nil
    ) -> URL? {
        var components = URLComponents()
        components.scheme = "vscode"
        components.host = betterGitExtensionIdentifier
        components.path = "/mouse-stage-preview/\(direction.rawValue)"
        components.queryItems = stageReviewQuery(source: source, wheelAtMs: wheelAtMs)
        return components.url
    }

    static func stagePreviewPlayURL(_ packet: VSCodeStagePreviewPlayController.Packet) -> URL? {
        guard packet.source != .wand, packet.atMs > 0,
              let uuid = UUID(uuidString: packet.id), uuid.uuidString.lowercased() == packet.id,
              packet.id.split(separator: "-")[2].first == "4" else { return nil }
        var components = URLComponents()
        components.scheme = "vscode"
        components.host = betterGitExtensionIdentifier
        components.path = "/mouse-stage-preview-play/\(packet.action.rawValue)"
        components.queryItems = [URLQueryItem(name: "source", value: packet.source.rawValue),
                                 URLQueryItem(name: "id", value: packet.id),
                                 URLQueryItem(name: "atMs", value: String(packet.atMs))]
        return components.url
    }

    // Deliberate side-button presses use the original URL. Only a physical wheel carries its input time.
    private static func stageReviewQuery(source: MouseSource, wheelAtMs: Int64?) -> [URLQueryItem] {
        var query = [URLQueryItem(name: "source", value: source.rawValue)]
        if let wheelAtMs { query.append(URLQueryItem(name: "wheelAtMs", value: String(wheelAtMs))) }
        return query
    }

    static func stagePreviewModeURL(active: Bool, source: MouseSource, initial: Bool = false) -> URL? {
        var components = URLComponents()
        components.scheme = "vscode"
        components.host = betterGitExtensionIdentifier
        components.path = "/mouse-stage-preview-mode/\(active ? "on" : "off")"
        components.queryItems = [URLQueryItem(name: "source", value: source.rawValue)]
        // Only an atomic Eyes-begin hold may label its redundant bootstrap.
        // Legacy begins still need their unmarked URI, including on Better Git 146.
        if active && initial { components.queryItems?.append(URLQueryItem(name: "initial", value: "1")) }
        return components.url
    }

    private static func resolveTarget() -> Target? {
        let applications = NSRunningApplication.runningApplications(
            withBundleIdentifier: targetBundleIdentifier
        )
        // The read-only status helper shares Code's bundle ID. Prefer the
        // actual active main instead of letting that background helper reject
        // a fresh click. Found and fixed by GPT-6.1 Sol.
        let running = applications.filter { !$0.isTerminated }
        guard let application = running.first(where: \.isActive) ?? running.first,
              let applicationURL = application.bundleURL
        else { return nil }
        return Target(
            processIdentifier: application.processIdentifier,
            applicationURL: applicationURL,
            isActive: application.isActive
        )
    }

    private static func openInBackground(
        _ url: URL,
        _ applicationURL: URL,
        _ completion: @escaping (Error?) -> Void
    ) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.addsToRecentItems = false
        NSWorkspace.shared.open(
            [url],
            withApplicationAt: applicationURL,
            configuration: configuration
        ) { _, error in
            completion(error)
        }
    }
}
