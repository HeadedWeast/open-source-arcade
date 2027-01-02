import SwiftUI

/// Holds the current puzzle. Each grid size and difficulty has its own count of puzzles solved.
@MainActor
final class EscapeStore: ObservableObject {
    /// `nil` while one is being made.
    @Published private(set) var game: EscapeGame?
    @Published private(set) var solved: Int
    @Published private(set) var gridSize: Int
    @Published private(set) var difficulty: EscapeDifficulty
    /// The move that a hint points at.
    @Published private(set) var hint: EscapeGame.Move?

    private struct Before {
        let game: EscapeGame?
        let size: Int
        let difficulty: EscapeDifficulty
    }

    /// The puzzle from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: Before?
    /// The next puzzle, which is made ahead of time because hard ones can take a moment.
    private var ready: EscapePuzzle?
    private var making: Task<Void, Never>?

    private let defaults: UserDefaults
    private static let gridSizeKey = "escape-gridSize"
    private static let difficultyKey = "escape-difficulty"
    private static func key(_ name: String, _ size: Int, _ difficulty: EscapeDifficulty) -> String {
        "escape-\(name)-\(size)-\(difficulty.rawValue)"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.gridSizeKey)
        let size = EscapeGame.sizes.contains(saved) ? saved : EscapeGame.defaultSize
        let difficulty = defaults.string(forKey: Self.difficultyKey).flatMap(EscapeDifficulty.init) ?? .medium
        gridSize = size
        self.difficulty = difficulty
        game = defaults.data(forKey: Self.key("game", size, difficulty))
            .flatMap { try? JSONDecoder().decode(EscapeGame.self, from: $0) }
        solved = defaults.integer(forKey: Self.key("solved", size, difficulty))
    }

    /// Changing how the game plays starts a new puzzle.
    func change(size: Int? = nil, difficulty: EscapeDifficulty? = nil) {
        let size = size ?? gridSize, difficulty = difficulty ?? self.difficulty
        guard size != gridSize || difficulty != self.difficulty, EscapeGame.sizes.contains(size) else { return }
        save()
        let old = before ?? Before(game: game, size: gridSize, difficulty: self.difficulty)
        making?.cancel()
        making = nil
        ready = nil
        hint = nil
        gridSize = size
        self.difficulty = difficulty
        if old.size == size, old.difficulty == difficulty {
            game = old.game
            before = nil
        } else {
            game = nil
            before = old
        }
        solved = defaults.integer(forKey: Self.key("solved", size, difficulty))
        defaults.set(size, forKey: Self.gridSizeKey)
        defaults.set(difficulty.rawValue, forKey: Self.difficultyKey)
        prepare()
    }

    /// Whether closing the settings leaves the player with a new puzzle.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the puzzle from before.
    func undoChanges() {
        if let before { change(size: before.size, difficulty: before.difficulty) }
    }

    /// Settles on the new puzzle, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: EscapeSettings {
        get {
            var config = EscapeSettings()
            config.gridSize = gridSize
            config.difficulty = difficulty
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(size: newValue.gridSize, difficulty: newValue.difficulty)
        }
    }

    // MARK: Making puzzles

    /// Makes sure that there's a puzzle, and another one after it.
    func prepare() {
        guard making == nil, game == nil || ready == nil else { return }
        let (size, difficulty) = (gridSize, difficulty)
        making = Task {
            let work = Task.detached(priority: .userInitiated) {
                EscapeMaker.make(size: size, difficulty: difficulty) { Task.isCancelled }
            }
            let puzzle = await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
            guard !Task.isCancelled, let puzzle else { return }
            making = nil
            ready = puzzle
            if game == nil { startReady() }
        }
    }

    private func startReady() {
        Motion.animate(.easeInOut(duration: 0.2)) { game = ready.map(EscapeGame.init) }
        ready = nil
        save()
        prepare()
    }

    /// - Parameter samePuzzle: whether to start the same one over instead.
    func restart(samePuzzle: Bool = false) {
        hint = nil
        if samePuzzle {
            game = game?.restarted
            save()
        } else {
            startReady()
        }
    }

    // MARK: Playing

    func slide(_ slider: Int, to place: Int) {
        guard game?.slide(slider, to: place) == true else { return }
        hint = nil
        if game?.isSolved == true { solved += 1 }
        save()
    }

    func undo() {
        game?.undo()
        hint = nil
        save()
    }

    func showHint() async {
        // Asking again doesn't count as another hint.
        guard hint == nil, let asked = game, !asked.isSolved else { return }
        let move = await Task.detached(priority: .userInitiated) { asked.nextMove() }.value
        // It's no use if something moved in the meantime.
        guard let move, hint == nil, game == asked else { return }
        game?.countHint()
        Motion.animate { hint = move }
        save()
    }

    private func save() {
        defaults.set(solved, forKey: Self.key("solved", gridSize, difficulty))
        if let game { defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", gridSize, difficulty)) }
    }
}
