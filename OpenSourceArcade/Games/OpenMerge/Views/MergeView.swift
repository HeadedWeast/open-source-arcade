import SwiftUI

struct MergeView: View {
    @ObservedObject var store: MergeStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    /// Where the next piece will drop, in the container's units.
    @State private var aim = MergeGame.width / 2
    @State private var confirmingRestart = false

    private static let controlsHeight: CGFloat = 64
    private static let border: CGFloat = 7

    var body: some View {
        GeometryReader { proxy in
            // The top has room for a widescreen video, with only the score behind it.
            let videoHeight = proxy.size.width * 9 / 16
            let room = proxy.size.height - videoHeight - Self.controlsHeight - Self.border * 2
            let scale = max(1, min(
                (proxy.size.width - 28) / MergeGame.width, room / MergeGame.height
            ))
            VStack(spacing: 0) {
                ScoreView(score: store.game.score, best: store.best)
                    .frame(maxWidth: .infinity, minHeight: videoHeight, maxHeight: .infinity)
                container(scale)
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
                    .gesture(dropGesture(width: proxy.size.width, scale: scale))
                    .padding(.bottom, Self.border * 2)
                controls
            }
            .overlay {
                if store.game.isOver {
                    GameOverView(score: store.game.score, topSpace: videoHeight, playAgain: restart)
                }
            }
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sensoryFeedback(.impact(weight: .light), trigger: store.game.drops)
        .sensoryFeedback(.impact(weight: .medium), trigger: store.game.merges)
        .confirmationDialog("Start a new game?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("New Game", role: .destructive, action: restart)
        }
        .onChange(of: scenePhase) { if scenePhase != .active { store.save() } }
        .onDisappear { store.save() }
    }

    // MARK: Sections

    private var controls: some View {
        HStack(spacing: 0) {
            IconButton(icon: "house.fill", label: "All games", action: goHome)
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                Text("Next").font(.headline)
                MergePieceView(level: store.game.next, size: 14 + CGFloat(store.game.next) * 4)
                    .frame(width: 30, height: 30)
            }
            .padding(.horizontal, 18)
            .frame(height: 44)
            .background(theme.board, in: .capsule)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Next piece, size \(store.game.next)")
            Spacer(minLength: 0)
            IconButton(icon: "arrow.counterclockwise", label: "New game") { confirmingRestart = true }
        }
        .padding(.horizontal, 18)
        .frame(height: Self.controlsHeight)
    }

    private func container(_ scale: CGFloat) -> some View {
        let game = store.game
        let size = CGSize(width: MergeGame.width * scale, height: MergeGame.height * scale)
        let isTooFull = game.pieces.contains { $0.timeOver > 0.3 }
        // Stops when nothing's moving, to save the battery.
        return TimelineView(.animation(paused: game.isStill || scenePhase != .active)) { timeline in
            Canvas { context, _ in
                draw(game, in: &context, scale)
            } symbols: {
                ForEach(MergePiece.levels, id: \.self) { level in
                    let size = MergePiece.radius(ofLevel: level) * 2 * scale
                    MergeFace(level: level, size: size).tag(level)
                    MergeDots(level: level, size: size).tag(-level)
                }
            }
            .onChange(of: timeline.date) { store.advance(to: timeline.date) }
        }
        .frame(width: size.width, height: size.height)
        .background(alignment: .bottom) {
            // Open at the top, like a box.
            UnevenRoundedRectangle(bottomLeadingRadius: 6, bottomTrailingRadius: 6)
                .fill(theme.emptyCell)
                .padding([.horizontal, .bottom], -1)
                .background {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 4, bottomLeadingRadius: 14, bottomTrailingRadius: 14, topTrailingRadius: 4
                    )
                    .fill(theme.board)
                    .padding([.horizontal, .bottom], -Self.border)
                }
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(isTooFull ? Color.red : theme.text.opacity(0.15))
                        .frame(height: isTooFull ? 3 : 2)
                }
                .frame(height: (MergeGame.height - MergeGame.line) * scale)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Container with \(game.pieces.count) pieces. Dropping size \(game.current).")
    }

    private func draw(_ game: MergeGame, in context: inout GraphicsContext, _ scale: CGFloat) {
        func drawPiece(level: Int, x: Double, y: Double, angle: Double = 0, size: Double = 1) {
            guard let face = context.resolveSymbol(id: level),
                  let dots = context.resolveSymbol(id: -level) else { return }
            var piece = context
            piece.translateBy(x: x * scale, y: y * scale)
            piece.scaleBy(x: size, y: size)
            piece.draw(face, at: .zero)
            // Only the dots turn, so the light always comes from above.
            piece.rotate(by: .radians(angle))
            piece.draw(dots, at: .zero)
        }

        if game.canDrop {
            let x = game.dropPosition(near: aim)
            let y = MergeGame.dropHeight(ofLevel: game.current)
            var guide = Path()
            guide.move(to: CGPoint(x: x * scale, y: y * scale))
            guide.addLine(to: CGPoint(x: x * scale, y: MergeGame.height * scale))
            context.stroke(
                guide, with: .color(theme.text.opacity(0.2)),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 8])
            )
            drawPiece(level: game.current, x: x, y: y)
        }
        for piece in game.pieces {
            drawPiece(
                level: piece.level, x: piece.x, y: piece.y, angle: piece.angle,
                size: piece.radius / MergePiece.radius(ofLevel: piece.level)
            )
        }
    }

    // MARK: Actions

    /// Slide anywhere on or around the container to aim, and let go to drop.
    private func dropGesture(width: CGFloat, scale: CGFloat) -> some Gesture {
        func position(_ value: DragGesture.Value) -> Double {
            MergeGame.width / 2 + (value.location.x - width / 2) / scale
        }
        return DragGesture(minimumDistance: 0)
            .onChanged { aim = position($0) }
            .onEnded {
                aim = position($0)
                store.drop(at: aim)
            }
    }

    private func restart() {
        withAnimation { store.restart() }
    }
}
