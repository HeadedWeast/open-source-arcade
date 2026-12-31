/// Which pieces puzzles are made from.
enum FitPieces: String, CaseIterable, Codable {
    case lines, small, mixed, big

    /// More kinds than this in one puzzle would be hard to keep track of.
    static let mostKinds = 6

    /// Wider than they are tall, to fit side by side. They can be turned and flipped.
    var kinds: [Shape] {
        switch self {
        case .lines: [Self.line3]
        case .small: [Self.line2, Self.line3, Self.corner3]
        case .mixed: [Self.line2, Self.line3, Self.corner3] + Self.fours
        case .big: Self.fours + Self.fives
        }
    }

    private static let line2 = Shape(["##"], color: 0)
    private static let line3 = Shape(["###"], color: 0)
    private static let corner3 = Shape(["##", "#."], color: 0)
    private static let fours = [
        ["####"], ["##", "##"], ["###", ".#."], ["###", "#.."], ["##.", ".##"],
    ].map { Shape($0, color: 0) }
    private static let fives = [
        ["#####"], ["####", "#..."], ["####", ".#.."], ["###", "##."], ["###", "#.#"], ["###", "#..", "#.."],
        ["###", ".#.", ".#."], ["##.", ".##", "..#"], ["###.", "..##"], ["##.", ".#.", ".##"], ["##.", ".##", ".#."],
        [".#.", "###", ".#."],
    ].map { Shape($0, color: 0) }
}
