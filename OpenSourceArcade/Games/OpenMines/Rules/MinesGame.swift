/// How many of a grid's tiles have mines.
enum MineAmount: String, Codable, CaseIterable {
    case few, normal, many, extreme

    var share: Double {
        switch self {
        case .few: 0.12
        case .normal: 0.15
        case .many: 0.18
        case .extreme: 0.21
        }
    }

    func count(size: Int) -> Int { Int((Double(size * size) * share).rounded()) }
}

/// The rules of Mines: open every tile that doesn't have a mine.
struct MinesGame: Codable, Equatable {
    static let sizes = 8...14
    static let defaultSize = 10

    let size: Int
    let amount: MineAmount
    /// Whether the board can always be finished by logic.
    let noGuessing: Bool
    let mineCount: Int
    /// Empty until the first tile is opened, so that one is never a mine. Tiles count along each
    /// row from the top left.
    private(set) var mines: Set<Int> = []
    private(set) var opened: Set<Int> = []
    private(set) var flags: Set<Int> = []
    /// The mines that ended the game.
    private(set) var hit: Set<Int> = []
    /// How long the player has taken.
    private(set) var seconds = 0

    init(size: Int = defaultSize, amount: MineAmount = .normal, noGuessing: Bool = true) {
        self.size = size
        self.amount = amount
        self.noGuessing = noGuessing
        mineCount = amount.count(size: size)
    }

    /// A board with its mines already placed.
    init(size: Int, mines: Set<Int>) {
        self.size = size
        amount = .normal
        noGuessing = false
        mineCount = mines.count
        self.mines = mines
    }

    var hasStarted: Bool { !opened.isEmpty || isLost }
    var isLost: Bool { !hit.isEmpty }
    var isWon: Bool { !isLost && opened.count == size * size - mineCount }
    var isOver: Bool { isLost || isWon }
    /// Goes below zero if there are too many flags.
    var minesLeft: Int { mineCount - flags.count }

    func neighbors(of tile: Int) -> [Int] { Self.neighbors(of: tile, size: size) }

    /// How many mines touch a tile.
    func number(at tile: Int) -> Int { neighbors(of: tile).filter(mines.contains).count }

    // MARK: Playing

    /// Opens a tile, and everything around it if no mines touch it. Opening a number again opens
    /// the rest of its neighbors, once it has all of its flags.
    /// - Returns: whether anything changed.
    @discardableResult
    mutating func open(_ tile: Int) -> Bool {
        guard !isOver, !flags.contains(tile) else { return false }
        if mines.isEmpty { mines = MinesMaker.mines(count: mineCount, size: size, start: tile, noGuessing: noGuessing) }

        var next = [tile]
        if opened.contains(tile) {
            let around = neighbors(of: tile)
            guard around.filter(flags.contains).count == number(at: tile) else { return false }
            next = around.filter { !flags.contains($0) && !opened.contains($0) }
            guard !next.isEmpty else { return false }
        }
        hit = Set(next.filter(mines.contains))
        guard hit.isEmpty else { return true }
        while let tile = next.popLast() {
            guard !flags.contains(tile), opened.insert(tile).inserted, number(at: tile) == 0 else { continue }
            next += neighbors(of: tile)
        }
        if isWon { flags = mines }
        return true
    }

    @discardableResult
    mutating func toggleFlag(_ tile: Int) -> Bool {
        guard !isOver, !opened.contains(tile) else { return false }
        if flags.remove(tile) == nil { flags.insert(tile) }
        return true
    }

    /// A second has passed. The clock runs from the first tile to the end of the game.
    mutating func tick() {
        if hasStarted, !isOver { seconds += 1 }
    }

    static func neighbors(of tile: Int, size: Int) -> [Int] {
        let (row, col) = (tile / size, tile % size)
        var found: [Int] = []
        for r in max(0, row - 1)...min(size - 1, row + 1) {
            for c in max(0, col - 1)...min(size - 1, col + 1) where r != row || c != col {
                found.append(r * size + c)
            }
        }
        return found
    }
}
