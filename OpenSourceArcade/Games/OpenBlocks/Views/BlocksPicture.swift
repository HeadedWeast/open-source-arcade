import SwiftUI

/// A tiny board in the current theme's colors and blocks.
struct BlocksPicture: View {
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        // Block colors by position, with `nil` as an empty cell.
        let cells: [[Int?]] = [[5, nil, 6], [5, 0, nil], [3, 2, 4]]
        VStack(spacing: 0) {
            ForEach(cells.indices, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(cells[row].indices, id: \.self) { col in
                        if let color = cells[row][col] {
                            BlockView(color: theme.block(color), size: cellSize)
                        } else {
                            CellShape(color: theme.emptyCell, size: cellSize)
                        }
                    }
                }
            }
        }
        .fixedSize()
    }
}
