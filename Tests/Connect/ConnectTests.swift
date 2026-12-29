import Foundation
import Testing
@testable import GameRules

/// Counts answers by trying every path.
private func countByTrying(size: Int, ends: [(Int, Int)]) -> Int {
    var used = Set(ends.flatMap { [$0.0, $0.1] })
    var total = 0
    func go(_ pair: Int, from cell: Int) {
        for next in ConnectMaker.neighbors(of: cell, size: size) {
            if next == ends[pair].1 {
                if pair < ends.count - 1 {
                    go(pair + 1, from: ends[pair + 1].0)
                } else if used.count == size * size {
                    total += 1
                }
            } else if used.insert(next).inserted {
                go(pair, from: next)
                used.remove(next)
            }
        }
    }
    go(0, from: ends[0].0)
    return total
}

@Test func theSolverCountsEveryAnswer() {
    var solvable = 0
    for _ in 0..<300 {
        let size = Int.random(in: 3...5), pairs = Int.random(in: 1...3)
        let cells = Array((0..<size * size).shuffled().prefix(2 * pairs))
        let ends = (0..<pairs).map { (cells[2 * $0], cells[2 * $0 + 1]) }
        let count = countByTrying(size: size, ends: ends)
        #expect(ConnectSolver.answers(size: size, ends: ends) == Double(count))
        if count > 0 { solvable += 1 }
    }
    #expect(solvable > 10)
}

@Test(arguments: ConnectGame.sizes)
func everyPuzzleHasOneAnswer(size: Int) {
    for _ in 0..<(size > 9 ? 8 : 40) {
        var game = ConnectGame(size: size)
        #expect(game.answer.flatMap { $0 }.sorted() == Array(0..<size * size))
        #expect(game.answer.allSatisfy { $0.count >= ConnectMaker.shortestPath })
        for path in game.answer {
            #expect(zip(path, path.dropFirst()).allSatisfy { ConnectMaker.neighbors(of: $0, size: size).contains($1) })
        }
        let answers = ConnectSolver.answers(size: size, ends: game.answer.map(ConnectMaker.ends))
        #expect(answers == 1)
        for path in game.answer {
            #expect(!game.isSolved)
            draw(path, in: &game)
        }
        #expect(game.isSolved && game.filled == 1)
        #expect(game.moves == game.fewestMoves)
    }
}

private func draw(_ cells: [Int], in game: inout ConnectGame) {
    game.startDrawing(at: cells[0])
    for cell in cells.dropFirst() { game.draw(to: cell) }
    game.stopDrawing()
}

/// Pairs in the corners of a 3×3 grid, with the middle row for the second one:
///
///     A A A
///     B B B
///     C C C
private let rows = ConnectGame(size: 3, answer: [[0, 1, 2], [3, 4, 5], [6, 7, 8]])

@Test func pathsStopAtOtherDotsAndAtTheirOwn() {
    var game = rows
    // Straight down is another pair's dot.
    draw([0, 3], in: &game)
    #expect(game.paths[0].isEmpty && game.moves == 0)
    // It can't go past its own second dot.
    draw([0, 1, 2, 1, 2, 5], in: &game)
    #expect(game.paths[0] == [0, 1, 2] && game.isJoined(0) && game.moves == 1)
    // Starting anywhere else does nothing.
    draw([4, 7], in: &game)
    #expect(game.joined == 1 && game.moves == 1)
}

@Test func fastFingersDontLeaveGaps() {
    var game = rows
    draw([0, 2], in: &game)
    #expect(game.paths[0] == [0, 1, 2])
    draw([3, 7], in: &game)
    #expect(game.paths[1] == [3, 4, 7])
}

@Test func goingBackShortensThePath() {
    var game = rows
    game.startDrawing(at: 0)
    for cell in [1, 4, 7, 4, 1] { game.draw(to: cell) }
    #expect(game.paths[0] == [0, 1])
    // All the way back to the dot is the same as nothing.
    game.draw(to: 0)
    game.stopDrawing()
    #expect(game.paths[0].isEmpty && game.moves == 0 && !game.canUndo)
}

@Test func crossingAPathCutsIt() {
    var game = rows
    draw([3, 4, 5], in: &game)
    game.startDrawing(at: 0)
    game.draw(to: 1)
    game.draw(to: 4)
    #expect(game.paths[1].isEmpty)
    // It comes back if the finger does.
    game.draw(to: 1)
    #expect(game.paths[1] == [3, 4, 5])
    game.draw(to: 4)
    game.stopDrawing()
    #expect(game.paths == [[0, 1, 4], [], []] && game.moves == 2)
    game.undo()
    #expect(game.paths == [[], [3, 4, 5], []] && game.moves == 1)
    game.undo()
    #expect(game == rows)
}

@Test func touchingAPathWithoutMovingKeepsIt() {
    var game = rows
    draw([0, 1, 4, 7], in: &game)
    draw([1], in: &game)
    draw([1, 1], in: &game)
    #expect(game.paths[0] == [0, 1, 4, 7])
    // Going on from the middle is still the same move.
    draw([1, 2], in: &game)
    #expect(game.paths[0] == [0, 1, 2] && game.moves == 1)
    // Tapping a dot clears it.
    draw([2], in: &game)
    #expect(game.paths[0].isEmpty)
}

@Test func joiningEverythingIsntEnough() {
    // The first path can go straight down, but then nothing fills the middle.
    var game = ConnectGame(size: 3, answer: [[0, 1, 4, 3], [2, 5], [6, 7, 8]])
    draw([0, 3], in: &game)
    draw([2, 5], in: &game)
    draw([6, 7, 8], in: &game)
    #expect(game.joined == 3 && !game.isSolved && game.filled < 1)
    draw([0, 1, 4, 3], in: &game)
    #expect(game.isSolved)
    // It's finished, so nothing changes it.
    let done = game
    draw([0, 3], in: &game)
    game.undo()
    game.hint()
    #expect(game == done)
}

@Test func hintsSolveThePuzzle() {
    var game = ConnectGame(size: 8)
    game.startDrawing(at: game.answer[2][0])
    game.draw(to: game.answer[2][1])
    for _ in game.answer { game.hint() }
    #expect(game.isSolved && game.hints == game.answer.count)
}

@Test func savedPuzzlesComeBack() throws {
    var game = ConnectGame(size: 6)
    draw(game.answer[0], in: &game)
    game.hint()
    let back = try JSONDecoder().decode(ConnectGame.self, from: JSONEncoder().encode(game))
    #expect(back == game)
}

@Test func anythingDrawnFollowsTheRules() {
    for _ in 0..<60 {
        let size = Int.random(in: 5...8)
        var game = ConnectGame(size: size)
        let dots = Set(game.answer.indices.flatMap(game.dots))
        for _ in 0..<60 where !game.isSolved {
            game.startDrawing(at: .random(in: 0..<size * size))
            for _ in 0..<8 { game.draw(to: .random(in: 0..<size * size)) }
            if Bool.random() { game.stopDrawing() }
            if Int.random(in: 0..<5) == 0 { game.undo() }
            let cells = game.paths.flatMap { $0 }
            #expect(Set(cells).count == cells.count && game.filled <= 1)
            for (pair, path) in game.paths.enumerated() where path.count > 1 {
                #expect(zip(path, path.dropFirst()).allSatisfy { ConnectMaker.neighbors(of: $0, size: size).contains($1) })
                #expect(game.dots(of: pair).contains(path[0]))
                #expect(!path.dropFirst().dropLast().contains(where: dots.contains))
            }
        }
    }
}
