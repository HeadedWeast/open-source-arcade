/// The rules of Merge: pieces drop into a container, and two of the same size
/// that touch become one of the next size up.
struct MergeGame: Codable, Equatable {
    /// The game ends when a piece stays above this line. Pieces are dropped from there.
    static let line = 20.0
    /// Stands in for the best score until there's a higher one. See `DealStyle.help`.
    static let firstGoal = 1500
    /// How long a piece can stay above the line, in seconds.
    static let timeAllowedOver = 1.5
    static let timeBetweenDrops = 0.45
    /// How long liquid flows freely after a drop or merge, and then takes to come to rest.
    static let flowingTime = 5.0
    static let calmingTime = 12.0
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
    /// Seconds until another piece can be dropped. Below zero, how long nothing has been
    /// dropped or merged.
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

    /// Whether a piece can be dropped here. Quick drops don't wait for the usual time between
    /// drops, only for the last piece to get out of the way.
    func canDrop(near x: Double, in world: MergeWorld, quickly: Bool) -> Bool {
        if canDrop { return true }
        guard quickly, !isOver else { return false }
        let radius = MergePiece.radius(ofLevel: current)
        let (x, y) = (dropPosition(near: x, in: world), Self.dropHeight(ofLevel: current))
        return pieces.allSatisfy { piece in
            let (dx, dy, gap) = (piece.x - x, piece.y - y, piece.radius + radius)
            return dx * dx + dy * dy > gap * gap
        }
    }

    /// Whether everything has stopped, so there's nothing to animate.
    var isStill: Bool {
        isOver || wait <= 0 && pieces.allSatisfy {
            $0.hasLanded && $0.timeOver == 0 && $0.timeResting > ($0.skin == nil ? 0.5 : 1)
        }
    }

    /// Liquid could ripple forever, so once nothing has been dropped or merged for a while,
    /// it slowly comes to rest. From 0 to 1.
    private var calm: Double { min(1, max(0, (-wait - Self.flowingTime) / Self.calmingTime)) }

    /// The closest place to `x` where the current piece fits between the walls.
    func dropPosition(near x: Double, in world: MergeWorld) -> Double {
        let radius = MergePiece.radius(ofLevel: current)
        return min(max(x, radius), world.width - radius)
    }

    /// Points for making a piece of this level. Each is worth twice the one before.
    /// Merging two of the biggest clears them both, and counts as one level more.
    static func points(forLevel level: Int) -> Int { 1 << (level - 1) }

    @discardableResult
    mutating func drop(
        at x: Double, in world: MergeWorld = MergeWorld(), style: DealStyle = .random, best: Int = 0,
        quickly: Bool = false
    ) -> Bool {
        var random = SystemRandomNumberGenerator()
        return drop(at: x, in: world, style: style, best: best, quickly: quickly, using: &random)
    }

    @discardableResult
    mutating func drop(
        at x: Double, in world: MergeWorld = MergeWorld(), style: DealStyle = .random, best: Int = 0,
        quickly: Bool = false, using random: inout some RandomNumberGenerator
    ) -> Bool {
        guard canDrop(near: x, in: world, quickly: quickly) else { return false }
        drops += 1
        pieces.append(MergePiece(
            id: (pieces.map(\.id).max() ?? 0) + 1, level: current,
            x: dropPosition(near: x, in: world), y: Self.dropHeight(ofLevel: current)
        ))
        current = next
        next = Int.random(in: Self.newLevels, using: &random)
        let help = style.help(score: score, best: best, firstGoal: Self.firstGoal)
        if Double.random(in: 0..<1, using: &random) < help,
           let level = helpfulLevels(in: world).randomElement(using: &random) {
            next = level
        }
        wait = Self.timeBetweenDrops
        return true
    }

    /// The levels of new pieces that could land straight on a match, not counting one
    /// that the current piece is about to use.
    func helpfulLevels(in world: MergeWorld) -> [Int] {
        let open = Set(pieces.filter { Self.newLevels.contains($0.level) && isOpen($0, in: world) }.map(\.level))
        let others = open.subtracting([current])
        // Two in a row of the same are a match by themselves.
        return (others.isEmpty ? [current] : others.sorted())
    }

    /// Whether a piece of the same level, dropped from right above, would reach this one.
    private func isOpen(_ piece: MergePiece, in world: MergeWorld) -> Bool {
        !pieces.contains {
            $0.id != piece.id && $0.level != piece.level && $0.y < piece.y
                && abs($0.x - piece.x) < $0.radius + piece.radius
        }
    }

    /// Where a piece waits before it's dropped, just above the line.
    static func dropHeight(ofLevel level: Int) -> Double {
        line - MergePiece.radius(ofLevel: level) - 1
    }

    /// Moves everything forward by a short time, `MergePhysics.step`.
    mutating func step(in world: MergeWorld = MergeWorld()) {
        guard !isOver else { return }
        let time = MergePhysics.step
        // Everything takes longer when gravity is low.
        let slowness = max(1, 1 / world.pace)
        wait -= wait > 0 ? time / slowness : time
        // Pieces that merge don't bounce off each other, so what counts is how fast they were before.
        let speeds = pieces.map { (dx: $0.dx, dy: $0.dy) }
        let touching = MergePhysics.move(&pieces, in: world, calm: calm)
        let supported = Set(touching.flatMap { [pieces[$0.0].id, pieces[$0.1].id] })
        merge(touching, speeds: speeds)

        for index in pieces.indices {
            pieces[index].growth = min(
                MergePiece.settledGrowth, pieces[index].growth + time / MergePiece.growingTime
            )
            let moved = max(abs(pieces[index].x - pieces[index].restX), abs(pieces[index].y - pieces[index].restY))
            // Liquid never stops completely.
            if moved > (pieces[index].skin == nil ? 0.2 : 0.5) {
                pieces[index].restX = pieces[index].x
                pieces[index].restY = pieces[index].y
                pieces[index].timeResting = 0
            } else {
                pieces[index].timeResting += time
            }
            let isOverLine = pieces[index].hasLanded && pieces[index].top < Self.line
            // A piece that was knocked into the air doesn't count until it's settling.
            let isSettling = abs(pieces[index].dy) < 40 * world.pace
            if !isOverLine {
                pieces[index].timeOver = 0
            } else if isSettling, supported.contains(pieces[index].id) {
                pieces[index].timeOver += time
            }
            if pieces[index].timeOver > Self.timeAllowedOver * slowness { isOver = true }
        }
    }

    /// A merged piece carries on like the one that was hit would have: away from the side it was hit
    /// on, and as fast as the hit was hard.
    static func speedAfterMerging(_ one: MergePiece, _ two: MergePiece) -> (dx: Double, dy: Double) {
        let (speedOne, speedTwo) = (one.dx * one.dx + one.dy * one.dy, two.dx * two.dx + two.dy * two.dy)
        let (hitter, other) = speedOne > speedTwo ? (one, two) : (two, one)
        let (x, y) = (other.x - hitter.x, other.y - hitter.y)
        let distance = max(0.001, (x * x + y * y).squareRoot())
        let (nx, ny) = (x / distance, y / distance)
        let closing = max(0, (hitter.dx - other.dx) * nx + (hitter.dy - other.dy) * ny)
        // When both move as fast, neither is the one that's hit, and they meet in the middle.
        let (fast, slow) = (max(speedOne, speedTwo).squareRoot(), min(speedOne, speedTwo).squareRoot())
        let share = (fast - slow) / max(0.001, fast)
        return (
            (one.dx + two.dx) / 2 * (1 - share) + (other.dx + nx * closing) * share,
            (one.dy + two.dy) / 2 * (1 - share) + (other.dy + ny * closing) * share
        )
    }

    /// Merges pieces of the same level that touch. A piece can only merge once per step.
    /// - Parameter speeds: how fast each piece was before they touched.
    private mutating func merge(_ touching: [(Int, Int)], speeds: [(dx: Double, dy: Double)]) {
        var gone = Set<Int>()
        for (a, b) in touching where pieces[a].level == pieces[b].level {
            guard !gone.contains(a), !gone.contains(b) else { continue }
            let level = pieces[a].level + 1
            gone.insert(b)
            merges += 1
            wait = max(0, wait)
            score += Self.points(forLevel: level)
            guard MergePiece.levels.contains(level) else {
                gone.insert(a)
                continue
            }
            var (one, two) = (pieces[a], pieces[b])
            (one.dx, one.dy) = speeds[a]
            (two.dx, two.dy) = speeds[b]
            pieces[a].level = level
            pieces[a].x = (one.x + two.x) / 2
            pieces[a].y = (one.y + two.y) / 2
            (pieces[a].dx, pieces[a].dy) = Self.speedAfterMerging(one, two)
            pieces[a].spin = (one.spin + two.spin) / 2
            pieces[a].growth = 0
            if one.skin != nil {
                let others = pieces.indices.filter { $0 != a && !gone.contains($0) }.map { pieces[$0] }
                pieces[a].skin = MergeLiquid.circle(pieces[a], around: others)
            }
            pieces[a].timeOver = 0
        }
        guard !gone.isEmpty else { return }
        pieces = pieces.indices.filter { !gone.contains($0) }.map { pieces[$0] }
    }
}
