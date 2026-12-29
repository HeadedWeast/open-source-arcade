import SwiftUI

/// Holds the current game of Merge, and keeps it moving. Each container size and
/// style has its own best score.
@MainActor
final class MergeStore: ObservableObject {
    @Published private(set) var game: MergeGame
    @Published private(set) var best: Int
    /// The room for a video is shared by every game, so `video` isn't used here. See `config`.
    @Published private var current: MergeSettings

    /// The game from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: (settings: MergeSettings, game: MergeGame)?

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
    /// Where to drop the next pieces, if the player let go before they were ready.
    private var early: [Double] = []
    /// The most drops to remember with minimal animations. Otherwise it's only the last one.
    private static let mostEarly = 8

    /// Whether pieces drop as fast as the player taps.
    private var isQuick: Bool { defaults.bool(forKey: Motion.settingKey) }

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
                early = []
                lastMoved = nil
            }
            current = newValue
            defaults.set(try? JSONEncoder().encode(newValue), forKey: Self.settingsKey)
            save()
        }
    }

    /// Whether closing the settings leaves the player with a new game.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the game from before.
    func undoChanges() {
        guard let old = before?.settings else { return }
        // Keeps changes to how it looks.
        var new = current
        (new.size, new.style) = (old.size, old.style)
        (new.rigidity, new.bounce, new.gravity) = (old.rigidity, old.bounce, old.gravity)
        settings = new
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
        let wasStill = game.isStill
        early = isQuick ? Array((early + [x]).prefix(Self.mostEarly)) : [x]
        guard dropEarly() else { return }
        // Nothing may have been moving, so the time since then doesn't count.
        if wasStill { lastMoved = nil }
        save()
    }

    /// Drops as many of the pieces that the player has let go of as it can, in order.
    /// - Returns: whether any were dropped.
    @discardableResult
    private func dropEarly() -> Bool {
        var hasDropped = false
        while let x = early.first,
              game.drop(at: x, in: current.world, style: current.style, best: best, quickly: isQuick) {
            early.removeFirst()
            hasDropped = true
        }
        return hasDropped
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
        if dropEarly() || isFinished { save() }
    }

    func restart() {
        game = MergeGame()
        lastMoved = nil
        early = []
        save()
    }

    func save() {
        defaults.set(best, forKey: Self.bestKey(current))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.gameKey(current))
    }
}
