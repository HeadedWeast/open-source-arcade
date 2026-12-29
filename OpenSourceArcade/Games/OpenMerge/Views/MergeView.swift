import SwiftUI

struct MergeView: View {
    @ObservedObject var store: MergeStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    @AppStorage(Motion.settingKey) private var isMinimal = false
    /// Where the next piece will drop, as a share of the container's width.
    @State private var aim = 0.5
    @State private var showingSettings = false
    @State private var confirmingRestart = false

    var body: some View {
        GeometryReader { proxy in
            // Only the score goes in the video area. See `MergeLayout`.
            let layout = MergeLayout(size: proxy.size, world: world, video: video)
            VStack(spacing: 0) {
                if video.isTall {
                    HStack(spacing: 0) {
                        if video == .tallRight { sideColumn }
                        scores
                            .padding(.horizontal, 8)
                            .frame(width: layout.videoSize.width)
                            .padding(video == .tallLeft ? .leading : .trailing, ScreenLayout.tallVideoMargin)
                        if video == .tallLeft { sideColumn }
                    }
                    .frame(height: layout.videoSize.height)
                } else {
                    scores
                        .frame(maxWidth: .infinity)
                        .frame(height: layout.videoSize.height)
                }
                container(layout)
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
                    .gesture(dropGesture(width: proxy.size.width, layout))
                    .padding(.bottom, MergeLayout.border * 2)
                if !video.isTall { controls }
            }
            .overlay {
                if store.game.isOver {
                    GameOverView(score: store.game.score, topSpace: layout.videoSize.height, playAgain: restart)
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
        .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
            MergeSettingsView(store: store)
                // Opens below a video at the top of the screen.
                .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                .presentationContentInteraction(.scrolls)
        }
        .onChange(of: scenePhase) { if scenePhase != .active { store.save() } }
        .onDisappear { store.save() }
    }

    // MARK: Sections

    private var world: MergeWorld { store.settings.world }

    /// `nil` when the pieces are circles.
    private func emoji(_ level: Int) -> String? {
        store.settings.look == .emoji ? store.settings.emoji[level - 1] : nil
    }

    private var mark: MergeMark { store.settings.mark }

    private var scores: some View {
        ScoreView(score: store.game.score, best: store.best)
    }

    private var controls: some View {
        HStack(spacing: 0) {
            homeButton
            Spacer(minLength: 0)
            nextPiece
            Spacer(minLength: 0)
            settingsButton
            Spacer(minLength: 0)
            restartButton
        }
        .padding(.horizontal, 18)
        .frame(height: MergeLayout.controlsHeight)
    }

    /// The controls when they're beside a vertical video.
    private var sideColumn: some View {
        VStack(spacing: 0) {
            nextPiece
                .frame(maxHeight: .infinity)
            HStack(spacing: 0) {
                homeButton
                Spacer(minLength: 0)
                settingsButton
                Spacer(minLength: 0)
                restartButton
            }
            .padding(.horizontal, 8)
            .frame(height: MergeLayout.controlsHeight)
        }
        .frame(maxWidth: .infinity)
    }

    private var homeButton: some View {
        IconButton(icon: "house.fill", label: "All games", action: goHome)
    }

    private var settingsButton: some View {
        IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
    }

    private var restartButton: some View {
        IconButton(icon: "arrow.counterclockwise", label: "New game") { confirmingRestart = true }
    }

    private var nextPiece: some View {
        let level = store.game.next
        return HStack(spacing: 10) {
            Text("Next").font(.headline)
            MergePieceView(level: level, size: 14 + CGFloat(level) * 4, emoji: emoji(level), mark: store.settings.mark)
                .frame(width: 30, height: 30)
        }
        .padding(.horizontal, 18)
        .frame(height: 44)
        .background(theme.board, in: .capsule)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Next piece, size \(level)")
    }

    private func container(_ layout: MergeLayout) -> some View {
        let game = store.game
        let scale = layout.scale
        // Only the levels that are needed, as the biggest are slow to prepare.
        let highest = max(10, game.pieces.map(\.level).max() ?? 0)
        let isTooFull = game.pieces.contains { $0.timeOver > 0.3 }
        // Stops when nothing's moving, to save the battery. It also stops while the settings are
        // open, because they'd be redrawn with every frame, and then miss taps.
        return TimelineView(.animation(paused: game.isStill || showingSettings || scenePhase != .active)) { timeline in
            Canvas { context, _ in
                draw(game, in: &context, scale)
            } symbols: {
                ForEach(1...highest, id: \.self) { level in
                    let size = MergePiece.radius(ofLevel: level) * 2 * scale
                    MergeFace(level: level, size: size, emoji: emoji(level)).tag(level)
                    if emoji(level) == nil { MergeMarkView(mark: mark, level: level, size: size).tag(-level) }
                }
            }
            .onChange(of: timeline.date) { store.advance(to: timeline.date) }
        }
        .frame(width: layout.containerSize.width, height: layout.containerSize.height)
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
                    .padding([.horizontal, .bottom], -MergeLayout.border)
                }
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(isTooFull ? Color.red : theme.text.opacity(0.15))
                        .frame(height: isTooFull ? 3 : 2)
                }
                .frame(height: (world.height - MergeGame.line) * scale)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Container with \(game.pieces.count) pieces. Dropping size \(game.current).")
    }

    private func draw(_ game: MergeGame, in context: inout GraphicsContext, _ scale: CGFloat) {
        func drawPiece(level: Int, x: Double, y: Double, angle: Double = 0, size: Double = 1, squash: MergeSquash = .round) {
            guard let face = context.resolveSymbol(id: level) else { return }
            var piece = context
            piece.translateBy(x: (x + squash.x) * scale, y: (y + squash.y) * scale)
            piece.concatenate(CGAffineTransform(
                a: squash.across, b: squash.slant, c: squash.slant, d: squash.down, tx: 0, ty: 0
            ))
            piece.scaleBy(x: size, y: size)
            if let marking = context.resolveSymbol(id: -level) {
                // Only dots turn, so the light always comes from above and 6 never looks like 9.
                piece.draw(face, at: .zero)
                if !mark.isNumber(forLevel: level) { piece.rotate(by: .radians(angle)) }
                piece.draw(marking, at: .zero)
            } else {
                piece.rotate(by: .radians(angle))
                piece.draw(face, at: .zero)
            }
        }

        if game.canDrop || isMinimal && !game.isOver {
            let x = game.dropPosition(near: aim * world.width, in: world)
            let y = MergeGame.dropHeight(ofLevel: game.current)
            var guide = Path()
            guide.move(to: CGPoint(x: x * scale, y: y * scale))
            guide.addLine(to: CGPoint(x: x * scale, y: world.height * scale))
            context.stroke(
                guide, with: .color(theme.text.opacity(0.2)),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 8])
            )
            drawPiece(level: game.current, x: x, y: y)
        }
        for (piece, squash) in zip(game.pieces, MergeSquash.all(game.pieces, in: world)) {
            if let skin = piece.skin {
                drawBlob(piece, outline(skin, scale), squash, in: context, scale)
                continue
            }
            drawPiece(
                level: piece.level, x: piece.x, y: piece.y, angle: piece.angle,
                size: piece.radius / MergePiece.radius(ofLevel: piece.level), squash: squash
            )
        }
    }

    /// A smooth line around a soft piece.
    private func outline(_ skin: [Double], _ scale: CGFloat) -> Path {
        let points = stride(from: 0, to: skin.count, by: 4).map {
            CGPoint(x: skin[$0] * scale, y: skin[$0 + 1] * scale)
        }
        func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        return Path { path in
            guard let last = points.last else { return }
            path.move(to: middle(last, points[0]))
            for (index, point) in points.enumerated() {
                path.addQuadCurve(to: middle(point, points[(index + 1) % points.count]), control: point)
            }
            path.closeSubpath()
        }
    }

    /// Draws a soft piece in its own shape, with its marking or emoji stretched to match.
    private func drawBlob(
        _ piece: MergePiece, _ outline: Path, _ squash: MergeSquash, in context: GraphicsContext, _ scale: CGFloat
    ) {
        let size = piece.radius / MergePiece.radius(ofLevel: piece.level)
        let marking = context.resolveSymbol(id: -piece.level)
        var blob = context
        blob.clip(to: outline)
        if marking != nil {
            let color = theme.block(piece.level - 1)
            let width = piece.radius * 2 * scale
            switch theme.blockStyle {
            case .keycap:
                blob.fill(outline, with: .color(color))
                blob.fill(outline, with: .color(.black.opacity(0.22)))
                blob.fill(outline.offsetBy(dx: 0, dy: -width * 0.1), with: .color(color))
            case .neon:
                // Half of each line is clipped away.
                blob.fill(outline, with: .color(color.opacity(0.28)))
                blob.stroke(outline, with: .color(color.opacity(0.4)), lineWidth: width * 0.4)
                blob.stroke(outline, with: .color(color), lineWidth: width * 0.18)
            default:
                blob.fill(outline, with: .color(color))
            }
        }

        blob.translateBy(x: piece.x * scale, y: piece.y * scale)
        blob.concatenate(CGAffineTransform(
            a: squash.across, b: squash.slant, c: squash.slant, d: squash.down, tx: 0, ty: 0
        ))
        blob.scaleBy(x: size, y: size)
        let isDrawn = marking != nil && (theme.blockStyle == .keycap || theme.blockStyle == .neon)
        if marking != nil, !isDrawn, let face = context.resolveSymbol(id: piece.level) { blob.draw(face, at: .zero) }
        if marking == nil || !mark.isNumber(forLevel: piece.level) { blob.rotate(by: .radians(piece.angle)) }
        if let top = marking ?? context.resolveSymbol(id: piece.level) { blob.draw(top, at: .zero) }
    }

    // MARK: Actions

    /// Slide anywhere on or around the container to aim, and let go to drop.
    private func dropGesture(width: CGFloat, _ layout: MergeLayout) -> some Gesture {
        func position(_ value: DragGesture.Value) -> Double {
            0.5 + (value.location.x - width / 2) / layout.containerSize.width
        }
        return DragGesture(minimumDistance: 0)
            .onChanged { aim = position($0) }
            .onEnded {
                aim = position($0)
                store.drop(at: aim * world.width)
            }
    }

    private func restart() {
        Motion.animate { store.restart() }
    }
}
