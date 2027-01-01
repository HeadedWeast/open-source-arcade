import CoreGraphics
import Testing
@testable import GameRules

private let single = Shape(["#"], color: 0)

private func state(tray: [Shape?], filled: [Cell] = []) -> GameState {
    var state = GameState()
    state.board = Board()
    state.board.fill(filled, color: 1)
    state.tray = tray
    return state
}

private func row(_ row: Int, cols: Range<Int> = 0..<9) -> [Cell] {
    cols.map { Cell(row: row, col: $0) }
}

private func column(_ col: Int, rows: Range<Int> = 0..<9) -> [Cell] {
    rows.map { Cell(row: $0, col: col) }
}

@Test func newGameHasEmptyBoardAndThreeShapes() {
    let game = GameState()
    #expect(game.board == Board())
    #expect(game.tray.compactMap { $0 }.count == 3)
    #expect(game.score == 0)
    #expect(!game.isOver)
}

@Test func rejectsOverlapAndOutOfBounds() {
    var game = state(tray: [Shape(["##"], color: 0), nil, nil], filled: [Cell(row: 0, col: 1)])
    let before = game
    #expect(game.place(slot: 0, at: Cell(row: 0, col: 0)) == nil)
    #expect(game.place(slot: 0, at: Cell(row: 4, col: 8)) == nil)
    #expect(game.place(slot: 0, at: Cell(row: -1, col: 0)) == nil)
    #expect(game.place(slot: 1, at: Cell(row: 5, col: 5)) == nil)
    #expect(game == before)
}

@Test func clearsFullRowOnly() {
    let extra = Cell(row: 5, col: 5)
    var game = state(tray: [single, single, nil], filled: row(3, cols: 0..<8) + [extra])
    #expect(game.place(slot: 0, at: Cell(row: 3, col: 8)) == 1)
    var expected = Board()
    expected.fill([extra], color: 1)
    #expect(game.board == expected)
    #expect(game.score == 11)
}

@Test func clearsFullColumn() {
    var game = state(tray: [single, single, nil], filled: column(2, rows: 1..<9))
    #expect(game.place(slot: 0, at: Cell(row: 0, col: 2)) == 1)
    #expect(game.board == Board())
}

@Test func clearsCrossingRowAndColumnTogether() {
    let cross = Cell(row: 4, col: 4)
    var game = state(tray: [single, single, nil], filled: (row(4) + column(4)).filter { $0 != cross })
    #expect(game.cellsCleared(byPlacing: single, at: cross).count == 17)
    #expect(game.place(slot: 0, at: cross) == 2)
    #expect(game.board == Board())
    #expect(game.score == 41)
}

@Test func dealsAgainOnlyWhenTrayIsEmpty() {
    var game = state(tray: [single, single, nil])
    #expect(game.place(slot: 0, at: Cell(row: 0, col: 0)) == 0)
    #expect(game.tray == [nil, single, nil])
    #expect(game.place(slot: 1, at: Cell(row: 1, col: 1)) == 0)
    #expect(game.tray.compactMap { $0 }.count == 3)
}

@Test func endsWhenNothingFits() {
    let checkerboard = (0..<9).flatMap { r in
        (0..<9).filter { (r + $0) % 2 == 0 }.map { Cell(row: r, col: $0) }
    }
    #expect(state(tray: [Shape(["##"], color: 0), nil, nil], filled: checkerboard).isOver)
    #expect(!state(tray: [Shape(["##"], color: 0), single, nil], filled: checkerboard).isOver)
}

@Test func dragSnapsToNearestCell() {
    let layout = DragLayout(boardOrigin: CGPoint(x: 20, y: 100), cellSize: 40, boardSize: 360)
    let shape = Shape(["##", "##"], color: 0)
    // Finger placed so the shape's corner is 15 points away from cell (2, 3).
    let finger = CGPoint(x: 20 + 120 + 40 + 15, y: 100 + 80 + 80 + DragLayout.lift - 15)
    // Moving up 100 points carries the shape farther.
    let start = CGPoint(x: finger.x, y: finger.y + 100 * (1 + DragLayout.extraReach * layout.speed))
    let now = CGPoint(x: start.x, y: start.y - 100)
    #expect(layout.targetCell(for: shape, finger: .init(start: start, now: now)) == Cell(row: 2, col: 3))
}

/// Every cell can be reached from any tray slot without the finger straying far:
/// not below a board that's under the tray, nor to the far edges of the screen.
@Test(arguments: [(375, 647), (375, 728), (393, 759), (402, 778), (440, 860)], VideoSpace.allCases)
func everyCellIsInReach(phone: (width: Int, height: Int), video: VideoSpace) {
    let size = CGSize(width: phone.width, height: phone.height)
    for (gridSize, speed) in Board.sizes.flatMap({ size in [0, 0.5, 1].map { (size, $0) } }) {
        let screen = ScreenLayout(size: size, gridSize: gridSize, video: video)
        let board = screen.boardWidth
        let top = screen.videoSize.height + ScreenLayout.boardTopGap
        let layout = DragLayout(
            boardOrigin: CGPoint(x: (size.width - board) / 2, y: top), cellSize: screen.cellSize,
            boardSize: board, trayIsAbove: video.isTall, speed: speed
        )
        let starts = video.isTall
            ? [60, top - 110].map { CGPoint(x: video == .tallRight ? 85 : size.width - 85, y: $0) }
            : [0.2, 0.5, 0.8].map { CGPoint(x: size.width * $0, y: top + board + 70) }
        for shape in [Shape(["#"], color: 0), Shape(["#####"], color: 0), Shape(["#", "#", "#", "#", "#"], color: 0)] {
            for start in starts {
                func cell(_ x: CGFloat, _ y: CGFloat) -> Cell? {
                    layout.targetCell(for: shape, finger: .init(start: start, now: CGPoint(x: x, y: y)))
                }
                // Rows and columns are independent once the shape is over the board.
                let ys = stride(from: 0, through: video.isTall ? top + board : start.y, by: 1)
                let rows = ys.compactMap { cell(start.x, $0)?.row }
                #expect(rows == rows.sorted())
                #expect(Set(0...gridSize - shape.height).isSubset(of: rows))
                let middle = ys.first { cell(start.x, $0)?.row == 1 } ?? 0
                let columns = stride(from: 40, through: size.width - 40, by: 1).compactMap { cell($0, middle)?.col }
                #expect(columns == columns.sorted())
                #expect(Set(columns) == Set(0...gridSize - shape.width))
            }
        }
    }
}

/// Dragged down, a shape starts under the finger, gets farther ahead of it, and is
/// at the bottom of the board when the finger reaches the top, at full speed.
@Test func shapesPullAheadWhenDraggedDown() {
    let layout = DragLayout(
        boardOrigin: CGPoint(x: 20, y: 400), cellSize: 40, boardSize: 360, trayIsAbove: true, speed: 1
    )
    for shape in [Shape(["#"], color: 0), Shape(["#", "#", "#"], color: 0)] {
        let half = CGFloat(shape.height) * 20
        func finger(_ start: CGFloat, _ now: CGFloat) -> DragLayout.Finger {
            .init(start: CGPoint(x: 100, y: start), now: CGPoint(x: 100, y: now))
        }
        for start: CGFloat in [60, 175] {
            let gaps = stride(from: start, through: 400, by: 20).map {
                layout.shapeOrigin(for: shape, finger: finger(start, $0)).y + half - $0
            }
            #expect(abs(gaps[0]) < 0.001)
            #expect(zip(gaps, gaps.dropFirst()).allSatisfy { $0 < $1 })
            #expect(layout.targetCell(for: shape, finger: finger(start, 400))?.row == 9 - shape.height)
        }
        // From the slot nearest the board, it's there within the first row or so.
        #expect(layout.targetCell(for: shape, finger: finger(290, 440))?.row == 9 - shape.height)
    }
}

/// Going too far keeps the shape in the corner, but the tray's side still cancels.
@Test func shapesStopAtTheEdges() {
    var layout = DragLayout(boardOrigin: CGPoint(x: 20, y: 200), cellSize: 40, boardSize: 360)
    let shape = Shape(["##", "##"], color: 0)
    let start = CGPoint(x: 200, y: 620)
    #expect(layout.targetCell(for: shape, finger: .init(start: start, now: CGPoint(x: 400, y: 0))) == Cell(row: 0, col: 7))
    // A tap never places a shape, even at the very top of the tray.
    let tap = CGPoint(x: 200, y: 580)
    #expect(layout.targetCell(for: shape, finger: .init(start: tap, now: CGPoint(x: 203, y: 576))) == nil)
    let back = layout.targetCell(for: shape, finger: .init(start: start, now: start))
    #expect(back.flatMap { Board().cells(for: shape, at: $0) } == nil)
    layout.trayIsAbove = true
    let above = CGPoint(x: 80, y: 100)
    #expect(layout.targetCell(for: shape, finger: .init(start: above, now: CGPoint(x: 0, y: 900))) == Cell(row: 7, col: 0))
    let unmoved = layout.targetCell(for: shape, finger: .init(start: above, now: above))
    #expect(unmoved.flatMap { Board().cells(for: shape, at: $0) } == nil)
}

/// Plays whole games with random legal moves and checks the rules hold throughout.
@Test(arguments: Board.sizes)
func randomGamesStayValid(size: Int) {
    for _ in 0..<20 {
        var game = GameState(size: size)
        var moves = 0
        while !game.isOver && moves < 200 {
            let options = game.tray.indices.flatMap { slot in
                (0..<size * size).map { (slot, Cell(row: $0 / size, col: $0 % size)) }
            }.filter { slot, cell in
                game.tray[slot].map { game.board.cells(for: $0, at: cell) != nil } ?? false
            }
            let (slot, cell) = options.randomElement()!
            let score = game.score
            #expect(game.place(slot: slot, at: cell) != nil)
            #expect(game.score > score)
            #expect(game.board.fullLines.isEmpty)
            moves += 1
        }
        #expect(moves > 0)
    }
}

@Test(arguments: Board.sizes)
func clearsLinesOnEveryGridSize(size: Int) {
    var game = GameState(size: size)
    game.board.fill(row(size - 1, cols: 0..<size - 1), color: 1)
    game.tray = [single, single, nil]
    #expect(game.place(slot: 0, at: Cell(row: size - 1, col: size)) == nil)
    #expect(game.place(slot: 0, at: Cell(row: size - 1, col: size - 1)) == 1)
    #expect(game.board == Board(size: size))
}

@Test func biggerGridsGetMoreShapes() {
    let counts = Board.sizes.map { ShapeFamily.recommended(forGridSize: $0).count }
    #expect(counts == [9, 12, 13, 16, 18])
    for size in Board.sizes {
        #expect(ShapeFamily.recommended(forGridSize: size).contains { $0.shape == single })
    }
}

@Test func shapesHaveEveryDistinctOrientation() {
    let counts = Dictionary(uniqueKeysWithValues: ShapeFamily.all.map { ($0.name, $0.orientations.count) })
    #expect(counts["Single"] == 1)
    #expect(counts["Line of 3"] == 2)
    #expect(counts["Small corner"] == 4)
    #expect(counts["T"] == 4)
    #expect(counts["Zigzag"] == 4)
    #expect(counts["L"] == 8)
    for shape in ShapeFamily.all.flatMap(\.orientations) {
        #expect(max(shape.width, shape.height) <= 5)
    }
}

/// Usable screen sizes, inside the safe area, from iPhone SE to Pro Max.
@Test(arguments: [(375, 647), (375, 728), (393, 759), (402, 778), (440, 860)])
func everythingFitsAroundVideo(width: Int, height: Int) {
    let size = CGSize(width: width, height: height)
    for gridSize in Board.sizes {
        for (video, count) in VideoSpace.allCases.flatMap({ v in DealOptions.pieceCounts.map { (v, $0) } }) {
            let screen = ScreenLayout(size: size, gridSize: gridSize, pieceCount: count, video: video)
            let rows = (count + screen.trayColumns - 1) / screen.trayColumns
            #expect(screen.totalHeight <= size.height + 0.001)
            #expect(screen.boardWidth <= size.width - 2 * ScreenLayout.sideMargin)
            #expect(screen.cellSize >= 23)
            #expect(screen.traySlotSize >= 54)
            if video.isTall {
                #expect(screen.videoSize.width >= size.width * 0.53)
                #expect(screen.videoSize.height >= screen.videoSize.width * 16 / 9 - 0.001)
                #expect(screen.traySlotSize * CGFloat(rows) + ScreenLayout.controlsHeight <= screen.videoSize.height + 0.001)
                #expect(screen.videoSize.width + screen.traySlotSize * CGFloat(screen.trayColumns) < size.width)
            } else {
                #expect(screen.videoSize.width == size.width - 16)
                #expect(screen.traySlotSize * CGFloat(count) <= screen.boardWidth + 0.001)
            }
        }
    }
}

@Test func customPiecesMoveToTheCorner() throws {
    let piece = try #require(CustomPiece(
        cells: [Cell(row: 2, col: 3), Cell(row: 3, col: 3), Cell(row: 3, col: 4)], color: 2, anyDirection: false
    ))
    #expect(piece.shape == Shape(["#.", "##"], color: 2))
    #expect(piece.orientations == [piece.shape])
    let turned = try #require(CustomPiece(cells: Set(piece.shape.cells), color: 2, anyDirection: true))
    #expect(turned.orientations.count == 4)
}

@Test func customPiecesNeedBlocksAndMustFitTheTray() {
    #expect(CustomPiece(cells: [], color: 0, anyDirection: true) == nil)
    #expect(CustomPiece(cells: [Cell(row: 0, col: 0), Cell(row: 0, col: 5)], color: 0, anyDirection: true) == nil)
}

/// How often each piece shows up, whichever way it faces.
private func share(of shape: Shape, in options: DealOptions, size: Int) -> Double {
    let turns = Set(shape.orientations.map(\.cells))
    let dealt = (0..<2000).flatMap { _ in GameState(size: size, options: options).tray.compactMap { $0 } }
    return Double(dealt.filter { turns.contains($0.cells) }.count) / Double(dealt.count)
}

@Test func customPiecesAreAsLikelyAsAnyOther() throws {
    let square = Shape(["###", "###", "###"], color: 0)
    let piece = try #require(CustomPiece(cells: Set(square.cells), color: 0, anyDirection: true))
    let options = DealOptions(custom: [piece])
    // 12 built-in pieces and this one on 8x8. On 9x9 it replaces the built-in copy.
    for (size, count) in [(8, 13.0), (9, 13.0)] {
        #expect(abs(share(of: square, in: options, size: size) - 1 / count) < 0.025)
        #expect(abs(share(of: Shape(["###"], color: 0), in: options, size: size) - 1 / count) < 0.025)
    }
    #expect(share(of: square, in: DealOptions(), size: 8) == 0)
}

/// A huge piece often won't fit, but there must always be something to play.
@Test func bigCustomPiecesNeverEndAGameOnTheDeal() throws {
    let all = Set((0..<25).map { Cell(row: $0 / 5, col: $0 % 5) })
    let piece = try #require(CustomPiece(cells: all, color: 0, anyDirection: true))
    for _ in 0..<300 {
        var game = state(tray: [single, nil, nil], filled: row(2, cols: 0..<8) + row(6, cols: 0..<8))
        #expect(game.place(slot: 0, at: Cell(row: 4, col: 4), options: DealOptions(custom: [piece])) == 0)
        #expect(!game.isOver)
    }
}

@Test(arguments: DealOptions.pieceCounts)
func dealsTheChosenNumberOfPieces(count: Int) {
    let options = DealOptions(pieceCount: count)
    #expect(GameState(options: options).tray.compactMap { $0 }.count == count)
    // A new number waits until the current pieces are placed.
    var game = state(tray: [single, single])
    #expect(game.place(slot: 0, at: Cell(row: 0, col: 0), options: options) == 0)
    #expect(game.tray == [nil, single])
    #expect(game.place(slot: 1, at: Cell(row: 5, col: 5), options: options) == 0)
    #expect(game.tray.compactMap { $0 }.count == count)
}

/// Fills all but a few separate cells, where little but a single block fits.
@Test func onePieceAtATimeCanEndButMoreAlwaysStartPlayable() {
    let gaps = [Cell(row: 0, col: 0), Cell(row: 2, col: 4), Cell(row: 4, col: 8), Cell(row: 8, col: 2)]
    // Each row and column keeps a gap of its own, so placing one block clears nothing.
    let open = Set((0..<9).flatMap { [Cell(row: $0, col: $0 * 2 % 9), Cell(row: $0, col: ($0 * 2 + 4) % 9)] } + gaps)
    let filled = (0..<81).map { Cell(row: $0 / 9, col: $0 % 9) }.filter { !open.contains($0) }
    func endings(_ count: Int) -> Int {
        (0..<200).filter { _ in
            var game = state(tray: [single], filled: filled)
            _ = game.place(slot: 0, at: Cell(row: 0, col: 0), options: DealOptions(pieceCount: count))
            return game.isOver
        }.count
    }
    #expect(endings(1) > 0)
    for count in 2...5 { #expect(endings(count) == 0) }
}

/// Tries every order and position using the game's own rules.
private func canSolve(_ game: GameState) -> Bool {
    let left = game.tray.indices.filter { game.tray[$0] != nil }
    if left.isEmpty { return true }
    let size = game.board.size
    return left.contains { slot in
        (0..<size * size).contains { index in
            guard let shape = game.tray[slot],
                  let cells = game.board.cells(for: shape, at: Cell(row: index / size, col: index % size))
            else { return false }
            var next = game
            next.board.fill(cells, color: 0)
            next.board.clear(Set(next.board.fullLines.joined()))
            next.tray[slot] = nil
            return canSolve(next)
        }
    }
}

private func board(_ rows: [String]) -> Board {
    var board = Board(size: rows.count)
    board.fill(Shape(rows, color: 1).cells, color: 1)
    return board
}

/// A real set that couldn't be solved, from when only one shape had to fit.
@Test func solverRejectsAnUnsolvableSet() {
    let grid = board([
        "........", "........", "###.####", "###.#...", "..#.....", "#..###.#", "#...#..#", "##...###",
    ])
    let hook = Shape([".#", ".#", "##"], color: 0)
    let square = Shape(["###", "###", "###"], color: 0)
    var solver = Solver(budget: 1_000_000)
    let whole = solver.canPlaceAll([hook, square, square], on: grid)
    #expect(!whole)
    #expect(solver.budget > 0) // It looked everywhere, rather than giving up.
    let hookAlone = solver.canPlaceAll([hook, single], on: grid)
    #expect(hookAlone)
}

@Test func solverAgreesWithTheGame() {
    let shapes = ShapeFamily.all.flatMap(\.orientations)
    var solved = 0
    for _ in 0..<150 {
        var game = GameState(size: 7)
        game.board.fill((0..<49).filter { _ in Int.random(in: 0..<100) < 60 }.map { Cell(row: $0 / 7, col: $0 % 7) }, color: 0)
        game.board.clear(Set(game.board.fullLines.joined()))
        game.tray = [shapes.randomElement(), shapes.randomElement()]
        var solver = Solver(budget: 1_000_000)
        let answer = solver.canPlaceAll(game.tray.compactMap { $0 }, on: game.board)
        #expect(answer == canSolve(game))
        if answer { solved += 1 }
    }
    #expect((10...140).contains(solved)) // Both answers came up.
}

/// Every set dealt during messy games can be solved, even with awkward custom pieces.
@Test(arguments: Board.sizes, 2...5)
func everySetCanBeSolved(size: Int, count: Int) throws {
    for style in DealStyle.allCases { try checkSets(size: size, count: count, style: style) }
}

private func checkSets(size: Int, count: Int, style: DealStyle) throws {
    let square = try #require(CustomPiece(cells: Set((0..<9).map { Cell(row: $0 / 3, col: $0 % 3) }), color: 0, anyDirection: true))
    let ends = try #require(CustomPiece(cells: [Cell(row: 0, col: 0), Cell(row: 0, col: 4)], color: 0, anyDirection: true))
    let options = DealOptions(pieceCount: count, custom: [square, ends], style: style)
    var sets = 0
    while sets < 25 {
        var game = GameState(size: size, options: options)
        while !game.isOver, sets < 25 {
            let slot = game.tray.indices.filter { game.tray[$0].map(game.board.hasRoom) ?? false }.randomElement()!
            let shape = game.tray[slot]!
            let cell = (0..<size * size).map { Cell(row: $0 / size, col: $0 % size) }
                .filter { game.board.cells(for: shape, at: $0) != nil }.randomElement()!
            let isLast = game.tray.compactMap { $0 }.count == 1
            _ = game.place(slot: slot, at: cell, options: options)
            guard isLast else { continue }
            sets += 1
            #expect(game.tray.compactMap { $0 }.count == count)
            var solver = Solver(budget: 200_000)
            let solvable = solver.canPlaceAll(game.tray.compactMap { $0 }, on: game.board)
            #expect(solvable)
        }
    }
}

@Test func helpFadesOnTheWayToTheBestScore() {
    let easy = DealOptions(style: .startsEasy, best: 1000)
    #expect(easy.help(atScore: 0) == DealStyle.mostHelp)
    #expect(abs(easy.help(atScore: 500) - DealStyle.mostHelp / 2) < 0.001)
    #expect(easy.help(atScore: 1000) == 0)
    #expect(easy.help(atScore: 1500) == 0)
    // A first game has no best score to beat, and still starts easy.
    #expect(DealOptions(style: .startsEasy, best: 10).help(atScore: 10) > 0.75)
    #expect(DealOptions(style: .helpful, best: 1000).help(atScore: 5000) == DealStyle.mostHelp)
    #expect(DealOptions(best: 1000).help(atScore: 0) == 0)
}

/// With two rows each missing three blocks, helpful deals should often finish both.
@Test func helpfulDealsClearMoreLines() {
    func share(_ options: DealOptions, score: Int = 0) -> Double {
        let deals = (0..<150).map { _ in
            var game = state(tray: [single], filled: row(3, cols: 0..<6) + row(4, cols: 0..<6))
            game.score = score
            _ = game.place(slot: 0, at: Cell(row: 8, col: 0), options: options)
            return game.tray.contains { $0?.cells.count == 6 && $0?.width == 3 || $0?.cells.count == 9 }
        }
        return Double(deals.filter { $0 }.count) / 150
    }
    let random = share(DealOptions())
    #expect(share(DealOptions(style: .helpful)) > random + 0.3)
    #expect(share(DealOptions(style: .startsEasy, best: 1000)) > random + 0.3)
    #expect(abs(share(DealOptions(style: .startsEasy, best: 1000), score: 1000) - random) < 0.2)
}

/// The quick count of cleared lines must match really placing the shape.
@Test func bestPlaceCountsLinesCorrectly() throws {
    let shapes = ShapeFamily.all.flatMap(\.orientations)
    for _ in 0..<200 {
        var board = Board(size: 8)
        board.fill((0..<64).filter { _ in Int.random(in: 0..<100) < 65 }.map { Cell(row: $0 / 8, col: $0 % 8) }, color: 0)
        board.clear(Set(board.fullLines.joined()))
        let grid = BitGrid(board)
        let shape = try #require(shapes.randomElement())
        let piece = BitPiece(shape)
        let mostLines = grid.places(for: piece).map { grid.placing(piece, row: $0.row, col: $0.col).linesCleared }.max()
        let best = grid.bestPlace(for: piece)
        #expect(best?.lines == mostLines)
        if let best {
            let cells = try #require(board.cells(for: shape, at: best.cell))
            var next = board
            next.fill(cells, color: 0)
            #expect(next.fullLines.count == best.lines)
        }
    }
}

@Test(arguments: DealStyle.allCases)
func setsDontRepeatPieces(style: DealStyle) throws {
    let square = try #require(CustomPiece(cells: Set((0..<9).map { Cell(row: $0 / 3, col: $0 % 3) }), color: 0, anyDirection: true))
    for size in [7, 9] {
        let options = DealOptions(pieceCount: 5, custom: [square], style: style)
        for _ in 0..<60 {
            var game = GameState(size: size, options: options)
            game.board.fill((0..<size * size).filter { _ in Int.random(in: 0..<100) < 25 }.map { Cell(row: $0 / size, col: $0 % size) }, color: 0)
            game.board.clear(Set(game.board.fullLines.joined()))
            game.tray = [Shape(["#"], color: 0)]
            let gap = try #require((0..<size * size).map { Cell(row: $0 / size, col: $0 % size) }.first { game.board[$0.row, $0.col] == nil })
            _ = game.place(slot: 0, at: gap, options: options)
            let names = game.tray.compactMap { $0.map { Set($0.orientations.map(\.cells)) } }
            #expect(names.count == 5)
            #expect(Set(names).count == 5)
        }
    }
}

private func plan(_ count: Int, on board: Board) -> DealPlanner.Plan {
    var generator = SystemRandomNumberGenerator()
    let pieces = ShapeFamily.recommended(forGridSize: board.size).map {
        DealPlanner.Piece(name: Set($0.orientations.map(\.cells)), shapes: $0.orientations)
    }
    return DealPlanner.plan(count, from: pieces, on: BitGrid(board), using: &generator)
}

@Test func plansClearTheBoardWhenTheyCan() {
    // Two rows that are each missing three blocks, and one more block in the way.
    let grid = board([
        "........", "........", "#####...", "#####...", "........", "........", "........", "#.......",
    ])
    for _ in 0..<10 { #expect(plan(3, on: grid).grid.isEmpty) }
}

@Test func plansFillGaps() {
    let gap = board([
        "####.......", "#..#.......", "#..#.......", "####.......",
    ] + Array(repeating: "...........", count: 7))
    // Any other piece would leave part of the gap.
    for _ in 0..<20 {
        let grid = plan(1, on: gap).grid
        #expect(grid.rows[1] & 0b110 == 0b110 && grid.rows[2] & 0b110 == 0b110)
    }
}

@Test func edgesAreCountedAroundGaps() {
    #expect(BitGrid(Board(size: 8)).edges == 32)
    var grid = Board(size: 8)
    grid.fill([Cell(row: 0, col: 0)], color: 0)
    #expect(BitGrid(grid).edges == 32)
    grid.fill([Cell(row: 4, col: 4)], color: 0)
    #expect(BitGrid(grid).edges == 36)
    var full = Board(size: 8)
    full.fill((0..<64).filter { $0 != 27 }.map { Cell(row: $0 / 8, col: $0 % 8) }, color: 0)
    #expect(BitGrid(full).edges == 4)
}
