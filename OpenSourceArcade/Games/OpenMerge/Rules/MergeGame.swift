/// The rules of Open Merge: pieces drop into a container, and two of the same size
/// that touch become one of the next size up.
struct MergeGame: Codable, Equatable {
    static let width = 100.0
    static let height = 130.0
    /// The game ends when a piece stays above this line. Pieces are dropped from there.
    static let line = 20.0
    /// How long a piece can stay above the line, in seconds.
    static let timeAllowedOver = 1.5
    static let timeBetweenDrops = 0.45
    /// The levels a new piece can be.
    static let newLevels = 1...4

    var pieces: [MergePiece] = []
    private(set) var score = 0
    /// The piece about to be dropped, and the one after it.
    private(set) var current: Int
    private(set) var next: Int
    private(set) var isOver = false
    /// Counts of drops and merges so far.
    private(set) var drops = 0
    private(set) var merges = 0
    /// Seconds until another piece can be dropped.
    private(set) var wait = 0.0

    init() {
        var random = SystemRandomNumberGenerator()
        self.init(using: &random)
    }

    init(using random: inout some RandomNumberGenerator) {
        current = Int.random(in: Self.newLevels, using: &random)
        next = Int.random(in: Self.newLevels, using: &random)
    }

    var canDrop: Bool { !isOver && wait <= 0 }

    /// Whether everything has stopped, so there's nothing to animate.
    var isStill: Bool {
        isOver || wait <= 0 && pieces.allSatisfy {
            $0.hasLanded && $0.timeOver == 0 && $0.timeResting > 0.5
        }
    }

    /// The closest place to `x` where the current piece fits between the walls.
    func dropPosition(near x: Double) -> Double {
        let radius = MergePiece.radius(ofLevel: current)
        return min(max(x, radius), Self.width - radius)
    }

    /// Points for making a piece of this level. Each is worth twice the one before.
    /// Merging two of the biggest clears them both, and counts as one level more.
    static func points(forLevel level: Int) -> Int { 1 << (level - 1) }

    @discardableResult
    mutating func drop(at x: Double) -> Bool {
        var random = SystemRandomNumberGenerator()
        return drop(at: x, using: &random)
    }

    @discardableResult
    mutating func drop(at x: Double, using random: inout some RandomNumberGenerator) -> Bool {
        guard canDrop else { return false }
        drops += 1
        pieces.append(MergePiece(
            id: (pieces.map(\.id).max() ?? 0) + 1, level: current,
            x: dropPosition(near: x), y: Self.dropHeight(ofLevel: current)
        ))
        current = next
        next = Int.random(in: Self.newLevels, using: &random)
        wait = Self.timeBetweenDrops
        return true
    }

    /// Where a piece waits before it's dropped, just above the line.
    static func dropHeight(ofLevel level: Int) -> Double {
        line - MergePiece.radius(ofLevel: level) - 1
    }

    /// Moves everything forward by a short time, `MergePhysics.step`.
    mutating func step() {
        guard !isOver else { return }
        let time = MergePhysics.step
        wait = max(0, wait - time)
        merge(MergePhysics.move(&pieces))

        for index in pieces.indices {
            pieces[index].growth = min(1, pieces[index].growth + time / MergePiece.growingTime)
            let moved = max(abs(pieces[index].x - pieces[index].restX), abs(pieces[index].y - pieces[index].restY))
            if moved > 0.2 {
                pieces[index].restX = pieces[index].x
                pieces[index].restY = pieces[index].y
                pieces[index].timeResting = 0
            } else {
                pieces[index].timeResting += time
            }
            let isOverLine = pieces[index].hasLanded && pieces[index].y - pieces[index].radius < Self.line
            pieces[index].timeOver = isOverLine ? pieces[index].timeOver + time : 0
            if pieces[index].timeOver > Self.timeAllowedOver { isOver = true }
        }
    }

    /// Merges pieces of the same level that touch. A piece can only merge once per step.
    private mutating func merge(_ touching: [(Int, Int)]) {
        var gone = Set<Int>()
        for (a, b) in touching where pieces[a].level == pieces[b].level {
            guard !gone.contains(a), !gone.contains(b) else { continue }
            let level = pieces[a].level + 1
            gone.insert(b)
            merges += 1
            score += Self.points(forLevel: level)
            guard MergePiece.levels.contains(level) else {
                gone.insert(a)
                continue
            }
            let (one, two) = (pieces[a], pieces[b])
            pieces[a].level = level
            pieces[a].x = (one.x + two.x) / 2
            pieces[a].y = (one.y + two.y) / 2
            pieces[a].dx = (one.dx + two.dx) / 2
            pieces[a].dy = (one.dy + two.dy) / 2
            pieces[a].spin = (one.spin + two.spin) / 2
            pieces[a].growth = 0
            pieces[a].timeOver = 0
        }
        guard !gone.isEmpty else { return }
        pieces = pieces.indices.filter { !gone.contains($0) }.map { pieces[$0] }
    }
}
