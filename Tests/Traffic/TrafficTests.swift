import Foundation
import Testing
@testable import GameRules

private func van(_ row: Int, _ col: Int, _ heading: Vehicle.Heading, _ color: Int) -> Vehicle {
    Vehicle(row: row, col: col, heading: heading, length: 2, color: color)
}

private func people(_ colors: Int...) -> [Int] { colors.flatMap { Array(repeating: $0, count: 4) } }

/// Three vans that leave upward side by side, and one below the first that has to wait for it.
private func game(line: [Int], stops: Int = 3) -> TrafficGame {
    TrafficGame(size: 6, stops: stops, puzzle: .init(
        vehicles: [van(0, 0, .up, 0), van(0, 1, .up, 1), van(0, 2, .up, 2), van(2, 0, .up, 3)], line: line
    ))
}

@Test func vehiclesOnlyDriveStraightOut() {
    var game = game(line: people(0, 1, 2, 3))
    #expect(game.vehicles[3].cells(size: 6) == [12, 18] && game.vehicles[3].path(size: 6) == [6, 0])
    #expect(game.room(ahead: 3) == (0, false) && game.room(ahead: 0) == (0, true))
    let blocked = game.send(3), first = game.send(0), again = game.send(0)
    #expect(!blocked && first && !again && game.state.sent == [0])
    #expect(game.vehicle(at: 0) == nil && game.vehicle(at: 12) == 3)
    #expect(game.room(ahead: 3) == (2, true))
}

@Test func peopleGetOnInOrder() {
    var game = game(line: [0, 1, 0, 0, 0, 1, 1, 1] + people(2, 3))
    game.send(1)
    #expect(game.isSettled && game.peopleLeft == 16)
    game.send(0)
    game.step()
    #expect(game.peopleLeft == 15 && !game.isSettled)
    game.settle()
    #expect(game.peopleLeft == 8 && game.state.parked == [nil, nil, nil])
    // Sending one while people are still getting on doesn't hold anything up.
    game.send(2)
    game.send(3)
    #expect(game.state.sent == [1, 0, 2, 3] && game.peopleLeft == 4)
    game.settle()
    #expect(game.isSolved && !game.isStuck && !game.canUndo)
}

@Test func theFirstToArriveFillsUpFirst() {
    var game = TrafficGame(size: 6, stops: 3, puzzle: .init(
        vehicles: [van(0, 0, .up, 0), van(0, 1, .up, 0), van(0, 2, .up, 1)], line: people(1, 0, 0)
    ))
    game.send(1)
    game.send(0)
    game.send(2)
    for _ in 0..<7 { game.step() }
    #expect(game.state.parked.compactMap { $0 } == [.init(vehicle: 1, riders: 2), .init(vehicle: 0)])
}

@Test func fullStopsAreTheEnd() {
    var game = game(line: people(3, 0, 1, 2))
    #expect(TrafficSolver.outlook(of: game) == .solvable([0, 3, 1, 2]))
    game.send(1)
    #expect(TrafficSolver.outlook(of: game) == .solvable([0, 3, 2]))
    game.send(2)
    #expect(!game.isStuck && TrafficSolver.outlook(of: game) == .lost)
    game.send(0)
    game.send(3)
    #expect(game.isStuck && game.state.sent == [1, 2, 0])
    #expect(game.movesSinceSolvable() == 2)
    game.undo(2)
    #expect(!game.isStuck && game.movesSinceSolvable() == 0 && game.state.sent == [1])
    game.undo(5)
    #expect(game == game.restarted)
}

@Test(arguments: TrafficGame.sizes) func puzzlesCanBeSolved(size: Int) {
    for _ in 0..<40 {
        let game = TrafficGame(size: size, stops: 3)
        let cells = game.vehicles.flatMap { $0.cells(size: size) }
        #expect(Set(cells).count == cells.count && cells.allSatisfy { (0..<size * size).contains($0) })
        #expect(cells.count * 2 > size * size && game.vehicles.count < 64)
        for color in Set(game.line) {
            #expect(game.line.filter { $0 == color }.count == game.vehicles.filter { $0.color == color }.reduce(0) { $0 + $1.seats })
        }
        // More stops never make it harder.
        for stops in TrafficGame.stopChoices {
            var game = TrafficGame(size: size, stops: stops, puzzle: .init(vehicles: game.vehicles, line: game.line))
            guard case .solvable(let moves) = TrafficSolver.outlook(of: game) else {
                Issue.record("No way to solve a \(size)×\(size) lot with \(stops) stops")
                continue
            }
            for move in moves { game.send(move) }
            #expect(game.state.sent == moves)
            game.settle()
            #expect(game.isSolved)
        }
    }
}

/// Tries every move, to check the solver with.
private func canSolve(_ game: TrafficGame) -> Bool {
    var game = game
    game.settle()
    if game.isSolved { return true }
    return game.vehicles.indices.contains { vehicle in
        var next = game
        return next.send(vehicle) && canSolve(next)
    }
}

@Test func solverIsRight() {
    var lost = 0
    for _ in 0..<150 {
        var puzzle = TrafficMaker.make(size: 6)
        // Small enough to try everything, with a line that might not work.
        let few = Array(puzzle.vehicles.prefix(7))
        puzzle = .init(vehicles: few, line: few.flatMap { Array(repeating: $0.color, count: $0.seats) }.shuffled())
        let game = TrafficGame(size: 6, stops: 3, puzzle: puzzle)
        let outlook = TrafficSolver.outlook(of: game)
        #expect(outlook != .unknown && (outlook != .lost) == canSolve(game))
        if outlook == .lost { lost += 1 }
    }
    #expect(lost > 10 && lost < 150)
}

/// Random play never runs out of moves with a stop free, and the solver keeps up with it.
@Test(arguments: TrafficGame.sizes) func randomGamesEndProperly(size: Int) {
    for round in 0..<30 {
        var game = TrafficGame(size: size, stops: TrafficGame.stopChoices[round % 3])
        while !game.isSolved, !game.isStuck {
            guard let next = game.vehicles.indices.shuffled().first(where: { game.isInLot[$0] && game.room(ahead: $0).isOut }) else {
                Issue.record("No way out of the lot")
                break
            }
            game.send(next)
            game.settle()
        }
        if game.isStuck {
            #expect(TrafficSolver.outlook(of: game) == .lost)
            let back = game.movesSinceSolvable()
            #expect(back != nil && back! > 0)
            game.undo(back ?? 0)
            if case .solvable = TrafficSolver.outlook(of: game) {} else { Issue.record("Went back too little") }
        }
    }
}

@Test func savedTrafficComesBack() throws {
    var game = TrafficGame(size: 8, stops: 5)
    guard case .solvable(let moves) = TrafficSolver.outlook(of: game) else { return }
    for move in moves.prefix(3) { game.send(move) }
    game.step()
    var back = try JSONDecoder().decode(TrafficGame.self, from: JSONEncoder().encode(game))
    #expect(back == game)
    back.undo(3)
    #expect(back.state == game.restarted.state)
}

/// The lot, the line and the stops always have room, on the smallest and biggest iPhones.
@Test(arguments: VideoSpace.allCases, TrafficGame.sizes) func trafficFitsTheScreen(video: VideoSpace, size: Int) {
    for screen in [CGSize(width: 375, height: 647), CGSize(width: 393, height: 759), CGSize(width: 440, height: 860)] {
        let layout = BoardLayout(size: screen, gridSize: size, video: video, trayHeight: TrafficLayout.trayHeight)
        #expect(layout.cellSize >= 24)
        // Each stop is wide enough for two people side by side.
        let room = video.isTall ? TrafficLayout.sideWidth(screen: screen.width) : screen.width - 2 * ScreenLayout.sideMargin
        #expect(!video.isTall || room + layout.videoSize.width + ScreenLayout.tallVideoMargin <= screen.width)
        for stops in TrafficGame.stopChoices {
            let stop = TrafficLayout.stopWidth(stops: stops, in: room)
            #expect(stop >= 26 && CGFloat(stops) * stop + CGFloat(stops - 1) * TrafficLayout.stopGap <= room + 0.01)
        }
        #expect(layout.boardWidth <= screen.width - 2 * ScreenLayout.sideMargin)
        #expect(layout.videoSize.height >= layout.videoSize.width * (video.isTall ? 16 / 9 : 9 / 16) - 0.01)
    }
}
