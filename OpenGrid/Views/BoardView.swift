import SwiftUI

struct BoardView: View {
    @Environment(\.theme) private var theme
    let board: Board
    let cellSize: CGFloat
    /// Where the dragged shape would land, and its color.
    var preview: Set<Cell> = []
    var previewColor: Color = .clear
    /// Cells that would be cleared by dropping the shape now.
    var clearing: Set<Cell> = []
    /// How far from its cells the last shape was let go. New blocks slide in from there.
    var landing: CGSize = .zero

    var body: some View {
        // Blocks are in a layer of their own, so they can slide over empty cells.
        ZStack {
            grid { _ in CellShape(color: theme.emptyCell, size: cellSize) }
            grid(content: block)
        }
        .background {
            RoundedRectangle(cornerRadius: 14)
                .fill(theme.board)
                .padding(-ScreenLayout.boardBorder)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Game board, \(board.size) by \(board.size)")
    }

    private func grid(@ViewBuilder content: @escaping (Cell) -> some View) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<board.size, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<board.size, id: \.self) { col in
                        ZStack { content(Cell(row: row, col: col)) }
                            .frame(width: cellSize, height: cellSize)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func block(_ cell: Cell) -> some View {
        if preview.contains(cell) {
            BlockView(color: previewColor, size: cellSize).opacity(0.45)
                .transition(.identity)
        }
        if let color = board[cell.row, cell.col] {
            BlockView(color: theme.block(color), size: cellSize)
                .transition(.asymmetric(
                    insertion: .offset(landing),
                    removal: .scale(scale: 0.2).combined(with: .opacity)
                ))
        }
        if clearing.contains(cell) {
            CellShape(color: theme.text, size: cellSize).opacity(0.4)
                .transition(.identity)
        }
    }
}
