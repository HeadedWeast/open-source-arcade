import SwiftUI

/// Holds the current game. Each grid size and deal style has its own best score.
@MainActor
final class BlocksStore: ObservableObject {
    @Published private(set) var game: GameState {
        didSet { fullBoard = nil }
    }
    /// The board with the last shape on it but its full lines not cleared yet.
    /// It's shown for a moment, so the shape is seen landing.
    @Published private(set) var fullBoard: Board?
    @Published private(set) var best: Int
    @Published private(set) var options: DealOptions
    /// Counts of moves and line clears, used to trigger haptics.
    @Published private(set) var moves = 0
    @Published private(set) var clears = 0
    /// Goes up with each new set of shapes, so a new one is never taken for the one that was in
    /// its slot before.
    @Published private(set) var deals = 0

    /// The game from before its settings were changed. It comes back if they're changed back
    /// before the settings are closed.
    @Published private var before: (size: Int, options: DealOptions, game: GameState)?

    private let defaults: UserDefaults
    // Every game's saved data starts with its own name, so games can't mix theirs up.
    private static let gridSizeKey = "blocks-gridSize"
    private static let customPiecesKey = "blocks-customPieces"
    private static let pieceCountKey = "blocks-pieceCount"
    private static let dealStyleKey = "blocks-dealStyle"
    private static func gameKey(_ size: Int, _ style: DealStyle) -> String { "blocks-game-\(size)-\(style.rawValue)" }
    private static func bestKey(_ size: Int, _ style: DealStyle) -> String { "blocks-best-\(size)-\(style.rawValue)" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.integer(forKey: Self.gridSizeKey)
        let size = Board.sizes.contains(saved) ? saved : Board.defaultSize
        var options = DealOptions()
        options.custom = defaults.data(forKey: Self.customPiecesKey)
            .flatMap { try? JSONDecoder().decode([CustomPiece].self, from: $0) } ?? []
        let count = defaults.integer(forKey: Self.pieceCountKey)
        if DealOptions.pieceCounts.contains(count) { options.pieceCount = count }
        options.style = defaults.string(forKey: Self.dealStyleKey).flatMap(DealStyle.init) ?? .random
        self.options = options
        (game, best) = Self.load(size: size, options: options, from: defaults)
    }

    private static func load(size: Int, options: DealOptions, from defaults: UserDefaults) -> (GameState, Int) {
        let game = defaults.data(forKey: gameKey(size, options.style))
            .flatMap { try? JSONDecoder().decode(GameState.self, from: $0) }
            ?? GameState(size: size, options: options)
        return (game, max(game.score, defaults.integer(forKey: bestKey(size, options.style))))
    }

    var gridSize: Int {
        get { game.board.size }
        set { change(size: newValue, options) }
    }

    var pieceCount: Int {
        get { options.pieceCount }
        set {
            var options = options
            options.pieceCount = newValue
            change(size: gridSize, options)
        }
    }

    var dealStyle: DealStyle {
        get { options.style }
        set {
            var options = options
            options.style = newValue
            change(size: gridSize, options)
        }
    }

    /// Changing how the game plays starts a new one.
    private func change(size: Int, _ newOptions: DealOptions) {
        guard size != gridSize || newOptions != options,
              Board.sizes.contains(size), DealOptions.pieceCounts.contains(newOptions.pieceCount) else { return }
        save()
        let old = before ?? (gridSize, options, game)
        options = newOptions
        if old.size == size, old.options == newOptions {
            game = old.game
            before = nil
        } else {
            game = GameState(size: size, options: newOptions)
            before = old
        }
        deals += 1
        best = max(game.score, defaults.integer(forKey: Self.bestKey(size, newOptions.style)))
        defaults.set(size, forKey: Self.gridSizeKey)
        defaults.set(newOptions.pieceCount, forKey: Self.pieceCountKey)
        defaults.set(newOptions.style.rawValue, forKey: Self.dealStyleKey)
        defaults.set(try? JSONEncoder().encode(newOptions.custom), forKey: Self.customPiecesKey)
        save()
    }

    /// Whether closing the settings leaves the player with a new game.
    var isRestarting: Bool { before != nil }

    /// Changes the settings back, which brings back the game from before.
    func undoChanges() {
        if let before { change(size: before.size, before.options) }
    }

    /// Settles on the new game, if the settings were changed.
    func settingsClosed() {
        before = nil
    }

    /// Everything that's saved in a config.
    var config: BlocksSettings {
        get {
            var config = BlocksSettings()
            config.gridSize = gridSize
            config.pieceCount = pieceCount
            config.dealStyle = dealStyle
            config.customPieces = options.custom
            config.dragSpeed = defaults.object(forKey: DragLayout.speedKey) as? Double ?? DragLayout.defaultSpeed
            config.video = defaults.string(forKey: VideoSpace.settingKey).flatMap(VideoSpace.init) ?? .wide
            return config
        }
        set {
            defaults.set(newValue.dragSpeed, forKey: DragLayout.speedKey)
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            change(size: newValue.gridSize, DealOptions(
                pieceCount: newValue.pieceCount, custom: newValue.customPieces, style: newValue.dealStyle
            ))
        }
    }

    func place(slot: Int, at cell: Cell) {
        var board = game.board
        if let shape = game.tray[slot], let cells = board.cells(for: shape, at: cell) {
            board.fill(cells, color: shape.color)
        }
        let isLast = game.tray.filter { $0 != nil }.count == 1
        var options = options
        options.best = best
        guard let lines = game.place(slot: slot, at: cell, options: options) else { return }
        if lines > 0 { fullBoard = board }
        if isLast { deals += 1 }
        moves += 1
        if lines > 0 { clears += 1 }
        best = max(best, game.score)
        save()
    }

    /// Shows the board as it is, with full lines gone.
    func clearFullLines() {
        fullBoard = nil
    }

    func restart() {
        game = GameState(size: gridSize, options: options)
        deals += 1
        save()
    }

    /// Adds a piece, or replaces the one with the same ID.
    func savePiece(_ piece: CustomPiece) {
        var options = options
        if let index = options.custom.firstIndex(where: { $0.id == piece.id }) {
            options.custom[index] = piece
        } else {
            options.custom.append(piece)
        }
        change(size: gridSize, options)
    }

    func deletePiece(id: UUID) {
        var options = options
        options.custom.removeAll { $0.id == id }
        change(size: gridSize, options)
    }

    private func save() {
        defaults.set(best, forKey: Self.bestKey(gridSize, dealStyle))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.gameKey(gridSize, dealStyle))
    }
}
