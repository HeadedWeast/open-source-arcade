/// Makes puzzles with exactly one answer.
///
/// It starts from a grid that's already filled with paths, so there's always an answer. Then it
/// moves where paths end, over and over, until they're well mixed. Most of these have no other
/// answer, and it starts again with the ones that do.
struct ConnectMaker {
    /// Shorter paths would give themselves away.
    static let shortestPath = 3

    let size: Int
    private(set) var paths: [[Int]]
    /// Which path each cell is on.
    private var owner: [Int]

    /// - Returns: the paths of the only answer. Their ends are the puzzle.
    static func make(size: Int) -> [[Int]] {
        while true {
            var maker = ConnectMaker(size: size)
            for _ in 0..<size * size * 40 { maker.change() }
            guard ConnectSolver.answers(size: size, ends: maker.paths.map(ends)) == 1 else { continue }
            // The paths start out as rows, so half of the puzzles are turned on their side.
            let isTurned = Bool.random()
            return maker.paths.map { path in
                isTurned ? path.map { $0 % size * size + $0 / size } : path
            }.shuffled()
        }
    }

    /// Every row is a path.
    init(size: Int) {
        self.size = size
        paths = (0..<size).map { row in (0..<size).map { row * size + $0 } }
        owner = (0..<size * size).map { $0 / size }
    }

    static func ends(_ path: [Int]) -> (Int, Int) { (path[0], path[path.count - 1]) }

    /// Gives the end of one path to another that ends beside it, if a random choice of them can.
    private mutating func change() {
        let taker = Int.random(in: paths.indices)
        if Bool.random() { paths[taker].reverse() }
        guard let end = paths[taker].last, let cell = Self.neighbors(of: end, size: size).randomElement() else { return }
        let giver = owner[cell]
        guard giver != taker, paths[giver].count > Self.shortestPath else { return }
        if paths[giver].first == cell { paths[giver].reverse() }
        guard paths[giver].last == cell,
              // A path that runs along itself could take a shortcut.
              !Self.neighbors(of: cell, size: size).contains(where: { $0 != end && owner[$0] == taker }) else { return }
        paths[giver].removeLast()
        paths[taker].append(cell)
        owner[cell] = taker
    }

    static func neighbors(of cell: Int, size: Int) -> [Int] {
        var cells: [Int] = []
        if cell >= size { cells.append(cell - size) }
        if cell < size * (size - 1) { cells.append(cell + size) }
        if cell % size > 0 { cells.append(cell - 1) }
        if cell % size < size - 1 { cells.append(cell + 1) }
        return cells
    }
}
