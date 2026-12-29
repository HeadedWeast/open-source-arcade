/// The space to leave for a picture-in-picture video.
enum VideoSpace: String, CaseIterable, Codable {
    /// The same choice is used in every game.
    static let settingKey = "videoSpace"

    /// A widescreen video across the top.
    case wide
    /// A vertical video in a top corner, with the game's controls beside it.
    case tallLeft
    case tallRight

    var isTall: Bool { self != .wide }
}
