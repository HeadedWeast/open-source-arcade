import CoreGraphics
import Foundation
import Testing
@testable import GameRules

private func table(_ columns: [[Card]], waste: [Card] = [], stock: [Card] = [], hidden: [Int]? = nil, draw: Int = 1) -> SolitaireTable {
    var table = SolitaireTable(deal: Card.all, drawCount: draw)
    table.columns = columns + Array(repeating: [], count: 7 - columns.count)
    table.hidden = hidden ?? Array(repeating: 0, count: 7)
    table.waste = waste
    table.stock = stock
    return table
}

@Test func theDeckHasEveryCardOnce() {
    #expect(Set(Card.all.map { [$0.rank, $0.suit.rawValue] }).count == 52)
    #expect(Card(rank: 12, .hearts).label == "Q" && Card(rank: 12, .hearts).isRed)
    #expect(!Card(rank: 1, .clubs).isRed && Card(rank: 1, .clubs).label == "A")
    #expect(Card.all.allSatisfy { Card(rank: $0.rank, $0.suit) == $0 })
}

@Test func dealsLikeKlondike() {
    let table = SolitaireTable(deal: Card.all.shuffled(), drawCount: 1)
    #expect(table.columns.map(\.count) == [1, 2, 3, 4, 5, 6, 7])
    #expect(table.hidden == [0, 1, 2, 3, 4, 5, 6])
    #expect(table.stock.count == 24 && table.waste.isEmpty)
    #expect(Set(table.stock + table.columns.joined()).count == 52)
}

@Test func columnsAlternateColorsGoingDown() {
    var game = table([[Card(rank: 8, .spades)], [Card(rank: 7, .hearts)], [Card(rank: 7, .clubs)], [Card(rank: 6, .diamonds)], []])
    #expect(!game.allows(SolitaireMove(from: .column(2), to: .column(0))), "same color")
    #expect(!game.allows(SolitaireMove(from: .column(3), to: .column(0))), "two lower")
    #expect(!game.allows(SolitaireMove(from: .column(1), to: .column(4))), "only kings in an empty column")
    let made1 = game.make(SolitaireMove(from: .column(1), to: .column(0)))
    #expect(made1)
    #expect(game.columns[0] == [Card(rank: 8, .spades), Card(rank: 7, .hearts)])
}

@Test func runsMoveTogetherAndTurnOverTheNextCard() {
    let run = [Card(rank: 9, .hearts), Card(rank: 8, .clubs)]
    var game = table([[Card(rank: 2, .spades), Card(rank: 3, .spades)] + run, [Card(rank: 10, .spades)]], hidden: [2, 0, 0, 0, 0, 0, 0])
    #expect(!game.allows(SolitaireMove(from: .column(0), to: .column(1), count: 3)), "face down")
    #expect(!game.allows(SolitaireMove(from: .column(0), to: .column(1), count: 0)))
    let made2 = game.make(SolitaireMove(from: .column(0), to: .column(1), count: 2))
    #expect(made2)
    #expect(game.columns[1] == [Card(rank: 10, .spades)] + run)
    #expect(game.hidden[0] == 1)
}

@Test func foundationsGoUpFromTheAce() {
    var game = table([[Card(rank: 2, .hearts), Card(rank: 1, .hearts)], [Card(rank: 1, .spades)], [Card(rank: 3, .clubs)]])
    #expect(!game.allows(SolitaireMove(from: .column(1), to: .foundation(Card.Suit.hearts.rawValue))), "wrong suit")
    let up = SolitaireMove(from: .column(0), to: .foundation(Card.Suit.hearts.rawValue))
    let hearts = game.bestMove(from: .column(0), count: 1)
    #expect(hearts == up)
    game.make(up)
    game.make(up)
    #expect(game.foundations[1] == 2)
    // And back again.
    let made3 = game.make(SolitaireMove(from: .foundation(1), to: .column(2)))
    #expect(made3)
    #expect(game.foundations[1] == 1 && game.columns[2].last == Card(rank: 2, .hearts))
}

@Test(arguments: [1, 3]) func drawingGoesAroundInTheSameOrder(count: Int) {
    var game = SolitaireTable(deal: Card.all.shuffled(), drawCount: count)
    let start = game
    game.make(.draw)
    #expect(game.waste.count == count && game.waste.first == start.stock.last)
    while !game.stock.isEmpty { game.make(.draw) }
    #expect(game.waste == start.stock.reversed())
    game.make(.draw)
    #expect(game == start)
}

@Test(arguments: [1, 3]) func winnableDealsCanBeWonAndUndone(count: Int) throws {
    for _ in 0..<8 {
        let start = SolitaireGame(drawCount: count, isWinnable: true)
        let moves = try #require(SolitaireSolver.solve(start.table))
        var game = start
        for (index, move) in moves.enumerated() {
            let isAllowed = game.make(move)
            #expect(isAllowed)
            // Nothing is ever lost or doubled.
            let table = game.table
            var cards: [Card] = table.stock + table.waste
            for column in table.columns { cards += column }
            for suit in 0..<4 { cards += table.cards(in: .foundation(suit)) }
            #expect(cards.count == 52 && Set(cards).count == 52)
            if index == 5 { game.tick() }
        }
        #expect(game.isWon && !game.canUndo)
        #expect(!game.table.allows(.draw))

        var half = start
        for move in moves.prefix(20) { half.make(move) }
        half.tick()
        let back = try JSONDecoder().decode(SolitaireGame.self, from: JSONEncoder().encode(half))
        #expect(back == half && back.seconds == 1)
        for _ in 0..<20 { half.undo() }
        #expect(half.table == start.table && !half.canUndo && half.seconds == 1)
        #expect(half.restarted == start)
    }
}

@Test func aBrokenSaveIsRefused() throws {
    let text = #"{"deal":[1,1,2],"drawCount":1,"isWinnable":true,"moves":[],"seconds":0}"#
    #expect(throws: (any Error).self) { try JSONDecoder().decode(SolitaireGame.self, from: Data(text.utf8)) }
    let move = SolitaireMove(from: .column(6), to: .foundation(3), count: 12)
    #expect(SolitaireMove(rawValue: move.rawValue) == move)
    #expect(SolitaireMove(rawValue: 999_999) == nil)
}

@Test(arguments: [1, 3]) func theLastCardsPlayThemselves(count: Int) throws {
    var finished = 0
    for _ in 0..<12 {
        var game = SolitaireGame(drawCount: count, isWinnable: true)
        for move in try #require(SolitaireSolver.solve(game.table)) {
            if game.table.canFinishItself { break }
            game.make(move)
        }
        guard game.table.canFinishItself else { continue }
        finished += 1
        for _ in 0..<600 {
            guard let move = game.table.finishingMove else { break }
            game.make(move)
        }
        #expect(game.isWon)
    }
    #expect(finished > 0)
}

@Test func tapsDontShuffleKingsBetweenEmptyColumns() {
    let game = table([[Card(rank: 13, .spades)], [Card(rank: 5, .spades), Card(rank: 13, .hearts)]])
    #expect(game.bestMove(from: .column(0), count: 1) == nil)
    #expect(game.bestMove(from: .column(1), count: 1) == SolitaireMove(from: .column(1), to: .column(2)))
}

/// The smallest and biggest iPhones, inside their safe areas.
@Test(arguments: [CGSize(width: 375, height: 647), CGSize(width: 402, height: 778), CGSize(width: 440, height: 860)], [VideoSpace.wide, .tallLeft, .tallRight])
func theLongestColumnFits(size: CGSize, video: VideoSpace) {
    let layout = SolitaireLayout(size: size, video: video)
    let run = (1...13).reversed().map { Card(rank: $0, $0 % 2 == 0 ? .hearts : .spades) }
    let game = table([[], [], [], [], [], [], Array(Card.all.prefix(6)) + run], waste: Card.all.suffix(5), hidden: [0, 0, 0, 0, 0, 0, 6], draw: 3)
    let corners = layout.corners(of: .column(6), in: game)
    #expect(corners.count == 19)
    #expect(corners.last!.y + layout.cardSize.height <= layout.tableSize.height + 0.01)
    #expect(zip(corners, corners.dropFirst()).allSatisfy { $1.y - $0.y > 2 })
    #expect(layout.slot(.stock).maxX <= size.width && layout.slot(.foundation(0)).minX >= 0)
    #expect(layout.cardSize.width >= 44)
    // The waste stays clear of the foundations.
    #expect(layout.corners(of: .waste, in: game).allSatisfy { $0.x > layout.slot(.foundation(3)).maxX })
    let controls = video.isTall ? 0 : BoardLayout.controlsHeight
    #expect(layout.videoSize.height + layout.tableSize.height + controls + 2 * BoardLayout.gap <= size.height + 0.01)
}

@Test func aLostGameIsNoticed() {
    // Every ace is under a queen that can't go anywhere.
    let queen = Card(rank: 12, .spades)
    let game = table([Card.all.filter { $0 != queen } + [queen]], hidden: [51, 0, 0, 0, 0, 0, 0])
    #expect(SolitaireSolver.outlook(of: game) == .lost)
}

@Test(arguments: [1, 3]) func hintsWinFromAnywhereThatCanBeWon(count: Int) {
    var game = SolitaireGame(drawCount: count)
    // Wanders off a little first.
    for _ in 0..<6 {
        let moves = (0..<7).compactMap { game.table.bestMove(from: .column($0), count: 1) } + [.draw]
        game.make(moves.randomElement()!)
    }
    guard case .winnable(let moves) = SolitaireSolver.outlook(of: game.table) else { return }
    for move in moves {
        let isAllowed = game.make(move)
        #expect(isAllowed)
    }
    #expect(game.isWon)
}

@Test func goingBackLeadsToAWinnableGame() throws {
    for _ in 0..<3 {
        var game = SolitaireGame(drawCount: 3)
        // Plays without thinking until there's no quick way to win.
        while !game.isWon, game.moves.count < 80, case .winnable = SolitaireSolver.quickOutlook(of: game.table) {
            let moves = (0..<7).compactMap { game.table.bestMove(from: .column($0), count: 1) }
            game.make(game.moves.count % 3 == 0 ? .draw : moves.randomElement() ?? .draw)
        }
        if game.isWon { continue }
        guard case .unsure = SolitaireSolver.quickOutlook(of: game.table) else { continue }
        let back = try #require(game.movesSinceWinnable())
        let count = game.moves.count
        game.undo(back)
        #expect(back >= 1 && game.moves.count == count - back)
        guard case .winnable = SolitaireSolver.outlook(of: game.table) else {
            Issue.record("still can't be won")
            continue
        }
    }
}

/// Whether every pile's face-up cards are stacked in order, each in front of the one before.
private func isStacked(_ table: SolitaireTable, raised: [Card]) -> Bool {
    let piles = [.waste] + (0..<4).map(Pile.foundation) + (0..<7).map(Pile.column)
    return piles.allSatisfy { pile in
        let cards = table.cards(in: pile)
        var faceDown = 0
        if case .column(let column) = pile { faceDown = table.hidden[column] }
        let depths = cards.indices.dropFirst(faceDown).map {
            SolitaireLayout.depth(of: cards[$0], index: $0, isFaceUp: true, raised: raised)
        }
        return zip(depths, depths.dropFirst()).allSatisfy { $0 < $1 }
    }
}

@Test(arguments: [1, 2, 3]) func dealtCardsAreStackedInOrder(count: Int) {
    let stock = Array(Card.all.prefix(count))
    var table = table([], waste: [Card(rank: 6, .hearts)], stock: stock, draw: 3)
    let raised = table.cardsMoved(by: .draw)
    table.make(.draw)
    #expect(table.waste.last == stock.first)
    #expect(isStacked(table, raised: raised))
}

@Test(arguments: SolitaireGame.drawCounts) func cardsStayStackedInOrder(drawCount: Int) {
    for _ in 0..<50 {
        var game = SolitaireGame(drawCount: drawCount, isWinnable: false)
        for _ in 0..<150 {
            let moves = ([.waste] + (0..<7).map(Pile.column)).compactMap { game.table.bestMove(from: $0, count: 1) }
            let move = Int.random(in: 0..<3) == 0 ? moves.randomElement() ?? .draw : .draw
            let raised = game.table.cardsMoved(by: move)
            game.make(move)
            #expect(isStacked(game.table, raised: raised))
        }
    }
}
