/// The settings of Network that a config holds.
struct NetworkSettings: GameSettings {
    static let gameID = "open-network"
    static let gameName = "Network"

    var gridSize = NetworkGame.defaultSize
    var wraps = false
    var video = VideoSpace.wide

    static var weast: NetworkSettings {
        var settings = NetworkSettings()
        settings.gridSize = 8
        return settings
    }
}

extension NetworkSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = NetworkSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { NetworkGame.sizes.contains($0) }
        wraps = values.choice(.wraps, default: normal.wraps)
        video = values.choice(.video, default: normal.video)
    }
}
