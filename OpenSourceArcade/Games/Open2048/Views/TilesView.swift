import SwiftUI

struct TilesView: View {
    @ObservedObject var store: TilesStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    @AppStorage(Motion.settingKey) private var isMinimal = false
    /// Where the finger went down for the last swipe, so each one only counts once.
    @State private var lastSwipe: CGPoint?
    @State private var message: String?
    @State private var showingSettings = false
    @State private var confirmingRestart = false

    var body: some View {
        GeometryReader { proxy in
            // Only the score goes in the video area. See `BoardLayout`.
            let layout = BoardLayout(size: proxy.size, gridSize: store.gridSize, video: video)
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
                board(layout)
                    .padding(.vertical, BoardLayout.gap)
                if !video.isTall {
                    controls
                        .padding(.horizontal, 18)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            // Swipes work anywhere on the screen, so there's no need to reach.
            .contentShape(.rect)
            .gesture(swipe)
            .overlay {
                if store.game.isOver {
                    GameOverView(score: store.game.score, topSpace: layout.videoSize.height, undo: undo, playAgain: restart)
                }
            }
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sensoryFeedback(.impact(weight: .light), trigger: store.moves)
        .sensoryFeedback(.success, trigger: store.goals)
        .confirmationDialog("Start a new game?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("New Game", role: .destructive, action: restart)
        }
        .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
            TilesSettingsView(store: store)
                // Opens below a video at the top of the screen.
                .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                .presentationContentInteraction(.scrolls)
        }
        .task(id: store.goals) {
            guard store.goals > 0 else { return }
            Motion.animate { message = "You made \(Tile.value(ofLevel: store.game.highestLevel))!" }
            try? await Task.sleep(for: .seconds(2))
            Motion.animate { message = nil }
        }
    }

    // MARK: Sections

    private var scores: some View {
        ScoreView(score: store.game.score, best: store.best)
    }

    private var controls: some View {
        HStack(spacing: 0) {
            IconButton(icon: "house.fill", label: "All games", action: goHome)
            Spacer(minLength: 0)
            if !video.isTall {
                undoButton
                Spacer(minLength: 0)
            }
            IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
            Spacer(minLength: 0)
            IconButton(icon: "arrow.counterclockwise", label: "New game") { confirmingRestart = true }
        }
        .frame(height: BoardLayout.controlsHeight)
    }

    private var undoButton: some View {
        IconButton(icon: "arrow.uturn.backward", label: "Undo", action: undo)
            .opacity(store.canUndo ? 1 : 0.35)
            .disabled(!store.canUndo)
    }

    /// The controls when they're beside a vertical video.
    private var sideColumn: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            undoButton
            controls
                .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity)
    }

    private func board(_ layout: BoardLayout) -> some View {
        let cell = layout.cellSize
        return ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<store.gridSize, id: \.self) { _ in
                    HStack(spacing: 0) {
                        ForEach(0..<store.gridSize, id: \.self) { _ in
                            CellShape(color: theme.emptyCell, size: cell)
                        }
                    }
                }
            }
            ForEach(store.tiles) { tile in
                TileView(level: tile.level, size: cell)
                    // A tile that has just doubled gives a little pop.
                    .phaseAnimator(isMinimal ? [1] : [1, 1.12], trigger: tile.level) { view, scale in
                        view.scaleEffect(scale)
                    } animation: { _ in .easeOut(duration: 0.08) }
                    .offset(x: CGFloat(tile.col) * cell, y: CGFloat(tile.row) * cell)
                    // New tiles grow from the middle of their own cell. An offset doesn't move
                    // the point that a transition is centered on, so this does.
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.2, anchor: UnitPoint(x: CGFloat(tile.col) + 0.5, y: CGFloat(tile.row) + 0.5))
                            .combined(with: .opacity),
                        removal: .identity
                    ))
            }
            // A new game's tiles have nothing to do with the last one's.
            .id(store.games)
        }
        .frame(width: layout.boardWidth, height: layout.boardWidth, alignment: .topLeading)
        .padding(BoardLayout.border)
        .background(theme.board, in: .rect(cornerRadius: 14))
        .padding(-BoardLayout.border)
        .overlay {
            if let message {
                Text(message)
                    .font(.system(.title2, design: .rounded).bold())
                    .foregroundStyle(theme.background)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(theme.text, in: .capsule)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "Board, \(store.gridSize) by \(store.gridSize), with \(store.game.tiles.count) tiles. The biggest is \(Tile.value(ofLevel: store.game.highestLevel))."
        )
    }

    // MARK: Actions

    /// Counts as soon as the finger has moved far enough, without waiting for it to lift.
    private var swipe: some Gesture {
        DragGesture(minimumDistance: 18)
            .onChanged { value in
                guard lastSwipe != value.startLocation else { return }
                lastSwipe = value.startLocation
                let (x, y) = (value.translation.width, value.translation.height)
                slide(abs(x) > abs(y) ? (x > 0 ? .right : .left) : (y > 0 ? .down : .up))
            }
            .onEnded { _ in lastSwipe = nil }
    }

    /// Slides the tiles, then merges the ones that met and adds new ones. With minimal
    /// animations, it goes straight to the result.
    private func slide(_ direction: Direction) {
        guard !store.game.isOver else { return }
        guard !isMinimal else {
            if store.slide(direction) { store.settle() }
            return
        }
        let hasMoved = withAnimation(.easeOut(duration: 0.1)) { store.slide(direction) }
        guard hasMoved else { return }
        let move = store.moves
        Task {
            try? await Task.sleep(for: .seconds(0.1))
            // The next swipe may already be under way.
            guard store.moves == move else { return }
            withAnimation(.easeOut(duration: 0.12)) { store.settle() }
        }
    }

    private func undo() {
        Motion.animate(.easeOut(duration: 0.15)) { store.undo() }
    }

    private func restart() {
        Motion.animate { store.restart() }
    }
}
