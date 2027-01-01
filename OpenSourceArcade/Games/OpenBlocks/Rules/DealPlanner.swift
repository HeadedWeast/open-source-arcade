/// Chooses pieces that work well together on a board: ones that clear it, finish lines or fill
/// the gaps that earlier pieces left.
///
/// It plays ahead. At each step it tries every piece in every place, and goes on from the few
/// best boards.
struct DealPlanner {
    /// A piece that can be dealt, in the directions it can face.
    struct Piece {
        /// The same for pieces that only differ in direction or color.
        let name: Set<[Cell]>
        let shapes: [Shape]
    }

    /// Pieces that fit one after another, and the board that leaves.
    struct Plan {
        fileprivate(set) var shapes: [Shape] = []
        fileprivate(set) var grid: BitGrid
        fileprivate var used: Set<Set<[Cell]>> = []
        /// What was gained on the way, and what the board is worth now.
        fileprivate var gained = 0
        fileprivate(set) var value = 0
    }

    /// How many boards to go on from after each piece.
    private static let width = 10
    /// The most pieces to look at, as players can add many of their own.
    private static let mostPieces = 24
    /// How much worse than the best a plan can be, to keep sets from getting predictable.
    private static let slack = 12

    /// - Returns: a plan that's among the best. It has fewer pieces if no more fit.
    static func plan(
        _ count: Int, from pieces: [Piece], on grid: BitGrid, using generator: inout some RandomNumberGenerator
    ) -> Plan {
        let pieces = pieces.shuffled(using: &generator).prefix(mostPieces)
        let bits = pieces.map { $0.shapes.map(BitPiece.init) }
        // Clearing a board that's nearly empty is nothing special.
        let prize = min(300, 15 * grid.blocks)
        var plans = [Plan(grid: grid)]
        var cleared: [Plan] = []
        for step in 0..<count {
            var next: [Plan] = []
            for plan in plans {
                // Only repeat a piece if nothing else fits.
                var found = options(after: plan, pieces: pieces, bits: bits, prize: prize) { !plan.used.contains(pieces[$0].name) }
                if found.isEmpty { found = options(after: plan, pieces: pieces, bits: bits, prize: prize) { _ in true } }
                next += found
            }
            guard !next.isEmpty else { break }
            plans = best(next)
            // A cleared board is the best there is, even if the next piece dirties it again.
            if prize >= 150, step < count - 1 { cleared += plans.filter(\.grid.isEmpty).prefix(2) }
        }
        if let plan = cleared.randomElement(using: &generator), !plans[0].grid.isEmpty {
            // What's left of the set can be anything, on an empty board.
            return plan
        }
        let goal = plans[0].value - slack
        return plans.filter { $0.value >= goal && $0.grid.isEmpty == plans[0].grid.isEmpty }
            .randomElement(using: &generator)!
    }

    /// Each piece in its best place.
    private static func options(
        after plan: Plan, pieces: ArraySlice<Piece>, bits: [[BitPiece]], prize: Int,
        where isAllowed: (Int) -> Bool
    ) -> [Plan] {
        pieces.indices.filter(isAllowed).compactMap { index in
            var best: (value: Int, fullness: Int, grid: BitGrid, shape: Shape)?
            for (shape, piece) in zip(pieces[index].shapes, bits[index]) {
                for place in plan.grid.places(for: piece) {
                    let grid = plan.grid.placing(piece, row: place.row, col: place.col)
                    let value = worth(lines: grid.linesCleared) + (grid.isEmpty ? prize : worth(grid))
                    guard value >= best?.value ?? .min else { continue }
                    // Many places are equally tidy, so fill up the fullest lines.
                    let fullness = grid.fullness
                    if let best, (value, fullness) <= (best.value, best.fullness) { continue }
                    best = (value, fullness, grid, shape)
                }
            }
            return best.map { best in
                var next = plan
                next.shapes.append(best.shape)
                next.used.insert(pieces[index].name)
                next.grid = best.grid
                next.gained += worth(lines: best.grid.linesCleared)
                next.value = plan.gained + best.value
                return next
            }
        }
    }

    /// The best plans, without ones that have the same pieces in another order.
    private static func best(_ plans: [Plan]) -> [Plan] {
        var seen = Set<Set<Set<[Cell]>>>()
        var best: [Plan] = []
        for plan in plans.sorted(by: { $0.value > $1.value }) where seen.insert(plan.used).inserted {
            best.append(plan)
            if best.count == width { break }
        }
        return best
    }

    /// Clearing lines together is worth more, as it is in the score.
    private static func worth(lines: Int) -> Int { 10 * lines + 10 * lines * lines }

    private static func worth(_ grid: BitGrid) -> Int {
        grid.blocks - 3 * grid.edges
    }
}
