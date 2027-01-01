/// The settings of Nonograms that a config holds.
struct NonogramSettings: GameSettings {
    static let gameID = "nonograms"
    static let gameName = "Nonograms"

    /// Whether the empty squares of finished rows and columns are crossed off.
    var crossesOff = true
    var video = VideoSpace.wide

    static var weast: NonogramSettings { NonogramSettings() }
}

extension NonogramSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = NonogramSettings()
        crossesOff = values.choice(.crossesOff, default: normal.crossesOff)
        video = values.choice(.video, default: normal.video)
    }
}
