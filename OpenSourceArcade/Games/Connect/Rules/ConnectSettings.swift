/// The settings of Connect that a config holds.
struct ConnectSettings: GameSettings {
    static let gameID = "connect"
    static let gameName = "Connect"

    var gridSize = ConnectGame.defaultSize
    var video = VideoSpace.wide

    static var weast: ConnectSettings { ConnectSettings() }
}

extension ConnectSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = ConnectSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { ConnectGame.sizes.contains($0) }
        video = values.choice(.video, default: normal.video)
    }
}
