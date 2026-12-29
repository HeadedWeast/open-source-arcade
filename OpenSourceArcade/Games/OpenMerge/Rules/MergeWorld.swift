/// The container, and how the pieces in it behave.
struct MergeWorld: Equatable {
    static let defaultRigidity = 0.8
    static let defaultBounce = 0.15

    var width = MergeSize.medium.width
    /// From 0, where pieces squash like jelly, to 1, where they're hard.
    var rigidity = defaultRigidity
    /// From 0, where pieces land with a thud, to 1, where they bounce like rubber.
    var bounce = defaultBounce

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
