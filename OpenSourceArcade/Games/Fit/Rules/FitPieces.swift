/// The most squares a piece can have. Every puzzle is made from one piece, picked from these.
enum FitPieces: String, CaseIterable, Codable {
    case three, four, five

    /// Wider than they are tall. They can be turned and flipped. The 2×2 square and the plus are
    /// left out, because they look the same whichever way they're turned.
    var shapes: [Shape] {
        switch self {
        case .three: Self.threes
        case .four: Self.threes + Self.fours
        case .five: Self.threes + Self.fours + Self.fives
        }
    }

    private static let threes = [["###"], ["##", "#."]].map { Shape($0, color: 0) }
    private static let fours = [["####"], ["###", ".#."], ["###", "#.."], ["##.", ".##"]].map { Shape($0, color: 0) }
    private static let fives = [
        ["#####"], ["####", "#..."], ["####", ".#.."], ["###", "##."], ["###", "#.#"], ["###", "#..", "#.."],
        ["###", ".#.", ".#."], ["##.", ".##", "..#"], ["###.", "..##"], ["##.", ".#.", ".##"], ["##.", ".##", ".#."],
    ].map { Shape($0, color: 0) }
}
