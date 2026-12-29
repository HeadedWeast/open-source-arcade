import Foundation

/// The container, and how the pieces in it behave.
struct MergeWorld: Equatable {
    static let defaultRigidity = 0.8
    static let defaultBounce = 0.15
    static let defaultGravity = 0.5
    /// Pieces that are less rigid than this are blobs. See `MergeLiquid`.
    static let softBelow = 0.5

    var width = MergeSize.medium.width
    /// From 0, where pieces flow like liquid, to 1, where they're hard.
    var rigidity = defaultRigidity
    /// From 0, where pieces land with a thud, to 1, where they bounce like rubber.
    var bounce = defaultBounce
    /// From 0, where pieces drift down, to 1, where they slam.
    var gravity = defaultGravity

    var isSoft: Bool { rigidity < Self.softBelow }
    /// How quickly pieces speed up. Each end of the slider is four times the middle.
    var pull: Double { 80 * pow(16, gravity) }
    /// How much faster things happen than with the default gravity.
    var pace: Double { (pull / 320).squareRoot() }
    var topSpeed: Double { 400 * max(1, pace) }
    /// The fastest a piece can go up: enough to bounce, but not to be shot off the screen.
    var topRise: Double { (40 + 220 * bounce) * pace }

    /// Includes the space above the line, where pieces are dropped from.
    var height: Double { MergeGame.line + width * 1.1 }
}

/// How big the container is compared to the pieces.
enum MergeSize: String, CaseIterable, Codable {
    case small, medium, large, huge

    var width: Double {
        switch self {
        case .small: 84
        case .medium: 100
        case .large: 118
        case .huge: 138
        }
    }
}
