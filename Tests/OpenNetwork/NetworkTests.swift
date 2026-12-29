import Testing
@testable import GameRules

@Test func wiresTurnClockwise() {
    #expect(Wires.up.turned(1) == .right && Wires.left.turned(1) == .up)
    #expect(Wires([.up, .right]).turned(3) == [.left, .up])
    #expect(Wires([.up, .down]).turned(2) == [.up, .down])
    #expect(Wires.up.turned(9) == .right && Wires.right.opposite == .left)
}

@Test(arguments: NetworkGame.sizes, [false, true])
func everyPuzzleCanBeSolved(size: Int, wraps: Bool) {
    for _ in 0..<40 {
        var game = NetworkGame(size: size, wraps: wraps)
        #expect(!game.isSolved)
        // One cable fewer than there are tiles reaches all of them without a loop.
        #expect(game.answer.map(\.count).reduce(0, +) == 2 * (size * size - 1))
        #expect(game.answer.allSatisfy { (1...4).contains($0.count) })
        #expect(NetworkGame(size: size, wraps: wraps, server: game.server, answer: game.answer, turns: Array(repeating: 0, count: size * size)).isSolved)
        for tile in 0..<size * size where !game.isSolved {
            while game.wires(at: tile) != game.answer[tile] { game.turn(tile) }
        }
        #expect(game.isSolved)
        #expect(game.moves <= game.fewestMoves)
    }
}

@Test func flatPuzzlesStayInside() {
    let game = NetworkGame(size: 9, wraps: false)
    for spot in 0..<9 {
        #expect(!game.answer[spot].contains(.up) && !game.answer[72 + spot].contains(.down))
        #expect(!game.answer[spot * 9].contains(.left) && !game.answer[spot * 9 + 8].contains(.right))
    }
}

@Test func fullCrossesAreRare() {
    let crosses = (0..<200).flatMap { _ in NetworkGame(size: 7, wraps: false).answer }.filter { $0.count == 4 }
    #expect(crosses.isEmpty)
}

/// A 2×2 network: the server at the bottom right, then up, left and down.
private func small(turns: [Int]) -> NetworkGame {
    NetworkGame(size: 2, wraps: false, server: 3, answer: [[.right, .down], [.left, .down], [.up], [.up]], turns: turns)
}

@Test func onlyCablesThatMeetConnect() {
    #expect(small(turns: [0, 0, 0, 0]).connected == [0, 1, 2, 3])
    #expect(small(turns: [0, 0, 1, 0]).connected == [0, 1, 3])
    #expect(small(turns: [0, 1, 0, 0]).connected == [3])
    let game = small(turns: [0, 0, 0, 0])
    #expect(game.isComputer(2) && !game.isComputer(0) && !game.isComputer(3))
}

@Test func turningOneTileAgainIsTheSameMove() {
    var game = small(turns: [0, 3, 2, 0])
    #expect(game.fewestMoves == 2)
    game.turn(2)
    game.turn(2)
    #expect(game.moves == 1)
    game.turn(1)
    #expect(game.moves == 2 && game.isSolved)
    // It stays solved.
    let hasTurned = game.turn(1)
    #expect(!hasTurned)
}

@Test func lockedTilesStayPut() {
    var game = small(turns: [0, 3, 2, 0])
    let before = game.turns
    game.toggleLock(1)
    var hasTurned = game.turn(1)
    #expect(!hasTurned)
    #expect(game.turns == before && game.moves == 0)
    game.toggleLock(1)
    hasTurned = game.turn(1)
    #expect(hasTurned)
}

@Test func cablesOnlyWrapWhenAsked() {
    // Two rows of three, padded to a square, where only the top row's ends face each other.
    let answer: [Wires] = [[.left], [.up], [.right], [.up], [.up], [.up], [.up], [.up], [.up]]
    let none = Array(repeating: 0, count: 9)
    #expect(NetworkGame(size: 3, wraps: true, server: 0, answer: answer, turns: none).connected == [0, 2])
    #expect(NetworkGame(size: 3, wraps: false, server: 0, answer: answer, turns: none).connected == [0])
}
