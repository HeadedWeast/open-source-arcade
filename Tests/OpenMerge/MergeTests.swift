import Foundation
import Testing
@testable import OpenMerge

/// Runs until nothing is moving, or for this many seconds.
private func settle(_ game: inout MergeGame, seconds: Double = 5) {
    for _ in 0..<Int(seconds / MergePhysics.step) where !game.isStill { game.step() }
}

private func game(_ pieces: [(level: Int, x: Double, y: Double)]) -> MergeGame {
    var game = MergeGame()
    game.pieces = pieces.enumerated().map { MergePiece(id: $0 + 1, level: $1.level, x: $1.x, y: $1.y) }
    return game
}

@Test func aDroppedPieceLandsOnTheFloorAndStops() {
    var game = MergeGame()
    let level = game.current, next = game.next
    let dropped1 = game.drop(at: 50)
    #expect(dropped1)
    #expect(game.current == next)
    settle(&game)
    #expect(game.isStill)
    #expect(abs(game.pieces[0].y - (MergeGame.height - MergePiece.radius(ofLevel: level))) < 0.2)
    #expect(game.score == 0)
}

@Test func piecesDropInsideTheWalls() {
    for x in [-50.0, 0, 100, 500] {
        var game = MergeGame()
        game.drop(at: x)
        let piece = game.pieces[0]
        #expect(piece.x - piece.radius >= 0 && piece.x + piece.radius <= MergeGame.width)
    }
}

@Test func dropsNeedAShortWait() {
    var game = MergeGame()
    let dropped2 = game.drop(at: 20)
    #expect(dropped2)
    let dropped3 = game.drop(at: 80)
    #expect(!dropped3)
    for _ in 0..<Int(MergeGame.timeBetweenDrops / MergePhysics.step) + 2 { game.step() }
    let dropped4 = game.drop(at: 80)
    #expect(dropped4)
}

@Test func matchingPiecesMerge() {
    var game = game([(3, 50, 100), (3, 50, 120)])
    settle(&game)
    #expect(game.pieces.map(\.level) == [4])
    #expect(game.score == 8)
    #expect(game.merges == 1)
}

@Test func differentPiecesDoNot() {
    var game = game([(3, 50, 100), (4, 50, 120)])
    settle(&game)
    #expect(game.pieces.count == 2)
    #expect(game.score == 0)
}

@Test func mergesSetOffMore() {
    var game = game([(4, 50, 118), (3, 50, 95), (3, 50, 80)])
    settle(&game)
    #expect(game.pieces.map(\.level) == [5])
    #expect(game.score == 8 + 16)
}

@Test func twoOfTheBiggestClear() {
    var game = game([(10, 29, 100), (10, 71, 100)])
    settle(&game)
    #expect(game.pieces.isEmpty)
    #expect(game.score == 1024)
}

@Test func stayingAboveTheLineEndsTheGame() {
    // Standing on each other, right up through the top.
    var game = game([(10, 50, 102), (9, 50, 52), (8, 50, 12)])
    for _ in 0..<Int(4 / MergePhysics.step) { game.step() }
    #expect(game.pieces.count == 3)
    #expect(game.isOver)
    let drops = game.drops
    let dropped5 = game.drop(at: 50)
    #expect(!dropped5)
    #expect(game.drops == drops)
}

@Test func fallingPastTheLineDoesNot() {
    var game = MergeGame()
    game.drop(at: 50)
    settle(&game)
    #expect(!game.isOver)
}

@Test func savedGamesComeBackTheSame() throws {
    var game = MergeGame()
    for x in [20.0, 50, 80] {
        game.drop(at: x)
        for _ in 0..<150 { game.step() }
    }
    let saved = try JSONEncoder().encode(game)
    #expect(try JSONDecoder().decode(MergeGame.self, from: saved) == game)
}

/// Drops pieces at random, and checks that nothing escapes. A piece that's growing can
/// stick out by a hair until the next step.
@Test(arguments: 0..<3)
func piecesStayInTheContainer(_: Int) {
    var game = MergeGame()
    var escaped = 0
    while !game.isOver, game.drops < 40 {
        game.drop(at: .random(in: 0...MergeGame.width))
        for _ in 0..<120 { game.step() }
        escaped += game.pieces.filter {
            !($0.x > $0.radius - 0.2 && $0.x < MergeGame.width - $0.radius + 0.2
                && $0.y < MergeGame.height - $0.radius + 0.2 && $0.angle.isFinite)
        }.count
    }
    #expect(escaped == 0)
    #expect(game.merges > 5)
}
