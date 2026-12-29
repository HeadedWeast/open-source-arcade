struct Cell: Hashable, Codable {
    var row: Int
    var col: Int
}

/// A group of blocks, with cells measured from the shape's top-left corner.
struct Shape: Hashable, Codable {
    let cells: [Cell]
    /// Index into the app's block palette.
    let color: Int

    var width: Int { (cells.map(\.col).max() ?? 0) + 1 }
    var height: Int { (cells.map(\.row).max() ?? 0) + 1 }

    /// Cells are sorted so that identical shapes always compare as equal.
    init(cells: [Cell], color: Int) {
        self.cells = cells.sorted { ($0.row, $0.col) < ($1.row, $1.col) }
        self.color = color
    }

    /// Builds a shape from rows of text, where `#` is a block.
    init(_ rows: [String], color: Int) {
        let cells = rows.enumerated().flatMap { row, line in
            line.enumerated().compactMap { col, character in
                character == "#" ? Cell(row: row, col: col) : nil
            }
        }
        self.init(cells: cells, color: color)
    }

    var rotated: Shape {
        Shape(cells: cells.map { Cell(row: $0.col, col: height - 1 - $0.row) }, color: color)
    }

    var mirrored: Shape {
        Shape(cells: cells.map { Cell(row: $0.row, col: width - 1 - $0.col) }, color: color)
    }

    /// Every distinct rotation and mirror image, starting with the shape itself.
    var orientations: [Shape] {
        var found: [Shape] = []
        for start in [self, mirrored] {
            var next = start
            for _ in 0..<4 {
                if !found.contains(next) { found.append(next) }
                next = next.rotated
            }
        }
        return found
    }
}
