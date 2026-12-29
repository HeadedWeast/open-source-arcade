/// A round piece. Distances are in hundredths of the container's width, and y points down.
struct MergePiece: Codable, Equatable, Identifiable {
    /// From the smallest piece, 1, to the biggest.
    static let levels = 1...10
    /// How long a merged piece takes to grow to its full size, in seconds.
    static let growingTime = 0.12
    /// The growth of a piece that has pushed its neighbors out of the way and settled in.
    static let settledGrowth = 4.0

    var id: Int
    var level: Int
    var x: Double
    var y: Double
    var dx = 0.0
    var dy = 0.0
    /// In radians, and radians per second.
    var angle = 0.0
    var spin = 0.0
    /// From 0, when it's just been merged, to 1 at full size. It carries on to
    /// `settledGrowth`, and pushes gently until then.
    var growth = settledGrowth
    /// Whether it has touched the floor or another piece yet.
    var hasLanded = false
    /// How long it's been sticking out of the container, in seconds.
    var timeOver = 0.0
    /// Where it was when it last moved enough to notice, and how long ago that was.
    var restX = 0.0
    var restY = 0.0
    var timeResting = 0.0

    /// Each level is about a quarter wider than the last.
    static func radius(ofLevel level: Int) -> Double {
        var radius = 4.0
        for _ in 1..<level { radius *= 1.24 }
        return radius
    }

    var radius: Double {
        let full = Self.radius(ofLevel: level)
        guard growth < 1, level > 1 else { return full }
        let start = Self.radius(ofLevel: level - 1)
        return start + (full - start) * growth
    }
}
