/// The rules of Open Network: turn the tiles until every computer is connected to the server.
///
/// A puzzle starts as a finished network that reaches every tile without any loops, and then
/// its tiles are turned at random.
struct NetworkGame: Codable, Equatable {
    static let sizes = 5...11
    static let defaultSize = 7

    let size: Int
    /// Whether cables that leave one side of the grid come back on the other.
    let wraps: Bool
    /// The tile that the server is on. Tiles count along each row from the top left.
    let server: Int
    /// The finished network. Some puzzles have other answers too, which are just as good.
    let answer: [Wires]
    /// How many quarters each tile has been turned clockwise from the answer.
    private(set) var turns: [Int]
    /// Tiles that the player has locked, so they can't be turned by accident.
    private(set) var locked: Set<Int> = []
    /// Turning the same tile several times in a row is one move.
    private(set) var moves = 0
    /// The fewest moves that reach the answer.
    let fewestMoves: Int
    private var lastTurned: Int?

    init(size: Int = defaultSize, wraps: Bool = false) {
        var random = SystemRandomNumberGenerator()
        self.init(size: size, wraps: wraps, using: &random)
    }

    init(size: Int, wraps: Bool, using random: inout some RandomNumberGenerator) {
        let server = size / 2 * size + size / 2
        let answer = Self.network(size: size, wraps: wraps, server: server, using: &random)
        var turns: [Int]
        // Nearly always right the first time: at least half of the tiles need turning.
        repeat {
            turns = answer.map { _ in Int.random(in: 0..<4, using: &random) }
        } while Self.countWrong(answer, turns) < size * size / 2
        self.init(size: size, wraps: wraps, server: server, answer: answer, turns: turns)
    }

    init(size: Int, wraps: Bool, server: Int, answer: [Wires], turns: [Int]) {
        self.size = size
        self.wraps = wraps
        self.server = server
        self.answer = answer
        self.turns = turns
        fewestMoves = Self.countWrong(answer, turns)
    }

    private static func countWrong(_ answer: [Wires], _ turns: [Int]) -> Int {
        zip(answer, turns).filter { $0.turned($1) != $0 }.count
    }

    // MARK: Playing

    func wires(at tile: Int) -> Wires { answer[tile].turned(turns[tile]) }

    /// Computers are where cables end.
    func isComputer(_ tile: Int) -> Bool { tile != server && answer[tile].count == 1 }

    /// Every tile that's connected to the server.
    var connected: Set<Int> {
        var found: Set<Int> = [server]
        var next = [server]
        while let tile = next.popLast() {
            let wires = wires(at: tile)
            for side in Wires.sides where wires.contains(side) {
                guard let other = Self.neighbor(of: tile, side, size: size, wraps: wraps),
                      self.wires(at: other).contains(side.opposite), found.insert(other).inserted else { continue }
                next.append(other)
            }
        }
        return found
    }

    /// There's just enough cable to reach every tile, so then there are no loose ends either.
    var isSolved: Bool { connected.count == size * size }

    /// Turns a tile a quarter clockwise.
    /// - Returns: whether it could.
    @discardableResult
    mutating func turn(_ tile: Int) -> Bool {
        guard !locked.contains(tile), !isSolved else { return false }
        turns[tile] += 1
        if lastTurned != tile { moves += 1 }
        lastTurned = tile
        return true
    }

    mutating func toggleLock(_ tile: Int) {
        guard !isSolved else { return }
        if locked.remove(tile) == nil { locked.insert(tile) }
    }

    // MARK: Making puzzles

    private static func neighbor(of tile: Int, _ side: Wires, size: Int, wraps: Bool) -> Int? {
        var (row, col) = (tile / size, tile % size)
        switch side {
        case .up: row -= 1
        case .down: row += 1
        case .left: col -= 1
        default: col += 1
        }
        if wraps {
            (row, col) = ((row + size) % size, (col + size) % size)
        } else if !(0..<size).contains(row) || !(0..<size).contains(col) {
            return nil
        }
        return row * size + col
    }

    /// Grows a network from the server, one random cable at a time, until it's everywhere.
    private static func network(
        size: Int, wraps: Bool, server: Int, using random: inout some RandomNumberGenerator
    ) -> [Wires] {
        // Tiles with cables on all four sides look the same however they're turned, so they're
        // only used if a tile can't be reached without one.
        for most in [3, 4] {
            for _ in 0..<50 {
                var wires = [Wires](repeating: [], count: size * size)
                var ends = Wires.sides.map { (tile: server, side: $0) }
                var count = 1
                while !ends.isEmpty {
                    let (tile, side) = ends.takeOut(at: Int.random(in: ends.indices, using: &random))
                    guard wires[tile].count < most,
                          let other = neighbor(of: tile, side, size: size, wraps: wraps),
                          other != server, wires[other].isEmpty else { continue }
                    wires[tile].insert(side)
                    wires[other].insert(side.opposite)
                    count += 1
                    ends += Wires.sides.filter { $0 != side.opposite }.map { (other, $0) }
                }
                if count == size * size { return wires }
            }
        }
        preconditionFailure("With four sides allowed, every tile can be reached.")
    }
}

private extension Array {
    /// Removes an element quickly, without keeping the order.
    mutating func takeOut(at index: Int) -> Element {
        swapAt(index, count - 1)
        return removeLast()
    }
}
