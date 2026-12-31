import Foundation
import Testing
@testable import GameRules

/// ```
/// 0 0 0
/// 1 1 #
/// 1 2 2
/// ```
private let small = FitGame(size: 3, pieces: .small, puzzle: .init(
    kinds: FitPieces.small.kinds, answer: [[0, 1, 2], [3, 4, 6], [7, 8]]
))

private extension FitGame {
    mutating func draw(_ cells: Int...) {
        startDrawing(at: cells[0])
        for cell in cells.dropFirst() { draw(to: cell) }
        stopDrawing()
    }
}

/// Finds answers by trying every piece in the first empty cell, to check the solver with.
private func slowCount(_ open: Set<Int>, _ counts: [Int], _ spots: [FitSolver.Spot]) -> Int {
    guard let first = open.min() else { return 1 }
    return spots.filter { counts[$0.kind] > 0 && $0.list.contains(first) && open.isSuperset(of: $0.list) }.reduce(0) {
        var counts = counts
        counts[$1.kind] -= 1
        return $0 + slowCount(open.subtracting($1.list), counts, spots)
    }
}

@Test func pieceKindsAreAllDifferent() {
    for pieces in FitPieces.allCases {
        for (index, kind) in pieces.kinds.enumerated() {
            #expect(kind.width >= kind.height)
            #expect(!pieces.kinds.dropFirst(index + 1).contains { kind.orientations.contains($0) })
        }
    }
}

@Test func solverCountsEveryAnswer() {
    let lines = FitSolver(size: 3, kinds: FitPieces.lines.kinds)
    #expect(lines.answers(filling: .init(0..<9), with: [3], limit: 100) == 2)
    #expect(lines.answers(filling: .init(0..<9), with: [2], limit: 100) == 0)
    for _ in 0..<60 {
        let solver = FitSolver(size: 4, kinds: FitPieces.small.kinds)
        let open = Set((0..<16).filter { _ in Int.random(in: 0..<6) > 0 })
        let counts = [Int.random(in: 0...4), Int.random(in: 0...3), Int.random(in: 0...3)]
        // It stops once everything is filled, even if there are pieces left over.
        #expect(solver.answers(filling: .init(open), with: counts, limit: .max, patience: .max) == slowCount(open, counts, solver.spots))
    }
}

@Test(arguments: FitPieces.allCases, [6, 7, 8]) func puzzlesHaveOneAnswer(pieces: FitPieces, size: Int) {
    for _ in 0..<(size == 8 ? 3 : 8) {
        let game = FitGame(size: size, pieces: pieces)
        #expect(game.kinds.count <= FitPieces.mostKinds)
        #expect(game.open.count == game.answer.joined().count)
        #expect(Double(game.open.count) >= FitMaker.least * Double(size * size))
        #expect(game.answer.allSatisfy { game.kind(of: $0) != nil && $0 == $0.sorted() })
        let counts = game.kinds.indices.map(game.total)
        #expect(counts.allSatisfy { $0 > 0 } && counts.reduce(0, +) == game.answer.count)
        let solver = FitSolver(size: size, kinds: game.kinds)
        #expect(solver.answers(filling: .init(game.open), with: counts, patience: 2_000_000) == 1)
    }
}

@Test func drawingPlacesPieces() {
    var game = small
    game.draw(2, 1, 0)
    #expect(game.placed.map(\.cells) == [[0, 1, 2]] && game.piecesLeft == 2)
    // The wall stops it, and there's no piece with one cell.
    game.draw(5, 4)
    game.draw(8)
    #expect(game.placed.count == 1)
    // The last one goes around a corner.
    game.draw(4, 3, 6)
    game.draw(7, 8)
    #expect(game.isSolved && !game.canUndo && game.hints == 0)
    game.startDrawing(at: 0)
    #expect(game.drawing.isEmpty && game.isSolved)
}

@Test func piecesLookDifferent() {
    var game = FitGame(size: 7, pieces: .small)
    while game.placed.count < 6 { game.hint() }
    #expect(Set(game.placed.map(\.color)).count == 6)
}

@Test func piecesRunOut() {
    var game = small
    game.draw(0, 1)
    #expect(game.placed.count == 1 && game.remaining(0) == 0)
    game.draw(7, 8)
    #expect(game.placed.count == 1)
    game.draw(3, 4, 7)
    #expect(game.placed.isEmpty == false && game.piecesLeft == 1)
}

@Test func touchingAPieceTakesItBack() {
    var game = small
    game.draw(0, 1, 2)
    game.draw(1)
    #expect(game.placed.isEmpty)
    game.undo()
    #expect(game.placed.map(\.cells) == [[0, 1, 2]])
    game.undo()
    #expect(game.placed.isEmpty && !game.canUndo)
    // Drawing the same piece again changes nothing.
    game.draw(0, 1, 2)
    let same = game
    game.draw(2, 1, 0)
    #expect(game == same)
}

@Test func piecesCanBranch() {
    let shape = Shape(["###", ".#."], color: 0)
    var game = FitGame(size: 3, pieces: .mixed, puzzle: .init(kinds: [shape], answer: [[0, 1, 2, 4]]))
    game.draw(0, 1, 2, 1, 4)
    #expect(game.isSolved)
    // A quick finger skips cells.
    game = game.restarted
    game.draw(0, 2, 4)
    #expect(game.isSolved)
}

@Test(arguments: FitPieces.allCases) func hintsSolveIt(pieces: FitPieces) {
    var game = FitGame(size: 7, pieces: pieces)
    // Starts with random scribbles, so hints have wrong pieces to deal with.
    for _ in 0..<30 {
        game.startDrawing(at: game.open.randomElement()!)
        for _ in 0..<4 { game.draw(to: game.open.randomElement()!) }
        game.stopDrawing()
        #expect(game.kinds.indices.allSatisfy { game.remaining($0) >= 0 })
        #expect(Set(game.placed.flatMap(\.cells)).count == game.placed.flatMap(\.cells).count)
    }
    for _ in 0..<game.answer.count where !game.isSolved {
        game.hint()
        #expect(game.kinds.indices.allSatisfy { game.remaining($0) >= 0 })
    }
    #expect(game.isSolved && Set(game.placed.map(\.cells)) == Set(game.answer))
}

@Test func savedGamesComeBack() throws {
    var game = FitGame(size: 6, pieces: .big)
    game.hint()
    let saved = try JSONEncoder().encode(game)
    var back = try JSONDecoder().decode(FitGame.self, from: saved)
    #expect(back == game)
    back.undo()
    #expect(back.placed.isEmpty)
}

/// The pieces that are left always have room, on the smallest and biggest iPhones.
@Test(arguments: VideoSpace.allCases, FitGame.sizes) func fitsTheScreen(video: VideoSpace, size: Int) {
    for screen in [CGSize(width: 375, height: 647), CGSize(width: 393, height: 759), CGSize(width: 440, height: 860)] {
        let layout = BoardLayout(size: screen, gridSize: size, video: video, trayHeight: FitLayout.trayHeight)
        #expect(layout.cellSize >= 24)
        #expect(layout.boardWidth <= screen.width - 2 * ScreenLayout.sideMargin)
        let tray = video.isTall ? 0 : FitLayout.trayHeight + BoardLayout.controlsHeight
        #expect(layout.videoSize.height + layout.boardWidth + 2 * BoardLayout.gap + tray <= screen.height)
        #expect(layout.videoSize.height >= layout.videoSize.width * (video.isTall ? 16 / 9 : 9 / 16) - 0.01)
    }
}
