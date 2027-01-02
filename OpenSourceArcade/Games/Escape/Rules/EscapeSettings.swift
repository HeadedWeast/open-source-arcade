/// The settings of Escape that a config holds.
struct EscapeSettings: GameSettings {
    static let gameID = "escape"
    static let gameName = "Escape"

    var gridSize = EscapeGame.defaultSize
    var difficulty = EscapeDifficulty.medium
    var video = VideoSpace.wide

    static var weast: EscapeSettings { EscapeSettings() }
}

extension EscapeSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = EscapeSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { EscapeGame.sizes.contains($0) }
        difficulty = values.choice(.difficulty, default: normal.difficulty)
        video = values.choice(.video, default: normal.video)
    }
}
