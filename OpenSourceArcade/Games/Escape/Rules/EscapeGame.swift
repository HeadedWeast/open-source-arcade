/// Slide the cars out of the way, until the first one can get to the exit.
struct EscapeGame: Codable, Equatable {
    static let sizes = [5, 6, 7]
    static let defaultSize = 6

    struct Move: Codable, Equatable {
        let slider: Int
        let from: Int
        var to: Int
    }

    let puzzle: EscapePuzzle
    private(set) var places: [Int]
    private(set) var history: [Move] = []
    private(set) var hints = 0

    init(puzzle: EscapePuzzle) {
        self.puzzle = puzzle
        places = puzzle.start
    }

    var moves: Int { history.count }
    var isSolved: Bool { places[0] == puzzle.goal }
    var canUndo: Bool { !history.isEmpty && !isSolved }
    var restarted: EscapeGame { EscapeGame(puzzle: puzzle) }

    func slider(at cell: Int) -> Int? {
        puzzle.sliders.indices.first { puzzle.sliders[$0].cells(at: places[$0], size: puzzle.size).contains(cell) }
    }

    /// Everywhere a car can slide to, including where it is.
    func room(for slider: Int) -> ClosedRange<Int> {
        let car = puzzle.sliders[slider]
        var taken: Set<Int> = []
        for other in places.indices where other != slider {
            taken.formUnion(puzzle.sliders[other].cells(at: places[other], size: puzzle.size))
        }
        func fits(_ place: Int) -> Bool {
            (0...puzzle.size - car.length).contains(place) && taken.isDisjoint(with: car.cells(at: place, size: puzzle.size))
        }
        var (low, high) = (places[slider], places[slider])
        while fits(low - 1) { low -= 1 }
        while fits(high + 1) { high += 1 }
        return low...high
    }

    /// Sliding the same car again is still the same move, and sliding it back undoes it.
    @discardableResult
    mutating func slide(_ slider: Int, to place: Int) -> Bool {
        guard !isSolved, place != places[slider], room(for: slider).contains(place) else { return false }
        if let last = history.last, last.slider == slider {
            history.removeLast()
            if last.from != place { history.append(Move(slider: slider, from: last.from, to: place)) }
        } else {
            history.append(Move(slider: slider, from: places[slider], to: place))
        }
        places[slider] = place
        return true
    }

    mutating func undo() {
        guard canUndo, let last = history.popLast() else { return }
        places[last.slider] = last.from
    }

    mutating func countHint() { hints += 1 }

    /// The next move on the shortest way out.
    func nextMove() -> Move? {
        guard let next = EscapeSolver(puzzle).solution(from: places)?.first,
              let slider = places.indices.first(where: { places[$0] != next[$0] }) else { return nil }
        return Move(slider: slider, from: places[slider], to: next[slider])
    }
}
