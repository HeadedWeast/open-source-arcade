import Foundation

/// Moves soft pieces, which are blobs that spread, flow into gaps and keep their volume.
///
/// Each piece is a loop of points around its edge. After every small move, the points are
/// nudged until the blob has its volume back and isn't inside anything else. Below
/// `MergeWorld.softBelow`, this takes the place of `MergePhysics`'s round pieces.
enum MergeLiquid {
    private static let rounds = 2
    /// How far points can be from another blob and still touch it.
    private static let touch = 0.35
    /// The most two blobs are pushed apart at once, so squeezed ones ooze and don't pop.
    private static let mostPush = 0.3

    /// How quickly liquid that's coming to rest loses its speed.
    private static let thickest = 30.0

    /// The points of a round piece, as x, y and their speeds.
    static func circle(_ piece: MergePiece) -> [Double] {
        let radius = piece.radius
        let count = pointCount(radius)
        return (0..<count).flatMap { index -> [Double] in
            let angle = Double(index) / Double(count) * 2 * .pi
            return [piece.x + cos(angle) * radius, piece.y + sin(angle) * radius, piece.dx, piece.dy]
        }
    }

    /// Bigger blobs get more points.
    private static func pointCount(_ radius: Double) -> Int { min(36, max(14, Int(radius * 2.2))) }

    /// Moves the pieces one step, and returns the pairs that are touching.
    /// - Parameter calm: from 0, where liquid flows freely, to 1, where it comes to rest.
    static func move(_ pieces: inout [MergePiece], in world: MergeWorld, calm: Double = 0) -> [(Int, Int)] {
        var blobs = pieces.map { Blob($0, isSettling: $0.growth < MergePiece.settledGrowth) }
        let time = MergePhysics.step / Double(rounds)
        let firmness = world.rigidity / MergeWorld.softBelow
        var touching: [(Int, Int)] = []

        for round in 0..<rounds {
            for index in blobs.indices {
                blobs[index].fall(world.pull, time: time, topSpeed: world.topSpeed)
                blobs[index].hold(firmness: firmness)
            }
            for a in blobs.indices {
                for b in blobs.indices.dropFirst(a + 1) where blobs[a].isNear(blobs[b]) {
                    let one = push(&blobs, a, outOf: b), two = push(&blobs, b, outOf: a)
                    if round == rounds - 1, one || two { touching.append((a, b)) }
                }
            }
            for index in blobs.indices {
                blobs[index].finish(in: world, firmness: firmness, calm: calm, time: time)
            }
        }
        for index in pieces.indices { blobs[index].write(to: &pieces[index]) }
        for (a, b) in touching {
            pieces[a].hasLanded = true
            pieces[b].hasLanded = true
        }
        return touching
    }

    /// Moves points of one blob that are inside another to its edge, and the edge to meet them.
    /// - Returns: whether they touch.
    private static func push(_ blobs: inout [Blob], _ a: Int, outOf b: Int) -> Bool {
        var isTouching = false
        let (heavyA, heavyB) = (blobs[a].pointMass, blobs[b].pointMass)
        let count = blobs[b].x.count
        for i in blobs[a].x.indices {
            let (x, y) = (blobs[a].x[i], blobs[a].y[i])
            guard x > blobs[b].left - touch, x < blobs[b].right + touch,
                  y > blobs[b].top - touch, y < blobs[b].bottom + touch else { continue }
            var isInside = false
            var nearest = Double.infinity
            var edge = 0, along = 0.0, toX = 0.0, toY = 0.0
            var last = count - 1
            for next in 0..<count {
                let (x1, y1) = (blobs[b].x[last], blobs[b].y[last])
                let (x2, y2) = (blobs[b].x[next], blobs[b].y[next])
                if (y1 > y) != (y2 > y), x < (x2 - x1) * (y - y1) / (y2 - y1) + x1 { isInside.toggle() }
                let (ex, ey) = (x2 - x1, y2 - y1)
                let share = min(1, max(0, ((x - x1) * ex + (y - y1) * ey) / max(1e-9, ex * ex + ey * ey)))
                let (dx, dy) = (x1 + ex * share - x, y1 + ey * share - y)
                let distance = dx * dx + dy * dy
                if distance < nearest { (nearest, edge, along, toX, toY) = (distance, last, share, dx, dy) }
                last = next
            }
            if nearest < touch * touch || isInside { isTouching = true }
            guard isInside else { continue }
            let depth = nearest.squareRoot()
            let ease = depth > mostPush ? mostPush / depth : 1
            let moveA = ease * heavyB / (heavyA + heavyB), moveB = ease * heavyA / (heavyA + heavyB)
            blobs[a].x[i] += toX * moveA
            blobs[a].y[i] += toY * moveA
            let other = (edge + 1) % count
            blobs[b].x[edge] -= toX * moveB * (1 - along)
            blobs[b].y[edge] -= toY * moveB * (1 - along)
            blobs[b].x[other] -= toX * moveB * along
            blobs[b].y[other] -= toY * moveB * along
        }
        return isTouching
    }

    private struct Blob {
        var x: [Double], y: [Double]
        private var dx: [Double], dy: [Double]
        private var oldX: [Double], oldY: [Double]
        private(set) var left = 0.0, right = 0.0, top = 0.0, bottom = 0.0
        private let radius: Double
        private let isSettling: Bool
        private var angle: Double
        private var hasLanded: Bool
        let pointMass: Double

        init(_ piece: MergePiece, isSettling: Bool) {
            radius = piece.radius
            self.isSettling = isSettling
            angle = piece.angle
            hasLanded = piece.hasLanded
            let points = piece.skin ?? MergeLiquid.circle(piece)
            let count = points.count / 4
            x = (0..<count).map { points[$0 * 4] }
            y = (0..<count).map { points[$0 * 4 + 1] }
            dx = (0..<count).map { points[$0 * 4 + 2] }
            dy = (0..<count).map { points[$0 * 4 + 3] }
            (oldX, oldY) = (x, y)
            pointMass = radius * radius / Double(count)
        }

        func isNear(_ other: Blob) -> Bool {
            left < other.right + touch && other.left < right + touch
                && top < other.bottom + touch && other.top < bottom + touch
        }

        mutating func fall(_ gravity: Double, time: Double, topSpeed: Double) {
            (oldX, oldY) = (x, y)
            for i in x.indices {
                dy[i] += gravity * time
                let fast = (dx[i] * dx[i] + dy[i] * dy[i]).squareRoot() / topSpeed
                if fast > 1 { (dx[i], dy[i]) = (dx[i] / fast, dy[i] / fast) }
                x[i] += dx[i] * time
                y[i] += dy[i] * time
            }
        }

        /// Keeps the blob together: evenly spaced points, a smooth edge and the same volume.
        mutating func hold(firmness: Double) {
            let count = x.count
            let (middleX, middleY) = (x.reduce(0, +) / Double(count), y.reduce(0, +) / Double(count))

            // The firmer it is, the more it wants to be round. So does one that's been pulled
            // too long or folded over itself, however soft it is.
            let (areaBefore, aroundBefore) = measure()
            let stretch = aroundBefore / (2 * .pi * radius)
            let isFolded = areaBefore < 0.7 * .pi * radius * radius
            let round = 0.03 * pow(firmness, 4) + min(0.1, max(0, stretch - 1.25) * 0.15) + (isFolded ? 0.08 : 0)
            if round > 0 {
                var turnX = 0.0, turnY = 0.0
                for i in 0..<count {
                    let at = Double(i) / Double(count) * 2 * .pi
                    turnX += (x[i] - middleX) * cos(at) + (y[i] - middleY) * sin(at)
                    turnY += (y[i] - middleY) * cos(at) - (x[i] - middleX) * sin(at)
                }
                let turn = atan2(turnY, turnX)
                for i in 0..<count {
                    let at = Double(i) / Double(count) * 2 * .pi + turn
                    x[i] += (middleX + cos(at) * radius - x[i]) * round
                    y[i] += (middleY + sin(at) * radius - y[i]) * round
                }
            }

            // Even spacing along the edge, and surface tension across it.
            let tension = 0.004 + 0.012 * firmness
            let (beforeX, beforeY) = (x, y)
            for i in 0..<count {
                let (a, b) = ((i + count - 1) % count, (i + 1) % count)
                var (tx, ty) = (beforeX[b] - beforeX[a], beforeY[b] - beforeY[a])
                let length = max(1e-6, (tx * tx + ty * ty).squareRoot())
                (tx, ty) = (tx / length, ty / length)
                let (mx, my) = ((beforeX[a] + beforeX[b]) / 2 - beforeX[i], (beforeY[a] + beforeY[b]) / 2 - beforeY[i])
                let slide = mx * tx + my * ty
                // Sharp corners are pulled straight, or the edge could fold over itself.
                let bend = ((mx - slide * tx) * (mx - slide * tx) + (my - slide * ty) * (my - slide * ty)).squareRoot() * 2 / length
                let tension = min(0.4, tension + max(0, bend - 0.4) * 0.5)
                x[i] += slide * tx * 0.3 + (mx - slide * tx) * tension
                y[i] += slide * ty * 0.3 + (my - slide * ty) * tension
            }

            let (area, around) = measure()
            let swell = min(0.4, max(-0.4, (.pi * radius * radius - area) / max(1, around) * 0.6))
            let (nowX, nowY) = (x, y)
            for i in 0..<count {
                let (a, b) = ((i + count - 1) % count, (i + 1) % count)
                let (nx, ny) = (nowY[b] - nowY[a], nowX[a] - nowX[b])
                let length = max(1e-6, (nx * nx + ny * ny).squareRoot())
                x[i] += nx / length * swell
                y[i] += ny / length * swell
            }
            (left, right) = (x.min() ?? 0, x.max() ?? 0)
            (top, bottom) = (y.min() ?? 0, y.max() ?? 0)
        }

        /// Its area, and the length of its edge.
        private func measure() -> (area: Double, around: Double) {
            var area = 0.0, around = 0.0
            var last = x.count - 1
            for i in x.indices {
                area += (x[last] * y[i] - x[i] * y[last]) / 2
                around += ((x[i] - x[last]) * (x[i] - x[last]) + (y[i] - y[last]) * (y[i] - y[last])).squareRoot()
                last = i
            }
            return (area, around)
        }

        /// Stops at the walls, and works out the new speeds from how far each point moved.
        mutating func finish(in world: MergeWorld, firmness: Double, calm: Double, time: Double) {
            let count = Double(x.count)
            var meanX = 0.0, meanY = 0.0
            let bounce = world.bounce * 0.85
            for i in x.indices {
                let (speedX, speedY) = (dx[i], dy[i])
                let isLow = y[i] > world.height
                let isWide = x[i] < 0 || x[i] > world.width
                x[i] = min(max(x[i], 0), world.width)
                y[i] = min(y[i], world.height)
                dx[i] = (x[i] - oldX[i]) / time
                dy[i] = (y[i] - oldY[i]) / time
                if isLow {
                    hasLanded = true
                    // Slow landings don't bounce, or it would never settle.
                    dy[i] = speedY > 25 ? -speedY * bounce : min(dy[i], 0)
                    dx[i] *= abs(dx[i]) < 4 ? 0.6 : 0.98 - 0.1 * firmness
                }
                if isWide { dx[i] = abs(speedX) > 25 ? -speedX * bounce : 0 }
                meanX += dx[i] / count
                meanY += dy[i] / count
            }
            let tooFast = max(0, -meanY - world.topRise)
            for i in y.indices { dy[i] += tooFast }
            meanY += tooFast

            // Wobbles die down, and faster when it isn't bouncy.
            let thick = hasLanded ? calm * calm * MergeLiquid.thickest : 0
            let steady = exp(-thick * time) * exp(-(isSettling ? 30 : 9 - 8 * world.bounce) * time)
            let slow = exp(-thick * time) * exp(-(isSettling ? 6 : 0.3) * time)
            for i in x.indices {
                dx[i] = (meanX + (dx[i] - meanX) * steady) * slow
                dy[i] = (meanY + (dy[i] - meanY) * steady) * slow
            }
        }

        func write(to piece: inout MergePiece) {
            let count = Double(x.count)
            let (newX, newY) = (x.reduce(0, +) / count, y.reduce(0, +) / count)
            var turning = 0.0, size = 0.0
            (piece.x, piece.y) = (newX, newY)
            (piece.dx, piece.dy) = (dx.reduce(0, +) / count, dy.reduce(0, +) / count)
            for i in x.indices {
                let (rx, ry) = (x[i] - newX, y[i] - newY)
                turning += rx * (dy[i] - piece.dy) - ry * (dx[i] - piece.dx)
                size += rx * rx + ry * ry
            }
            piece.spin = turning / max(1e-6, size)
            piece.angle += piece.spin * MergePhysics.step
            piece.hasLanded = hasLanded
            var skin: [Double] = []
            skin.reserveCapacity(x.count * 4)
            for i in x.indices { skin.append(contentsOf: [x[i], y[i], dx[i], dy[i]]) }
            piece.skin = skin
        }
    }
}
