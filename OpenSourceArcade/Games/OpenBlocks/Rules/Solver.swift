/// Finds out whether a set of shapes can all be placed, in some order, counting
/// the lines that clear along the way.
///
/// Each row is kept as the bits of one number, which makes trying thousands of
/// placements quick enough to do between moves.
struct Solver {
    /// How many more positions may be searched before giving up.
    private(set) var budget: Int

    init(budget: Int) {
        self.budget = budget
    }

    /// `false` means there's no way to place them all, or none was found within the budget.
    mutating func canPlaceAll(_ shapes: [Shape], on board: Board) -> Bool {
        // Big shapes are the hardest to fit, so trying them first fails sooner.
        let pieces = shapes.sorted { $0.cells.count > $1.cells.count }.map(BitPiece.init)
        return solve(pieces, on: BitGrid(board))
    }

    private mutating func solve(_ pieces: [BitPiece], on grid: BitGrid) -> Bool {
        guard pieces.count > 1 else { return pieces.allSatisfy { !grid.places(for: $0).isEmpty } }

        for (index, piece) in pieces.enumerated() where !pieces[..<index].contains(piece) {
            var rest = pieces
            rest.remove(at: index)
            let next = grid.places(for: piece).map { grid.placing(piece, row: $0.row, col: $0.col) }
            // Placements that clear lines leave the most room, so look at those first.
            for grid in next.filter({ $0.linesCleared > 0 }) + next.filter({ $0.linesCleared == 0 }) {
                guard budget > 0 else { return false }
                budget -= 1
                if solve(rest, on: grid) { return true }
            }
        }
        return false
    }
}

/// A shape as rows of bits.
struct BitPiece: Equatable {
    let rows: [UInt16]
    let width: Int
    let rowCounts: [Int]
    let colCounts: [Int]

    init(_ shape: Shape) {
        var rows = [UInt16](repeating: 0, count: shape.height)
        for cell in shape.cells { rows[cell.row] |= 1 << cell.col }
        self.rows = rows
        width = shape.width
        rowCounts = rows.map(\.nonzeroBitCount)
        colCounts = (0..<shape.width).map { col in shape.cells.filter { $0.col == col }.count }
    }
}

/// A board as rows of bits.
struct BitGrid {
    let size: Int
    var rows: [UInt16]
    /// How many lines the last placement cleared.
    var linesCleared = 0

    /// How many blocks are in each row and each column.
    private var counts: (rows: [Int], cols: [Int]) {
        (rows.map(\.nonzeroBitCount), (0..<size).map { col in rows.reduce(0) { $0 + Int($1 >> col & 1) } })
    }

    init(_ board: Board) {
        size = board.size
        rows = (0..<board.size).map { row in
            (0..<board.size).reduce(0) { board[row, $1] == nil ? $0 : $0 | 1 << $1 }
        }
    }

    var isEmpty: Bool { rows.allSatisfy { $0 == 0 } }

    var blocks: Int { rows.reduce(0) { $0 + $1.nonzeroBitCount } }

    /// How many sides of empty cells touch a block or the edge of the board. Small gaps have
    /// many for their size, and a tidy board has few.
    var edges: Int {
        let full: UInt16 = 1 << size - 1
        var edges = 0
        var above = full
        for row in rows {
            // A wall on each side of the row.
            let walled = UInt32(row) << 1 | 1 | 1 << (size + 1)
            edges += ((walled ^ walled >> 1) & (1 << (size + 1) - 1)).nonzeroBitCount + (row ^ above).nonzeroBitCount
            above = row
        }
        return edges + (full ^ above).nonzeroBitCount
    }

    /// Higher when blocks are gathered into fewer, fuller lines.
    var fullness: Int {
        let counts = counts
        return counts.rows.reduce(0) { $0 + $1 * $1 } + counts.cols.reduce(0) { $0 + $1 * $1 }
    }

    func places(for piece: BitPiece) -> [Cell] {
        var places: [Cell] = []
        guard piece.rows.count <= size, piece.width <= size else { return places }
        for row in 0...size - piece.rows.count {
            for col in 0...size - piece.width {
                var fits = true
                for index in piece.rows.indices where rows[row + index] & (piece.rows[index] << col) != 0 {
                    fits = false
                    break
                }
                if fits { places.append(Cell(row: row, col: col)) }
            }
        }
        return places
    }

    /// Where a shape clears the most lines, or else does the most to fill them.
    /// Progress is higher when blocks are gathered into fewer, fuller lines.
    func bestPlace(for piece: BitPiece) -> (cell: Cell, lines: Int, progress: Int)? {
        let counts = counts
        var best: (cell: Cell, lines: Int, progress: Int)?
        for cell in places(for: piece) {
            var lines = 0, progress = 0
            func add(_ added: Int, to count: Int) {
                if count + added == size { lines += 1 }
                progress += added * (2 * count + added) // How much the count's square grows.
            }
            for index in piece.rowCounts.indices { add(piece.rowCounts[index], to: counts.rows[cell.row + index]) }
            for index in piece.colCounts.indices { add(piece.colCounts[index], to: counts.cols[cell.col + index]) }
            if best.map({ (lines, progress) > ($0.lines, $0.progress) }) ?? true { best = (cell, lines, progress) }
        }
        return best
    }

    func placing(_ piece: BitPiece, row: Int, col: Int) -> BitGrid {
        var next = self
        for index in piece.rows.indices { next.rows[row + index] |= piece.rows[index] << col }
        let full: UInt16 = 1 << size - 1
        // Full rows and columns are found before either is cleared, as in the game.
        let fullCols = next.rows.reduce(full, &)
        next.linesCleared = fullCols.nonzeroBitCount
        for index in next.rows.indices {
            if next.rows[index] == full {
                next.rows[index] = 0
                next.linesCleared += 1
            } else {
                next.rows[index] &= ~fullCols
            }
        }
        return next
    }
}
