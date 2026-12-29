import SwiftUI

/// Holds the current game of Open Merge, and keeps it moving. Each container size and
/// style has its own best score.
@MainActor
final class MergeStore: ObservableObject {
    @Published private(set) var game: MergeGame
    @Published private(set) var best: Int
    /// The room for a video is shared by every game, so `video` isn't used here. See `config`.
    @Published private var current: MergeSettings

    /// The game from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    private var before: (settings: MergeSettings, game: MergeGame)?

    private let defaults: UserDefaults
    private static let settingsKey = "merge-settings"
    private static func gameKey(_ settings: MergeSettings) -> String {
        "merge-game-\(settings.size.rawValue)-\(settings.style.rawValue)"
    }
    private static func bestKey(_ settings: MergeSettings) -> String {
        "merge-best-\(settings.size.rawValue)-\(settings.style.rawValue)"
    }

    /// When the pieces last moved, and time that's passed since but wasn't a whole step.
    private var lastMoved: Date?
    private var leftover = 0.0
    /// Where to drop the next piece, if the player let go just before it was ready.
    private var early: Double?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Before there were settings, there was only one game.
        for (old, new) in [("merge-game", Self.gameKey(.init())), ("merge-best", Self.bestKey(.init()))] {
            guard let value = defaults.object(forKey: old) else { continue }
            if defaults.object(forKey: new) == nil { defaults.set(value, forKey: new) }
            defaults.removeObject(forKey: old)
        }
        let settings = defaults.data(forKey: Self.settingsKey)
            .flatMap { try? JSONDecoder().decode(MergeSettings.self, from: $0) } ?? MergeSettings()
        current = settings
        (game, best) = Self.load(settings, from: defaults)
    }

    private static func load(_ settings: MergeSettings, from defaults: UserDefaults) -> (MergeGame, Int) {
        let game = defaults.data(forKey: gameKey(settings))
            .flatMap { try? JSONDecoder().decode(MergeGame.self, from: $0) } ?? MergeGame()
        return (game, max(game.score, defaults.integer(forKey: bestKey(settings))))
    }

    /// Changing how the game plays starts a new one. Changing how it looks doesn't.
    var settings: MergeSettings {
        get { current }
        set {
            guard newValue != current else { return }
            if !newValue.playsLike(current) {
                save()
                let old = before ?? (current, game)
                if newValue.playsLike(old.settings) {
                    game = old.game
                    before = nil
                } else {
                    game = MergeGame()
                    before = old
                }
                best = max(game.score, defaults.integer(forKey: Self.bestKey(newValue)))
                early = nil
                lastMoved = nil
            }
            current = newValue
            defaults.set(try? JSONEncoder().encode(newValue), forKey: Self.settingsKey)
            save()
        }
    }

    /// Settles on the new game, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: MergeSettings {
        get {
            var config = current
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            settings = newValue
        }
    }

    func drop(at x: Double) {
        guard game.canDrop else {
            early = x
            return
        }
        early = nil
        game.drop(at: x, in: current.world, style: current.style, best: best)
        lastMoved = nil
        save()
    }

    /// Moves the pieces up to this moment. Called for every frame while they're moving.
    func advance(to now: Date) {
        defer { lastMoved = now }
        guard let lastMoved else { return }
        // After a long gap, such as a phone call, it carries on from where it was.
        leftover += min(max(now.timeIntervalSince(lastMoved), 0), 0.05)
        guard leftover >= MergePhysics.step else { return }

        var game = game
        while leftover >= MergePhysics.step {
            game.step(in: current.world)
            leftover -= MergePhysics.step
        }
        let isFinished = game.isOver || game.isStill
        self.game = game
        if game.score > best { best = game.score }
        if isFinished { save() }
        if let early, game.canDrop { drop(at: early) }
    }

    func restart() {
        game = MergeGame()
        lastMoved = nil
        early = nil
        save()
    }

    func save() {
        defaults.set(best, forKey: Self.bestKey(current))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.gameKey(current))
    }
}
