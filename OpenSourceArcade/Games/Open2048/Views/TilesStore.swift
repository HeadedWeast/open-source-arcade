import SwiftUI

/// Holds the current game. Each grid size and number of new tiles has its
/// own best score.
@MainActor
final class TilesStore: ObservableObject {
    @Published private(set) var game: TilesGame {
        didSet { sliding = nil }
    }
    /// The last turn's tiles where they slid to, before any merge. They're shown for a
    /// moment, so that matching tiles are seen meeting.
    @Published private(set) var sliding: [Tile]?
    @Published private(set) var best: Int
    /// Counts of turns, and of new biggest tiles of 2048 or more.
    @Published private(set) var moves = 0
    @Published private(set) var goals = 0
    /// Goes up whenever a different game is shown.
    @Published private(set) var games = 0

    /// The game from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: TilesGame?

    /// How things were before the last swipe. There's only ever one step to go back.
    private struct Undo: Codable {
        let game: TilesGame
        let best: Int
    }
    @Published private var lastTurn: Undo?

    private let defaults: UserDefaults
    private static let gridSizeKey = "2048-gridSize"
    private static let newTilesKey = "2048-newTiles"
    private static func gameKey(_ size: Int, _ newTiles: Int) -> String { "2048-game-\(size)-\(newTiles)" }
    private static func bestKey(_ size: Int, _ newTiles: Int) -> String { "2048-best-\(size)-\(newTiles)" }

    private static func undoKey(_ size: Int, _ newTiles: Int) -> String { "2048-undo-\(size)-\(newTiles)" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.gridSizeKey)
        let size = TilesGame.sizes.contains(saved) ? saved : TilesGame.defaultSize
        let savedNew = defaults.integer(forKey: Self.newTilesKey)
        let newTiles = TilesGame.newTileCounts.contains(savedNew) ? savedNew : TilesGame.defaultNewTiles
        let game = defaults.data(forKey: Self.gameKey(size, newTiles))
            .flatMap { try? JSONDecoder().decode(TilesGame.self, from: $0) }
            ?? TilesGame(size: size, newTiles: newTiles)
        self.game = game
        best = max(game.score, defaults.integer(forKey: Self.bestKey(size, newTiles)))
        lastTurn = Self.loadUndo(size, newTiles, from: defaults)
    }

    private static func loadUndo(_ size: Int, _ newTiles: Int, from defaults: UserDefaults) -> Undo? {
        defaults.data(forKey: undoKey(size, newTiles)).flatMap { try? JSONDecoder().decode(Undo.self, from: $0) }
    }

    /// What to draw.
    var tiles: [Tile] { sliding ?? game.tiles }

    var gridSize: Int {
        get { game.size }
        set { change(size: newValue, newTiles: newTiles) }
    }

    /// How many tiles are added after each swipe.
    var newTiles: Int {
        get { game.newTiles }
        set { change(size: gridSize, newTiles: newValue) }
    }

    /// Changing how the game plays starts a new one.
    private func change(size: Int, newTiles: Int) {
        guard size != gridSize || newTiles != self.newTiles,
              TilesGame.sizes.contains(size), TilesGame.newTileCounts.contains(newTiles) else { return }
        save()
        let old = before ?? game
        if old.size == size, old.newTiles == newTiles {
            game = old
            lastTurn = Self.loadUndo(size, newTiles, from: defaults)
            before = nil
        } else {
            game = TilesGame(size: size, newTiles: newTiles)
            lastTurn = nil
            before = old
        }
        games += 1
        best = max(game.score, defaults.integer(forKey: Self.bestKey(size, newTiles)))
        defaults.set(size, forKey: Self.gridSizeKey)
        defaults.set(newTiles, forKey: Self.newTilesKey)
        save()
    }

    /// Whether closing the settings leaves the player with a new game.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the game from before.
    func undoChanges() {
        if let before { change(size: before.size, newTiles: before.newTiles) }
    }

    /// Settles on the new game, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: TilesSettings {
        get {
            var config = TilesSettings()
            config.gridSize = gridSize
            config.newTiles = newTiles
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(size: newValue.gridSize, newTiles: newValue.newTiles)
        }
    }

    /// - Returns: whether anything moved.
    func slide(_ direction: Direction) -> Bool {
        var next = game
        guard let slid = next.slide(direction) else { return false }
        let isGoal = next.highestLevel >= TilesGame.goal && next.highestLevel > game.highestLevel
        lastTurn = Undo(game: game, best: best)
        game = next
        sliding = slid
        moves += 1
        if isGoal { goals += 1 }
        best = max(best, game.score)
        save()
        return true
    }

    /// Shows the game as it is, with matching tiles merged and new ones added.
    func settle() {
        sliding = nil
    }

    var canUndo: Bool { lastTurn != nil }

    /// Takes back the last swipe, along with its points.
    func undo() {
        guard let lastTurn else { return }
        game = lastTurn.game
        best = lastTurn.best
        self.lastTurn = nil
        moves += 1
        save()
    }

    func restart() {
        game = TilesGame(size: gridSize, newTiles: newTiles)
        lastTurn = nil
        games += 1
        save()
    }

    private func save() {
        defaults.set(best, forKey: Self.bestKey(gridSize, newTiles))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.gameKey(gridSize, newTiles))
        defaults.set(lastTurn.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.undoKey(gridSize, newTiles))
    }
}
