import SwiftUI

/// Holds the current puzzle. Each grid size and biggest piece has its own count of puzzles solved.
@MainActor
final class FitStore: ObservableObject {
    @Published private(set) var game: FitGame
    @Published private(set) var solved: Int
    /// Goes up when a drawn piece isn't the puzzle's piece.
    @Published private(set) var misses = 0

    /// The puzzle from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: FitGame?

    private let defaults: UserDefaults
    private static let gridSizeKey = "fit-gridSize"
    private static let piecesKey = "fit-pieces"
    private static func key(_ name: String, _ size: Int, _ pieces: FitPieces) -> String {
        "fit-\(name)-\(size)-\(pieces.rawValue)"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.gridSizeKey)
        let size = FitGame.sizes.contains(saved) ? saved : FitGame.defaultSize
        let pieces = defaults.string(forKey: Self.piecesKey).flatMap(FitPieces.init) ?? .four
        game = defaults.data(forKey: Self.key("game", size, pieces))
            .flatMap { try? JSONDecoder().decode(FitGame.self, from: $0) }
            ?? FitGame(size: size, pieces: pieces)
        solved = defaults.integer(forKey: Self.key("solved", size, pieces))
    }

    var gridSize: Int {
        get { game.size }
        set { change(size: newValue, pieces: pieces) }
    }

    var pieces: FitPieces {
        get { game.pieces }
        set { change(size: gridSize, pieces: newValue) }
    }

    /// Changing how the game plays starts a new puzzle.
    private func change(size: Int, pieces: FitPieces) {
        guard size != gridSize || pieces != self.pieces, FitGame.sizes.contains(size) else { return }
        game.stopDrawing()
        save()
        let old = before ?? game
        if old.size == size, old.pieces == pieces {
            game = old
            before = nil
        } else {
            game = FitGame(size: size, pieces: pieces)
            before = old
        }
        solved = defaults.integer(forKey: Self.key("solved", size, pieces))
        defaults.set(size, forKey: Self.gridSizeKey)
        defaults.set(pieces.rawValue, forKey: Self.piecesKey)
        save()
    }

    /// Whether closing the settings leaves the player with a new puzzle.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the puzzle from before.
    func undoChanges() {
        if let before { change(size: before.size, pieces: before.pieces) }
    }

    /// Settles on the new puzzle, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: FitSettings {
        get {
            var config = FitSettings()
            config.gridSize = gridSize
            config.pieces = pieces
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(size: newValue.gridSize, pieces: newValue.pieces)
        }
    }

    func startDrawing(at cell: Int) {
        change { $0.startDrawing(at: cell) }
    }

    func draw(to cell: Int) {
        change { $0.draw(to: cell) }
    }

    func stopDrawing() {
        // A single cell is only a tap.
        if game.drawing.count > 1, !game.isMatch { misses += 1 }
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
    private func change(_ body: (inout FitGame) -> Void) {
        var next = game
        body(&next)
        guard next != game else { return }
        if next.isSolved, !game.isSolved { solved += 1 }
        game = next
    }

    /// - Parameter samePuzzle: whether to clear the grid instead.
    func restart(samePuzzle: Bool = false) {
        game = samePuzzle ? game.restarted : FitGame(size: gridSize, pieces: pieces, after: game.piece)
        save()
    }

    private func save() {
        defaults.set(solved, forKey: Self.key("solved", gridSize, pieces))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", gridSize, pieces))
    }
}
