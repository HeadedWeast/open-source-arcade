import SwiftUI

/// The cells to fill, with the pieces on them. Walls are left out.
struct FitBoard: View {
    let size: Int
    let open: Set<Int>
    let placed: [FitGame.Placed]
    /// The piece that's being drawn, and whether it's one that's left.
    var drawing: [Int] = []
    var isMatch = false
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(open.sorted(), id: \.self) { cell in
                CellShape(color: theme.emptyCell, size: cellSize).position(middle(cell))
            }
            ForEach(placed, id: \.cells) { piece in
                FitPieceView(cells: piece.cells.map(place), color: theme.block(piece.color), cellSize: cellSize)
                    .transition(Motion.isMinimal ? .identity : .opacity)
            }
            if !drawing.isEmpty {
                FitPieceView(cells: drawing.map(place), color: theme.text.opacity(isMatch ? 0.7 : 0.3), cellSize: cellSize)
            }
        }
        .frame(width: cellSize * CGFloat(size), height: cellSize * CGFloat(size), alignment: .topLeading)
    }

    private func place(_ cell: Int) -> Cell { Cell(row: cell / size, col: cell % size) }

    private func middle(_ cell: Int) -> CGPoint {
        CGPoint(x: (CGFloat(cell % size) + 0.5) * cellSize, y: (CGFloat(cell / size) + 0.5) * cellSize)
    }
}

/// One piece in a single outline, so that it's clear where it ends.
struct FitPieceView: View {
    let cells: [Cell]
    let color: Color
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        let outline = outline
        if theme.blockStyle == .neon {
            outline.fill(color.opacity(0.28))
            outline.stroke(color, lineWidth: cellSize * 0.07)
        } else {
            outline.fill(color.gradient)
            outline.stroke(.black.opacity(0.18), lineWidth: 1)
        }
    }

    private var outline: Path {
        let gap = cellSize * 0.06
        let filled = Set(cells)
        // Blocks with sharp corners are still told apart by the gap.
        let radius = cellSize * theme.blockStyle.cornerRadius
        return cells.reduce(Path()) { path, cell in
            let frame = CGRect(x: CGFloat(cell.col) * cellSize, y: CGFloat(cell.row) * cellSize, width: cellSize, height: cellSize)
                .insetBy(dx: gap, dy: gap)
            var path = path.union(Path(roundedRect: frame, cornerRadius: radius, style: .continuous))
            let right = filled.contains(Cell(row: cell.row, col: cell.col + 1))
            let down = filled.contains(Cell(row: cell.row + 1, col: cell.col))
            if right { path = path.union(Path(frame.offsetBy(dx: cellSize / 2, dy: 0))) }
            if down { path = path.union(Path(frame.offsetBy(dx: 0, dy: cellSize / 2))) }
            if right, down, filled.contains(Cell(row: cell.row + 1, col: cell.col + 1)) {
                path = path.union(Path(frame.offsetBy(dx: cellSize / 2, dy: cellSize / 2)))
            }
            return path
        }
    }
}

/// The pieces that are left, with how many there are of each.
struct FitTray: View {
    let game: FitGame
    let columns: Int
    @Environment(\.theme) private var theme

    var body: some View {
        let drawn = game.drawnKind
        VStack(spacing: 4) {
            ForEach(Array(stride(from: 0, to: game.kinds.count, by: columns)), id: \.self) { start in
                HStack(spacing: 0) {
                    ForEach(start..<min(start + columns, game.kinds.count), id: \.self) { kind in
                        item(kind, isDrawn: kind == drawn)
                    }
                    // Keeps the last row in line with the ones above it.
                    if start > 0 {
                        ForEach(game.kinds.count..<max(start + columns, game.kinds.count), id: \.self) { _ in
                            Color.clear.frame(maxWidth: 76, maxHeight: 1)
                        }
                    }
                }
            }
        }
    }

    private func item(_ kind: Int, isDrawn: Bool) -> some View {
        let shape = game.kinds[kind], left = game.remaining(kind)
        let cellSize: CGFloat = 8
        return VStack(spacing: 3) {
            ZStack(alignment: .topLeading) {
                FitPieceView(cells: shape.cells, color: theme.text, cellSize: cellSize)
            }
            .frame(width: cellSize * CGFloat(shape.width), height: cellSize * CGFloat(shape.height), alignment: .topLeading)
            .frame(height: cellSize * 3)
            Text("×\(left)")
                .font(.system(.footnote, design: .rounded).bold())
                .monospacedDigit()
        }
        .frame(maxWidth: 76)
        .padding(.vertical, 4)
        .background(isDrawn ? theme.board : .clear, in: .rect(cornerRadius: 10))
        .opacity(left > 0 ? 1 : 0.25)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Piece with \(shape.cells.count) squares, \(left) left")
    }
}

/// A small finished puzzle, for the home screen.
struct FitPicture: View {
    var body: some View {
        FitBoard(
            size: 3, open: Set(0..<9).subtracting([2]),
            placed: [
                .init(cells: [0, 1, 4], kind: 0, color: 0), .init(cells: [3, 6], kind: 1, color: 1),
                .init(cells: [5, 7, 8], kind: 0, color: 5),
            ],
            cellSize: 23
        )
    }
}
