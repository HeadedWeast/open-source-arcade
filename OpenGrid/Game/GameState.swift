/// The complete rules of the game, independent of any interface.
struct GameState: Equatable, Codable {
    var board: Board
    /// The shapes on offer. A slot is `nil` once its shape has been placed.
    var tray: [Shape?] = []
    var score = 0

    init(size: Int = Board.defaultSize, options: DealOptions = DealOptions()) {
        var generator = SystemRandomNumberGenerator()
        self.init(size: size, options: options, using: &generator)
    }

    init(
        size: Int, options: DealOptions = DealOptions(),
        using generator: inout some RandomNumberGenerator
    ) {
        board = Board(size: size)
        deal(options, using: &generator)
    }

    /// The game ends when none of the remaining shapes fit.
    var isOver: Bool {
        !tray.contains { shape in shape.map(board.hasRoom) ?? false }
    }

    /// Places a tray shape on the board, clears any full lines and deals
    /// new shapes once the tray is empty.
    /// - Parameter options: used if this move leads to a new deal.
    /// - Returns: the number of lines cleared, or `nil` if the move isn't allowed.
    mutating func place(slot: Int, at origin: Cell, options: DealOptions = DealOptions()) -> Int? {
        var generator = SystemRandomNumberGenerator()
        return place(slot: slot, at: origin, options: options, using: &generator)
    }

    mutating func place(
        slot: Int, at origin: Cell, options: DealOptions = DealOptions(),
        using generator: inout some RandomNumberGenerator
    ) -> Int? {
        guard tray.indices.contains(slot), let shape = tray[slot],
              let cells = board.cells(for: shape, at: origin) else { return nil }

        board.fill(cells, color: shape.color)
        tray[slot] = nil

        // Find every full line before clearing, so a crossing row and column both count.
        let lines = board.fullLines
        board.clear(Set(lines.joined()))
        score += cells.count + Self.bonus(lines: lines.count)

        if tray.allSatisfy({ $0 == nil }) { deal(options, using: &generator) }
        return lines.count
    }

    /// The cells that would be cleared by placing a shape at `origin`.
    func cellsCleared(byPlacing shape: Shape, at origin: Cell) -> Set<Cell> {
        guard let cells = board.cells(for: shape, at: origin) else { return [] }
        var next = board
        next.fill(cells, color: shape.color)
        return Set(next.fullLines.joined())
    }

    /// Clearing several lines at once is worth more than clearing them one by one.
    static func bonus(lines: Int) -> Int { 10 * lines * lines }

    /// Deals shapes that suit the grid size, making sure there's a way to place them all.
    /// The exception is one random shape at a time: if that always fit, the game would never end.
    private mutating func deal(_ options: DealOptions, using generator: inout some RandomNumberGenerator) {
        let pieces = Self.pieces(size: board.size, custom: options.custom)
        let help = options.help(atScore: score)
        let helpful = (0..<options.pieceCount).map { _ in Double.random(in: 0..<1, using: &generator) < help }

        if !helpful.contains(true) {
            // Most random sets can be solved, so a few tries are usually plenty.
            for _ in 0..<8 {
                var left = pieces
                tray = (0..<options.pieceCount).map { _ in
                    // Pick the piece before its direction, so each piece is equally likely.
                    let piece = left.randomElement(using: &generator)
                    left.removeAll { $0.name == piece?.name }
                    return piece?.shapes.randomElement(using: &generator)
                }
                if options.pieceCount == 1 { return }
                var solver = Solver(budget: 300)
                if solver.canPlaceAll(tray.compactMap { $0 }, on: board) { return }
            }
        }

        // Build a set by placing each shape as it's picked, which proves they all fit.
        // There's always one that does, as a single block fits any gap.
        var rest = BitGrid(board)
        var left = pieces
        tray = helpful.map { isHelpful in
            func fitting(_ pieces: [Piece]) -> [Piece] {
                pieces.compactMap { piece in
                    let shapes = piece.shapes.filter { !rest.places(for: BitPiece($0)).isEmpty }
                    return shapes.isEmpty ? nil : Piece(name: piece.name, shapes: shapes)
                }
            }
            // Only repeat a piece if nothing else fits.
            var choices = fitting(left)
            if choices.isEmpty { choices = fitting(pieces) }
            if isHelpful { choices = Self.mostHelpful(of: choices, on: rest) }

            let piece = choices.randomElement(using: &generator)
            left.removeAll { $0.name == piece?.name }
            let shape = piece?.shapes.randomElement(using: &generator)
            if let bits = shape.map(BitPiece.init), let cell = rest.bestPlace(for: bits)?.cell {
                rest = rest.placing(bits, row: cell.row, col: cell.col)
            }
            return shape
        }
        tray.shuffle(using: &generator)
    }

    /// A piece that can be dealt, in the directions it can face.
    private struct Piece {
        /// The same for pieces that only differ in direction or color.
        let name: Set<[Cell]>
        let shapes: [Shape]
    }

    /// The built-in pieces that suit a grid and the player's own, each as likely as any other.
    private static func pieces(size: Int, custom: [CustomPiece]) -> [Piece] {
        var pieces: [Piece] = []
        // The player's come first, to replace built-in pieces they're a copy of.
        for shapes in custom.map(\.orientations) + ShapeFamily.recommended(forGridSize: size).map(\.orientations) {
            let cells = Set(shapes.map(\.cells))
            if pieces.contains(where: { cells.isSubset(of: $0.shapes.map(\.cells)) }) { continue }
            pieces.append(Piece(name: Set(shapes.flatMap(\.orientations).map(\.cells)), shapes: shapes))
        }
        return pieces
    }

    /// The pieces that can clear the most lines right now, facing the ways that do.
    /// If none can clear any, it's a handful of those that fill lines up the most.
    private static func mostHelpful(of pieces: [Piece], on grid: BitGrid) -> [Piece] {
        let results = pieces.compactMap { piece in
            let places = piece.shapes.compactMap { shape in
                grid.bestPlace(for: BitPiece(shape)).map { (shape: shape, lines: $0.lines, progress: $0.progress) }
            }
            return places.max { ($0.lines, $0.progress) < ($1.lines, $1.progress) }.map { best in
                (lines: best.lines, progress: best.progress, piece: Piece(
                    name: piece.name,
                    shapes: places.filter { $0.lines == best.lines && (best.lines > 0 || $0.progress == best.progress) }
                        .map(\.shape)
                ))
            }
        }
        let mostLines = results.map(\.lines).max() ?? 0
        if mostLines > 0 { return results.filter { $0.lines == mostLines }.map(\.piece) }
        return results.sorted { $0.progress > $1.progress }.prefix(6).map(\.piece)
    }
}
