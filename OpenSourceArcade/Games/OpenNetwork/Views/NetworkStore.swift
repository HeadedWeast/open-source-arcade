import SwiftUI

/// Holds the current puzzle. Each grid size, with and without wrapping, has its own count of
/// puzzles solved.
@MainActor
final class NetworkStore: ObservableObject {
    @Published private(set) var game: NetworkGame
    @Published private(set) var solved: Int
    /// Goes up whenever a different puzzle is shown.
    @Published private(set) var games = 0

    /// The puzzle from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: NetworkGame?

    private let defaults: UserDefaults
    private static let gridSizeKey = "network-gridSize"
    private static let wrapsKey = "network-wraps"
    private static func key(_ name: String, _ size: Int, _ wraps: Bool) -> String {
        "network-\(name)-\(size)-\(wraps ? "wrapping" : "flat")"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.gridSizeKey)
        let size = NetworkGame.sizes.contains(saved) ? saved : NetworkGame.defaultSize
        let wraps = defaults.bool(forKey: Self.wrapsKey)
        game = defaults.data(forKey: Self.key("game", size, wraps))
            .flatMap { try? JSONDecoder().decode(NetworkGame.self, from: $0) }
            ?? NetworkGame(size: size, wraps: wraps)
        solved = defaults.integer(forKey: Self.key("solved", size, wraps))
    }

    var gridSize: Int {
        get { game.size }
        set { change(size: newValue, wraps: wraps) }
    }

    var wraps: Bool {
        get { game.wraps }
        set { change(size: gridSize, wraps: newValue) }
    }

    /// Changing how the game plays starts a new puzzle.
    private func change(size: Int, wraps: Bool) {
        guard size != gridSize || wraps != self.wraps, NetworkGame.sizes.contains(size) else { return }
        save()
        let old = before ?? game
        if old.size == size, old.wraps == wraps {
            game = old
            before = nil
        } else {
            game = NetworkGame(size: size, wraps: wraps)
            before = old
        }
        games += 1
        solved = defaults.integer(forKey: Self.key("solved", size, wraps))
        defaults.set(size, forKey: Self.gridSizeKey)
        defaults.set(wraps, forKey: Self.wrapsKey)
        save()
    }

    /// Whether closing the settings leaves the player with a new puzzle.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the puzzle from before.
    func undoChanges() {
        if let before { change(size: before.size, wraps: before.wraps) }
    }

    /// Settles on the new puzzle, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: NetworkSettings {
        get {
            var config = NetworkSettings()
            config.gridSize = gridSize
            config.wraps = wraps
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(size: newValue.gridSize, wraps: newValue.wraps)
        }
    }

    func turn(_ tile: Int) {
        guard game.turn(tile) else { return }
        if game.isSolved { solved += 1 }
        save()
    }

    func toggleLock(_ tile: Int) {
        game.toggleLock(tile)
        save()
    }

    func restart() {
        game = NetworkGame(size: gridSize, wraps: wraps)
        games += 1
        save()
    }

    private func save() {
        defaults.set(solved, forKey: Self.key("solved", gridSize, wraps))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", gridSize, wraps))
    }
}
