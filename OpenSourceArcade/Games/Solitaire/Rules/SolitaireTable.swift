/// The places a card can be.
enum Pile: Hashable {
    case stock, waste
    /// Where a suit is built up from its ace, by the suit's number.
    case foundation(Int)
    case column(Int)

    fileprivate var number: Int {
        switch self {
        case .stock: 0
        case .waste: 1
        case .foundation(let suit): 2 + suit
        case .column(let column): 6 + column
        }
    }

    fileprivate init?(number: Int) {
        switch number {
        case 0: self = .stock
        case 1: self = .waste
        case 2..<6: self = .foundation(number - 2)
        case 6..<13: self = .column(number - 6)
        default: return nil
        }
    }
}

/// Cards going from the end of one pile to another. From the stock to the waste, it deals new
/// cards, or turns the waste over once the stock is empty.
struct SolitaireMove: RawRepresentable, Codable, Hashable {
    let from: Pile
    let to: Pile
    let count: Int

    static let draw = SolitaireMove(from: .stock, to: .waste)

    init(from: Pile, to: Pile, count: Int = 1) {
        (self.from, self.to, self.count) = (from, to, count)
    }

    /// Saved as one number, because a game can have hundreds of moves.
    var rawValue: Int { (from.number * 100 + to.number) * 100 + count }

    init?(rawValue: Int) {
        guard let from = Pile(number: rawValue / 10_000), let to = Pile(number: rawValue / 100 % 100) else { return nil }
        self.init(from: from, to: to, count: rawValue % 100)
    }
}

/// Where every card is, and which moves are allowed.
struct SolitaireTable: Equatable {
    /// How many cards are dealt from the stock at a time.
    let drawCount: Int
    /// The last card in each pile is on top.
    var stock: [Card]
    var waste: [Card] = []
    var columns: [[Card]]
    /// How many cards at the start of each column are face down.
    var hidden: [Int]
    /// The highest rank on each suit's foundation, or 0.
    var foundations = [0, 0, 0, 0]

    init(deal: [Card], drawCount: Int) {
        self.drawCount = drawCount
        var cards = deal
        columns = (1...7).map { count in
            defer { cards.removeFirst(count) }
            return Array(cards.prefix(count))
        }
        hidden = Array(0..<7)
        stock = cards
    }

    var isWon: Bool { foundations == [13, 13, 13, 13] }

    func cards(in pile: Pile) -> [Card] {
        switch pile {
        case .stock: stock
        case .waste: waste
        case .foundation(let suit): (0..<foundations[suit]).map { Card(rank: $0 + 1, Card.Suit(rawValue: suit)!) }
        case .column(let column): columns[column]
        }
    }

    func canStack(_ card: Card, onColumn column: Int) -> Bool {
        guard let top = columns[column].last else { return card.rank == 13 }
        return top.rank == card.rank + 1 && top.isRed != card.isRed
    }

    func canFinish(_ card: Card) -> Bool { foundations[card.suit.rawValue] == card.rank - 1 }

    /// The cards that a move would take, or `nil` if it isn't allowed.
    private func moving(_ move: SolitaireMove) -> ArraySlice<Card>? {
        guard move.from != move.to, move.count > 0 else { return nil }
        let cards: ArraySlice<Card>
        switch move.from {
        case .stock: return nil
        case .waste: cards = waste.suffix(1)
        case .foundation(let suit): cards = self.cards(in: .foundation(suit)).suffix(1)
        case .column(let column):
            guard move.count <= columns[column].count - hidden[column] else { return nil }
            cards = columns[column].suffix(move.count)
        }
        guard cards.count == move.count, let first = cards.first else { return nil }
        switch move.to {
        case .stock, .waste: return nil
        case .foundation(let suit):
            if case .foundation = move.from { return nil }
            return move.count == 1 && first.suit.rawValue == suit && canFinish(first) ? cards : nil
        case .column(let column): return canStack(first, onColumn: column) ? cards : nil
        }
    }

    func allows(_ move: SolitaireMove) -> Bool {
        move == .draw ? !(stock.isEmpty && waste.isEmpty) : moving(move) != nil
    }

    /// - Returns: whether the move was allowed.
    @discardableResult
    mutating func make(_ move: SolitaireMove) -> Bool {
        if move == .draw {
            if stock.isEmpty {
                guard !waste.isEmpty else { return false }
                stock = waste.reversed()
                waste = []
            } else {
                let count = min(drawCount, stock.count)
                waste += stock.suffix(count).reversed()
                stock.removeLast(count)
            }
            return true
        }
        guard let cards = moving(move) else { return false }
        switch move.from {
        case .stock: return false
        case .waste: waste.removeLast()
        case .foundation(let suit): foundations[suit] -= 1
        case .column(let column):
            columns[column].removeLast(move.count)
            // The next card turns over by itself.
            hidden[column] = min(hidden[column], max(0, columns[column].count - 1))
        }
        switch move.to {
        case .foundation(let suit): foundations[suit] += 1
        case .column(let column): columns[column] += cards
        case .stock, .waste: break
        }
        return true
    }

    /// The cards that a move takes, from the bottom one to the top one as they are before it.
    func cardsMoved(by move: SolitaireMove) -> [Card] {
        guard move == .draw else { return cards(in: move.from).suffix(move.count) }
        return stock.isEmpty ? waste : stock.suffix(drawCount)
    }

    // MARK: Help for the player

    /// Where a tap sends these cards: up to the foundations if they can go there, or else to a
    /// column, but not from one empty column to another.
    func bestMove(from: Pile, count: Int) -> SolitaireMove? {
        let cards = cards(in: from).suffix(count)
        guard let first = cards.first else { return nil }
        let up = SolitaireMove(from: from, to: .foundation(first.suit.rawValue), count: count)
        if allows(up) { return up }
        if case .foundation = from { return nil }
        if case .column(let column) = from, first.rank == 13, columns[column].count == count { return nil }
        return (0..<7).map { SolitaireMove(from: from, to: .column($0), count: count) }.first(where: allows)
    }

    /// Whether the rest of the game plays itself. That needs every card face up, and the ones in
    /// the stock within reach.
    var canFinishItself: Bool {
        !isWon && hidden.allSatisfy { $0 == 0 } && (drawCount == 1 || stock.isEmpty && waste.count <= 1)
    }

    /// The next move when the game plays itself.
    var finishingMove: SolitaireMove? {
        let tops = (0..<7).map(Pile.column) + [.waste]
        for pile in tops {
            guard let card = cards(in: pile).last, canFinish(card) else { continue }
            return SolitaireMove(from: pile, to: .foundation(card.suit.rawValue))
        }
        return allows(.draw) ? .draw : nil
    }
}
