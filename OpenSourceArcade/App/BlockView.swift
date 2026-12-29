import SwiftUI

/// How a theme draws its blocks.
enum BlockStyle: CaseIterable {
    /// Rounded, with a soft gradient.
    case soft
    /// Rounded and slightly raised, like a keycap.
    case keycap
    /// A glowing outline around a dim center.
    case neon
    /// Split diagonally, like light through ice.
    case ice
    /// Four angled sides around a flat top, like a cut gem.
    case gem
    /// Very round and shiny.
    case bubble
    /// Square, with hard lit and shaded edges, like an old arcade game.
    case pixel
    /// Flat, with a round stud in the middle.
    case stud

    /// Corner radius as a share of the block's width. Empty cells use it too.
    var cornerRadius: CGFloat {
        switch self {
        case .soft, .neon: 0.2
        case .keycap: 0.24
        case .ice, .stud: 0.12
        case .gem: 0.08
        case .bubble: 0.42
        case .pixel: 0
        }
    }
}

/// One colored block, drawn in the current theme's style.
struct BlockView: View {
    let color: Color
    let size: CGFloat
    /// Draws a circle that fills its whole size, instead of a block with a gap around it.
    var isRound = false
    @Environment(\.theme) private var theme

    var body: some View {
        // Detail sizes are shares of the block, so it looks the same at any size.
        let side = isRound ? size : size * 0.92
        let outline = RoundedRectangle(
            cornerRadius: side * (isRound ? 0.5 : theme.blockStyle.cornerRadius), style: isRound ? .circular : .continuous
        )

        ZStack { face(side: side, outline: outline) }
            .frame(width: side, height: side)
            .clipShape(outline)
            .frame(width: size, height: size)
    }

    @ViewBuilder
    private func face(side: CGFloat, outline: RoundedRectangle) -> some View {
        switch theme.blockStyle {
        case .soft:
            outline.fill(color.gradient)

        case .keycap:
            color
            Color.black.opacity(0.22)
            if isRound {
                outline.fill(color.gradient).offset(y: -side * 0.1)
            } else {
                outline.fill(color.gradient).padding(.bottom, side * 0.13)
            }

        case .neon:
            color.opacity(0.28)
            outline.strokeBorder(color.opacity(0.4), lineWidth: side * 0.2)
            outline.strokeBorder(color, lineWidth: side * 0.09)

        case .ice:
            color
            Polygon(points: [(0, 0), (1, 0), (0, 1)]).fill(.white.opacity(0.28))
            Polygon(points: [(1, 0.45), (1, 1), (0.45, 1)]).fill(.black.opacity(0.1))

        case .gem:
            color
            bevel(depth: 0.24, top: 0.45, left: 0.2, right: 0.15, bottom: 0.35)

        case .bubble:
            color
            RadialGradient(
                colors: [.white.opacity(0.4), .clear, .black.opacity(0.14)],
                center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: side * 0.8
            )
            Ellipse()
                .fill(.white.opacity(0.75))
                .frame(width: side * 0.26, height: side * 0.16)
                .rotationEffect(.degrees(-35))
                .offset(x: -side * 0.2, y: -side * 0.23)

        case .pixel:
            color
            bevel(depth: 0.14, top: 0.4, left: 0.4, right: 0.35, bottom: 0.35)
            Rectangle()
                .fill(.white.opacity(0.5))
                .frame(width: side * 0.14, height: side * 0.14)
                .offset(x: -side * 0.22, y: -side * 0.22)

        case .stud:
            color
            Circle().fill(.black.opacity(0.2)).frame(width: side * 0.5).offset(y: side * 0.04)
            Circle().fill(color).overlay(Circle().fill(.white.opacity(0.22))).frame(width: side * 0.5)
        }
    }

    /// Angled edges: white on the top and left, black on the right and bottom.
    /// Each number is how strong that edge's light or shade is.
    @ViewBuilder
    private func bevel(
        depth d: CGFloat, top: Double, left: Double, right: Double, bottom: Double
    ) -> some View {
        Polygon(points: [(0, 0), (1, 0), (1 - d, d), (d, d)]).fill(.white.opacity(top))
        Polygon(points: [(0, 0), (d, d), (d, 1 - d), (0, 1)]).fill(.white.opacity(left))
        Polygon(points: [(1, 0), (1, 1), (1 - d, 1 - d), (1 - d, d)]).fill(.black.opacity(right))
        Polygon(points: [(0, 1), (d, 1 - d), (1 - d, 1 - d), (1, 1)]).fill(.black.opacity(bottom))
    }
}

/// A single flat color in the outline of the theme's blocks, for empty cells
/// and highlights.
struct CellShape: View {
    let color: Color
    let size: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.92 * theme.blockStyle.cornerRadius)
            .fill(color)
            .padding(size * 0.04)
            .frame(width: size, height: size)
    }
}

/// A shape with straight edges, from points measured as shares of its frame.
private struct Polygon: SwiftUI.Shape {
    let points: [(x: CGFloat, y: CGFloat)]

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines(points.map {
                CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height)
            })
            path.closeSubpath()
        }
    }
}
