import SwiftUI

struct FitView: View {
    @ObservedObject var store: FitStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    /// Where the finger that's drawing went down.
    @State private var touchStart: CGPoint?
    @GestureState private var isTouching = false
    @State private var showingSettings = false
    @State private var confirmingRestart = false

    var body: some View {
        game
            .confirmationDialog("Start a new puzzle?", isPresented: $confirmingRestart, titleVisibility: .visible) {
                Button("New Puzzle", role: .destructive) { restart() }
                Button("Clear This Puzzle") { restart(samePuzzle: true) }
            }
            .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
                FitSettingsView(store: store)
                    // Opens below a video at the top of the screen.
                    .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                    .presentationContentInteraction(.scrolls)
            }
    }

    // MARK: Sections

    /// The whole screen, apart from what opens over it.
    private var game: some View {
        screen
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(theme.text)
            .vibration(.impact(weight: .light), trigger: store.game.placed.count) { old, new in new > old }
            .vibration(.error, trigger: store.misses)
            .vibration(.success, trigger: store.solved) { old, new in new == old + 1 }
            .onChange(of: isTouching) {
                // Something else, such as a call, can interrupt a drag.
                if !isTouching { letGo() }
            }
    }

    private var screen: some View {
        GeometryReader { proxy in
            // Only the score goes in the video area. See `BoardLayout`.
            let layout = BoardLayout(size: proxy.size, gridSize: store.gridSize, video: video, trayHeight: FitLayout.trayHeight)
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
                    FitTray(game: store.game, columns: FitPieces.mostKinds)
                        .frame(height: FitLayout.trayHeight)
                        .padding(.horizontal, 12)
                    controls
                        .padding(.horizontal, 18)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    private var scores: some View {
        ScoreView(score: store.game.piecesLeft, label: "Pieces left", caption: "Pieces left · \(store.solved) solved")
    }

    private var homeButton: some View { IconButton(icon: "house.fill", label: "All games", action: goHome) }

    private var undoButton: some View {
        IconButton(icon: "arrow.uturn.backward", label: "Undo", action: store.undo)
            .disabled(!store.game.canUndo)
            .opacity(store.game.canUndo ? 1 : 0.35)
    }

    private var hintButton: some View {
        IconButton(icon: "lightbulb.fill", label: "Hint") {
            Motion.animate(.easeOut(duration: 0.2)) { store.hint() }
        }
        .disabled(store.game.isSolved)
        .opacity(store.game.isSolved ? 0.35 : 1)
    }

    private var settingsButton: some View {
        IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
    }

    private var restartButton: some View {
        IconButton(icon: "arrow.counterclockwise", label: "New puzzle") {
            if store.game.canUndo { confirmingRestart = true } else { restart() }
        }
    }

    private var controls: some View {
        HStack(spacing: 0) {
            homeButton
            Spacer(minLength: 0)
            undoButton
            Spacer(minLength: 0)
            hintButton
            Spacer(minLength: 0)
            settingsButton
            Spacer(minLength: 0)
            restartButton
        }
        .frame(height: BoardLayout.controlsHeight)
    }

    /// The controls when they're beside a vertical video.
    private var sideColumn: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            FitTray(game: store.game, columns: 3)
                .padding(.bottom, 6)
            HStack(spacing: 14) {
                undoButton
                hintButton
            }
            HStack(spacing: 0) {
                homeButton
                Spacer(minLength: 0)
                settingsButton
                Spacer(minLength: 0)
                restartButton
            }
            .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity)
    }

    private func board(_ layout: BoardLayout) -> some View {
        let game = store.game
        return FitBoard(
            size: game.size, open: game.open, placed: game.placed, drawing: game.drawing, isMatch: game.drawnKind != nil,
            cellSize: layout.cellSize
        )
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($isTouching) { _, isTouching, _ in isTouching = true }
                .onChanged { touch in
                    if touchStart != touch.startLocation {
                        touchStart = touch.startLocation
                        if let cell = cell(at: touch.startLocation, layout, reach: 0.5) { store.startDrawing(at: cell) }
                    }
                    if let cell = cell(at: touch.location, layout, reach: 0.36) { store.draw(to: cell) }
                }
                .onEnded { _ in letGo() }
        )
        .allowsHitTesting(!game.isSolved)
        .padding(BoardLayout.border)
        .background(theme.board, in: .rect(cornerRadius: 14))
        .padding(-BoardLayout.border)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Board, \(game.size) by \(game.size). \(game.piecesLeft) of \(game.answer.count) pieces left.")
        .overlay {
            if game.isSolved { solvedCard }
        }
    }

    /// The closest cell, even if the finger is off the side of the board. There's none near the
    /// corners of a cell, so that cutting one doesn't add a cell by accident.
    /// - Parameter reach: how far from the middle of a cell to count, as a share of its size.
    private func cell(at point: CGPoint, _ layout: BoardLayout, reach: CGFloat) -> Int? {
        let size = store.gridSize
        func place(_ distance: CGFloat) -> (cell: Int, off: CGFloat) {
            let place = min(CGFloat(size) - 0.5, max(0.5, distance / max(1, layout.cellSize)))
            return (Int(place), abs(place - place.rounded(.down) - 0.5))
        }
        let row = place(point.y), col = place(point.x)
        return row.off <= reach || col.off <= reach ? row.cell * size + col.cell : nil
    }

    private func letGo() {
        guard touchStart != nil else { return }
        touchStart = nil
        Motion.animate(.easeOut(duration: 0.12)) { store.stopDrawing() }
    }

    private var solvedCard: some View {
        let message = switch store.game.hints {
        case 0: "Every piece fits, without a hint."
        case 1: "Every piece fits, with 1 hint."
        default: "Every piece fits, with \(store.game.hints) hints."
        }
        return ResultCard(title: "Solved!", message: message, button: "Next Puzzle") { restart() }
    }

    private func restart(samePuzzle: Bool = false) {
        Motion.animate(.easeInOut(duration: 0.2)) { store.restart(samePuzzle: samePuzzle) }
    }
}
