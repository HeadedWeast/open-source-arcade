/// The settings of Mines that a config holds.
struct MinesSettings: GameSettings {
    static let gameID = "open-mines"
    static let gameName = "Mines"

    var gridSize = MinesGame.defaultSize
    var amount = MineAmount.normal
    var noGuessing = true
    var video = VideoSpace.wide

    static var weast: MinesSettings { MinesSettings() }
}

extension MinesSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = MinesSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { MinesGame.sizes.contains($0) }
        amount = values.choice(.amount, default: normal.amount)
        noGuessing = values.choice(.noGuessing, default: normal.noGuessing)
        video = values.choice(.video, default: normal.video)
    }
}
