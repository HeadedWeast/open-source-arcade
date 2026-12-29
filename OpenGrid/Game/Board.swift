struct Board: Equatable, Codable {
    static let sizes = 7...11
    static let defaultSize = 9

    let size: Int
    /// Block colors in row order. `nil` is an empty cell.
    private var blocks: [Int?]

    init(size: Int = defaultSize) {
        self.size = size
        blocks = Array(repeating: nil, count: size * size)
    }

    subscript(row: Int, col: Int) -> Int? {
        get { blocks[row * size + col] }
        set { blocks[row * size + col] = newValue }
    }

    /// The board cells a shape covers with its top-left corner at `origin`,
    /// or `nil` if it would leave the board or overlap a block.
    func cells(for shape: Shape, at origin: Cell) -> [Cell]? {
        var result: [Cell] = []
        for cell in shape.cells {
            let row = origin.row + cell.row
            let col = origin.col + cell.col
            guard (0..<size).contains(row), (0..<size).contains(col),
                  self[row, col] == nil else { return nil }
            result.append(Cell(row: row, col: col))
        }
        return result
    }

    func hasRoom(for shape: Shape) -> Bool {
        (0..<size).contains { row in
            (0..<size).contains { col in
                cells(for: shape, at: Cell(row: row, col: col)) != nil
            }
        }
    }

    /// Every full row and column, as lists of cells.
    var fullLines: [[Cell]] {
        let range = 0..<size
        let rows = range.map { row in range.map { Cell(row: row, col: $0) } }
        let cols = range.map { col in range.map { Cell(row: $0, col: col) } }
        return (rows + cols).filter { line in
            line.allSatisfy { self[$0.row, $0.col] != nil }
        }
    }

    mutating func fill(_ cells: [Cell], color: Int) {
        for cell in cells { self[cell.row, cell.col] = color }
    }

    mutating func clear(_ cells: Set<Cell>) {
        for cell in cells { self[cell.row, cell.col] = nil }
    }
}
