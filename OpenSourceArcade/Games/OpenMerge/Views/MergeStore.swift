import SwiftUI

/// Holds the current game of Open Merge, and keeps it moving.
@MainActor
final class MergeStore: ObservableObject {
    @Published private(set) var game: MergeGame
    @Published private(set) var best: Int

    private let defaults: UserDefaults
    private static let gameKey = "merge-game"
    private static let bestKey = "merge-best"
    /// When the pieces last moved, and time that's passed since but wasn't a whole step.
    private var lastMoved: Date?
    private var leftover = 0.0
    /// Where to drop the next piece, if the player let go just before it was ready.
    private var early: Double?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let game = defaults.data(forKey: Self.gameKey)
            .flatMap { try? JSONDecoder().decode(MergeGame.self, from: $0) } ?? MergeGame()
        self.game = game
        best = max(game.score, defaults.integer(forKey: Self.bestKey))
    }

    func drop(at x: Double) {
        guard game.canDrop else {
            early = x
            return
        }
        early = nil
        game.drop(at: x)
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
            game.step()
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
        defaults.set(best, forKey: Self.bestKey)
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.gameKey)
    }
}
