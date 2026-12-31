/// Makes puzzles with exactly one answer.
///
/// It lays down one piece at a time against the ones before, and only keeps a piece if there's
/// still just one way to fill all of their cells. What's left at the end is walls.
struct FitMaker {
    /// The share of the grid to fill, and the least that will do if that takes too long.
    static func goal(_ pieces: FitPieces) -> Double { pieces == .lines ? 0.8 : 0.72 }
    static let least = 0.6
    /// How many steps to take in all before settling for the least.
    private static let effort = 12_000
    /// How many steps to check a piece for. Ones that take longer would make the puzzle a slog anyway.
    private static let patience = 250

    struct Puzzle: Equatable {
        let kinds: [Shape]
        /// The cells of each piece.
        let answer: [[Int]]
    }

    static func make(size: Int, pieces: FitPieces) -> Puzzle {
        while true {
            let kinds = Array(pieces.kinds.shuffled().prefix(FitPieces.mostKinds))
            if let puzzle = attempt(size: size, kinds: kinds, goal: goal(pieces)) { return puzzle }
        }
    }

    private static func attempt(size: Int, kinds: [Shape], goal: Double) -> Puzzle? {
        let solver = FitSolver(size: size, kinds: kinds)
        let neighbors = (0..<size * size).map { ConnectMaker.neighbors(of: $0, size: size) }
        var filled = FitSolver.Cells(), isFilled = Array(repeating: false, count: size * size)
        var counts = Array(repeating: 0, count: kinds.count)
        var used: [FitSolver.Spot] = []
        var area = 0, retries = 20, effort = effort

        /// How much of a piece's edge would touch the others. Close-set pieces make better puzzles.
        func contact(_ spot: FitSolver.Spot) -> Int {
            spot.list.reduce(0) { sum, cell in sum + neighbors[cell].filter { isFilled[$0] }.count }
        }

        grow: while Double(area) < (effort > 0 ? goal : least) * Double(size * size) {
            for kind in kinds.indices.shuffled() {
                var spots = solver.spots.filter { $0.kind == kind && !$0.cells.overlaps(filled) }.shuffled()
                if !used.isEmpty {
                    spots = spots.map { ($0, contact($0)) }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }.prefix(6).map(\.0)
                }
                counts[kind] += 1
                for spot in spots {
                    let next = filled.union(spot.cells)
                    var patience = patience
                    let hasOther = solver.canFill(next, with: counts, without: spot, patience: &patience)
                    effort -= Self.patience - patience
                    guard hasOther == false else { continue }
                    filled = next
                    for cell in spot.list { isFilled[cell] = true }
                    used.append(spot)
                    area += spot.list.count
                    continue grow
                }
                counts[kind] -= 1
            }
            // Nothing fits, so it takes back a few pieces and goes another way. The rest still have
            // just one answer, because a second one would have worked with these pieces too.
            guard used.count > 5, retries > 0 else { return nil }
            retries -= 1
            for spot in used.suffix(Int.random(in: 2...5)) {
                filled = filled.subtracting(spot.cells)
                for cell in spot.list { isFilled[cell] = false }
                counts[spot.kind] -= 1
                area -= spot.list.count
                used.removeLast()
            }
        }
        // Leaves out kinds that didn't get used.
        let kept = kinds.indices.filter { counts[$0] > 0 }
        return Puzzle(kinds: kept.map { kinds[$0] }, answer: used.map { $0.list.sorted() }.shuffled())
    }
}
