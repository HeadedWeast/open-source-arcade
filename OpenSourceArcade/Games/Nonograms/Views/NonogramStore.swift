import SwiftUI

/// Holds the current puzzle. Each puzzle keeps its own progress.
@MainActor
final class NonogramStore: ObservableObject {
    @Published private(set) var game: NonogramGame
    /// The names of the pictures that were ever finished.
    @Published private(set) var solved: Set<String>
    /// What a finger leaves on the board.
    @Published var tool = NonogramGame.Mark.filled
    /// Goes up each time a puzzle is finished.
    @Published private(set) var wins = 0

    private let defaults: UserDefaults
    private static let currentKey = "nonograms-current"
    private static let solvedKey = "nonograms-solved"
    static let crossesOffKey = "nonograms-crossesOff"
    private static func gameKey(_ picture: NonogramPicture) -> String { "nonograms-game-\(picture.name)" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let name = defaults.string(forKey: Self.currentKey)
        let picture = NonogramPicture.all.first { $0.name == name } ?? NonogramPicture.all[0]
        game = Self.load(picture, from: defaults)
        solved = Set(defaults.stringArray(forKey: Self.solvedKey) ?? [])
    }

    private static func load(_ picture: NonogramPicture, from defaults: UserDefaults) -> NonogramGame {
        defaults.data(forKey: gameKey(picture)).flatMap { try? JSONDecoder().decode(NonogramGame.self, from: $0) }
            ?? NonogramGame(picture)
    }

    /// Counts from one.
    var number: Int { (NonogramPicture.all.firstIndex(of: game.picture) ?? 0) + 1 }

    func isSolved(_ picture: NonogramPicture) -> Bool { solved.contains(picture.name) }

    func isStarted(_ picture: NonogramPicture) -> Bool { defaults.data(forKey: Self.gameKey(picture)) != nil }

    func open(_ picture: NonogramPicture) {
        game.endStroke()
        save()
        game = Self.load(picture, from: defaults)
        tool = .filled
        defaults.set(picture.name, forKey: Self.currentKey)
    }

    /// The next one that was never solved, going back to the start after the last. It's `nil` if
    /// they all were.
    var next: NonogramPicture? {
        let all = NonogramPicture.all
        return (all[number...] + all[..<number]).first { !isSolved($0) }
    }

    func startStroke(at cell: Int) { change { $0.startStroke(at: cell, with: tool) } }

    func moveStroke(to cell: Int) { change { $0.moveStroke(to: cell) } }

    func endStroke() {
        change { $0.endStroke() }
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

    /// Starts the same puzzle again. It still counts as solved if it was.
    func clear() {
        game = NonogramGame(game.picture)
        tool = .filled
        save()
    }

    /// Only redraws if something changed, as a finger moves many times within a cell.
    private func change(_ body: (inout NonogramGame) -> Void) {
        var next = game
        body(&next)
        guard next != game else { return }
        let isWin = next.isSolved && !game.isSolved
        game = next
        if isWin {
            solved.insert(game.picture.name)
            wins += 1
            save()
        }
    }

    /// Everything that's saved in a config.
    var config: NonogramSettings {
        get {
            var config = NonogramSettings()
            config.crossesOff = defaults.object(forKey: Self.crossesOffKey) as? Bool ?? true
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.crossesOff, forKey: Self.crossesOffKey)
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
        }
    }

    private func save() {
        defaults.set(solved.sorted(), forKey: Self.solvedKey)
        // Only puzzles with something on them are in progress.
        defaults.set(game.isStarted ? try? JSONEncoder().encode(game) : nil, forKey: Self.gameKey(game.picture))
    }
}
