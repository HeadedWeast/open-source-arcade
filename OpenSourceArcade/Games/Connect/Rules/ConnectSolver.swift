/// Counts the ways to join every pair and fill the grid.
///
/// It goes through the grid cell by cell, and only remembers what the paths look like where they
/// cross the edge between the cells it's done and the rest. Everything that looks the same there
/// is counted together, so it doesn't have to try each answer.
enum ConnectSolver {
    /// What crosses the edge, with 5 bits for each place: 0 for nothing, 1 and up for a path from
    /// that pair's dot, and `loose` and up for a path with no dot yet, whose other end has the
    /// same number.
    private typealias Edge = UInt64
    private static let bits: UInt64 = 5
    private static let loose: UInt64 = 13
    /// The most that fits in an `Edge`.
    static let biggestSize = 11

    /// - Parameter ends: the two dots of each pair.
    static func answers(size: Int, ends: [(Int, Int)]) -> Double {
        precondition(size <= biggestSize && ends.count < loose)
        var dots = [UInt64](repeating: 0, count: size * size)
        for (pair, end) in ends.enumerated() {
            dots[end.0] = UInt64(pair + 1)
            dots[end.1] = UInt64(pair + 1)
        }
        var edges = Tally()
        edges.add(0, 1)
        var next = Tally()
        for cell in 0..<size * size {
            let (row, col) = (cell / size, cell % size)
            let (goesDown, goesRight) = (row < size - 1, col < size - 1)
            // The path that comes from the left is at this place, and the one from above is next.
            // Afterwards they're the ones that go down and to the right.
            let place = UInt64(col) * bits
            let dot = dots[cell]
            next.clear()
            edges.forEach { edge, count in
                let left = edge >> place & 31, up = edge >> (place + bits) & 31
                let rest = edge & ~(1023 << place)
                func goOn(_ path: UInt64) {
                    if goesDown { next.add(tidy(rest | path << place), count) }
                    if goesRight { next.add(tidy(rest | path << (place + bits)), count) }
                }
                if dot > 0 {
                    if left > 0, up > 0 { return }
                    let path = left | up
                    if path == 0 {
                        goOn(dot)
                    } else if path >= loose {
                        next.add(tidy(replace(path, with: dot, in: rest)), count)
                    } else if path == dot {
                        next.add(rest, count)
                    }
                } else if left == 0, up == 0 {
                    // 31 is a new loose path, until it's tidied.
                    if goesDown, goesRight { next.add(tidy(rest | 1023 << place), count) }
                } else if left == 0 || up == 0 {
                    goOn(left | up)
                } else if left >= loose {
                    // The same path twice would be a loop.
                    if left != up { next.add(tidy(replace(left, with: up, in: rest)), count) }
                } else if up >= loose {
                    next.add(tidy(replace(up, with: left, in: rest)), count)
                } else if left == up {
                    next.add(rest, count)
                }
            }
            if col == size - 1 {
                // Nothing goes off the right side, so the next row starts one place over.
                edges.clear()
                next.forEach { edges.add($0 << bits, $1) }
            } else {
                swap(&edges, &next)
            }
        }
        var total = 0.0
        edges.forEach { total += $1 }
        return total
    }

    private static func replace(_ old: UInt64, with new: UInt64, in edge: Edge) -> Edge {
        var place: UInt64 = 0
        while edge >> place > 0 {
            if edge >> place & 31 == old { return edge & ~(31 << place) | new << place }
            place += bits
        }
        return edge
    }

    /// Numbers the loose paths from left to right, so that edges that work the same are the same.
    private static func tidy(_ edge: Edge) -> Edge {
        var result = edge, place: UInt64 = 0, seen: UInt64 = 0
        // The new number of each old one, in 5 bits too.
        var renamed: (UInt64, UInt64) = (0, 0)
        while edge >> place > 0 {
            let path = edge >> place & 31
            if path >= loose {
                let old = path - loose
                var name = old < 12 ? renamed.0 >> (old * bits) & 31 : renamed.1 >> ((old - 12) * bits) & 31
                if name == 0 {
                    name = loose + seen
                    seen += 1
                    if old < 12 { renamed.0 |= name << (old * bits) } else { renamed.1 |= name << ((old - 12) * bits) }
                }
                result = result & ~(31 << place) | name << place
            }
            place += bits
        }
        return result
    }

    /// A dictionary that's much faster to fill and empty, over and over.
    private struct Tally {
        private var keys: [Edge] = Array(repeating: .max, count: 256)
        private var counts: [Double] = Array(repeating: 0, count: 256)
        private var used: [Int32] = []

        mutating func clear() {
            for slot in used { keys[Int(slot)] = .max }
            used.removeAll(keepingCapacity: true)
        }

        mutating func add(_ key: Edge, _ count: Double) {
            let mask = keys.count - 1
            var slot = Int(truncatingIfNeeded: (key &* 0x9E37_79B9_7F4A_7C15) >> 32) & mask
            while keys[slot] != key {
                if keys[slot] == .max {
                    keys[slot] = key
                    counts[slot] = count
                    used.append(Int32(slot))
                    if used.count * 2 > keys.count { grow() }
                    return
                }
                slot = (slot + 1) & mask
            }
            counts[slot] += count
        }

        private mutating func grow() {
            let old = used.map { (keys[Int($0)], counts[Int($0)]) }
            keys = Array(repeating: .max, count: keys.count * 2)
            counts = Array(repeating: 0, count: keys.count)
            used.removeAll(keepingCapacity: true)
            for (key, count) in old { add(key, count) }
        }

        func forEach(_ body: (Edge, Double) -> Void) {
            for slot in used { body(keys[Int(slot)], counts[Int(slot)]) }
        }
    }
}
