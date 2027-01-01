import Foundation
import Testing
@testable import GameRules

private let corner = Shape(["##", "#."], color: 0)
/// ```
/// 0 0 1
/// 0 1 1
/// # # #
/// ```
private let small = FitGame(size: 3, pieces: .three, puzzle: .init(piece: corner, answer: [[0, 1, 3], [2, 4, 5]]))

private extension FitGame {
    mutating func draw(_ cells: Int...) {
        startDrawing(at: cells[0])
        for cell in cells.dropFirst() { draw(to: cell) }
        stopDrawing()
    }
}

/// Counts the ways to fill cells by trying everything, to check the solver with.
private func slowCount(_ open: Set<Int>, _ spots: [FitSolver.Spot]) -> Int {
    guard let first = open.min() else { return 1 }
    return spots.filter { $0.list[0] == first && open.isSuperset(of: $0.list) }.reduce(0) {
        $0 + slowCount(open.subtracting($1.list), spots)
    }
}

@Test func piecesAreAllDifferent() {
    let shapes = FitPieces.five.shapes
    for (index, shape) in shapes.enumerated() {
        #expect(shape.width >= shape.height && shape.cells.count <= 5)
        #expect(!shapes.dropFirst(index + 1).contains { shape.orientations.contains($0) })
    }
}

@Test func solverNeverGuesses() {
    let lines = FitSolver(size: 3, piece: Shape(["###"], color: 0))
    #expect(lines.isSolvable([0, 1, 2]) && lines.isSolvable([0, 1, 2, 3, 6]) == false)
    // All of a 3×3 grid can be filled with rows or columns.
    #expect(!lines.isSolvable(Array(0..<9)))
    #expect(lines.isSolvable([0, 1, 2, 3, 4, 5]))
}

@Test(arguments: FitPieces.five.shapes) func everyPieceMakesPuzzles(piece: Shape) {
    for size in FitGame.sizes {
        for _ in 0..<4 {
            let puzzle = FitMaker.make(size: size, piece: piece)
            let game = FitGame(size: size, pieces: .five, puzzle: puzzle)
            let cells = puzzle.answer.flatMap { $0 }
            #expect(game.open.count == cells.count)
            #expect(cells.count * 2 > size * size)
            #expect(puzzle.answer.allSatisfy { game.isPiece($0) && $0 == $0.sorted() })
            let solver = FitSolver(size: size, piece: piece)
            #expect(solver.isSolvable(cells))
            if size < 9 { #expect(slowCount(game.open, solver.spots) == 1) }
        }
    }
}

@Test(arguments: FitPieces.allCases) func theNextPuzzleHasAnotherPiece(pieces: FitPieces) {
    var game = FitGame(size: 6, pieces: pieces)
    for _ in 0..<20 {
        let next = FitGame(size: 6, pieces: pieces, after: game.piece)
        #expect(next.piece != game.piece && pieces.shapes.contains(next.piece))
        game = next
    }
}

@Test func drawingPlacesPieces() {
    var game = small
    game.draw(1, 0, 3)
    #expect(game.placed.map(\.cells) == [[0, 1, 3]] && game.piecesLeft == 1)
    // The wall stops it, and too few cells aren't a piece.
    game.draw(2, 8)
    game.draw(4, 7)
    #expect(game.placed.count == 1)
    game.draw(2, 5, 4)
    #expect(game.isSolved && !game.canUndo && game.hints == 0)
    game.startDrawing(at: 0)
    #expect(game.drawing.isEmpty && game.isSolved)
}

@Test func piecesLookDifferent() {
    var game = FitGame(size: 7, pieces: .three)
    while game.placed.count < 6 { game.hint() }
    #expect(Set(game.placed.map(\.color)).count == 6)
}

@Test func touchingAPieceTakesItBack() {
    var game = small
    game.draw(1, 0, 3)
    game.draw(1)
    #expect(game.placed.isEmpty)
    game.undo()
    #expect(game.placed.map(\.cells) == [[0, 1, 3]])
    game.undo()
    #expect(game.placed.isEmpty && !game.canUndo)
    // Drawing the same piece again changes nothing.
    game.draw(1, 0, 3)
    let same = game
    game.draw(3, 0, 1)
    #expect(game == same)
}

@Test func piecesCanBranch() {
    let shape = Shape(["###", ".#."], color: 0)
    var game = FitGame(size: 3, pieces: .four, puzzle: .init(piece: shape, answer: [[0, 1, 2, 4]]))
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
    for _ in 0..<60 {
        game.startDrawing(at: game.open.randomElement()!)
        for _ in 0..<4 { game.draw(to: game.open.randomElement()!) }
        game.stopDrawing()
        #expect(game.piecesLeft >= 0)
        #expect(Set(game.placed.flatMap(\.cells)).count == game.placed.flatMap(\.cells).count)
    }
    for _ in 0..<game.answer.count where !game.isSolved { game.hint() }
    #expect(game.isSolved && Set(game.placed.map(\.cells)) == Set(game.answer))
}

@Test func savedGamesComeBack() throws {
    var game = FitGame(size: 6, pieces: .five)
    game.hint()
    let saved = try JSONEncoder().encode(game)
    var back = try JSONDecoder().decode(FitGame.self, from: saved)
    #expect(back == game)
    back.undo()
    #expect(back.placed.isEmpty)
}

/// The board and the piece always have room, on the smallest and biggest iPhones.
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
