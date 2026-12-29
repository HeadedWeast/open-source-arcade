import SwiftUI

/// A tile's cable, and the computer or server on it. Cables light up when they're connected.
struct NetworkTileView: View, Equatable {
    enum Device { case none, computer, server }

    /// The cable before it's turned.
    let wires: Wires
    /// In quarters, clockwise. It only ever goes up, so tiles always turn the same way.
    let turns: Int
    let device: Device
    let isConnected: Bool
    let size: CGFloat
    @Environment(\.theme) private var theme

    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.wires == b.wires && a.turns == b.turns && a.device == b.device
            && a.isConnected == b.isConnected && a.size == b.size
    }

    var body: some View {
        ZStack {
            Cable(wires: wires)
                .stroke(
                    isConnected ? theme.lit(1) : theme.unlit,
                    style: StrokeStyle(lineWidth: size * 0.17, lineCap: .butt, lineJoin: .round)
                )
                .rotationEffect(.degrees(Double(turns) * 90))
            switch device {
            case .none: EmptyView()
            case .computer: computer
            case .server: server
            }
        }
        .frame(width: size, height: size)
    }

    /// A screen on a stand.
    private var computer: some View {
        let color = isConnected ? theme.lit(3) : theme.unlit
        return VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: size * 0.07)
                .fill(color)
                .overlay {
                    RoundedRectangle(cornerRadius: size * 0.03)
                        .fill(isConnected ? .white.opacity(0.35) : .black.opacity(0.3))
                        .padding(size * 0.07)
                }
                .frame(width: size * 0.54, height: size * 0.4)
            Rectangle().fill(color).frame(width: size * 0.12, height: size * 0.06)
            Capsule().fill(color).frame(width: size * 0.34, height: size * 0.07)
        }
        .background {
            // Keeps the cable from showing around the stand.
            RoundedRectangle(cornerRadius: size * 0.1).fill(theme.emptyCell).padding(-size * 0.04)
        }
    }

    /// A stack of three boxes with a light on each.
    private var server: some View {
        VStack(spacing: size * 0.04) {
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: size * 0.05)
                    .fill(theme.lit(4))
                    .overlay(alignment: .trailing) {
                        Circle().fill(.white.opacity(0.7)).frame(width: size * 0.08).padding(.trailing, size * 0.07)
                    }
            }
        }
        .frame(width: size * 0.58, height: size * 0.62)
        .background {
            RoundedRectangle(cornerRadius: size * 0.1).fill(theme.emptyCell).padding(-size * 0.05)
        }
    }
}

/// Lines from the middle of a tile to the sides that its cable reaches.
private struct Cable: SwiftUI.Shape {
    let wires: Wires

    func path(in rect: CGRect) -> Path {
        let middle = CGPoint(x: rect.midX, y: rect.midY)
        let ends = [
            (Wires.up, CGPoint(x: rect.midX, y: rect.minY)), (.right, CGPoint(x: rect.maxX, y: rect.midY)),
            (.down, CGPoint(x: rect.midX, y: rect.maxY)), (.left, CGPoint(x: rect.minX, y: rect.midY)),
        ].filter { wires.contains($0.0) }.map(\.1)
        return Path { path in
            // Drawn as one line through the middle, so that corners are smooth.
            for (index, end) in ends.enumerated() {
                path.move(to: ends[(index + 1) % ends.count])
                path.addLine(to: middle)
                path.addLine(to: end)
            }
        }
    }
}

private extension Theme {
    /// For connected things. Dark's greys are too close to each other, so it uses its text color.
    func lit(_ index: Int) -> Color {
        block(index) == Theme.dark.block(index) ? text.opacity(0.85) : block(index)
    }

    var unlit: Color { text.opacity(0.25) }
}

/// A small finished network, for the home screen.
struct NetworkPicture: View {
    @Environment(\.theme) private var theme

    var body: some View {
        let tiles: [(Wires, NetworkTileView.Device)] = [
            ([.right], .computer), ([.left, .down], .none),
            ([.right], .computer), ([.left, .up], .server),
        ]
        VStack(spacing: 0) {
            ForEach([0, 2], id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach([row, row + 1], id: \.self) { tile in
                        NetworkTileView(wires: tiles[tile].0, turns: 0, device: tiles[tile].1, isConnected: true, size: 34)
                            .background(CellShape(color: theme.emptyCell, size: 34))
                    }
                }
            }
        }
    }
}
