import SwiftUI

/// The squares, without the numbers around them.
struct NonogramBoard: View {
    let size: Int
    let marks: [NonogramGame.Mark?]
    /// Squares to show as crossed, though the player didn't.
    var crossedOff: Set<Int> = []
    /// Hides everything but the picture.
    var isSolved = false
    let color: Color
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<size, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<size, id: \.self) { col in square(row * size + col) }
                    }
                }
            }
            if !isSolved { guides.transition(.opacity) }
        }
        .frame(width: cellSize * CGFloat(size), height: cellSize * CGFloat(size))
    }

    @ViewBuilder
    private func square(_ cell: Int) -> some View {
        if marks[cell] == .filled {
            BlockView(color: color, size: cellSize)
        } else {
            CellShape(color: theme.emptyCell, size: cellSize)
                .overlay {
                    let isCrossed = marks[cell] == .crossed
                    if !isSolved, isCrossed || crossedOff.contains(cell) {
                        Image(systemName: "xmark")
                            .font(.system(size: cellSize * 0.5, weight: .bold))
                            .foregroundStyle(theme.text.opacity(isCrossed ? 0.6 : 0.3))
                    }
                }
        }
    }

    /// Lines that make it easier to count squares.
    private var guides: some View {
        let step = size % 5 == 0 ? 5 : 4
        let width = cellSize * CGFloat(size)
        return Path { path in
            for index in stride(from: step, to: size, by: step) {
                let place = CGFloat(index) * cellSize
                path.move(to: CGPoint(x: place, y: 0))
                path.addLine(to: CGPoint(x: place, y: width))
                path.move(to: CGPoint(x: 0, y: place))
                path.addLine(to: CGPoint(x: width, y: place))
            }
        }
        .stroke(theme.text.opacity(0.45), lineWidth: 1.5)
    }
}

/// The numbers beside one row, or above one column.
struct NonogramClues: View {
    let clues: [Int]
    let isRow: Bool
    /// Finished numbers are dimmed.
    let isFinished: Bool
    /// Whether the finger is on this line.
    let isTouched: Bool
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        let layout = isRow ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
        layout {
            // An empty line is rare, but still needs a number.
            ForEach(Array((clues.isEmpty ? [0] : clues).enumerated()), id: \.offset) { _, clue in
                Text("\(clue)")
                    .font(.system(size: cellSize * 0.62, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .fixedSize()
                    .frame(
                        width: isRow ? cellSize * NonogramLayout.clueWidth(clue) : cellSize,
                        height: isRow ? cellSize : cellSize * NonogramLayout.clueHeight
                    )
            }
        }
        .foregroundStyle(theme.text.opacity(isFinished ? 0.3 : 1))
        .padding(isRow ? .trailing : .bottom, cellSize * NonogramLayout.clueGap)
        .frame(maxWidth: isRow ? .infinity : nil, maxHeight: isRow ? nil : .infinity, alignment: isRow ? .trailing : .bottom)
        .background {
            if isTouched {
                RoundedRectangle(cornerRadius: cellSize * 0.25).fill(theme.board)
            }
        }
    }
}

/// The corner of a puzzle that isn't one of the real ones, for the home screen.
struct NonogramPictureView: View {
    @Environment(\.theme) private var theme

    var body: some View {
        let rows = ["xx#x", "x###", "####", "#x#x"]
        NonogramBoard(
            size: 4, marks: rows.joined().map { $0 == "#" ? .filled : .crossed }, color: theme.block(1), cellSize: 17
        )
    }
}
