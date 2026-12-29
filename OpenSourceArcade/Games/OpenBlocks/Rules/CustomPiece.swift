import Foundation

/// A piece the player drew in the piece builder.
struct CustomPiece: Identifiable, Equatable, Codable {
    /// The most blocks a piece can be across or down, so it fits in the tray.
    static let maxLength = 5

    let id: UUID
    let shape: Shape
    /// Whether it's dealt rotated and mirrored too, or only as drawn.
    let anyDirection: Bool

    /// Moves the drawn cells to the top-left corner, wherever they were drawn.
    /// - Returns: `nil` if nothing was drawn, or it's too big.
    init?(id: UUID = UUID(), cells: Set<Cell>, color: Int, anyDirection: Bool) {
        guard let top = cells.map(\.row).min(), let left = cells.map(\.col).min() else { return nil }
        let shape = Shape(
            cells: cells.map { Cell(row: $0.row - top, col: $0.col - left) }, color: color
        )
        guard shape.width <= Self.maxLength, shape.height <= Self.maxLength else { return nil }
        self.id = id
        self.shape = shape
        self.anyDirection = anyDirection
    }

    var orientations: [Shape] { anyDirection ? shape.orientations : [shape] }
}
