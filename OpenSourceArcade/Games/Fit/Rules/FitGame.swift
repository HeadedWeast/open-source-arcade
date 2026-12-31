/// A grid with walls, and a set of pieces that fills the rest of it in exactly one way.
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
        let kind: Int
        /// Never the same as a piece beside it, if there's a choice.
        let color: Int
    }

    let size: Int
    let pieces: FitPieces
    /// The kinds of pieces in this puzzle.
    let kinds: [Shape]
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

    private enum CodingKeys: CodingKey { case size, pieces, kinds, answer, placed, hints, history }

    init(size: Int, pieces: FitPieces) {
        self.init(size: size, pieces: pieces, puzzle: FitMaker.make(size: size, pieces: pieces))
    }

    init(size: Int, pieces: FitPieces, puzzle: FitMaker.Puzzle) {
        self.size = size
        self.pieces = pieces
        kinds = puzzle.kinds
        answer = puzzle.answer
    }

    /// The same puzzle with nothing placed.
    var restarted: FitGame { FitGame(size: size, pieces: pieces, puzzle: .init(kinds: kinds, answer: answer)) }

    // MARK: Looking

    /// The cells to fill. The rest are walls.
    var open: Set<Int> { Set(answer.joined()) }

    /// Which kind of piece some cells make, however it's turned.
    func kind(of cells: [Int]) -> Int? {
        guard let top = cells.map({ $0 / size }).min(), let left = cells.map({ $0 % size }).min() else { return nil }
        let shape = Shape(cells: cells.map { Cell(row: $0 / size - top, col: $0 % size - left) }, color: 0)
        return kinds.firstIndex { $0.cells.count == cells.count && $0.orientations.contains(shape) }
    }

    /// How many of a kind of piece the puzzle has.
    func total(_ kind: Int) -> Int { answer.filter { self.kind(of: $0) == kind }.count }

    func remaining(_ kind: Int) -> Int { total(kind) - placed.filter { $0.kind == kind }.count }

    var piecesLeft: Int { answer.count - placed.count }

    var isSolved: Bool { placed.count == answer.count }

    /// The kind of piece that's drawn so far, if there's one left.
    var drawnKind: Int? { kind(of: drawing).flatMap { remaining($0) > 0 ? $0 : nil } }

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
        let most = kinds.map(\.cells.count).max() ?? 0
        // Starts from the closest cell, so a piece can branch off from the middle.
        if let closest = drawing.min(by: { distance($0, target) < distance($1, target) }),
           distance(closest, target) < distance(last, target) { last = closest }
        while last != target {
            let next = steps(from: last, toward: target)
            guard let step = next.first(where: drawing.contains) ?? next.first(where: free.contains) else { return }
            if !drawing.contains(step) {
                guard drawing.count < most else { return }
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

    /// Lifting the finger. The piece stays if there's one like it left.
    mutating func stopDrawing() {
        guard let before else { return }
        if let kind = drawnKind { place(drawing, kind: kind) }
        drawing = []
        self.before = nil
        // Picking up a piece and putting it right back isn't a change.
        if Set(placed.map(\.cells)) == Set(before.map(\.cells)) {
            placed = before
        } else {
            history.append(before)
        }
    }

    private mutating func place(_ cells: [Int], kind: Int) {
        let edge = Set(cells.flatMap { ConnectMaker.neighbors(of: $0, size: size) })
        let taken = Set(placed.filter { !edge.isDisjoint(with: $0.cells) }.map(\.color))
        // The one that's used the least, so that pieces look different.
        let choices = (0..<Self.colors).map { color in (color, uses: placed.filter { $0.color == color }.count) }
        let free = choices.filter { !taken.contains($0.0) }
        let color = (free.isEmpty ? choices : free).min { $0.uses < $1.uses }?.0 ?? 0
        placed.append(Placed(cells: cells.sorted(), kind: kind, color: color))
    }

    // MARK: Help

    var canUndo: Bool { !history.isEmpty && !isSolved }

    mutating func undo() {
        stopDrawing()
        guard canUndo, let last = history.popLast() else { return }
        placed = last
    }

    /// Places one of the right pieces, and takes away wrong ones that are in its way.
    mutating func hint() {
        stopDrawing()
        let right = Set(placed.map(\.cells))
        let missing = answer.filter { !right.contains($0) }
        guard !missing.isEmpty else { return }
        // What's walled in on the most sides, as that's where to look first.
        let free = Set(missing.joined())
        func freedom(_ piece: [Int]) -> Int {
            Set(piece.flatMap { ConnectMaker.neighbors(of: $0, size: size) }).intersection(free).subtracting(piece).count
        }
        guard let piece = missing.min(by: { freedom($0) < freedom($1) }), let kind = kind(of: piece) else { return }
        history.append(placed)
        placed.removeAll { !Set($0.cells).isDisjoint(with: piece) }
        // A wrong piece somewhere else may have used up the last one of this kind.
        if remaining(kind) == 0, let wrong = placed.firstIndex(where: { $0.kind == kind && !answer.contains($0.cells) }) {
            placed.remove(at: wrong)
        }
        place(piece, kind: kind)
        hints += 1
    }
}
