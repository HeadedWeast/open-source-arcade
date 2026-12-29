/// The settings of Open 2048 that a config holds.
struct TilesSettings: GameSettings {
    static let gameID = "open-2048"
    static let gameName = "Open 2048"

    var gridSize = TilesGame.defaultSize
    var newTiles = TilesGame.defaultNewTiles
    var video = VideoSpace.wide

    static var weast: TilesSettings { TilesSettings() }
}

extension TilesSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = TilesSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { TilesGame.sizes.contains($0) }
        newTiles = values.choice(.newTiles, default: normal.newTiles) { TilesGame.newTileCounts.contains($0) }
        video = values.choice(.video, default: normal.video)
    }
}
