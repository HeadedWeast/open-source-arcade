/// The settings of Traffic that a config holds.
struct TrafficSettings: GameSettings {
    static let gameID = "traffic"
    static let gameName = "Traffic"

    var gridSize = TrafficGame.defaultSize
    var stops = TrafficGame.defaultStops
    var video = VideoSpace.wide

    static var weast: TrafficSettings { TrafficSettings() }
}

extension TrafficSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = TrafficSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { TrafficGame.sizes.contains($0) }
        stops = values.choice(.stops, default: normal.stops) { TrafficGame.stopChoices.contains($0) }
        video = values.choice(.video, default: normal.video)
    }
}
