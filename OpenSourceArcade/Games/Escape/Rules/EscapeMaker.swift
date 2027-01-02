enum EscapeDifficulty: String, Codable, CaseIterable {
    case easy, medium, hard, expert

    var name: String { rawValue.capitalized }

    /// The fewest moves that puzzles take. Small lots don't have room for long ones.
    func moves(size: Int) -> ClosedRange<Int> {
        switch self {
        case .easy: size < 6 ? 3...4 : 4...6
        case .medium: size < 6 ? 5...6 : 7...10
        case .hard: size < 6 ? 7...9 : 11...15
        case .expert: size < 6 ? 10...99 : 16...99
        }
    }
}

/// Makes puzzles that can always be solved.
///
/// It parks cars at random, with the first one at the exit. Then it looks through every way they
/// can be arranged from there, and starts at one that's the right number of moves from the exit.
enum EscapeMaker {
    /// The share of the lot to fill. Fuller ones are quicker to look through, and harder.
    private static let goal = 0.78

    /// `nil` only if it's cancelled.
    static func make(size: Int, difficulty: EscapeDifficulty, isCancelled: () -> Bool = { false }) -> EscapePuzzle? {
        let wanted = difficulty.moves(size: size)
        while !isCancelled() {
            let (sliders, places) = lot(size: size)
            let solver = EscapeSolver(size: size, sliders: sliders, goal: size - sliders[0].length)
            guard let found = solver.distances(from: places), let hardest = found.last?.moves, hardest >= wanted.lowerBound
            else { continue }
            let moves = difficulty == .expert ? hardest : Int.random(in: wanted.lowerBound...min(hardest, wanted.upperBound))
            guard let start = found.filter({ $0.moves == moves }).randomElement() else { continue }
            let puzzle = EscapePuzzle(
                size: size, sliders: sliders, exit: .right, start: solver.unpack(start.key), fewest: moves
            )
            return puzzle.turned(to: EscapePuzzle.Exit.allCases.randomElement()!)
        }
        return nil
    }

    /// The exit is on the right.
    private static func lot(size: Int) -> (sliders: [EscapeCar], places: [Int]) {
        // Not in a corner, where the wall around the lot is round.
        let first = EscapeCar(isVertical: false, lane: Int.random(in: 1..<size - 1), length: 2, color: 0)
        var sliders = [first], places = [size - first.length]
        var taken = Set(first.cells(at: places[0], size: size)), misses = 0
        while Double(taken.count) < goal * Double(size * size), misses < 200 {
            let length = Int.random(in: 0..<10) < 7 ? 2 : 3
            let slider = EscapeCar(
                isVertical: .random(), lane: Int.random(in: 0..<size), length: length, color: (sliders.count - 1) % 7
            )
            let place = Int.random(in: 0...size - length), cells = slider.cells(at: place, size: size)
            // Another car in the first one's lane could never get out of its way.
            guard slider.isVertical || slider.lane != first.lane, taken.isDisjoint(with: cells) else {
                misses += 1
                continue
            }
            taken.formUnion(cells)
            sliders.append(slider)
            places.append(place)
        }
        return (sliders, places)
    }
}

extension EscapePuzzle {
    /// The same puzzle with its exit on another side. It has to be on the right.
    func turned(to side: Exit) -> EscapePuzzle {
        let isMirrored = !side.isAtEnd, isFlipped = side.isVertical
        return EscapePuzzle(
            size: size,
            sliders: sliders.map {
                EscapeCar(
                    isVertical: $0.isVertical != isFlipped, lane: isMirrored && $0.isVertical ? size - 1 - $0.lane : $0.lane,
                    length: $0.length, color: $0.color
                )
            },
            exit: side,
            start: zip(sliders, start).map { isMirrored && !$0.isVertical ? size - $0.length - $1 : $1 },
            fewest: fewest
        )
    }
}
