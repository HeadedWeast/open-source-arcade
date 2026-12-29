import Testing
@testable import GameRules

@Test(arguments: MinesGame.sizes, MineAmount.allCases)
func boardsNeverNeedAGuess(size: Int, amount: MineAmount) {
    let around = (0..<size * size).map { MinesGame.neighbors(of: $0, size: size) }
    for _ in 0..<25 {
        let start = Int.random(in: 0..<size * size)
        var game = MinesGame(size: size, amount: amount)
        game.open(start)
        #expect(game.mines.count == amount.count(size: size))
        #expect(game.number(at: start) == 0 && !game.mines.contains(start))
        // The solver opens everything except the mines.
        let opened = MinesSolver.opened(mines: game.mines, start: start, around: around)
        #expect(opened == Set(0..<size * size).subtracting(game.mines))
    }
}

@Test func theSolverNeverOpensAMine() {
    let around = (0..<100).map { MinesGame.neighbors(of: $0, size: 10) }
    var stuck = 0
    for _ in 0..<500 {
        let mines = MinesMaker.mines(count: 24, size: 10, start: 55, noGuessing: false)
        let opened = MinesSolver.opened(mines: mines, start: 55, around: around)
        #expect(opened.isDisjoint(with: mines))
        if opened.count < 76 { stuck += 1 }
    }
    // Some boards do need a guess, so it isn't just calling everything solvable.
    #expect(stuck > 0)
}

@Test func theSolverStopsAtAGuess() {
    // One of the last two tiles in the right column has a mine, and every number that touches
    // one of them touches both.
    let around = (0..<16).map { MinesGame.neighbors(of: $0, size: 4) }
    let opened = MinesSolver.opened(mines: [6, 7, 15], start: 0, around: around)
    #expect(opened == Set(0..<16).subtracting([6, 7, 11, 15]))
}

@Test func openingClearTilesSpreads() {
    var game = MinesGame(size: 4, mines: [15])
    game.open(0)
    #expect(game.isWon && game.opened.count == 15)
    #expect(game.number(at: 10) == 1 && game.number(at: 0) == 0)
    // The mines are flagged at the end.
    #expect(game.flags == [15] && game.minesLeft == 0)
}

@Test func openingAMineEndsTheGame() {
    var game = MinesGame(size: 4, mines: [15, 3])
    game.open(15)
    #expect(game.isLost && !game.isWon && game.hit == [15])
    let changed = game.open(0)
    #expect(!changed)
}

@Test func flagsProtectTiles() {
    var game = MinesGame(size: 4, mines: [15])
    game.toggleFlag(15)
    var changed = game.open(15)
    #expect(!changed && !game.isLost && game.minesLeft == 0)
    game.toggleFlag(15)
    changed = game.open(15)
    #expect(changed && game.isLost)
}

@Test func openingANumberOpensItsNeighbors() {
    // A mine in one corner, and one that cuts off the rest of the bottom row.
    var game = MinesGame(size: 4, mines: [0, 13])
    game.open(5)
    #expect(game.opened == [5])
    var changed = game.open(5)
    #expect(!changed)
    game.toggleFlag(0)
    changed = game.open(5)
    #expect(changed && game.opened.isSuperset(of: [1, 2, 4, 6, 8, 9, 10]) && !game.isLost)

    // With a flag in the wrong place, it hits the mine.
    var wrong = MinesGame(size: 4, mines: [0, 13])
    wrong.open(5)
    wrong.toggleFlag(1)
    wrong.open(5)
    #expect(wrong.isLost && wrong.hit == [0])
}

@Test func theClockOnlyRunsDuringAGame() {
    var game = MinesGame(size: 4, mines: [0, 13])
    game.tick()
    #expect(game.seconds == 0)
    game.open(5)
    game.tick()
    #expect(game.seconds == 1)
    game.open(0)
    game.tick()
    #expect(game.seconds == 1)
}
