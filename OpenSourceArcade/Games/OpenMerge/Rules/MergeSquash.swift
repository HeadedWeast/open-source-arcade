/// How a piece is drawn when it's pressed against something: flatter that way, and a
/// little wider the other way.
struct MergeSquash: Equatable {
    /// How far its middle moves.
    var x = 0.0, y = 0.0
    /// How it stretches: across, down, and slanted.
    var across = 1.0, down = 1.0, slant = 0.0

    static let round = MergeSquash()
    private static let bulge = 0.4
    /// The flattest a piece gets.
    private static let most = 0.45

    /// The oval that's closest to a soft piece's shape.
    private init?(fitting piece: MergePiece) {
        guard let skin = piece.skin else { return nil }
        let points = stride(from: 0, to: skin.count, by: 4).map { (x: skin[$0] - piece.x, y: skin[$0 + 1] - piece.y) }
        // How spread out the points are each way, where a circle is 1.
        let share = 2 / (Double(points.count) * piece.radius * piece.radius)
        let xx = points.reduce(0) { $0 + $1.x * $1.x } * share
        let yy = points.reduce(0) { $0 + $1.y * $1.y } * share
        let xy = points.reduce(0) { $0 + $1.x * $1.y } * share
        // The square root of that spread, as a matrix.
        let root = max(0, xx * yy - xy * xy).squareRoot()
        let size = max(1e-6, xx + yy + 2 * root).squareRoot()
        (across, down, slant) = ((xx + root) / size, (yy + root) / size, xy / size)
    }

    private init() {}

    static func all(_ pieces: [MergePiece], in world: MergeWorld) -> [MergeSquash] {
        if world.isSoft { return pieces.map { MergeSquash(fitting: $0) ?? .round } }
        let radii = pieces.map(\.radius)
        // Each piece's presses: the direction, and how deep.
        var presses = [[(nx: Double, ny: Double, depth: Double)]](repeating: [], count: pieces.count)
        for (a, piece) in pieces.enumerated() {
            presses[a].append((-1, 0, radii[a] - piece.x))
            presses[a].append((1, 0, piece.x + radii[a] - world.width))
            presses[a].append((0, 1, piece.y + radii[a] - world.height))
            for b in pieces.indices.dropFirst(a + 1) {
                let (x, y) = (pieces[b].x - piece.x, pieces[b].y - piece.y)
                let reach = radii[a] + radii[b]
                guard x * x + y * y < reach * reach else { continue }
                let distance = max(0.001, (x * x + y * y).squareRoot())
                // They share it.
                let depth = (reach - distance) / 2
                presses[a].append((x / distance, y / distance, depth))
                presses[b].append((-x / distance, -y / distance, depth))
            }
        }
        return pieces.indices.map { index in
            let deep = presses[index].filter { $0.depth > 0 }
            let total = deep.reduce(0) { $0 + $1.depth } / (2 * radii[index])
            let ease = total > most ? most / total : 1
            var squash = round
            for (nx, ny, depth) in deep {
                let flat = depth * ease / (2 * radii[index])
                squash.x -= nx * depth * ease / 2
                squash.y -= ny * depth * ease / 2
                squash.across += flat * (bulge * ny * ny - nx * nx)
                squash.down += flat * (bulge * nx * nx - ny * ny)
                squash.slant -= flat * (1 + bulge) * nx * ny
            }
            return squash
        }
    }
}
