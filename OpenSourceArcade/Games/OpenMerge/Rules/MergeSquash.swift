/// How a piece is drawn when it's pressed against something: flatter that way, and a
/// little wider the other way.
struct MergeSquash: Equatable {
    /// How far its middle moves.
    var x = 0.0, y = 0.0
    /// How it stretches: across, down, and slanted.
    var across = 1.0, down = 1.0, slant = 0.0

    private static let bulge = 0.4
    /// The flattest a piece gets.
    private static let most = 0.45

    static func all(_ pieces: [MergePiece], in world: MergeWorld) -> [MergeSquash] {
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
            var squash = MergeSquash()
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
