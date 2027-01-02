/// Makes puzzles that can always be solved.
///
/// It fills the lot backward, starting with the vehicle that leaves last. Each one has to be able
/// to get past the ones before it, and is put in their way if possible. Then it plays the puzzle
/// through, and lines people up in the order that they get on.
enum TrafficMaker {
    /// How many stops that takes. With more stops than this, there's room for mistakes.
    static let stops = TrafficGame.stopChoices[0]
    /// The share of the lot to fill.
    static let goal = 0.8
    private static let tries = 12

    struct Puzzle: Equatable {
        let vehicles: [Vehicle]
        let line: [Int]
    }

    /// Bigger lots have more, as far as there are colors in a theme.
    static func colors(size: Int) -> Int { min(7, size - 2) }

    static func make(size: Int) -> Puzzle {
        // There's always a way, but the biggest ones could take too long to give hints for.
        for _ in 0..<tries {
            let puzzle = draft(size: size)
            if case .solvable = TrafficSolver.outlook(of: TrafficGame(size: size, stops: stops, puzzle: puzzle)) { return puzzle }
        }
        return draft(size: size)
    }

    private static func draft(size: Int) -> Puzzle {
        var best: [Vehicle] = [], most = 0
        for _ in 0..<tries {
            let lot = lot(size: size), filled = lot.reduce(0) { $0 + $1.length }
            if filled > most { (best, most) = (lot, filled) }
            if Double(filled) >= goal * Double(size * size) { break }
        }
        // As many of each color as possible.
        let colors = (0..<best.count).map { $0 % Self.colors(size: size) }.shuffled()
        for (index, color) in colors.enumerated() { best[index].color = color }
        best.shuffle()
        return Puzzle(vehicles: best, line: line(for: best, size: size))
    }

    private static func lot(size: Int) -> [Vehicle] {
        let all = Vehicle.lengths.flatMap { length in
            Vehicle.Heading.allCases.flatMap { heading in
                (0..<size * size).map { Vehicle(row: $0 / size, col: $0 % size, heading: heading, length: length, color: 0) }
            }
        }
        .filter { vehicle in
            let row = vehicle.row - vehicle.heading.step.row * (vehicle.length - 1)
            let col = vehicle.col - vehicle.heading.step.col * (vehicle.length - 1)
            return (0..<size).contains(row) && (0..<size).contains(col)
        }
        .map { (vehicle: $0, cells: $0.cells(size: size), path: $0.path(size: size)) }

        var lot: [Vehicle] = [], taken: Set<Int> = []
        /// How many vehicles need each square to get out.
        var traffic = Array(repeating: 0, count: size * size)
        while Double(taken.count) < goal * Double(size * size) {
            let free = all.filter { taken.isDisjoint(with: $0.cells) && taken.isDisjoint(with: $0.path) }
            // A few at random, so that puzzles don't all look alike.
            let few = (0..<8).compactMap { _ in free.randomElement() }
            // Being in the way of many is best. A long way out is good too, because the next ones
            // can be put in it.
            func score(_ one: (vehicle: Vehicle, cells: [Int], path: [Int])) -> Int {
                3 * one.cells.reduce(0) { $0 + traffic[$1] } + one.path.count
            }
            guard let next = few.max(by: { score($0) < score($1) }) else { break }
            lot.append(next.vehicle)
            taken.formUnion(next.cells)
            for cell in next.path { traffic[cell] += 1 }
        }
        return lot
    }

    /// Plays at random without ever getting stuck, and notes who gets on.
    private static func line(for vehicles: [Vehicle], size: Int) -> [Int] {
        let cells = vehicles.map { $0.cells(size: size) }, paths = vehicles.map { Set($0.path(size: size)) }
        var inLot = Set(vehicles.indices), parked: [(vehicle: Int, left: Int)] = [], line: [Int] = []
        while !inLot.isEmpty || !parked.isEmpty {
            // Stops are kept full, so that it takes some planning.
            while parked.count < stops, !inLot.isEmpty {
                let taken = Set(inLot.flatMap { cells[$0] })
                let free = inLot.filter { paths[$0].isDisjoint(with: taken) }
                // Different colors, or people would fill one up before the next.
                let fresh = free.filter { vehicle in !parked.contains { vehicles[$0.vehicle].color == vehicles[vehicle].color } }
                guard let next = (fresh.isEmpty ? free : fresh).randomElement() else { break }
                inLot.remove(next)
                parked.append((next, vehicles[next].seats))
            }
            let color = vehicles[parked.randomElement()!.vehicle].color
            for _ in 0..<Int.random(in: 1...4) {
                guard let first = parked.firstIndex(where: { vehicles[$0.vehicle].color == color }) else { break }
                line.append(color)
                parked[first].left -= 1
                if parked[first].left == 0 { parked.remove(at: first) }
            }
        }
        return line
    }
}
