/// How the pieces in a deal are chosen. Whichever it is, the whole set can be solved.
enum DealStyle: String, CaseIterable {
    /// Any piece is as likely as any other.
    case random
    /// Mostly pieces that clear the most lines, or fill them up.
    case helpful
    /// Helpful to begin with, and random by the time you match your best score.
    case startsEasy
}

/// The player's choices about the pieces they're dealt.
struct DealOptions: Equatable {
    static let pieceCounts = 1...5
    static let defaultPieceCount = 3
    /// The most often a piece is chosen to help. The rest keep things varied.
    static let mostHelp = 0.85
    /// Stands in for the best score until there's a higher one, so that
    /// first games start easy too.
    static let firstGoal = 200

    /// How many pieces are offered at a time.
    var pieceCount = defaultPieceCount
    /// The player's own pieces.
    var custom: [CustomPiece] = []
    var style = DealStyle.random
    var best = 0

    /// How likely each piece is to be chosen to help, from 0 to 1.
    func help(atScore score: Int) -> Double {
        switch style {
        case .random: 0
        case .helpful: Self.mostHelp
        case .startsEasy:
            Self.mostHelp * max(0, 1 - Double(score) / Double(max(best, Self.firstGoal)))
        }
    }
}
