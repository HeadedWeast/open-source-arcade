/// The settings of Fit that a config holds.
struct FitSettings: GameSettings {
    static let gameID = "fit"
    static let gameName = "Fit"

    var gridSize = FitGame.defaultSize
    var pieces = FitPieces.mixed
    var video = VideoSpace.wide

    static var weast: FitSettings { FitSettings() }
}

extension FitSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = FitSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { FitGame.sizes.contains($0) }
        pieces = values.choice(.pieces, default: normal.pieces)
        video = values.choice(.video, default: normal.video)
    }
}
