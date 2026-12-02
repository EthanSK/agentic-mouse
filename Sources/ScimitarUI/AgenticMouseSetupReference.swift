import Foundation
import ScimitarKit

/// Ethan's complete first-run reference reads packaged native mapping output
/// and the owning Markdown guide. It never probes or changes hardware. — GPT-6.1 Sol
struct AgenticMouseSetupReference {
    let map: Map?
    let topics: [Topic]

    init(bundle: Bundle = .main) {
        self.init(mapData: bundle.url(forResource: "SetupMap", withExtension: "json").flatMap { try? Data(contentsOf: $0) },
                  guideText: bundle.url(forResource: "SetupGuide", withExtension: "md")
                    .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "")
    }

    init(mapData: Data?, guideText: String) {
        map = mapData.flatMap { try? JSONDecoder().decode(Map.self, from: $0) }
        topics = Self.parseTopics(guideText)
    }

    static func parseTopics(_ text: String) -> [Topic] {
        text.components(separatedBy: "\n## ").dropFirst().compactMap { part in
            guard let newline = part.firstIndex(of: "\n") else { return nil }
            return Topic(title: String(part[..<newline]),
                         paragraphs: part[part.index(after: newline)...]
                            .components(separatedBy: "\n\n")
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty })
        }
    }

    struct Topic: Identifiable {
        var id: String { title }
        let title: String
        let paragraphs: [String]
    }

    struct Map: Decodable {
        let sources: [String: Source]
        struct Source: Decodable {
            let modes: [String: Mode]
            let defaults: [String: Mode]
        }
        struct Mode: Decodable {
            let title: String
            let controls: [Control]
        }
        struct Control: Decodable, Identifiable {
            var id: Int { printed }
            let printed: Int
            let title: String
            let next: String?
            let wheel: Wheel?
            let keypad: Keypad?
            struct Wheel: Decodable { let up: String?; let down: String? }
            struct Keypad: Decodable { let cycle: [String]; let digit: String?; let holdCaption: String? }
        }
    }
}
