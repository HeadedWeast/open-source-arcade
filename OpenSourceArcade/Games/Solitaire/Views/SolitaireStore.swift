import SwiftUI

/// Holds the current game. Each number of cards per draw, and each kind of deal, has its own
/// best time.
@MainActor
final class SolitaireStore: ObservableObject {
    @Published private(set) var game: SolitaireGame
    /// In seconds, or 0 if there isn't one yet.
    @Published private(set) var best: Int

    /// The game from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    private var before: SolitaireGame?

    private let defaults: UserDefaults
    private static let drawCountKey = "solitaire-drawCount"
    private static let anyDealKey = "solitaire-anyDeal"
    private static func key(_ name: String, _ drawCount: Int, _ isWinnable: Bool) -> String {
        "solitaire-\(name)-\(drawCount)-\(isWinnable ? "winnable" : "any")"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.drawCountKey)
        let drawCount = SolitaireGame.drawCounts.contains(saved) ? saved : 1
        let isWinnable = !defaults.bool(forKey: Self.anyDealKey)
        game = defaults.data(forKey: Self.key("game", drawCount, isWinnable))
            .flatMap { try? JSONDecoder().decode(SolitaireGame.self, from: $0) }
            ?? SolitaireGame(drawCount: drawCount, isWinnable: isWinnable)
        best = defaults.integer(forKey: Self.key("best", drawCount, isWinnable))
    }

    var drawCount: Int {
        get { game.drawCount }
        set { change(drawCount: newValue, isWinnable: isWinnable) }
    }

    var isWinnable: Bool {
        get { game.isWinnable }
        set { change(drawCount: drawCount, isWinnable: newValue) }
    }

    /// Changing how the game plays starts a new one.
    private func change(drawCount: Int, isWinnable: Bool) {
        guard drawCount != game.drawCount || isWinnable != game.isWinnable,
              SolitaireGame.drawCounts.contains(drawCount) else { return }
        save()
        let old = before ?? game
        if old.drawCount == drawCount, old.isWinnable == isWinnable {
            game = old
            before = nil
        } else {
            game = SolitaireGame(drawCount: drawCount, isWinnable: isWinnable)
            before = old
        }
        best = defaults.integer(forKey: Self.key("best", drawCount, isWinnable))
        defaults.set(drawCount, forKey: Self.drawCountKey)
        defaults.set(!isWinnable, forKey: Self.anyDealKey)
        save()
    }

    /// Settles on the new game, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: SolitaireSettings {
        get {
            var config = SolitaireSettings()
            config.drawCount = drawCount
            config.isWinnable = isWinnable
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(drawCount: newValue.drawCount, isWinnable: newValue.isWinnable)
        }
    }

    func make(_ move: SolitaireMove) {
        guard game.make(move) else { return }
        // A win in under a second still counts.
        if game.isWon { best = best == 0 ? max(1, game.seconds) : min(best, max(1, game.seconds)) }
        save()
    }

    func undo() {
        game.undo()
        save()
    }

    /// Called every second while the table is on screen.
    func tick() {
        game.tick()
        save()
    }

    /// - Parameter sameDeal: whether to play the same cards again.
    func restart(sameDeal: Bool = false) {
        game = sameDeal ? game.restarted : SolitaireGame(drawCount: drawCount, isWinnable: isWinnable)
        save()
    }

    private func save() {
        defaults.set(best, forKey: Self.key("best", drawCount, isWinnable))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", drawCount, isWinnable))
    }
}
