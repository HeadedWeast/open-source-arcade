import SwiftUI

/// A piece without its dots: round in the current theme's block style, or an emoji.
struct MergeFace: View {
    let level: Int
    let size: CGFloat
    var emoji: String?
    @Environment(\.theme) private var theme

    var body: some View {
        if let emoji {
            EmojiPicture.image(emoji)
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
        } else {
            BlockView(color: theme.block(level - 1), size: size, isRound: true)
        }
    }
}

/// Shows a piece's level, with dots like on dice or a number, so it doesn't depend on color.
struct MergeMarkView: View {
    let mark: MergeMark
    let level: Int
    let size: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        // The black theme's pieces are only bright at the edge.
        let color = theme.blockStyle == .neon ? theme.block(level - 1) : theme.background.opacity(0.75)
        if mark == .nothing {
            Color.clear.frame(width: size, height: size)
        } else if mark.isNumber(forLevel: level) {
            Text("\(level)")
                .font(.system(size: size * (level < 10 ? 0.55 : 0.42), weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .frame(width: size, height: size)
        } else {
            dots(color)
        }
    }

    private func dots(_ color: Color) -> some View {
        let dot = size * (level < 4 ? 0.17 : 0.13)
        return ZStack {
            ForEach(Array(Self.places(level).enumerated()), id: \.offset) { _, place in
                Circle().fill(color)
                    .frame(width: dot, height: dot)
                    .offset(x: place.x * size, y: place.y * size)
            }
        }
        .frame(width: size, height: size)
    }

    /// From the middle, as shares of the piece's width.
    private static func places(_ level: Int) -> [CGPoint] {
        func ring(_ count: Int, _ radius: Double) -> [CGPoint] {
            (0..<count).map {
                let angle = Double($0) / Double(count) * 2 * .pi - .pi / 2
                return CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
            }
        }
        switch level {
        case 1: return [.zero]
        case 2...4: return ring(level, 0.2)
        case 5...9: return ring(level - 1, 0.29) + [.zero]
        default: return ring(level - 3, 0.33) + ring(3, 0.12)
        }
    }
}

struct MergePieceView: View {
    let level: Int
    let size: CGFloat
    var emoji: String?
    var mark = MergeMark.numbers

    var body: some View {
        ZStack {
            MergeFace(level: level, size: size, emoji: emoji)
            if emoji == nil { MergeMarkView(mark: mark, level: level, size: size) }
        }
    }
}

/// A few pieces in a pile, for the home screen.
struct MergePicture: View {
    var body: some View {
        ZStack {
            MergePieceView(level: 5, size: 36).offset(x: -13, y: 12)
            MergePieceView(level: 4, size: 28).offset(x: 19, y: 16)
            MergePieceView(level: 3, size: 23).offset(x: 9, y: -9)
            MergePieceView(level: 1, size: 14).offset(x: -10, y: -21)
        }
    }
}
