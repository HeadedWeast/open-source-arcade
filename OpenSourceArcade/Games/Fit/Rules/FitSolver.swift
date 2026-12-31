/// Counts the ways to fill part of a grid with a set of pieces.
///
/// It always goes on with the cell that has the fewest ways left to fill it, which is also how
/// a player solves one.
struct FitSolver {
    /// The most cells that fit in a `Cells`.
    static let biggestSize = 11

    /// A set of cells, with a bit for each.
    struct Cells: Equatable {
        private var low: UInt64 = 0
        private var high: UInt64 = 0

        init() {}

        init(_ cells: some Sequence<Int>) {
            for cell in cells { insert(cell) }
        }

        mutating func insert(_ cell: Int) {
            if cell < 64 { low |= 1 << UInt64(cell) } else { high |= 1 << UInt64(cell - 64) }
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

        func forEach(_ body: (Int) -> Void) {
            for (part, start) in [(low, 0), (high, 64)] {
                var part = part
                while part != 0 {
                    body(start + part.trailingZeroBitCount)
                    part &= part - 1
                }
            }
        }
    }

    /// A place on the grid where a piece could go.
    struct Spot {
        let kind: Int
        let list: [Int]
        let cells: Cells
    }

    let size: Int
    let spots: [Spot]
    /// The spots that cover each cell.
    private let covering: [[Int]]

    init(size: Int, kinds: [Shape]) {
        precondition(size <= Self.biggestSize)
        var spots: [Spot] = []
        var covering = Array(repeating: [Int](), count: size * size)
        for (kind, shape) in kinds.enumerated() {
            for turned in shape.orientations where turned.height <= size && turned.width <= size {
                for row in 0...size - turned.height {
                    for col in 0...size - turned.width {
                        let list = turned.cells.map { ($0.row + row) * size + $0.col + col }
                        for cell in list { covering[cell].append(spots.count) }
                        spots.append(Spot(kind: kind, list: list, cells: Cells(list)))
                    }
                }
            }
        }
        self.size = size
        self.spots = spots
        self.covering = covering
    }

    /// How many ways there are, up to a limit, or `nil` if it takes too long to tell.
    /// - Parameter counts: how many there are of each kind of piece.
    func answers(filling open: Cells, with counts: [Int], limit: Int = 2, patience: Int = 3000) -> Int? {
        var counts = counts, patience = patience
        return search(open, &counts, limit, &patience)
    }

    /// Whether some cells can be filled without putting a piece at one of the spots, or `nil` if it
    /// takes too long to tell.
    ///
    /// If the rest of the cells have just one answer, this is all it takes to know whether they
    /// still do with the new piece, and it's much faster than counting.
    /// - Parameter patience: how many steps to take at most. It's lowered by the ones it took.
    func canFill(_ open: Cells, with counts: [Int], without spot: Spot, patience: inout Int) -> Bool? {
        var counts = counts
        for other in covering[spot.list[0]] where spots[other].cells != spot.cells {
            let kind = spots[other].kind
            guard counts[kind] > 0, spots[other].cells.isPart(of: open) else { continue }
            counts[kind] -= 1
            let found = search(open.subtracting(spots[other].cells), &counts, 1, &patience)
            counts[kind] += 1
            guard let found else { return nil }
            if found > 0 { return true }
        }
        return false
    }

    private func search(_ open: Cells, _ counts: inout [Int], _ limit: Int, _ patience: inout Int) -> Int? {
        if open.isEmpty { return 1 }
        patience -= 1
        guard patience > 0 else { return nil }
        var best: [Int] = [], fewest = Int.max
        open.forEach { cell in
            guard fewest > 0 else { return }
            var ways: [Int] = []
            for spot in covering[cell] where counts[spots[spot].kind] > 0 && spots[spot].cells.isPart(of: open) {
                ways.append(spot)
                if ways.count >= fewest { return }
            }
            (best, fewest) = (ways, ways.count)
        }
        var total = 0
        for spot in best {
            let kind = spots[spot].kind
            counts[kind] -= 1
            let found = search(open.subtracting(spots[spot].cells), &counts, limit - total, &patience)
            counts[kind] += 1
            guard let found else { return nil }
            total += found
            if total >= limit { return total }
        }
        return total
    }
}
