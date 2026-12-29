/// Makes round pieces fall, stack and roll.
///
/// It's small because everything is a circle: each step finds what's touching, nudges
/// speeds until nothing is moving into anything else, then eases apart any overlaps.
enum MergePhysics {
    /// Seconds per step.
    static let step = 1.0 / 240
    private static let gravity = 320.0
    private static let friction = 0.35
    private static let bounce = 0.12
    /// Slower hits than this don't bounce, so piles come to rest.
    private static let slowestBounce = 25.0
    private static let speedRounds = 10
    private static let overlapRounds = 8
    /// An overlap too small to see, left alone so pieces that touch stay touching.
    private static let slop = 0.05

    /// Two pieces, or a piece and a wall or the floor.
    private struct Contact {
        let a: Int
        let b: Int?
        /// The direction from `a` to the other side.
        let nx: Double
        let ny: Double
        let target: Double
        var push = 0.0
        var rub = 0.0
    }

    /// Moves the pieces one step, and returns the pairs that are touching.
    static func move(_ pieces: inout [MergePiece]) -> [(Int, Int)] {
        for i in pieces.indices { pieces[i].dy += gravity * step }

        // Solving from the floor up lets each piece push back on the ones above it.
        var contacts = findContacts(pieces).sorted { height($0, pieces) > height($1, pieces) }
        for _ in 0..<speedRounds {
            for c in contacts.indices { solve(&contacts[c], &pieces) }
        }
        for i in pieces.indices {
            pieces[i].x += pieces[i].dx * step
            pieces[i].y += pieces[i].dy * step
            pieces[i].spin *= 1 - 1.5 * step // Rolling slows down.
            pieces[i].angle += pieces[i].spin * step
        }
        for _ in 0..<overlapRounds {
            for contact in contacts { separate(contact, &pieces) }
            keepInside(&pieces)
        }

        for contact in contacts {
            if let b = contact.b {
                pieces[contact.a].hasLanded = true
                pieces[b].hasLanded = true
            } else if contact.ny > 0 {
                pieces[contact.a].hasLanded = true
            }
        }
        return contacts.compactMap { contact in contact.b.map { (contact.a, $0) } }
    }

    private static func height(_ contact: Contact, _ pieces: [MergePiece]) -> Double {
        guard let b = contact.b else {
            return contact.ny > 0 ? .infinity : pieces[contact.a].y
        }
        return max(pieces[contact.a].y, pieces[b].y)
    }

    private static func findContacts(_ pieces: [MergePiece]) -> [Contact] {
        var contacts: [Contact] = []
        let radii = pieces.map(\.radius)

        func add(_ a: Int, _ b: Int?, _ nx: Double, _ ny: Double) {
            let closing = -((b.map { pieces[$0].dx } ?? 0) - pieces[a].dx) * nx
                - ((b.map { pieces[$0].dy } ?? 0) - pieces[a].dy) * ny
            contacts.append(Contact(
                a: a, b: b, nx: nx, ny: ny, target: closing > slowestBounce ? closing * bounce : 0
            ))
        }

        for a in pieces.indices {
            let piece = pieces[a]
            if piece.y + radii[a] > MergeGame.height - slop { add(a, nil, 0, 1) }
            if piece.x - radii[a] < slop { add(a, nil, -1, 0) }
            if piece.x + radii[a] > MergeGame.width - slop { add(a, nil, 1, 0) }
            for b in pieces.indices.dropFirst(a + 1) {
                let (x, y) = (pieces[b].x - piece.x, pieces[b].y - piece.y)
                let reach = radii[a] + radii[b] + slop
                let squared = x * x + y * y
                guard squared < reach * reach else { continue }
                let distance = squared.squareRoot()
                if distance > 0.001 {
                    add(a, b, x / distance, y / distance)
                } else {
                    add(a, b, 0, 1)
                }
            }
        }
        return contacts
    }

    /// Mass grows with the radius, not the area. Big pieces then don't crush small ones
    /// so hard, which keeps piles steady.
    private static func lightness(_ piece: MergePiece) -> Double { 1 / piece.radius }

    /// Stops two sides moving into each other, with friction along where they touch.
    private static func solve(_ c: inout Contact, _ pieces: inout [MergePiece]) {
        let a = pieces[c.a]
        let b = c.b.map { pieces[$0] }
        let (lightA, lightB) = (lightness(a), b.map(lightness) ?? 0)
        let (tx, ty) = (-c.ny, c.nx)
        let rolling = a.spin * a.radius + (b.map { $0.spin * $0.radius } ?? 0)
        let x = (b?.dx ?? 0) - a.dx
        let y = (b?.dy ?? 0) - a.dy

        let push = max(0, c.push + (c.target - (x * c.nx + y * c.ny)) / (lightA + lightB))
        let addedPush = push - c.push
        c.push = push

        // A disc is three times as easy to turn at its edge as to move.
        let limit = friction * c.push
        let rub = min(max(c.rub - (x * tx + y * ty - rolling) / (3 * (lightA + lightB)), -limit), limit)
        let addedRub = rub - c.rub
        c.rub = rub

        let (px, py) = (addedPush * c.nx + addedRub * tx, addedPush * c.ny + addedRub * ty)
        pieces[c.a].dx -= px * lightA
        pieces[c.a].dy -= py * lightA
        pieces[c.a].spin -= 2 * addedRub * lightA / a.radius
        if let index = c.b, let b {
            pieces[index].dx += px * lightB
            pieces[index].dy += py * lightB
            pieces[index].spin -= 2 * addedRub * lightB / b.radius
        }
    }

    /// Moves overlapping pieces apart without speeding them up.
    private static func separate(_ c: Contact, _ pieces: inout [MergePiece]) {
        guard let index = c.b else { return }
        let (a, b) = (pieces[c.a], pieces[index])
        let (x, y) = (b.x - a.x, b.y - a.y)
        let distance = (x * x + y * y).squareRoot()
        let overlap = a.radius + b.radius - distance - slop
        guard overlap > 0 else { return }
        let (nx, ny) = distance > 0.001 ? (x / distance, y / distance) : (0, 1)
        let (lightA, lightB) = (lightness(a), lightness(b))
        let share = min(overlap * 0.4, 0.5) / (lightA + lightB)
        pieces[c.a].x -= nx * share * lightA
        pieces[c.a].y -= ny * share * lightA
        pieces[index].x += nx * share * lightB
        pieces[index].y += ny * share * lightB
    }

    private static func keepInside(_ pieces: inout [MergePiece]) {
        for i in pieces.indices {
            let radius = pieces[i].radius
            pieces[i].x = min(max(pieces[i].x, radius), MergeGame.width - radius)
            pieces[i].y = min(pieces[i].y, MergeGame.height - radius)
        }
    }
}
