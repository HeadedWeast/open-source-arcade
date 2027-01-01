/// A grid with walls, where the rest is filled with copies of one piece in exactly one way.
///
/// Pieces are drawn on the grid instead of dragged there, so there's nothing to turn or flip.
struct FitGame: Codable, Equatable {
    static let sizes = Array(6...10)
    static let defaultSize = 7
    /// How many colors pieces can have. Every theme has more.
    private static let colors = 6

    struct Placed: Codable, Equatable {
        /// Sorted.
        let cells: [Int]
        /// Never the same as a piece beside it, if there's a choice.
        let color: Int
    }

    let size: Int
    let pieces: FitPieces
    /// The piece that this whole puzzle is made from.
    let piece: Shape
    /// The cells of each piece, sorted. There's no other way to solve the puzzle.
    let answer: [[Int]]
    private(set) var placed: [Placed] = []
    private(set) var hints = 0
    /// What was placed before each change, with the latest last.
    private var history: [[Placed]] = []
    /// The cells of the piece that's being drawn. They aren't saved.
    private(set) var drawing: [Int] = []
    /// What was placed when the finger went down.
    private var before: [Placed]?

    private enum CodingKeys: CodingKey { case size, pieces, piece, answer, placed, hints, history }

    /// - Parameter last: the piece of the puzzle before, which isn't used again.
    init(size: Int, pieces: FitPieces, after last: Shape? = nil) {
        self.init(size: size, pieces: pieces, puzzle: FitMaker.make(size: size, pieces: pieces, after: last))
    }

    init(size: Int, pieces: FitPieces, puzzle: FitMaker.Puzzle) {
        self.size = size
        self.pieces = pieces
        piece = puzzle.piece
        answer = puzzle.answer
    }

    /// The same puzzle with nothing placed.
    var restarted: FitGame { FitGame(size: size, pieces: pieces, puzzle: .init(piece: piece, answer: answer)) }

    // MARK: Looking

    /// The cells to fill. The rest are walls.
    var open: Set<Int> { Set(answer.joined()) }

    /// Whether some cells make the piece, however it's turned.
    func isPiece(_ cells: [Int]) -> Bool {
        guard cells.count == piece.cells.count,
              let top = cells.map({ $0 / size }).min(), let left = cells.map({ $0 % size }).min() else { return false }
        let shape = Shape(cells: cells.map { Cell(row: $0 / size - top, col: $0 % size - left) }, color: 0)
        return piece.orientations.contains(shape)
    }

    var piecesLeft: Int { answer.count - placed.count }

    var isSolved: Bool { placed.count == answer.count }

    /// Whether the piece is drawn, and would be placed.
    var isMatch: Bool { isPiece(drawing) }

    // MARK: Drawing

    /// Starts a piece. A piece that's already there is picked up.
    mutating func startDrawing(at cell: Int) {
        stopDrawing()
        guard !isSolved, open.contains(cell) else { return }
        before = placed
        placed.removeAll { $0.cells.contains(cell) }
        drawing = [cell]
    }

    /// Adds the cells on the way to another one, as far as it can go.
    mutating func draw(to target: Int) {
        guard before != nil, var last = drawing.last else { return }
        let free = open.subtracting(placed.flatMap(\.cells))
        // Starts from the closest cell, so a piece can branch off from the middle.
        if let closest = drawing.min(by: { distance($0, target) < distance($1, target) }),
           distance(closest, target) < distance(last, target) { last = closest }
        while last != target {
            let next = steps(from: last, toward: target)
            guard let step = next.first(where: drawing.contains) ?? next.first(where: free.contains) else { return }
            if !drawing.contains(step) {
                guard drawing.count < piece.cells.count else { return }
                drawing.append(step)
            }
            last = step
        }
    }

    private func distance(_ one: Int, _ two: Int) -> Int {
        abs(one / size - two / size) + abs(one % size - two % size)
    }

    /// The cells next to one that are closer to another, starting with the straightest way.
    private func steps(from cell: Int, toward target: Int) -> [Int] {
        let down = target / size - cell / size, right = target % size - cell % size
        let vertical = down == 0 ? [] : [cell + size * down.signum()]
        let horizontal = right == 0 ? [] : [cell + right.signum()]
        return abs(down) > abs(right) ? vertical + horizontal : horizontal + vertical
    }

    /// Lifting the finger. What's drawn stays if it's the piece.
    mutating func stopDrawing() {
        guard let before else { return }
        if isMatch { place(drawing) }
        drawing = []
        self.before = nil
        // Picking up a piece and putting it right back isn't a change.
        if Set(placed.map(\.cells)) == Set(before.map(\.cells)) {
            placed = before
        } else {
            history.append(before)
        }
    }

    private mutating func place(_ cells: [Int]) {
        let edge = Set(cells.flatMap { ConnectMaker.neighbors(of: $0, size: size) })
        let taken = Set(placed.filter { !edge.isDisjoint(with: $0.cells) }.map(\.color))
        // The one that's used the least, so that pieces look different.
        let choices = (0..<Self.colors).map { color in (color, uses: placed.filter { $0.color == color }.count) }
        let free = choices.filter { !taken.contains($0.0) }
        let color = (free.isEmpty ? choices : free).min { $0.uses < $1.uses }?.0 ?? 0
        placed.append(Placed(cells: cells.sorted(), color: color))
    }

    // MARK: Help

    var canUndo: Bool { !history.isEmpty && !isSolved }

    mutating func undo() {
        stopDrawing()
        guard canUndo, let last = history.popLast() else { return }
        placed = last
    }

    /// Places the right piece at a square that can only be filled one way, and takes away wrong
    /// ones that are in its way.
    mutating func hint() {
        stopDrawing()
        let right = Set(placed.map(\.cells))
        let missing = answer.filter { !right.contains($0) }.flatMap { $0 }
        let solver = FitSolver(size: size, piece: piece)
        guard let next = solver.forcedSpot(in: .init(missing), missing)?.list else { return }
        history.append(placed)
        placed.removeAll { !Set($0.cells).isDisjoint(with: next) }
        place(next)
        hints += 1
    }
}
