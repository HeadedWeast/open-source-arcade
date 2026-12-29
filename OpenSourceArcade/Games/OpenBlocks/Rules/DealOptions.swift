/// The player's choices about the pieces they're dealt.
struct DealOptions: Equatable {
    static let pieceCounts = 1...5
    static let defaultPieceCount = 3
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
        style.help(score: score, best: best, firstGoal: Self.firstGoal)
    }
}
