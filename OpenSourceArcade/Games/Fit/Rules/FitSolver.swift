/// Solves puzzles the way a player does: by looking for a square that can only be filled one way.
struct FitSolver {
    /// The most cells that fit in a `Cells`.
    static let biggestSize = 11

    /// A set of cells, with a bit for each.
    struct Cells: Equatable {
        private var low: UInt64 = 0
        private var high: UInt64 = 0

        init() {}

        init(_ cells: some Sequence<Int>) {
            for cell in cells {
                if cell < 64 { low |= 1 << UInt64(cell) } else { high |= 1 << UInt64(cell - 64) }
            }
        }

        var isEmpty: Bool { low | high == 0 }
        func isPart(of other: Cells) -> Bool { low & ~other.low == 0 && high & ~other.high == 0 }
        func overlaps(_ other: Cells) -> Bool { low & other.low | high & other.high != 0 }

        func union(_ other: Cells) -> Cells {
            var result = self
            result.low |= other.low
            result.high |= other.high
            return result
        }

        func subtracting(_ other: Cells) -> Cells {
            var result = self
            result.low &= ~other.low
            result.high &= ~other.high
            return result
        }
    }

    /// A place on the grid where the piece could go.
    struct Spot {
        /// Sorted.
        let list: [Int]
        let cells: Cells
    }

    let spots: [Spot]
    /// The spots that cover each cell.
    private let covering: [[Int]]

    init(size: Int, piece: Shape) {
        precondition(size <= Self.biggestSize)
        var spots: [Spot] = []
        var covering = Array(repeating: [Int](), count: size * size)
        for turned in piece.orientations where turned.height <= size && turned.width <= size {
            for row in 0...size - turned.height {
                for col in 0...size - turned.width {
                    let list = turned.cells.map { ($0.row + row) * size + $0.col + col }.sorted()
                    for cell in list { covering[cell].append(spots.count) }
                    spots.append(Spot(list: list, cells: Cells(list)))
                }
            }
        }
        self.spots = spots
        self.covering = covering
    }

    /// The only spot that covers some cell, if there's a cell like that.
    func forcedSpot(in open: Cells, _ list: [Int]) -> Spot? {
        for cell in list where open.overlaps(Cells([cell])) {
            var only: Int?, count = 0
            for spot in covering[cell] where spots[spot].cells.isPart(of: open) {
                only = spot
                count += 1
                if count > 1 { break }
            }
            if count == 1, let only { return spots[only] }
        }
        return nil
    }

    /// Whether cells can be filled without ever having to guess. That also means there's only
    /// one way to do it.
    func isSolvable(_ list: [Int]) -> Bool {
        var open = Cells(list)
        while !open.isEmpty {
            guard let spot = forcedSpot(in: open, list) else { return false }
            open = open.subtracting(spot.cells)
        }
        return true
    }
}
