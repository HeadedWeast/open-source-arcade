import Foundation

/// The settings of one game that players can save and share.
///
/// Decoding must cope with anything, because configs come from other people: use the
/// default for a setting that's missing, and never let through one that's out of range.
protocol GameSettings: Codable, Equatable {
    /// Marks which game a config is for. Never change it, or old configs stop working.
    static var gameID: String { get }
    static var gameName: String { get }
    init()
    /// Comes with the app, first in the list.
    static var weast: Self { get }
}

/// A game's settings with a name, saved as JSON.
struct GameConfig<Settings: GameSettings>: Codable, Equatable, Identifiable {
    static var longestName: Int { 40 }
    /// Far more than a real config needs.
    static var biggestFile: Int { 500_000 }
    static var weast: Self { GameConfig(name: "Weast's Config", settings: .weast) }

    let id: UUID
    let name: String
    let settings: Settings

    init(id: UUID = UUID(), name: String, settings: Settings) {
        self.id = id
        let name = name.components(separatedBy: .controlCharacters).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        self.name = name.isEmpty ? "My Config" : String(name.prefix(Self.longestName))
        self.settings = settings
    }

    private enum CodingKeys: CodingKey { case game, id, name, settings }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let game = try values.decode(String.self, forKey: .game)
        guard game == Settings.gameID else { throw ConfigError.otherGame }
        self.init(
            id: try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID(),
            name: try values.decode(String.self, forKey: .name),
            settings: try values.decode(Settings.self, forKey: .settings)
        )
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(Settings.gameID, forKey: .game)
        try values.encode(id, forKey: .id)
        try values.encode(name, forKey: .name)
        try values.encode(settings, forKey: .settings)
    }

    // MARK: Sharing

    var file: Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(self)) ?? Data()
    }

    var fileName: String {
        name.components(separatedBy: CharacterSet(charactersIn: "/\\:")).joined(separator: "-")
            + " (\(Settings.gameName)).json"
    }

    /// Reads a config that someone shared.
    init(file: Data) throws {
        guard file.count <= Self.biggestFile else { throw ConfigError.unreadable }
        do {
            let config = try JSONDecoder().decode(Self.self, from: file)
            // A new ID, so it can't clash with one that's already here.
            self.init(name: config.name, settings: config.settings)
        } catch ConfigError.otherGame {
            throw ConfigError.otherGame
        } catch {
            throw ConfigError.unreadable
        }
    }
}

enum ConfigError: Error {
    case otherGame
    case unreadable
}

extension KeyedDecodingContainer {
    /// The saved value, or the default if it's missing or not one of the choices.
    func choice<Value: Decodable>(_ key: Key, default normal: Value, allowed: (Value) -> Bool = { _ in true }) -> Value {
        guard let value = try? decodeIfPresent(Value.self, forKey: key), allowed(value) else { return normal }
        return value
    }
}
