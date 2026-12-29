/// A round piece. Distances are in hundredths of the container's width, and y points down.
struct MergePiece: Codable, Equatable, Identifiable {
    /// From the smallest piece, 1, to the biggest.
    static let levels = 1...24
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
    /// The edge of a soft piece, as each point's x, y and speeds. `nil` when it's round.
    var skin: [Double]?

    /// Its highest point.
    var top: Double {
        guard let skin else { return y - radius }
        return stride(from: 1, to: skin.count, by: 4).reduce(.infinity) { min($0, skin[$1]) }
    }

    /// Each level is about a quarter wider than the last, up to 10. After that they grow
    /// less and less, so that even the biggest fits in the smallest container.
    static func radius(ofLevel level: Int) -> Double { radii[level - 1] }

    private static let radii: [Double] = {
        var radii = [4.0]
        var extra = 1.5
        for level in levels.dropFirst() {
            if level <= 10 {
                radii.append(radii[level - 2] * 1.24)
            } else {
                radii.append(radii[level - 2] + extra)
                extra *= 0.85
            }
        }
        return radii
    }()

    var radius: Double {
        let full = Self.radius(ofLevel: level)
        guard growth < 1, level > 1 else { return full }
        let start = Self.radius(ofLevel: level - 1)
        return start + (full - start) * growth
    }
}
