import SwiftUI

/// What the solver has to say about a game.
enum SolitaireAdvice: Equatable {
    case thinking
    /// With moves that win.
    case winnable([SolitaireMove])
    /// It can't be won, or no way was found if that isn't certain. `goBack` is how many moves to
    /// undo to get back to where it could be, if there's such a place.
    case stuck(isCertain: Bool, goBack: Int?)

    var isLost: Bool {
        if case .stuck(isCertain: true, _) = self { return true }
        return false
    }
}

/// Holds the current game. Each number of cards per draw, and each kind of deal, has its own
/// best time.
@MainActor
final class SolitaireStore: ObservableObject {
    @Published private(set) var game: SolitaireGame
    /// In seconds, or 0 if there isn't one yet.
    @Published private(set) var best: Int
    @Published private(set) var advice = SolitaireAdvice.thinking
    /// Goes up whenever the cards change.
    @Published private(set) var turn = 0

    /// The game from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: SolitaireGame?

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
        changed()
        best = defaults.integer(forKey: Self.key("best", drawCount, isWinnable))
        defaults.set(drawCount, forKey: Self.drawCountKey)
        defaults.set(!isWinnable, forKey: Self.anyDealKey)
        save()
    }

    /// Whether closing the settings leaves the player with a new game.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the game from before.
    func undoChanges() {
        if let before { change(drawCount: before.drawCount, isWinnable: before.isWinnable) }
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
        switch advice {
        case .winnable(let moves) where moves.first == move: changed(.winnable(Array(moves.dropFirst())))
        // Once it's lost, it stays lost.
        case .stuck(isCertain: true, let goBack): changed(.stuck(isCertain: true, goBack: goBack.map { $0 + 1 }))
        default: changed()
        }
        // A win in under a second still counts.
        if game.isWon { best = best == 0 ? max(1, game.seconds) : min(best, max(1, game.seconds)) }
        save()
    }

    func undo(_ count: Int = 1) {
        game.undo(count)
        changed()
        save()
    }

    private func changed(_ advice: SolitaireAdvice = .thinking) {
        self.advice = advice
        turn += 1
    }

    /// Works out whether the game can still be won, unless that's known. Stops if it's cancelled.
    func think() async {
        guard advice == .thinking, !game.isWon else { return }
        let (game, turn) = (game, turn)
        let work = Task.detached(priority: .userInitiated) { () -> SolitaireAdvice in
            let outlook = SolitaireSolver.outlook(of: game.table) { Task.isCancelled }
            if case .winnable(let moves) = outlook { return .winnable(moves) }
            return .stuck(isCertain: outlook == .lost, goBack: game.movesSinceWinnable { Task.isCancelled })
        }
        let advice = await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
        if !Task.isCancelled, turn == self.turn { self.advice = advice }
    }

    /// Called every second while the table is on screen.
    func tick() {
        game.tick()
        save()
    }

    /// - Parameter sameDeal: whether to play the same cards again.
    func restart(sameDeal: Bool = false) {
        game = sameDeal ? game.restarted : SolitaireGame(drawCount: drawCount, isWinnable: isWinnable)
        changed()
        save()
    }

    private func save() {
        defaults.set(best, forKey: Self.key("best", drawCount, isWinnable))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.key("game", drawCount, isWinnable))
    }
}
