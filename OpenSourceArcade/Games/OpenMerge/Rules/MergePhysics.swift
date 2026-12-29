import Foundation

/// Makes round pieces fall, squash, bounce and roll.
///
/// Everything that touches pushes apart like a spring: the more two pieces overlap, the
/// harder the push. Soft springs let pieces squash, and springs that lose less energy
/// make them bounce.
enum MergePhysics {
    /// Seconds per step.
    static let step = 1.0 / 240
    /// Springs need shorter steps than everything else to stay steady.
    private static let rounds = 4
    private static let friction = 0.35
    /// How far apart pieces can be and still count as touching.
    private static let touch = 0.05
    /// How deep a squash can get, as a share of the smaller piece, before it's much
    /// harder to go further.
    private static let easySquash = 0.25
    /// How fast a growing piece pushes others away: at least this, and this much more
    /// when they're all the way inside it.
    private static let gentlePush = (least: 10.0, more: 200.0)

    /// Moves the pieces one step, and returns the pairs that are touching.
    static func move(_ pieces: inout [MergePiece], in world: MergeWorld, calm: Double = 0) -> [(Int, Int)] {
        if world.isSoft { return MergeLiquid.move(&pieces, in: world, calm: calm) }
        let topSpeed = world.topSpeed
        for index in pieces.indices { pieces[index].skin = nil }
        let radii = pieces.map(\.radius)
        // Only pieces this close could touch during the step.
        let margin = 2 * topSpeed * step
        var near: [(Int, Int)] = []
        for a in pieces.indices {
            for b in pieces.indices.dropFirst(a + 1) {
                let (x, y) = (pieces[b].x - pieces[a].x, pieces[b].y - pieces[a].y)
                let reach = radii[a] + radii[b] + margin
                if x * x + y * y < reach * reach { near.append((a, b)) }
            }
        }

        // How fast the springs would swing. Keeping up with gravity means that pieces squash
        // as much however strong it is.
        let speed = 2 * Double.pi * 5 * pow(8, world.rigidity) * world.pace
        // The share of its speed a piece keeps after a bounce, and what that takes.
        let kept = log(max(0.01, world.bounce * 0.88))
        let damping = -kept / (Double.pi * Double.pi + kept * kept).squareRoot()
        let time = step / Double(rounds)

        for _ in 0..<rounds {
            var springs = Springs(
                pieces: pieces, radii: radii, speed: speed, damping: damping, time: time
            )
            for i in pieces.indices {
                springs.pieces[i].dy += world.pull * time
                springs.touchWall(i, nx: -1, ny: 0, overlap: radii[i] - pieces[i].x)
                springs.touchWall(i, nx: 1, ny: 0, overlap: pieces[i].x + radii[i] - world.width)
                if springs.touchWall(i, nx: 0, ny: 1, overlap: pieces[i].y + radii[i] - world.height) {
                    springs.pieces[i].hasLanded = true
                }
            }
            for (a, b) in near { springs.touch(a, b) }
            pieces = springs.pieces

            for i in pieces.indices {
                let fast = (pieces[i].dx * pieces[i].dx + pieces[i].dy * pieces[i].dy).squareRoot() / topSpeed
                if fast > 1 {
                    pieces[i].dx /= fast
                    pieces[i].dy /= fast
                }
                pieces[i].dy = max(pieces[i].dy, -world.topRise)
                pieces[i].x += pieces[i].dx * time
                pieces[i].y += pieces[i].dy * time
                pieces[i].spin *= 1 - 1.5 * time // Rolling slows down.
                pieces[i].angle += pieces[i].spin * time
                // However soft it is, a piece's middle never leaves the container.
                let middle = radii[i] * 0.4
                pieces[i].x = min(max(pieces[i].x, middle), world.width - middle)
                pieces[i].y = min(pieces[i].y, world.height - middle)
            }
        }

        let touching = near.filter { a, b in
            let (x, y) = (pieces[b].x - pieces[a].x, pieces[b].y - pieces[a].y)
            let reach = radii[a] + radii[b] + touch
            return x * x + y * y < reach * reach
        }
        for (a, b) in touching {
            pieces[a].hasLanded = true
            pieces[b].hasLanded = true
        }
        return touching
    }

    /// The pushes between everything that touches, over one short time.
    private struct Springs {
        /// Where the pieces were at the start, with their speeds changing.
        var pieces: [MergePiece]
        let radii: [Double]
        let speed: Double
        let damping: Double
        let time: Double

        mutating func touch(_ a: Int, _ b: Int) {
            let (x, y) = (pieces[b].x - pieces[a].x, pieces[b].y - pieces[a].y)
            let distance = (x * x + y * y).squareRoot()
            let overlap = radii[a] + radii[b] - distance
            guard overlap > 0 else { return }
            let (nx, ny) = distance > 0.001 ? (x / distance, y / distance) : (0, 1)

            let (lightA, lightB) = (1 / radii[a], 1 / radii[b])
            let (dx, dy) = (pieces[b].dx - pieces[a].dx, pieces[b].dy - pieces[a].dy)
            let rolling = pieces[a].spin * radii[a] + pieces[b].spin * radii[b]
            let (push, rub) = forces(
                overlap: overlap, size: min(radii[a], radii[b]), lightness: lightA + lightB,
                closing: -(dx * nx + dy * ny), sliding: -dx * ny + dy * nx - rolling,
                isGentle: isSettling(a) || isSettling(b)
            )
            apply(a, push: -push, rub: -rub, nx: nx, ny: ny, lightness: lightA)
            apply(b, push: push, rub: rub, nx: nx, ny: ny, lightness: lightB)
        }

        /// `nx` and `ny` point into the wall.
        @discardableResult
        mutating func touchWall(_ a: Int, nx: Double, ny: Double, overlap: Double) -> Bool {
            guard overlap > 0 else { return false }
            let piece = pieces[a]
            let (push, rub) = forces(
                overlap: overlap, size: radii[a], lightness: 1 / radii[a],
                closing: piece.dx * nx + piece.dy * ny,
                sliding: piece.dx * ny - piece.dy * nx - piece.spin * radii[a],
                isGentle: isSettling(a)
            )
            apply(a, push: -push, rub: -rub, nx: nx, ny: ny, lightness: 1 / radii[a])
            return true
        }

        private func isSettling(_ i: Int) -> Bool { pieces[i].growth < MergePiece.settledGrowth }

        /// How hard two sides push apart, and rub against each other.
        ///
        /// Mass grows with the radius, not the area. Big pieces then don't crush small
        /// ones so hard, which keeps piles steady.
        private func forces(
            overlap: Double, size: Double, lightness: Double, closing: Double, sliding: Double,
            isGentle: Bool
        ) -> (push: Double, rub: Double) {
            let deep = overlap / (size * easySquash)
            let stiffness = 1 + deep * deep * 2
            let spring = speed * speed * stiffness * overlap
            let loss = 2 * damping * speed * stiffness.squareRoot() * closing
            var push = max(0, spring + loss) * time / lightness
            // Growing squeezes the springs, which would fire the neighbors into the air.
            if isGentle {
                let gentle = gentlePush.least + gentlePush.more * overlap / size
                push = min(push, max(0, closing + gentle) / lightness)
            }
            // A disc is three times as easy to turn at its edge as to move.
            let limit = friction * push
            let rub = min(max(-sliding / (6 * lightness), -limit), limit)
            return (push, rub)
        }

        private mutating func apply(
            _ i: Int, push: Double, rub: Double, nx: Double, ny: Double, lightness: Double
        ) {
            pieces[i].dx += (push * nx - rub * ny) * lightness
            pieces[i].dy += (push * ny + rub * nx) * lightness
            // The rub on either side turns both the same way.
            let turn = push < 0 ? -rub : rub
            pieces[i].spin -= 2 * turn * lightness / radii[i]
        }
    }
}
