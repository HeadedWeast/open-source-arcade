import Foundation

/// The settings of Open Blocks that a config holds.
struct BlocksSettings: GameSettings {
    static let gameID = "open-blocks"
    static let gameName = "Open Blocks"
    static let mostPieces = 100

    var gridSize = Board.defaultSize
    var pieceCount = DealOptions.defaultPieceCount
    var dealStyle = DealStyle.random
    var dragSpeed = DragLayout.defaultSpeed
    var video = VideoSpace.wide
    var customPieces: [CustomPiece] = []

    static var weast: BlocksSettings {
        var settings = BlocksSettings()
        settings.gridSize = 8
        settings.dealStyle = .startsEasy
        settings.dragSpeed = 0.45
        settings.video = .tallLeft
        let square = (0..<3).flatMap { row in (0..<3).map { Cell(row: row, col: $0) } }
        settings.customPieces = [CustomPiece(
            id: UUID(uuidString: "090B9D93-9470-44DC-80A8-CA467371CE99")!,
            cells: Set(square), color: 0, anyDirection: true
        )!]
        return settings
    }
}

extension BlocksSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let normal = BlocksSettings()
        gridSize = values.choice(.gridSize, default: normal.gridSize) { Board.sizes.contains($0) }
        pieceCount = values.choice(.pieceCount, default: normal.pieceCount) { DealOptions.pieceCounts.contains($0) }
        dealStyle = values.choice(.dealStyle, default: normal.dealStyle)
        dragSpeed = values.choice(.dragSpeed, default: normal.dragSpeed) { (0...1).contains($0) }
        video = values.choice(.video, default: normal.video)

        var ids = Set<UUID>()
        customPieces = values.choice(.customPieces, default: normal.customPieces)
            .prefix(Self.mostPieces)
            .compactMap(\.checked)
            .filter { ids.insert($0.id).inserted }
    }
}

private extension CustomPiece {
    /// The same piece, or `nil` if it isn't one the piece builder could have made.
    var checked: CustomPiece? {
        let inside = 0..<Self.maxLength
        guard (0..<100).contains(shape.color),
              shape.cells.allSatisfy({ inside.contains($0.row) && inside.contains($0.col) })
        else { return nil }
        return CustomPiece(id: id, cells: Set(shape.cells), color: shape.color, anyDirection: anyDirection)
    }
}
