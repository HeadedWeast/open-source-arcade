import SwiftUI

/// A whole shape, as shown in the tray and while being dragged.
struct ShapeView: View {
    let shape: Shape
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(shape.cells, id: \.self) { cell in
                BlockView(color: theme.block(shape.color), size: cellSize)
                    .offset(x: CGFloat(cell.col) * cellSize, y: CGFloat(cell.row) * cellSize)
            }
        }
        .frame(
            width: CGFloat(shape.width) * cellSize,
            height: CGFloat(shape.height) * cellSize,
            alignment: .topLeading
        )
    }
}
