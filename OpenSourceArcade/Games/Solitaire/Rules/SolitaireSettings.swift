/// The settings of Solitaire that a config holds.
struct SolitaireSettings: GameSettings {
    static let gameID = "solitaire"
    static let gameName = "Solitaire"

    var drawCount = 1
    var isWinnable = true
    var video = VideoSpace.wide

    static var weast: SolitaireSettings { SolitaireSettings() }
}

extension SolitaireSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = SolitaireSettings()
        drawCount = values.choice(.drawCount, default: normal.drawCount) { SolitaireGame.drawCounts.contains($0) }
        isWinnable = values.choice(.isWinnable, default: normal.isWinnable)
        video = values.choice(.video, default: normal.video)
    }
}
