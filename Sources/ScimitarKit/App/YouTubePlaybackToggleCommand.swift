import Foundation

/// Exact same-mouse cell6 + wheel click; never a global media key or a wand command. — GPT-6.1 Sol
public struct YouTubePlaybackToggleCommand: Equatable, Codable, Sendable {
    public static let commandName = "agentic_mouse_youtube_playback_toggle"
    public let command: String
    public let source: MouseSource
    public let physicalCell: PhysicalCell

    public init(source: MouseSource) {
        command = Self.commandName
        self.source = source
        physicalCell = .youtubeBackFiveSeconds
    }

    private enum CodingKeys: String, CodingKey {
        case command, source
        case physicalCell = "physical_cell"
    }

    public static func decode(_ data: Data) throws -> Self {
        let value = try JSONDecoder().decode(Self.self, from: data)
        guard value.command == commandName, value.physicalCell == .youtubeBackFiveSeconds,
              value.source == .corsair || value.source == .razer else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "unexpected YouTube playback toggle"))
        }
        return value
    }
}
