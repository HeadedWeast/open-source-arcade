/// Works out whether a game can still be solved, by trying moves.
struct TrafficSolver {
    enum Outlook: Equatable {
        /// With the vehicles to send, in order.
        case solvable([Int])
        case lost
        /// It took too long to tell.
        case unknown
    }

    /// How many positions to try. Nearly every game needs far fewer.
    static let effort = 40_000

    /// What decides how the rest of a game goes.
    private struct Position: Hashable {
        /// A bit for each vehicle that's left the lot.
        var sent: UInt64 = 0
        /// In the order that they arrived.
        var parked: [TrafficGame.Parked] = []
        var boarded = 0
    }

    private let line: [Int]
    private let colors: [Int]
    private let seats: [Int]
    private let stops: Int
    /// The vehicles that are in the way of each one, as bits.
    private let blockers: [UInt64]
    /// Where each color's people are in the line.
    private let places: [Int: [Int]]
    private var dead: Set<Position> = []
    private var effort = Self.effort

    private init(_ game: TrafficGame, stops: Int) {
        line = game.line
        colors = game.vehicles.map(\.color)
        seats = game.vehicles.map(\.seats)
        self.stops = stops
        let cells = game.vehicles.map { Set($0.cells(size: game.size)) }
        blockers = game.vehicles.map { vehicle in
            let path = vehicle.path(size: game.size)
            return cells.indices.reduce(0) { bits, other in
                path.contains(where: cells[other].contains) ? bits | 1 << UInt64(other) : bits
            }
        }
        places = Dictionary(grouping: line.indices) { [line] in line[$0] }
    }

    static func outlook(of game: TrafficGame, isCancelled: () -> Bool = { false }) -> Outlook {
        var game = game
        game.settle()
        var start = Position()
        for vehicle in game.state.sent {
            start.sent |= 1 << UInt64(vehicle)
            if let parked = game.state.parked.first(where: { $0?.vehicle == vehicle }) ?? nil { start.parked.append(parked) }
        }
        start.boarded = game.state.boarded
        // If it takes too long, it looks for a way that leaves some stops empty. There are fewer of
        // those to try, and puzzles are made to have one.
        for stops in [game.stops] + (TrafficMaker.stops..<max(TrafficMaker.stops, game.stops)) {
            var solver = TrafficSolver(game, stops: stops)
            var moves: [Int] = []
            if solver.solve(start, &moves, isCancelled) { return .solvable(moves) }
            if isCancelled() { return .unknown }
            if solver.effort > 0, stops == game.stops { return .lost }
        }
        return .unknown
    }

    private mutating func solve(_ position: Position, _ moves: inout [Int], _ isCancelled: () -> Bool) -> Bool {
        if position.boarded == line.count { return true }
        guard position.parked.count < stops, effort > 0, !dead.contains(position) else { return false }
        effort -= 1
        if effort % 256 == 0, isCancelled() { effort = 0 }

        // Colors that are needed soonest go first. Two alike that are both free to go only differ in
        // what they were blocking, so each is tried.
        var waiting: [Int: Int] = [:]
        for parked in position.parked { waiting[colors[parked.vehicle], default: 0] += seats[parked.vehicle] - parked.riders }
        let free = colors.indices.filter { position.sent & 1 << UInt64($0) == 0 && blockers[$0] & ~position.sent == 0 }
        let order = free.map { vehicle -> (vehicle: Int, need: Int) in
            let color = colors[vehicle]
            let ahead = places[color]?.drop { $0 < position.boarded }.dropFirst(waiting[color] ?? 0).first
            return (vehicle, ahead ?? line.count)
        }
        // The last stop has to go to someone who's first in line, or nobody could get on.
        .filter { position.parked.count < stops - 1 || $0.need == position.boarded }
        .sorted { ($0.need, $0.vehicle) < ($1.need, $1.vehicle) }

        for (vehicle, _) in order {
            var next = position
            next.sent |= 1 << UInt64(vehicle)
            next.parked.append(.init(vehicle: vehicle))
            settle(&next)
            moves.append(vehicle)
            if solve(next, &moves, isCancelled) { return true }
            moves.removeLast()
        }
        // Running out of effort doesn't make it a dead end.
        if effort > 0 { dead.insert(position) }
        return false
    }

    /// The same as `TrafficGame.settle`.
    private func settle(_ position: inout Position) {
        while position.boarded < line.count,
              let index = position.parked.firstIndex(where: { colors[$0.vehicle] == line[position.boarded] }) {
            position.parked[index].riders += 1
            position.boarded += 1
            if position.parked[index].riders == seats[position.parked[index].vehicle] { position.parked.remove(at: index) }
        }
    }
}
