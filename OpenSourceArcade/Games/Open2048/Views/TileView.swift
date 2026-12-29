import SwiftUI

/// A numbered tile in the current theme's colors and block style.
struct TileView: View {
    let level: Int
    let size: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        TileFace(label: Tile.label(forLevel: level, isSmall: size < 45), color: theme.block(level - 1), size: size)
    }
}

struct TileFace: View {
    let label: String
    let color: Color
    let size: CGFloat
    @Environment(\.theme) private var theme
    @Environment(\.self) private var environment

    var body: some View {
        BlockView(color: color, size: size)
            .overlay {
                Text(label)
                    .font(.system(size: fontSize, weight: .heavy, design: .rounded))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .fixedSize()
                    // The keycap's face sits a little high.
                    .offset(y: theme.blockStyle == .keycap ? -size * 0.05 : 0)
            }
    }

    /// Longer numbers are smaller, so that they fit.
    private var fontSize: CGFloat {
        size * [0.52, 0.48, 0.38, 0.3, 0.25][min(label.count, 5) - 1]
    }

    /// White or black, whichever can be read on the tile.
    private var ink: Color {
        // The black theme's tiles are only bright at the edge.
        if theme.blockStyle == .neon { return .white }
        let color = color.resolve(in: environment)
        let light = 0.2126 * color.linearRed + 0.7152 * color.linearGreen + 0.0722 * color.linearBlue
        return light < 0.3 ? .white : .black.opacity(0.8)
    }
}

/// The game's name in tiles, for the home screen.
struct TilesPicture: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) { face("2", 0); face("0", 1) }
            HStack(spacing: 0) { face("4", 2); face("8", 3) }
        }
    }

    private func face(_ label: String, _ color: Int) -> some View {
        TileFace(label: label, color: theme.block(color), size: 33)
    }
}
