import Foundation

/// A puzzle that a player drew, here or on someone else's iPhone.
struct NonogramDrawing: Equatable, Identifiable {
    static let sizes = [5, 8, 10, 12]
    static let longestName = 40
    /// Far more than a real puzzle needs.
    static let biggestFile = 100_000

    let id: UUID
    let name: String
    let size: Int
    /// Whether each square is filled, in row order.
    let cells: [Bool]
    /// Whether it came from someone else, so the picture is a secret until it's solved.
    let isImported: Bool

    init(id: UUID = UUID(), name: String, size: Int, cells: [Bool], isImported: Bool = false) {
        self.id = id
        let name = name.components(separatedBy: .controlCharacters).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        self.name = name.isEmpty ? "My Puzzle" : String(name.prefix(Self.longestName))
        self.size = size
        self.cells = cells
        self.isImported = isImported
    }

    var picture: NonogramPicture { NonogramPicture(id: id.uuidString, name: self.name, size: size, cells: cells) }

    // MARK: Checking

    /// The squares that can't be worked out from the numbers without guessing.
    static func unclear(size: Int, cells: [Bool]) -> Set<Int> {
        let clues = NonogramSolver.lines(size: size).map { line in NonogramSolver.clues(of: line.map { cells[$0] }) }
        let known = NonogramSolver.solve(rows: Array(clues.prefix(size)), cols: Array(clues.suffix(size)))
        return Set(known.indices.filter { known[$0] == nil })
    }

    /// Whether it can be played. If nothing is unclear, there's only one answer.
    var isReady: Bool { cells.contains(true) && Self.unclear(size: size, cells: cells).isEmpty }

    /// The square that helps the most if it's changed, or `nil` if no single one helps.
    static func fix(size: Int, cells: [Bool]) -> Int? {
        let unclear = unclear(size: size, cells: cells)
        func neighbors(_ cell: Int) -> [Int] {
            let row = cell / size, col = cell % size
            return [(row - 1, col), (row + 1, col), (row, col - 1), (row, col + 1)]
                .filter { (0..<size).contains($0) && (0..<size).contains($1) }.map { $0 * size + $1 }
        }
        // Changes elsewhere hardly ever help.
        let near = unclear.union(unclear.flatMap(neighbors))
        var best: (cell: Int, left: Int, alike: Int)?
        for cell in near.sorted() {
            var changed = cells
            changed[cell].toggle()
            guard changed.contains(true) else { continue }
            let left = Self.unclear(size: size, cells: changed).count
            // If several are as good, the one that stands out the least.
            let alike = neighbors(cell).filter { changed[$0] == changed[cell] }.count
            if left < best?.left ?? unclear.count || (left == best?.left && alike > best?.alike ?? 0) {
                best = (cell, left, alike)
            }
        }
        return best?.cell
    }

    // MARK: Sharing

    /// What's in a file that's shared. It doesn't say who it's from.
    private struct File: Codable {
        static let kind = "nonogram-puzzle"
        let kind: String
        let name: String
        let rows: [String]
    }

    fileprivate static func rows(size: Int, cells: [Bool]) -> [String] {
        (0..<size).map { row in String(cells[row * size..<(row + 1) * size].map { $0 ? "#" : "." }) }
    }

    /// Checks everything, because files come from other people.
    fileprivate static func cells(_ rows: [String]) -> [Bool]? {
        guard sizes.contains(rows.count), rows.allSatisfy({ row in
            row.count == rows.count && row.allSatisfy { "#.".contains($0) }
        }) else { return nil }
        return rows.joined().map { $0 == "#" }
    }

    var file: Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(File(kind: File.kind, name: name, rows: Self.rows(size: size, cells: cells)))) ?? Data()
    }

    /// Leaves out the name, as it would give the picture away.
    var title: String { "\(size)×\(size) Nonogram" }
    var fileName: String { title + ".json" }

    /// Reads a puzzle that someone shared.
    init(file: Data) throws {
        guard file.count <= Self.biggestFile, let puzzle = try? JSONDecoder().decode(File.self, from: file),
              puzzle.kind == File.kind, let cells = Self.cells(puzzle.rows) else { throw NonogramFileError.unreadable }
        self.init(name: puzzle.name, size: puzzle.rows.count, cells: cells, isImported: true)
        guard isReady else { throw NonogramFileError.unclear }
    }
}

enum NonogramFileError: Error {
    case unreadable
    /// It can't be solved without guessing.
    case unclear
}

/// How it's saved on this iPhone.
extension NonogramDrawing: Codable {
    private enum CodingKeys: CodingKey { case id, name, rows, isImported }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let rows = try values.decode([String].self, forKey: .rows)
        guard let cells = Self.cells(rows) else {
            throw DecodingError.dataCorruptedError(forKey: .rows, in: values, debugDescription: "Not a picture")
        }
        self.init(
            id: try values.decode(UUID.self, forKey: .id), name: try values.decode(String.self, forKey: .name),
            size: rows.count, cells: cells, isImported: try values.decode(Bool.self, forKey: .isImported)
        )
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(name, forKey: .name)
        try values.encode(Self.rows(size: size, cells: cells), forKey: .rows)
        try values.encode(isImported, forKey: .isImported)
    }
}

/// A picture while it's being drawn.
struct NonogramCanvas: Equatable {
    private struct Step: Equatable {
        let size: Int
        let cells: [Bool]
    }

    private(set) var size: Int
    private(set) var cells: [Bool]
    private var history: [Step] = []
    /// What the finger leaves behind, and the last square it was on.
    private var stroke: (fills: Bool, last: Int)?

    init(size: Int) {
        self.size = size
        cells = Array(repeating: false, count: size * size)
    }

    init(_ drawing: NonogramDrawing) {
        size = drawing.size
        cells = drawing.cells
    }

    static func == (one: Self, other: Self) -> Bool {
        one.size == other.size && one.cells == other.cells && one.history == other.history
    }

    var isBlank: Bool { !cells.contains(true) }
    var canUndo: Bool { !history.isEmpty }

    /// Starting on a filled square clears instead.
    mutating func startStroke(at cell: Int) {
        guard cells.indices.contains(cell) else { return }
        remember()
        stroke = (!cells[cell], cell)
        cells[cell].toggle()
    }

    /// Draws on every square on the way, as a quick finger skips some.
    mutating func moveStroke(to target: Int) {
        guard let stroke, cells.indices.contains(target) else { return }
        let row = stroke.last / size, col = stroke.last % size
        let down = target / size - row, right = target % size - col
        let steps = max(abs(down), abs(right))
        guard steps > 0 else { return }
        for step in 1...steps {
            let share = Double(step) / Double(steps)
            let y = row + Int((Double(down) * share).rounded()), x = col + Int((Double(right) * share).rounded())
            cells[y * size + x] = stroke.fills
        }
        self.stroke?.last = target
    }

    mutating func endStroke() { stroke = nil }

    mutating func toggle(_ cell: Int) {
        startStroke(at: cell)
        endStroke()
    }

    mutating func clear() {
        endStroke()
        guard !isBlank else { return }
        remember()
        cells = Array(repeating: false, count: size * size)
    }

    /// Keeps the picture in the middle. What no longer fits is cut off.
    mutating func resize(to new: Int) {
        endStroke()
        guard new != size else { return }
        remember()
        let shift = (new - size) / 2
        var resized = Array(repeating: false, count: new * new)
        for cell in cells.indices where cells[cell] {
            let row = cell / size + shift, col = cell % size + shift
            if (0..<new).contains(row), (0..<new).contains(col) { resized[row * new + col] = true }
        }
        size = new
        cells = resized
    }

    mutating func undo() {
        endStroke()
        guard let step = history.popLast() else { return }
        size = step.size
        cells = step.cells
    }

    private mutating func remember() { history.append(Step(size: size, cells: cells)) }
}
