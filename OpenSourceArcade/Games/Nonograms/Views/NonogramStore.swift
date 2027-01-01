import SwiftUI

/// Holds the current puzzle. Each puzzle keeps its own progress.
@MainActor
final class NonogramStore: ObservableObject {
    @Published private(set) var game: NonogramGame
    /// The IDs of the pictures that were ever finished.
    @Published private(set) var solved: Set<String>
    /// Puzzles the player drew or imported, with the oldest first.
    @Published private(set) var drawings: [NonogramDrawing]
    /// The IDs of the drawings that can be played, as checking takes a moment.
    private var ready: Set<UUID>
    /// What a finger leaves on the board.
    @Published var tool = NonogramGame.Mark.filled
    /// Goes up each time a puzzle is finished.
    @Published private(set) var wins = 0

    private let defaults: UserDefaults
    private static let currentKey = "nonograms-current"
    private static let solvedKey = "nonograms-solved"
    private static let drawingsKey = "nonograms-drawings"
    static let crossesOffKey = "nonograms-crossesOff"
    private static func gameKey(_ picture: NonogramPicture) -> String { "nonograms-game-\(picture.id)" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let drawings = defaults.data(forKey: Self.drawingsKey)
            .flatMap { try? JSONDecoder().decode([NonogramDrawing].self, from: $0) } ?? []
        self.drawings = drawings
        let playable = drawings.filter(\.isReady)
        ready = Set(playable.map(\.id))
        let current = defaults.string(forKey: Self.currentKey)
        let picture = (NonogramPicture.all + playable.map(\.picture)).first { $0.id == current } ?? NonogramPicture.all[0]
        game = Self.load(picture, from: defaults)
        solved = Set(defaults.stringArray(forKey: Self.solvedKey) ?? [])
    }

    private static func load(_ picture: NonogramPicture, from defaults: UserDefaults) -> NonogramGame {
        let game = defaults.data(forKey: gameKey(picture)).flatMap { try? JSONDecoder().decode(NonogramGame.self, from: $0) }
        guard let game, game.picture == picture else { return NonogramGame(picture) }
        return game
    }

    /// The drawing that's being played, if it's one of those.
    private var current: NonogramDrawing? { drawings.first { $0.id.uuidString == game.picture.id } }

    var isDrawing: Bool { current != nil }

    /// Counts from one. Drawings have numbers of their own.
    var number: Int {
        current.map(number) ?? (NonogramPicture.all.firstIndex(of: game.picture) ?? 0) + 1
    }

    func number(of drawing: NonogramDrawing) -> Int { (drawings.firstIndex { $0.id == drawing.id } ?? 0) + 1 }

    /// How many of the app's own puzzles are solved.
    var solvedCount: Int { NonogramPicture.all.filter(isSolved).count }

    func isSolved(_ picture: NonogramPicture) -> Bool { solved.contains(picture.id) }

    func isReady(_ drawing: NonogramDrawing) -> Bool { ready.contains(drawing.id) }

    func isStarted(_ picture: NonogramPicture) -> Bool { defaults.data(forKey: Self.gameKey(picture)) != nil }

    func open(_ picture: NonogramPicture) {
        game.endStroke()
        save()
        show(picture)
    }

    private func show(_ picture: NonogramPicture) {
        game = Self.load(picture, from: defaults)
        tool = .filled
        defaults.set(picture.id, forKey: Self.currentKey)
    }

    // MARK: Drawings

    /// Adds a drawing, or replaces the one with the same ID.
    func save(_ drawing: NonogramDrawing) {
        let old = drawings.first { $0.id == drawing.id }
        // Someone else's is only changed once it's been seen, so it's the player's own from here.
        if let index = drawings.firstIndex(where: { $0.id == drawing.id }) {
            drawings[index] = drawing
        } else {
            drawings.append(drawing)
        }
        if drawing.isReady { ready.insert(drawing.id) } else { ready.remove(drawing.id) }
        // A new picture is a new puzzle, but a new name isn't.
        if let old, old.cells != drawing.cells { forget(drawing) }
        if old != nil, game.picture.id == drawing.picture.id {
            if old?.cells == drawing.cells {
                // The old name is saved with the progress.
                game = game.renamed(drawing.name)
                save()
            } else {
                show(isReady(drawing) ? drawing.picture : fallback)
            }
        } else if old?.cells == drawing.cells, isStarted(drawing.picture), let old {
            let game = Self.load(old.picture, from: defaults).renamed(drawing.name)
            defaults.set(try? JSONEncoder().encode(game), forKey: Self.gameKey(drawing.picture))
        }
        saveDrawings()
    }

    /// Adds someone else's drawing, unless it's here already.
    /// - Returns: the one that's in the list.
    func add(_ drawing: NonogramDrawing) -> NonogramDrawing {
        if let same = drawings.first(where: { $0.cells == drawing.cells }) { return same }
        save(drawing)
        return drawing
    }

    func delete(_ drawing: NonogramDrawing) {
        let isOpen = game.picture.id == drawing.picture.id
        drawings.removeAll { $0.id == drawing.id }
        ready.remove(drawing.id)
        forget(drawing)
        if isOpen { show(fallback) }
        saveDrawings()
    }

    private var fallback: NonogramPicture { NonogramPicture.all.first { !isSolved($0) } ?? NonogramPicture.all[0] }

    private func forget(_ drawing: NonogramDrawing) {
        solved.remove(drawing.picture.id)
        defaults.removeObject(forKey: Self.gameKey(drawing.picture))
        defaults.set(solved.sorted(), forKey: Self.solvedKey)
    }

    private func saveDrawings() {
        defaults.set(try? JSONEncoder().encode(drawings), forKey: Self.drawingsKey)
    }

    // MARK: Playing

    /// The next one that was never solved, going back to the start after the last. It's `nil` if
    /// they all were. After a drawing comes another drawing.
    var next: NonogramPicture? {
        // Ones that can't be played yet still count, to keep the numbers right.
        let all = isDrawing ? drawings.map(\.picture) : NonogramPicture.all
        return (all[number...] + all[..<number]).first { picture in
            !isSolved(picture) && (!isDrawing || ready.contains { $0.uuidString == picture.id })
        }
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
            solved.insert(game.picture.id)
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
