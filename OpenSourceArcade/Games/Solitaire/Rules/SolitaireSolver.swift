/// Looks for a way to win a deal, knowing where every card is.
struct SolitaireSolver {
    /// How many positions to try before giving up on a deal.
    static let mostPositions = 4000

    private var seen: Set<Int> = []
    private var moves: [SolitaireMove] = []
    private var positions = 0

    /// - Returns: moves that win, or `nil` if it didn't find any.
    static func solve(_ table: SolitaireTable) -> [SolitaireMove]? {
        var solver = SolitaireSolver()
        return solver.search(table) ? solver.moves : nil
    }

    /// Tries the most promising move first, and goes back if it leads nowhere.
    private mutating func search(_ table: SolitaireTable) -> Bool {
        if table.isWon { return true }
        positions += 1
        guard positions <= Self.mostPositions, seen.insert(Self.key(table)).inserted else { return false }

        for option in Self.options(table) {
            var next = table
            for move in option { next.make(move) }
            let count = moves.count
            moves += option
            if search(next) { return true }
            moves.removeSubrange(count...)
            if positions > Self.mostPositions { return false }
        }
        return false
    }

    /// The same for positions that only differ in the order of their columns.
    private static func key(_ table: SolitaireTable) -> Int {
        var columns = 0
        for (column, hidden) in zip(table.columns, table.hidden) {
            var hasher = Hasher()
            hasher.combine(column)
            hasher.combine(hidden)
            columns &+= hasher.finalize()
        }
        var hasher = Hasher()
        hasher.combine(columns)
        hasher.combine(table.stock)
        hasher.combine(table.waste)
        return hasher.finalize()
    }

    /// Moves worth trying, best first. Each may start with dealing from the stock.
    private static func options(_ table: SolitaireTable) -> [[SolitaireMove]] {
        /// Nothing left on the table could need to go on this card.
        func isSafe(_ card: Card) -> Bool {
            let others = card.isRed ? [0, 2] : [1, 3]
            return card.rank <= 2 || others.allSatisfy { table.foundations[$0] >= card.rank - 1 }
        }

        var turning: [[SolitaireMove]] = []
        var finishing: [[SolitaireMove]] = []
        var rest: [[SolitaireMove]] = []
        for from in 0..<7 {
            let column = table.columns[from]
            guard let top = column.last else { continue }
            if table.canFinish(top) {
                let move = SolitaireMove(from: .column(from), to: .foundation(top.suit.rawValue))
                if isSafe(top) { return [[move]] }
                if table.hidden[from] == column.count - 1 { turning.append([move]) } else { finishing.append([move]) }
            }
            let hidden = table.hidden[from]
            for start in hidden..<column.count {
                let isWhole = start == hidden
                // Moving part of a run only helps if the card above it can then go up.
                guard isWhole || table.canFinish(column[start - 1]) else { continue }
                // A king that's already at the start of a column is fine there.
                if start == 0, column[0].rank == 13 { continue }
                for to in 0..<7 where to != from && table.canStack(column[start], onColumn: to) {
                    let move = SolitaireMove(from: .column(from), to: .column(to), count: column.count - start)
                    if isWhole && hidden > 0 { turning.append([move]) } else { rest.append([move]) }
                    if table.columns[to].isEmpty { break }
                }
            }
        }

        var dealing: [[SolitaireMove]] = []
        for (card, draws) in reachable(table) {
            let first = Array(repeating: SolitaireMove.draw, count: draws)
            if table.canFinish(card) {
                let option = first + [SolitaireMove(from: .waste, to: .foundation(card.suit.rawValue))]
                if isSafe(card), table.drawCount == 1 { return [option] }
                finishing.append(option)
            }
            for to in 0..<7 where table.canStack(card, onColumn: to) {
                dealing.append(first + [SolitaireMove(from: .waste, to: .column(to))])
                if table.columns[to].isEmpty { break }
            }
        }
        return turning + finishing + dealing + rest
    }

    /// The cards in the stock and waste that can be played, and how many draws each one takes.
    private static func reachable(_ table: SolitaireTable) -> [(Card, Int)] {
        let cards = table.waste + table.stock.reversed()
        guard !cards.isEmpty else { return [] }
        var found: [(Card, Int)] = []
        var isFound = [Bool](repeating: false, count: cards.count + 1)
        isFound[0] = true
        var (place, draws) = (table.waste.count, 0)
        // Once through the rest of the stock, and once through all of it.
        for _ in 0..<2 {
            while true {
                if !isFound[place] {
                    isFound[place] = true
                    found.append((cards[place - 1], draws))
                }
                if place == cards.count { break }
                place = min(place + table.drawCount, cards.count)
                draws += 1
            }
            place = 0
            draws += 1
        }
        return found
    }
}
