import SwiftUI

/// Holds the current game. Each grid size and deal style keeps its own saved game
/// and best score.
@MainActor
final class BlocksStore: ObservableObject {
    @Published private(set) var game: GameState {
        didSet { fullBoard = nil }
    }
    /// The board with the last shape on it but its full lines not cleared yet.
    /// It's shown for a moment, so the shape is seen landing.
    @Published private(set) var fullBoard: Board?
    @Published private(set) var best: Int
    /// Used on every grid size, from the next deal.
    @Published private(set) var options: DealOptions
    /// Counts of moves and line clears, used to trigger haptics.
    @Published private(set) var moves = 0
    @Published private(set) var clears = 0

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

    /// Changing this saves the current game and picks up the one on the new grid.
    var gridSize: Int {
        get { game.board.size }
        set {
            guard newValue != gridSize, Board.sizes.contains(newValue) else { return }
            save()
            (game, best) = Self.load(size: newValue, options: options, from: defaults)
            defaults.set(newValue, forKey: Self.gridSizeKey)
        }
    }

    /// Changing this deals again if the game hasn't started. Otherwise it waits
    /// for the next deal, so it can't be used to swap pieces that don't fit.
    var pieceCount: Int {
        get { options.pieceCount }
        set {
            guard newValue != pieceCount, DealOptions.pieceCounts.contains(newValue) else { return }
            options.pieceCount = newValue
            defaults.set(newValue, forKey: Self.pieceCountKey)
            if game.score == 0 { restart() }
        }
    }

    /// Like `gridSize`, changing this saves the current game and picks up the other one.
    var dealStyle: DealStyle {
        get { options.style }
        set {
            guard newValue != dealStyle else { return }
            save()
            options.style = newValue
            defaults.set(newValue.rawValue, forKey: Self.dealStyleKey)
            (game, best) = Self.load(size: gridSize, options: options, from: defaults)
        }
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
            options.custom = newValue.customPieces
            saveCustomPieces()
            defaults.set(newValue.dragSpeed, forKey: DragLayout.speedKey)
            defaults.set(newValue.video.rawValue, forKey: VideoSpace.settingKey)
            dealStyle = newValue.dealStyle
            gridSize = newValue.gridSize
            pieceCount = newValue.pieceCount
        }
    }

    func place(slot: Int, at cell: Cell) {
        var board = game.board
        if let shape = game.tray[slot], let cells = board.cells(for: shape, at: cell) {
            board.fill(cells, color: shape.color)
        }
        var options = options
        options.best = best
        guard let lines = game.place(slot: slot, at: cell, options: options) else { return }
        if lines > 0 { fullBoard = board }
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
        save()
    }

    /// Adds a piece, or replaces the one with the same ID. It joins the next deal.
    func savePiece(_ piece: CustomPiece) {
        if let index = options.custom.firstIndex(where: { $0.id == piece.id }) {
            options.custom[index] = piece
        } else {
            options.custom.append(piece)
        }
        saveCustomPieces()
    }

    func deletePiece(id: UUID) {
        options.custom.removeAll { $0.id == id }
        saveCustomPieces()
    }

    private func saveCustomPieces() {
        defaults.set(try? JSONEncoder().encode(options.custom), forKey: Self.customPiecesKey)
    }

    private func save() {
        defaults.set(best, forKey: Self.bestKey(gridSize, dealStyle))
        defaults.set(try? JSONEncoder().encode(game), forKey: Self.gameKey(gridSize, dealStyle))
    }
}
