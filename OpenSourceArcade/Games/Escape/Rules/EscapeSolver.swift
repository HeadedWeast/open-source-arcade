/// Looks through the ways that cars can be arranged.
///
/// Sliding a car any distance is one move. Every move can be taken back, so a puzzle that
/// can be solved at the start can always be solved.
struct EscapeSolver {
    /// Puzzles with more arrangements than this aren't used, so that hints are quick.
    static let most = 40_000

    let size: Int
    let goal: Int
    /// The squares each car covers at each place, as bits.
    private let masks: [[UInt64]]

    init(size: Int, sliders: [EscapeCar], goal: Int) {
        self.size = size
        self.goal = goal
        masks = sliders.map { slider in
            (0...size - slider.length).map { place in
                slider.cells(at: place, size: size).reduce(0) { $0 | 1 << UInt64($1) }
            }
        }
    }

    init(_ puzzle: EscapePuzzle) { self.init(size: puzzle.size, sliders: puzzle.sliders, goal: puzzle.goal) }

    /// Every car's place in 3 bits, so there can be 21 of them.
    static func pack(_ places: [Int]) -> UInt64 {
        places.reversed().reduce(0) { $0 << 3 | UInt64($1) }
    }

    func unpack(_ key: UInt64) -> [Int] { masks.indices.map { place(of: $0, in: key) } }

    private func place(of slider: Int, in key: UInt64) -> Int { Int(key >> UInt64(3 * slider) & 7) }

    private func isSolved(_ key: UInt64) -> Bool { place(of: 0, in: key) == goal }

    private func forEachMove(from key: UInt64, _ body: (UInt64) -> Void) {
        var taken: UInt64 = 0
        for slider in masks.indices { taken |= masks[slider][place(of: slider, in: key)] }
        for slider in masks.indices {
            let here = place(of: slider, in: key), shift = UInt64(3 * slider)
            let others = taken & ~masks[slider][here], rest = key & ~(7 << shift)
            var next = here + 1
            while next < masks[slider].count, masks[slider][next] & others == 0 {
                body(rest | UInt64(next) << shift)
                next += 1
            }
            next = here - 1
            while next >= 0, masks[slider][next] & others == 0 {
                body(rest | UInt64(next) << shift)
                next -= 1
            }
        }
    }

    /// Every arrangement that can be reached, with the fewest moves it takes to solve it, from
    /// solved to hardest. `nil` if there are too many, or none of them is solved.
    func distances(from places: [Int], most: Int = most) -> [(key: UInt64, moves: Int)]? {
        var all = [Self.pack(places)], seen = Set(all), next = 0
        while next < all.count {
            forEachMove(from: all[next]) { if seen.insert($0).inserted { all.append($0) } }
            if all.count > most { return nil }
            next += 1
        }
        var found = all.filter(isSolved).map { (key: $0, moves: 0) }
        guard !found.isEmpty else { return nil }
        for one in found { seen.remove(one.key) }
        next = 0
        while next < found.count {
            let moves = found[next].moves + 1
            forEachMove(from: found[next].key) { if seen.remove($0) != nil { found.append(($0, moves)) } }
            next += 1
        }
        return found
    }

    /// The arrangements on the shortest way out, after this one. Empty if it's solved.
    func solution(from places: [Int]) -> [[Int]]? {
        let first = Self.pack(places)
        var cameFrom = [first: first], queue = [first], next = 0
        while next < queue.count {
            let key = queue[next]
            if isSolved(key) {
                var way: [[Int]] = [], step = key
                while step != first {
                    way.append(unpack(step))
                    step = cameFrom[step]!
                }
                return way.reversed()
            }
            forEachMove(from: key) {
                if cameFrom[$0] == nil {
                    cameFrom[$0] = key
                    queue.append($0)
                }
            }
            next += 1
        }
        return nil
    }
}
