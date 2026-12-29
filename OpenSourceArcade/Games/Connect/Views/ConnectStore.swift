import SwiftUI

/// Holds the current puzzle. Each grid size has its own count of puzzles solved.
@MainActor
final class ConnectStore: ObservableObject {
    @Published private(set) var game: ConnectGame
    @Published private(set) var solved: Int

    /// The puzzle from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: ConnectGame?

    private let defaults: UserDefaults
    private static let gridSizeKey = "connect-gridSize"
    private static func key(_ name: String, _ size: Int) -> String { "connect-\(name)-\(size)" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.gridSizeKey)
        let size = ConnectGame.sizes.contains(saved) ? saved : ConnectGame.defaultSize
        game = defaults.data(forKey: Self.key("game", size))
            .flatMap { try? JSONDecoder().decode(ConnectGame.self, from: $0) }
            ?? ConnectGame(size: size)
        solved = defaults.integer(forKey: Self.key("solved", size))
    }

    /// Changing it starts a new puzzle.
    var gridSize: Int {
        get { game.size }
        set {
            guard newValue != gridSize, ConnectGame.sizes.contains(newValue) else { return }
            game.stopDrawing()
            save()
            let old = before ?? game
            if old.size == newValue {
                game = old
                before = nil
            } else {
                game = ConnectGame(size: newValue)
                before = old
            }
            solved = defaults.integer(forKey: Self.key("solved", newValue))
            defaults.set(newValue, forKey: Self.gridSizeKey)
            save()
        }
    }

    /// Whether closing the settings leaves the player with a new puzzle.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the puzzle from before.
    func undoChanges() {
        if let before { gridSize = before.size }
    }

    /// Settles on the new puzzle, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: ConnectSettings {
        get {
            var config = ConnectSettings()
            config.gridSize = gridSize
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            gridSize = newValue.gridSize
        }
    }

    func startDrawing(at cell: Int) {
        change { $0.startDrawing(at: cell) }
    }

    func draw(to cell: Int) {
        change { $0.draw(to: cell) }
    }

    func stopDrawing() {
        change { $0.stopDrawing() }
        save()
    }

    func undo() {
        change { $0.undo() }
        save()
    }

    func hint() {
        change { $0.hint() }
        save()
    }

    /// Only redraws if something changed, as a finger moves many times within a cell.
    private func change(_ body: (inout ConnectGame) -> Void) {
        var next = game
        body(&next)
        guard next != game else { return }
        let isSolved = next.isSolved && !game.isSolved
        game = next
        if isSolved {
            solved += 1
            save()
        }
    }

    /// - Parameter samePuzzle: whether to clear the grid instead.
    func restart(samePuzzle: Bool = false) {
        game = samePuzzle ? game.restarted : ConnectGame(size: gridSize)
        save()
    }

    private func save() {
        defaults.set(solved, forKey: Self.key("solved", gridSize))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", gridSize))
    }
}
