/// Makes puzzles from one kind of piece that never need a guess.
///
/// It lays down one piece at a time against the ones before, and only keeps a piece if there's
/// still always a square that can only be filled one way. What's left at the end is walls.
struct FitMaker {
    /// The share of the grid to fill.
    static let goal = 0.8
    /// How many pieces to try. After that, it goes with the most it could fill, because some
    /// pieces don't pack as well as others.
    private static let effort = 2000

    struct Puzzle: Equatable {
        let piece: Shape
        /// The cells of each piece, sorted.
        let answer: [[Int]]
    }

    /// - Parameter last: the piece of the puzzle before, which isn't used again.
    static func make(size: Int, pieces: FitPieces, after last: Shape? = nil) -> Puzzle {
        let piece = pieces.shapes.filter { $0 != last }.randomElement()!
        return make(size: size, piece: piece)
    }

    static func make(size: Int, piece: Shape) -> Puzzle {
        let solver = FitSolver(size: size, piece: piece)
        let neighbors = (0..<size * size).map { ConnectMaker.neighbors(of: $0, size: size) }
        var used: [FitSolver.Spot] = [], best = used
        var effort = effort

        while effort > 0, Double(used.joined.count) < goal * Double(size * size) {
            let list = used.joined, filled = FitSolver.Cells(list), isFilled = Set(list)
            var spots = solver.spots.filter { !$0.cells.overlaps(filled) }.shuffled()
            if !used.isEmpty {
                // Close-set pieces make better puzzles, so it starts with the ones that touch the most.
                spots = spots.map { spot in
                    (spot, spot.list.reduce(0) { sum, cell in sum + neighbors[cell].filter(isFilled.contains).count })
                }
                .filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }.map(\.0)
            }
            let next = spots.first {
                effort -= 1
                return solver.isSolvable(list + $0.list)
            }
            if let next {
                used.append(next)
                if used.count > best.count { best = used }
            } else {
                // Nothing fits, so it takes back a few pieces and goes another way. The rest still
                // don't need a guess, because that only gets easier with fewer pieces.
                used.removeLast(min(used.count, Int.random(in: 2...5)))
            }
        }
        return Puzzle(piece: piece, answer: best.map(\.list).shuffled())
    }
}

private extension [FitSolver.Spot] {
    var joined: [Int] { flatMap(\.list) }
}
