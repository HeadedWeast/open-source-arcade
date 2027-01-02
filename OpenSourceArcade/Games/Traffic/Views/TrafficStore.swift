import SwiftUI

/// What the solver has to say about a game.
enum TrafficAdvice: Equatable {
    case thinking
    /// With the vehicles to send, in order.
    case solvable([Int])
    /// `goBack` is how many moves to undo to get back to where it can be solved, if that's known.
    case lost(goBack: Int?)
    case unknown

    var isLost: Bool {
        if case .lost = self { return true }
        return false
    }
}

/// Holds the current puzzle. Each grid size and number of stops has its own count of puzzles solved.
@MainActor
final class TrafficStore: ObservableObject {
    @Published private(set) var game: TrafficGame
    @Published private(set) var solved: Int
    @Published private(set) var advice = TrafficAdvice.thinking
    /// Goes up whenever a move is made or taken back.
    @Published private(set) var turn = 0
    /// How many times each vehicle was tapped while something was in its way.
    @Published private(set) var bumps: [Int: Int] = [:]

    /// The puzzle from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: TrafficGame?
    /// Lets people on one at a time.
    private var boarding: Task<Void, Never>?

    private let defaults: UserDefaults
    private static let gridSizeKey = "traffic-gridSize"
    private static let stopsKey = "traffic-stops"
    private static func key(_ name: String, _ size: Int, _ stops: Int) -> String { "traffic-\(name)-\(size)-\(stops)" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedSize = defaults.integer(forKey: Self.gridSizeKey), savedStops = defaults.integer(forKey: Self.stopsKey)
        let size = TrafficGame.sizes.contains(savedSize) ? savedSize : TrafficGame.defaultSize
        let stops = TrafficGame.stopChoices.contains(savedStops) ? savedStops : TrafficGame.defaultStops
        game = defaults.data(forKey: Self.key("game", size, stops))
            .flatMap { try? JSONDecoder().decode(TrafficGame.self, from: $0) }
            ?? TrafficGame(size: size, stops: stops)
        solved = defaults.integer(forKey: Self.key("solved", size, stops))
    }

    var gridSize: Int {
        get { game.size }
        set { change(size: newValue, stops: stops) }
    }

    var stops: Int {
        get { game.stops }
        set { change(size: gridSize, stops: newValue) }
    }

    /// Changing how the game plays starts a new puzzle.
    private func change(size: Int, stops: Int) {
        guard size != gridSize || stops != self.stops, TrafficGame.sizes.contains(size),
              TrafficGame.stopChoices.contains(stops) else { return }
        finishBoarding()
        save()
        let old = before ?? game
        if old.size == size, old.stops == stops {
            game = old
            before = nil
        } else {
            game = TrafficGame(size: size, stops: stops)
            before = old
        }
        changed()
        solved = defaults.integer(forKey: Self.key("solved", size, stops))
        defaults.set(size, forKey: Self.gridSizeKey)
        defaults.set(stops, forKey: Self.stopsKey)
        save()
    }

    /// Whether closing the settings leaves the player with a new puzzle.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the puzzle from before.
    func undoChanges() {
        if let before { change(size: before.size, stops: before.stops) }
    }

    /// Settles on the new puzzle, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: TrafficSettings {
        get {
            var config = TrafficSettings()
            config.gridSize = gridSize
            config.stops = stops
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(size: newValue.gridSize, stops: newValue.stops)
        }
    }

    // MARK: Playing

    func send(_ vehicle: Int) {
        // People who are still getting on don't hold up the next move.
        finishBoarding()
        guard !game.isSolved, !game.isStuck else { return }
        guard game.room(ahead: vehicle).isOut else {
            bumps[vehicle, default: 0] += 1
            return
        }
        let sent = Motion.animate(.easeIn(duration: 0.28)) { game.send(vehicle) }
        guard sent else { return }
        if case .solvable(let moves) = advice, moves.first == vehicle {
            changed(.solvable(Array(moves.dropFirst())))
        } else if case .lost(let goBack) = advice {
            // Once it's lost, it stays lost.
            changed(.lost(goBack: goBack.map { $0 + 1 }))
        } else {
            changed()
        }
        // Counted and saved right away, in case the app closes while people get on.
        var end = game
        end.settle()
        if end.isSolved { solved += 1 }
        save()
        board()
    }

    private func board() {
        if Motion.isMinimal { return game.settle() }
        boarding = Task {
            // The vehicle gets to its stop first.
            try? await Task.sleep(for: .milliseconds(220))
            while !Task.isCancelled {
                let went = withAnimation(.easeOut(duration: 0.16)) { game.step() }
                guard went else { return }
                try? await Task.sleep(for: .milliseconds(75))
            }
        }
    }

    private func finishBoarding() {
        boarding?.cancel()
        boarding = nil
        if !game.isSettled { game.settle() }
    }

    func undo(_ count: Int = 1) {
        finishBoarding()
        game.undo(count)
        changed()
        save()
    }

    /// The next vehicle to send, if that's known.
    func hint() -> Int? {
        guard case .solvable(let moves) = advice, let next = moves.first else { return nil }
        game.countHint()
        save()
        return next
    }

    private func changed(_ advice: TrafficAdvice = .thinking) {
        self.advice = advice
        bumps = [:]
        turn += 1
    }

    /// Works out whether the puzzle can still be solved, unless that's known. Stops if it's cancelled.
    func think() async {
        guard advice == .thinking, !game.isSolved else { return }
        let (game, turn) = (game, turn)
        let work = Task.detached(priority: .userInitiated) { () -> TrafficAdvice in
            switch TrafficSolver.outlook(of: game, isCancelled: { Task.isCancelled }) {
            case .solvable(let moves): .solvable(moves)
            case .lost: .lost(goBack: game.movesSinceSolvable { Task.isCancelled })
            case .unknown: .unknown
            }
        }
        let advice = await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
        if !Task.isCancelled, turn == self.turn { self.advice = advice }
    }

    /// - Parameter samePuzzle: whether to start the same one over instead.
    func restart(samePuzzle: Bool = false) {
        finishBoarding()
        game = samePuzzle ? game.restarted : TrafficGame(size: gridSize, stops: stops)
        changed()
        save()
    }

    private func save() {
        var game = game
        game.settle()
        defaults.set(solved, forKey: Self.key("solved", gridSize, stops))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", gridSize, stops))
    }
}
