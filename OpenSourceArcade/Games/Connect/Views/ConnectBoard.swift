import SwiftUI

/// The paths and dots of a puzzle, on empty cells.
struct ConnectBoard: View {
    let size: Int
    /// The two ends of each pair.
    let dots: [[Int]]
    let paths: [[Int]]
    /// The pairs that are joined, whose cells are colored in.
    let joined: Set<Int>
    let cellSize: CGFloat
    /// The colors repeat on big grids and look alike in Dark, so dots have numbers too.
    var showsNumbers = true
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<size, id: \.self) { _ in
                    HStack(spacing: 0) {
                        ForEach(0..<size, id: \.self) { _ in CellShape(color: theme.emptyCell, size: cellSize) }
                    }
                }
            }
            ForEach(paths.indices, id: \.self) { pair in
                if joined.contains(pair) {
                    ForEach(paths[pair], id: \.self) { cell in
                        CellShape(color: theme.pair(pair).opacity(0.25), size: cellSize)
                            .position(middle(cell))
                    }
                }
                Path { path in path.addLines(paths[pair].map(middle)) }
                    .stroke(theme.pair(pair), style: StrokeStyle(lineWidth: cellSize * 0.34, lineCap: .round, lineJoin: .round))
            }
            ForEach(dots.indices, id: \.self) { pair in
                ForEach(dots[pair], id: \.self) { cell in
                    dot(pair).position(middle(cell))
                }
            }
        }
        .frame(width: cellSize * CGFloat(size), height: cellSize * CGFloat(size))
    }

    private func dot(_ pair: Int) -> some View {
        let width = cellSize * 0.74
        return ZStack {
            // Hides the path under see-through dots.
            Circle().fill(theme.emptyCell).frame(width: width, height: width)
            BlockView(color: theme.pair(pair), size: width, isRound: true)
            if showsNumbers {
                Text("\(pair + 1)")
                    .font(.system(size: width * (pair < 9 ? 0.6 : 0.5), weight: .bold, design: .rounded))
                    .foregroundStyle(theme.blockStyle == .neon ? theme.pair(pair) : theme.background.opacity(0.8))
            }
        }
    }

    private func middle(_ cell: Int) -> CGPoint {
        CGPoint(x: (CGFloat(cell % size) + 0.5) * cellSize, y: (CGFloat(cell / size) + 0.5) * cellSize)
    }
}

private extension Theme {
    /// Lighter the second time around.
    func pair(_ index: Int) -> Color {
        index < blocks.count ? block(index) : block(index).lighter
    }
}

/// A small finished puzzle, for the home screen.
struct ConnectPicture: View {
    var body: some View {
        ConnectBoard(
            size: 3, dots: [[0, 4], [2, 6]], paths: [[0, 3, 4], [2, 5, 8, 7, 6]], joined: [], cellSize: 23, showsNumbers: false
        )
    }
}
