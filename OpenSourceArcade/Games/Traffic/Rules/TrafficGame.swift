/// A lot full of vehicles, and a line of people who each want one in their own color.
///
/// A vehicle that can drive straight out goes to a stop. Whoever is first in line gets on if a
/// vehicle in their color is there, and it leaves once it's full. It goes wrong when every stop
/// is taken and none has the right color.
struct TrafficGame: Codable, Equatable {
    static let sizes = Array(6...10)
    static let defaultSize = 7
    static let stopChoices = Array(3...5)
    static let defaultStops = 4

    struct Parked: Codable, Equatable, Hashable {
        /// An index into `vehicles`.
        let vehicle: Int
        var riders = 0
    }

    /// Everything that a move changes.
    struct State: Codable, Equatable {
        /// The vehicles that left the lot, in order.
        fileprivate(set) var sent: [Int] = []
        /// What's at each stop.
        fileprivate(set) var parked: [Parked?]
        /// How many people got on.
        fileprivate(set) var boarded = 0
    }

    let size: Int
    let vehicles: [Vehicle]
    /// The color of each person, with the first in line first.
    let line: [Int]
    private(set) var state: State
    /// How it was before each move, with the latest last.
    private var history: [State] = []
    private(set) var hints = 0

    init(size: Int, stops: Int) {
        self.init(size: size, stops: stops, puzzle: TrafficMaker.make(size: size))
    }

    init(size: Int, stops: Int, puzzle: TrafficMaker.Puzzle) {
        self.size = size
        vehicles = puzzle.vehicles
        line = puzzle.line
        state = State(parked: Array(repeating: nil, count: stops))
    }

    /// The same puzzle from the start.
    var restarted: TrafficGame { TrafficGame(size: size, stops: stops, puzzle: .init(vehicles: vehicles, line: line)) }

    // MARK: Looking

    var stops: Int { state.parked.count }
    var peopleLeft: Int { line.count - state.boarded }
    var isInLot: [Bool] {
        var isInLot = Array(repeating: true, count: vehicles.count)
        for vehicle in state.sent { isInLot[vehicle] = false }
        return isInLot
    }

    /// The vehicle on a square of the lot.
    func vehicle(at cell: Int) -> Int? {
        let isInLot = isInLot
        return vehicles.indices.first { isInLot[$0] && vehicles[$0].cells(size: size).contains(cell) }
    }

    /// How many squares a vehicle can drive, and whether that takes it out of the lot.
    func room(ahead vehicle: Int) -> (squares: Int, isOut: Bool) {
        let isInLot = isInLot
        let taken = Set(vehicles.indices.filter { isInLot[$0] }.flatMap { vehicles[$0].cells(size: size) })
        let path = vehicles[vehicle].path(size: size)
        let squares = path.firstIndex(where: taken.contains) ?? path.count
        return (squares, squares == path.count)
    }

    /// Whether nobody can get on, and nothing is about to leave.
    var isSettled: Bool {
        var next = self
        return !next.step()
    }

    var isSolved: Bool { peopleLeft == 0 && state.parked.allSatisfy { $0 == nil } }

    /// Whether there's nothing left to do. Anything else always has a move, because the way out of
    /// the lot can never be blocked for every vehicle.
    var isStuck: Bool { !isSolved && !state.parked.contains(nil) && isSettled }

    // MARK: Playing

    /// Drives a vehicle to the first free stop. Call `step` to let people on.
    @discardableResult
    mutating func send(_ vehicle: Int) -> Bool {
        settle()
        guard vehicles.indices.contains(vehicle), !state.sent.contains(vehicle),
              let stop = state.parked.firstIndex(of: nil), room(ahead: vehicle).isOut else { return false }
        history.append(state)
        state.sent.append(vehicle)
        state.parked[stop] = Parked(vehicle: vehicle)
        return true
    }

    /// Lets one person on, or a full vehicle leave. People take the one that came first.
    /// - Returns: whether anything happened.
    @discardableResult
    mutating func step() -> Bool {
        if let full = state.parked.firstIndex(where: { $0.map { $0.riders == vehicles[$0.vehicle].seats } ?? false }) {
            state.parked[full] = nil
            return true
        }
        guard state.boarded < line.count else { return false }
        let color = line[state.boarded]
        let here = state.sent.first { sent in
            vehicles[sent].color == color && state.parked.contains { $0?.vehicle == sent }
        }
        guard let here, let stop = state.parked.firstIndex(where: { $0?.vehicle == here }) else { return false }
        state.parked[stop]?.riders += 1
        state.boarded += 1
        return true
    }

    /// Takes every step that's left.
    mutating func settle() {
        while step() {}
    }

    // MARK: Help

    var canUndo: Bool { !history.isEmpty && !isSolved }

    mutating func undo(_ count: Int = 1) {
        for _ in 0..<count {
            guard canUndo, let last = history.popLast() else { return }
            state = last
        }
    }

    mutating func countHint() { hints += 1 }

    /// How many moves to take back to get to where it can still be solved. `nil` if it isn't known.
    func movesSinceSolvable(isCancelled: () -> Bool = { false }) -> Int? {
        for (count, state) in ([state] + history.reversed()).enumerated() {
            var game = self
            game.state = state
            if case .solvable = TrafficSolver.outlook(of: game, isCancelled: isCancelled) { return count }
            if isCancelled() { return nil }
        }
        return nil
    }
}
