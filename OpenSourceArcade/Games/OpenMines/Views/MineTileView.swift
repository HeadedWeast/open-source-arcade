import SwiftUI

/// One tile of the board, in the theme's colors and block style.
struct MineTileView: View, Equatable {
    enum Face: Equatable {
        case hidden, flag, number(Int), mine
        /// The mine that ended the game.
        case hit
        /// A flag that turned out not to be on a mine.
        case wrongFlag
    }

    let face: Face
    let size: CGFloat
    @Environment(\.theme) private var theme

    nonisolated static func == (a: Self, b: Self) -> Bool { a.face == b.face && a.size == b.size }

    var body: some View {
        ZStack {
            switch face {
            case .hidden:
                block
            case .flag:
                block
                symbol("flag.fill")
            case .wrongFlag:
                block.opacity(0.4)
                symbol("xmark")
            case .number(let number):
                CellShape(color: theme.emptyCell, size: size)
                if number > 0 {
                    Text(number, format: .number)
                        .font(.system(size: size * 0.6, weight: .heavy, design: .rounded))
                        .foregroundStyle(color(of: number))
                }
            case .mine:
                CellShape(color: theme.emptyCell, size: size)
                MineShape().fill(theme.text).padding(size * 0.2)
            case .hit:
                CellShape(color: Color(hex: 0xC93A3A), size: size)
                MineShape().fill(.white).padding(size * 0.2)
            }
        }
        .frame(width: size, height: size)
    }

    private var block: some View { BlockView(color: theme.block(5), size: size) }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.55), radius: size * 0.04)
            // The keycap's face sits a little high.
            .offset(y: theme.blockStyle == .keycap ? -size * 0.05 : 0)
    }

    private func color(of number: Int) -> Color {
        // Dark's greys are too dim and alike to read.
        if theme.block(1) == Theme.dark.block(1) || number == 8 { return theme.text }
        let color = theme.block([1, 3, 2, 6, 0, 4, 5][number - 1])
        return theme.isDark ? color.lighter : color
    }
}

private extension Color {
    /// Easier to read on a dark tile.
    var lighter: Color {
        let color = resolve(in: EnvironmentValues())
        func lift(_ part: Float) -> Double { Double(part + (1 - part) * 0.35) }
        return Color(red: lift(color.red), green: lift(color.green), blue: lift(color.blue))
    }
}

/// A round mine with eight spikes.
struct MineShape: SwiftUI.Shape {
    func path(in rect: CGRect) -> Path {
        let middle = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        return Path { path in
            path.addEllipse(in: CGRect(
                x: middle.x - radius * 0.68, y: middle.y - radius * 0.68, width: radius * 1.36, height: radius * 1.36
            ))
            for spike in 0..<4 {
                let bar = Path(roundedRect: CGRect(
                    x: -radius, y: -radius * 0.11, width: radius * 2, height: radius * 0.22
                ), cornerRadius: radius * 0.1)
                path.addPath(bar, transform: CGAffineTransform(translationX: middle.x, y: middle.y)
                    .rotated(by: CGFloat(spike) * .pi / 4))
            }
        }
    }
}

/// A corner of a board, for the home screen.
struct MinesPicture: View {
    var body: some View {
        let faces: [[MineTileView.Face]] = [
            [.number(1), .number(2), .flag], [.number(1), .mine, .hidden], [.number(1), .number(2), .hidden],
        ]
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { col in MineTileView(face: faces[row][col], size: 22) }
                }
            }
        }
    }
}
