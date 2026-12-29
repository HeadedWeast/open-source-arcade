/// Whether a game can still be won, as far as the solver can tell.
enum SolitaireOutlook: Equatable {
    /// With moves that win.
    case winnable([SolitaireMove])
    /// Every possible way to play on was tried, and none of them win.
    case lost
    /// There were too many ways to play on to try them all.
    case unsure
}

/// Looks for a way to win, knowing where every card is.
struct SolitaireSolver {
    /// How many positions to try before giving up on a deal.
    static let mostPositions = 4000
    /// How many to try to be sure that a game is lost.
    static let mostPositionsForProof = 80_000
    /// How many different orders to try moves in, because a bad early choice can use up a whole try.
    private static let tries = 6

    /// Whether to try every move there is, instead of only those that usually help.
    private let isThorough: Bool
    /// Whether to try moves that look equally good in a random order.
    private var isShuffled = false
    private let mostPositions: Int
    private var seen: Set<Int> = []

    private init(isThorough: Bool, isShuffled: Bool = false, mostPositions: Int) {
        (self.isThorough, self.isShuffled, self.mostPositions) = (isThorough, isShuffled, mostPositions)
    }

    /// - Returns: moves that win, or `nil` if it didn't find any.
    static func solve(_ table: SolitaireTable) -> [SolitaireMove]? {
        var solver = SolitaireSolver(isThorough: false, mostPositions: mostPositions)
        guard case .winnable(let moves) = solver.search(table, isCancelled: { false }) else { return nil }
        return moves
    }

    /// Takes up to a few seconds, so call it in the background.
    static func outlook(of table: SolitaireTable, isCancelled: () -> Bool = { false }) -> SolitaireOutlook {
        var outlook = quickOutlook(of: table, isCancelled: isCancelled)
        if case .winnable = outlook {} else {
            var thorough = SolitaireSolver(isThorough: true, mostPositions: mostPositionsForProof)
            outlook = thorough.search(table, isCancelled: isCancelled)
        }
        guard case .winnable(let moves) = outlook else { return outlook }
        return .winnable(shortened(moves, from: table))
    }

    /// Usually finds a win, if there is one. If it doesn't, that proves nothing.
    static func quickOutlook(of table: SolitaireTable, isCancelled: () -> Bool = { false }) -> SolitaireOutlook {
        for attempt in 0..<tries {
            var solver = SolitaireSolver(isThorough: false, isShuffled: attempt > 0, mostPositions: mostPositions)
            let outlook = solver.search(table, isCancelled: isCancelled)
            if case .winnable = outlook { return outlook }
            // If it ran out of helpful moves, another order won't find more.
            if outlook == .lost || isCancelled() { break }
        }
        return .unsure
    }

    /// Tries the most promising move first, and goes back if it leads nowhere.
    private mutating func search(_ start: SolitaireTable, isCancelled: () -> Bool) -> SolitaireOutlook {
        struct Step {
            let table: SolitaireTable
            /// Still to try, best last.
            var options: [[SolitaireMove]]
            /// How it got here.
            let moves: [SolitaireMove]
        }
        if start.isWon { return .winnable([]) }
        seen = [Self.key(start)]
        var steps = [Step(table: start, options: options(start).reversed(), moves: [])]
        while let step = steps.indices.last {
            guard let option = steps[step].options.popLast() else {
                steps.removeLast()
                continue
            }
            var next = steps[step].table
            for move in option { next.make(move) }
            if next.isWon { return .winnable(steps.flatMap(\.moves) + option) }
            guard seen.insert(Self.key(next)).inserted else { continue }
            if seen.count > mostPositions || seen.count % 256 == 0 && isCancelled() { return .unsure }
            steps.append(Step(table: next, options: options(next).reversed(), moves: option))
        }
        return .lost
    }

    /// Leaves out moves that turn out not to matter.
    private static func shortened(_ moves: [SolitaireMove], from start: SolitaireTable) -> [SolitaireMove] {
        func wins(_ table: SolitaireTable, _ rest: ArraySlice<SolitaireMove>) -> Bool {
            var table = table
            return rest.allSatisfy { table.make($0) } && table.isWon
        }
        var moves = moves
        var table = start
        var index = 0
        while index < moves.count {
            if wins(table, moves[(index + 1)...]) {
                moves.remove(at: index)
            } else {
                table.make(moves[index])
                index += 1
            }
        }
        return moves
    }

    /// The same for positions that can be played on in the same ways.
    private static func key(_ table: SolitaireTable) -> Int {
        // The order of the columns doesn't matter.
        var columns = 0
        for (column, hidden) in zip(table.columns, table.hidden) {
            var hasher = Hasher()
            hasher.combine(column)
            hasher.combine(hidden)
            columns &+= hasher.finalize()
        }
        var hasher = Hasher()
        hasher.combine(columns)
        for card in table.waste { hasher.combine(card) }
        for card in table.stock.reversed() { hasher.combine(card) }
        // Going around the stock again gets back to these places, so they're as good as the start.
        let place = table.waste.count
        hasher.combine(place % table.drawCount == 0 || table.stock.isEmpty ? 0 : place)
        return hasher.finalize()
    }

    /// Moves worth trying, best first. Each may start with dealing from the stock.
    private func options(_ table: SolitaireTable) -> [[SolitaireMove]] {
        /// Nothing left on the table could need to go on this card.
        func isSafe(_ card: Card) -> Bool {
            let others = card.isRed ? [0, 2] : [1, 3]
            return card.rank <= 2 || others.allSatisfy { table.foundations[$0] >= card.rank - 1 }
        }

        var turning: [[SolitaireMove]] = []
        var finishing: [[SolitaireMove]] = []
        var rest: [[SolitaireMove]] = []
        var unlikely: [[SolitaireMove]] = []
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
                // Moving part of a run mostly helps if the card above it can then go up.
                let isLikely = isWhole || table.canFinish(column[start - 1])
                guard isLikely || isThorough else { continue }
                // A king that's already at the start of a column is fine there.
                if start == 0, column[0].rank == 13 { continue }
                for to in 0..<7 where to != from && table.canStack(column[start], onColumn: to) {
                    let move = SolitaireMove(from: .column(from), to: .column(to), count: column.count - start)
                    if !isLikely {
                        unlikely.append([move])
                    } else if isWhole && hidden > 0 {
                        turning.append([move])
                    } else {
                        rest.append([move])
                    }
                    if table.columns[to].isEmpty { break }
                }
            }
        }

        var dealing: [[SolitaireMove]] = []
        for (card, draws) in Self.reachable(table) {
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

        if isThorough {
            for suit in 0..<4 where table.foundations[suit] > 0 {
                let card = Card(rank: table.foundations[suit], Card.Suit(rawValue: suit)!)
                // It would only go straight back up.
                if isSafe(card) { continue }
                for to in 0..<7 where table.canStack(card, onColumn: to) {
                    unlikely.append([SolitaireMove(from: .foundation(suit), to: .column(to))])
                    if table.columns[to].isEmpty { break }
                }
            }
        }
        if isShuffled {
            turning.shuffle()
            finishing.shuffle()
            dealing.shuffle()
            rest.shuffle()
        }
        return turning + finishing + dealing + rest + unlikely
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
