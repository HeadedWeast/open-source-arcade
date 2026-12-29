/// The rules of Solitaire: move every card up to its suit's foundation, from ace to king.
///
/// It's saved as the deal and the moves since, so that every one of them can be undone.
struct SolitaireGame: Equatable {
    static let drawCounts = [1, 3]
    /// Far more than it ever takes to find a deal that can be won.
    private static let mostDeals = 500

    let deal: [Card]
    let drawCount: Int
    /// Whether the deal is sure to be winnable.
    let isWinnable: Bool
    private(set) var moves: [SolitaireMove] = []
    private(set) var table: SolitaireTable
    /// How long it's been played.
    private(set) var seconds = 0

    init(drawCount: Int = 1, isWinnable: Bool = true) {
        var deal = Card.all.shuffled()
        if isWinnable {
            for _ in 0..<Self.mostDeals {
                if SolitaireSolver.solve(SolitaireTable(deal: deal, drawCount: drawCount)) != nil { break }
                deal.shuffle()
            }
        }
        self.init(deal: deal, drawCount: drawCount, isWinnable: isWinnable)
    }

    init(deal: [Card], drawCount: Int, isWinnable: Bool = false) {
        self.deal = deal
        self.drawCount = drawCount
        self.isWinnable = isWinnable
        table = SolitaireTable(deal: deal, drawCount: drawCount)
    }

    var isWon: Bool { table.isWon }
    var hasStarted: Bool { !moves.isEmpty }
    var canUndo: Bool { !moves.isEmpty && !isWon }

    /// - Returns: whether the move was allowed.
    @discardableResult
    mutating func make(_ move: SolitaireMove) -> Bool {
        guard !isWon, table.make(move) else { return false }
        moves.append(move)
        return true
    }

    mutating func undo(_ count: Int = 1) {
        guard canUndo, count > 0 else { return }
        // Quick enough even after hundreds of moves.
        let earlier = moves.dropLast(count)
        let seconds = seconds
        self = restarted
        for move in earlier { make(move) }
        self.seconds = seconds
    }

    /// Called every second while it's being played.
    mutating func tick() {
        if hasStarted, !isWon { seconds += 1 }
    }

    /// How many moves to undo to get back to where it could still be won, or `nil` if it never
    /// could, as far as the solver can tell. Call it in the background when a game is stuck.
    func movesSinceWinnable(isCancelled: () -> Bool = { false }) -> Int? {
        func canWin(undoing count: Int) -> Bool {
            var game = self
            game.undo(count)
            if case .winnable = SolitaireSolver.quickOutlook(of: game.table, isCancelled: isCancelled) { return true }
            return false
        }
        guard !moves.isEmpty else { return nil }
        // The wrong turn was probably a recent one, so look further and further back.
        var (stuck, back) = (0, 1)
        while !canWin(undoing: back) {
            if back == moves.count || isCancelled() { return nil }
            stuck = back
            back = min(back * 2, moves.count)
        }
        // Then narrow it down. Once a game can't be won, it stays that way.
        while back - stuck > 1 {
            let middle = (stuck + back) / 2
            if canWin(undoing: middle) { back = middle } else { stuck = middle }
        }
        return back
    }

    /// The same deal from the start.
    var restarted: SolitaireGame { SolitaireGame(deal: deal, drawCount: drawCount, isWinnable: isWinnable) }
}

extension SolitaireGame: Codable {
    private enum CodingKeys: CodingKey { case deal, drawCount, isWinnable, moves, seconds }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let deal = try values.decode([Card].self, forKey: .deal)
        let drawCount = try values.decode(Int.self, forKey: .drawCount)
        guard Set(deal) == Set(Card.all), deal.count == 52, Self.drawCounts.contains(drawCount) else {
            throw DecodingError.dataCorruptedError(forKey: .deal, in: values, debugDescription: "Not a full deck")
        }
        self.init(deal: deal, drawCount: drawCount, isWinnable: try values.decode(Bool.self, forKey: .isWinnable))
        for move in try values.decode([SolitaireMove].self, forKey: .moves) { make(move) }
        seconds = max(0, try values.decode(Int.self, forKey: .seconds))
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(deal, forKey: .deal)
        try values.encode(drawCount, forKey: .drawCount)
        try values.encode(isWinnable, forKey: .isWinnable)
        try values.encode(moves, forKey: .moves)
        try values.encode(seconds, forKey: .seconds)
    }
}
