/// The rules of Open 2048: every tile slides as far as it can, and two of the same
/// that meet become one worth twice as much.
struct TilesGame: Codable, Equatable {
    static let sizes = 4...10
    static let defaultSize = 4
    /// How many tiles can be added after each swipe.
    static let newTileCounts = 1...10
    static let defaultNewTiles = 1
    /// How often a new tile is a 4 instead of a 2.
    static let chanceOfFour = 0.1
    /// The level of the tile that the game is named after. The game carries on past it.
    static let goal = 11

    let size: Int
    let newTiles: Int
    private(set) var tiles: [Tile]
    private(set) var score = 0
    private var nextID = 1

    init(size: Int = defaultSize, newTiles: Int = defaultNewTiles) {
        var random = SystemRandomNumberGenerator()
        self.init(size: size, newTiles: newTiles, using: &random)
    }

    init(size: Int, newTiles: Int = defaultNewTiles, using random: inout some RandomNumberGenerator) {
        self.size = size
        self.newTiles = newTiles
        tiles = []
        addTiles(2, using: &random)
    }

    /// Starts from a board of levels, with 0 for empty cells.
    init(levels: [[Int]], newTiles: Int = defaultNewTiles) {
        size = levels.count
        self.newTiles = newTiles
        tiles = []
        for (row, line) in levels.enumerated() {
            for (col, level) in line.enumerated() where level > 0 { add(level: level, row: row, col: col) }
        }
    }

    /// The board as rows of levels, with 0 for empty cells.
    var levels: [[Int]] {
        var levels = Array(repeating: Array(repeating: 0, count: size), count: size)
        for tile in tiles { levels[tile.row][tile.col] = tile.level }
        return levels
    }

    var highestLevel: Int { tiles.map(\.level).max() ?? 0 }

    /// The game ends when the board is full and nothing next to each other matches.
    var isOver: Bool {
        guard tiles.count == size * size else { return false }
        let levels = levels
        for row in 0..<size {
            for col in 0..<size {
                if col + 1 < size, levels[row][col] == levels[row][col + 1] { return false }
                if row + 1 < size, levels[row][col] == levels[row + 1][col] { return false }
            }
        }
        return true
    }

    @discardableResult
    mutating func slide(_ direction: Direction) -> [Tile]? {
        var random = SystemRandomNumberGenerator()
        return slide(direction, using: &random)
    }

    /// Slides everything, then adds new tiles.
    /// - Returns: the tiles from before, where they slid to and not merged yet, so that they
    ///   can be shown moving. `nil` if nothing could move, which doesn't count as a turn.
    @discardableResult
    mutating func slide(_ direction: Direction, using random: inout some RandomNumberGenerator) -> [Tile]? {
        var slid: [Tile] = []
        var after: [Tile] = []
        var points = 0
        var nextID = nextID

        for line in 0..<size {
            // From the edge that they're sliding to.
            let inLine = tiles.filter { place(of: $0, direction).line == line }
                .sorted { place(of: $0, direction).spot < place(of: $1, direction).spot }
            var spot = 0
            // Whether the last tile can still merge. Each tile merges only once per turn.
            var isOpen = false
            for tile in inLine {
                if isOpen, let last = after.last, last.level == tile.level {
                    slid.append(moved(tile, line: line, spot: spot - 1, direction))
                    after[after.count - 1] = Tile(id: nextID, level: tile.level + 1, row: last.row, col: last.col)
                    nextID += 1
                    points += Tile.value(ofLevel: tile.level + 1)
                    isOpen = false
                } else {
                    let tile = moved(tile, line: line, spot: spot, direction)
                    slid.append(tile)
                    after.append(tile)
                    spot += 1
                    isOpen = true
                }
            }
        }

        let before = Dictionary(uniqueKeysWithValues: tiles.map { ($0.id, $0) })
        guard slid.contains(where: { $0 != before[$0.id] }) else { return nil }
        self.nextID = nextID
        tiles = after
        score += points
        addTiles(newTiles, using: &random)
        return slid
    }

    // MARK: Places

    /// Which row or column a tile slides along, and how far it is from the edge ahead.
    private func place(of tile: Tile, _ direction: Direction) -> (line: Int, spot: Int) {
        switch direction {
        case .left: (tile.row, tile.col)
        case .right: (tile.row, size - 1 - tile.col)
        case .up: (tile.col, tile.row)
        case .down: (tile.col, size - 1 - tile.row)
        }
    }

    private func moved(_ tile: Tile, line: Int, spot: Int, _ direction: Direction) -> Tile {
        var tile = tile
        switch direction {
        case .left: (tile.row, tile.col) = (line, spot)
        case .right: (tile.row, tile.col) = (line, size - 1 - spot)
        case .up: (tile.row, tile.col) = (spot, line)
        case .down: (tile.row, tile.col) = (size - 1 - spot, line)
        }
        return tile
    }

    // MARK: New tiles

    /// Adds this many tiles in empty cells, or as many as there's room for.
    private mutating func addTiles(_ count: Int, using random: inout some RandomNumberGenerator) {
        let taken = Set(tiles.map { $0.row * size + $0.col })
        let empty = (0..<size * size).filter { !taken.contains($0) }.shuffled(using: &random)
        for cell in empty.prefix(count) {
            let isFour = Double.random(in: 0..<1, using: &random) < Self.chanceOfFour
            add(level: isFour ? 2 : 1, row: cell / size, col: cell % size)
        }
    }

    private mutating func add(level: Int, row: Int, col: Int) {
        tiles.append(Tile(id: nextID, level: level, row: row, col: col))
        nextID += 1
    }
}
