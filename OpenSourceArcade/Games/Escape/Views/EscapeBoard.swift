import SwiftUI

/// The lot, with a wall around it that has one way out.
struct EscapeBoard: View {
    let game: EscapeGame
    /// The car under the player's finger, and how far it was dragged along its lane.
    var drag: (slider: Int, distance: CGFloat)?
    var hint: EscapeGame.Move?
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    private var puzzle: EscapePuzzle { game.puzzle }

    var body: some View {
        let width = cellSize * CGFloat(puzzle.size)
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<puzzle.size, id: \.self) { _ in
                    HStack(spacing: 0) {
                        ForEach(0..<puzzle.size, id: \.self) { _ in CellShape(color: theme.emptyCell, size: cellSize) }
                    }
                }
            }
            ForEach(puzzle.sliders.indices, id: \.self) { car($0) }
            if let hint {
                // Where the marked car should go.
                let slider = puzzle.sliders[hint.slider]
                RoundedRectangle(cornerRadius: cellSize * 0.2, style: .continuous)
                    .strokeBorder(theme.text, style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
                    .padding(cellSize * 0.06)
                    .frame(width: length(slider, isAcross: true), height: length(slider, isAcross: false))
                    .position(center(slider, at: CGFloat(hint.to)))
                    .transition(.opacity)
                    .zIndex(3)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: width, height: width, alignment: .topLeading)
    }

    private func length(_ slider: EscapeCar, isAcross: Bool) -> CGFloat {
        cellSize * CGFloat(slider.isVertical == isAcross ? 1 : slider.length)
    }

    private func center(_ slider: EscapeCar, at place: CGFloat) -> CGPoint {
        let along = (place + CGFloat(slider.length) / 2) * cellSize, lane = (CGFloat(slider.lane) + 0.5) * cellSize
        return slider.isVertical ? CGPoint(x: lane, y: along) : CGPoint(x: along, y: lane)
    }

    private func car(_ index: Int) -> some View {
        let slider = puzzle.sliders[index], isFirst = index == 0, isOut = isFirst && game.isSolved
        var place = CGFloat(game.places[index])
        if let drag, drag.slider == index { place += drag.distance / max(1, cellSize) }
        // Drives off once it's at the exit.
        if isOut { place += CGFloat(slider.length) * (puzzle.exit.isAtEnd ? 1 : -1) }
        return EscapeCarView(
            color: isFirst ? theme.text : theme.block(slider.color), length: slider.length,
            exit: isFirst ? puzzle.exit : nil, isVertical: slider.isVertical,
            isMarked: hint?.slider == index, cellSize: cellSize
        )
        .opacity(isOut ? 0 : 1)
        .position(center(slider, at: place))
        .zIndex(isFirst ? 2 : 1)
    }
}

/// A car from above. The one that has to get out is the color of the text, which no other car
/// is, and has an arrow.
private struct EscapeCarView: View {
    let color: Color
    let length: Int
    let exit: EscapePuzzle.Exit?
    let isVertical: Bool
    let isMarked: Bool
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        let long = cellSize * CGFloat(length)
        ZStack {
            VehicleBody(color: color, unit: cellSize)
            if isMarked {
                RoundedRectangle(cornerRadius: cellSize * 0.26, style: .continuous).stroke(theme.text, lineWidth: 3)
            }
            if let exit {
                Image(systemName: "arrow.up")
                    .font(.system(size: cellSize * 0.5, weight: .black))
                    .foregroundStyle(theme.blockStyle == .neon ? color : theme.background)
                    .rotationEffect(.degrees(Double(exit.rawValue) * 90))
            } else {
                // The windows at both ends.
                let layout = isVertical ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
                layout {
                    window
                    Spacer(minLength: 0)
                    window
                }
                .padding(cellSize * 0.2)
            }
        }
        .frame(width: isVertical ? cellSize : long, height: isVertical ? long : cellSize)
    }

    private var window: some View {
        Capsule()
            .fill(theme.ink(on: color).opacity(0.45))
            .frame(width: cellSize * (isVertical ? 0.46 : 0.1), height: cellSize * (isVertical ? 0.1 : 0.46))
    }
}

/// The line around the lot, which is open at the exit.
struct EscapeWall: View {
    let puzzle: EscapePuzzle
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        let border = BoardLayout.border, width = cellSize * CGFloat(puzzle.size) + 2 * border
        let lane = border + (CGFloat(puzzle.sliders[0].lane) + 0.5) * cellSize
        let side = puzzle.exit.isAtEnd ? width : 0
        RoundedRectangle(cornerRadius: 14)
            .strokeBorder(theme.text.opacity(0.55), lineWidth: 3)
            .overlay {
                Rectangle()
                    .frame(width: puzzle.exit.isVertical ? cellSize : 30, height: puzzle.exit.isVertical ? 30 : cellSize)
                    .position(x: puzzle.exit.isVertical ? lane : side, y: puzzle.exit.isVertical ? side : lane)
                    .blendMode(.destinationOut)
            }
            .compositingGroup()
            .frame(width: width, height: width)
            .allowsHitTesting(false)
    }
}

/// A small lot, for the home screen.
struct EscapePicture: View {
    var body: some View {
        let puzzle = EscapePuzzle(
            size: 3, sliders: [
                EscapeCar(isVertical: false, lane: 1, length: 2, color: 0),
                EscapeCar(isVertical: true, lane: 2, length: 2, color: 1),
                EscapeCar(isVertical: false, lane: 0, length: 2, color: 4),
                EscapeCar(isVertical: false, lane: 2, length: 2, color: 3),
            ],
            exit: .right, start: [0, 0, 0, 0], fewest: 2
        )
        EscapeBoard(game: EscapeGame(puzzle: puzzle), cellSize: 23)
    }
}
