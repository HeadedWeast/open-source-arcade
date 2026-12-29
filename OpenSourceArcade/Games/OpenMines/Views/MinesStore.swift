import SwiftUI

/// Holds the current board. Each grid size, number of mines and guessing setting has its own
/// best time.
@MainActor
final class MinesStore: ObservableObject {
    @Published private(set) var game: MinesGame
    /// In seconds, or 0 if there isn't one yet.
    @Published private(set) var best: Int
    /// Goes up whenever a different board is shown.
    @Published private(set) var games = 0

    /// The board from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: MinesGame?

    private let defaults: UserDefaults
    private static let gridSizeKey = "mines-gridSize"
    private static let amountKey = "mines-amount"
    private static let guessingKey = "mines-guessing"
    private static func key(_ name: String, _ game: MinesGame) -> String {
        "mines-\(name)-\(game.size)-\(game.amount.rawValue)-\(game.noGuessing ? "logic" : "guessing")"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let size = defaults.integer(forKey: Self.gridSizeKey)
        let new = MinesGame(
            size: MinesGame.sizes.contains(size) ? size : MinesGame.defaultSize,
            amount: defaults.string(forKey: Self.amountKey).flatMap(MineAmount.init) ?? .normal,
            noGuessing: !defaults.bool(forKey: Self.guessingKey)
        )
        game = defaults.data(forKey: Self.key("game", new))
            .flatMap { try? JSONDecoder().decode(MinesGame.self, from: $0) } ?? new
        best = defaults.integer(forKey: Self.key("best", new))
    }

    var gridSize: Int {
        get { game.size }
        set { change(to: MinesGame(size: newValue, amount: amount, noGuessing: noGuessing)) }
    }

    var amount: MineAmount {
        get { game.amount }
        set { change(to: MinesGame(size: gridSize, amount: newValue, noGuessing: noGuessing)) }
    }

    var noGuessing: Bool {
        get { game.noGuessing }
        set { change(to: MinesGame(size: gridSize, amount: amount, noGuessing: newValue)) }
    }

    /// Changing how the game plays starts a new board.
    private func change(to new: MinesGame) {
        guard Self.key("game", new) != Self.key("game", game), MinesGame.sizes.contains(new.size) else { return }
        save()
        let old = before ?? game
        if Self.key("game", new) == Self.key("game", old) {
            game = old
            before = nil
        } else {
            game = new
            before = old
        }
        games += 1
        best = defaults.integer(forKey: Self.key("best", game))
        defaults.set(game.size, forKey: Self.gridSizeKey)
        defaults.set(game.amount.rawValue, forKey: Self.amountKey)
        defaults.set(!game.noGuessing, forKey: Self.guessingKey)
        save()
    }

    /// Whether closing the settings leaves the player with a new board.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the board from before.
    func undoChanges() {
        if let before { change(to: before) }
    }

    /// Settles on the new board, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: MinesSettings {
        get {
            var config = MinesSettings()
            config.gridSize = gridSize
            config.amount = amount
            config.noGuessing = noGuessing
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(to: MinesGame(size: newValue.gridSize, amount: newValue.amount, noGuessing: newValue.noGuessing))
        }
    }

    func open(_ tile: Int) {
        guard game.open(tile) else { return }
        // A win in under a second still counts.
        if game.isWon { best = best == 0 ? max(1, game.seconds) : min(best, max(1, game.seconds)) }
        save()
    }

    func toggleFlag(_ tile: Int) {
        guard game.toggleFlag(tile) else { return }
        save()
    }

    /// Called every second while the board is on screen.
    func tick() {
        game.tick()
        save()
    }

    func restart() {
        game = MinesGame(size: gridSize, amount: amount, noGuessing: noGuessing)
        games += 1
        save()
    }

    private func save() {
        defaults.set(best, forKey: Self.key("best", game))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", game))
    }
}
