import SwiftUI

struct EscapeView: View {
    @ObservedObject var store: EscapeStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    @State private var showingSettings = false
    @State private var confirmingRestart = false
    @State private var drag: (slider: Int, distance: CGFloat)?
    /// Goes back to `false` even if the system takes the touch away.
    @GestureState private var isDragging = false

    var body: some View {
        screen
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(theme.text)
            .vibration(.impact(weight: .light), trigger: store.game?.places) { old, new in old != nil && new != nil && old != new }
            .vibration(.success, trigger: store.game?.isSolved == true) { _, isSolved in isSolved }
            .onAppear { store.prepare() }
            .onChange(of: isDragging) {
                if !isDragging, drag != nil { Motion.animate(.easeOut(duration: 0.12)) { drag = nil } }
            }
            .confirmationDialog("Start a new puzzle?", isPresented: $confirmingRestart, titleVisibility: .visible) {
                Button("New Puzzle", role: .destructive) { restart() }
                Button("Start This One Over") { restart(samePuzzle: true) }
            }
            .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
                EscapeSettingsView(store: store)
                    // Opens below a video at the top of the screen.
                    .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                    .presentationContentInteraction(.scrolls)
            }
    }

    // MARK: Sections

    private var screen: some View {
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
        }
    }

    private var scores: some View {
        ScoreView(
            score: store.game?.moves ?? 0, label: "Moves",
            caption: "Fewest \(store.game.map { "\($0.puzzle.fewest)" } ?? "–") · \(store.solved) solved"
        )
    }

    private var homeButton: some View { IconButton(icon: "house.fill", label: "All games", action: goHome) }

    private var undoButton: some View {
        let canUndo = store.game?.canUndo == true
        return IconButton(icon: "arrow.uturn.backward", label: "Undo") {
            Motion.animate(.easeOut(duration: 0.2)) { store.undo() }
        }
        .disabled(!canUndo)
        .opacity(canUndo ? 1 : 0.35)
    }

    private var hintButton: some View {
        let canHint = store.game?.isSolved == false
        return IconButton(icon: "lightbulb.fill", label: "Hint") { Task { await store.showHint() } }
            .disabled(!canHint)
            .opacity(canHint ? 1 : 0.35)
    }

    private var settingsButton: some View {
        IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
    }

    private var restartButton: some View {
        IconButton(icon: "arrow.counterclockwise", label: "New puzzle") {
            if store.game?.canUndo == true { confirmingRestart = true } else { restart() }
        }
        .disabled(store.game == nil)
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
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            undoButton
            hintButton
            restartButton
            settingsButton
            homeButton
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func board(_ layout: BoardLayout) -> some View {
        Group {
            if let game = store.game {
                EscapeBoard(game: game, drag: drag, hint: store.hint, cellSize: layout.cellSize)
                    .contentShape(.rect)
                    .gesture(dragging(game, cellSize: layout.cellSize))
                    .allowsHitTesting(!game.isSolved)
                    .background {
                        EscapeWall(puzzle: game.puzzle, cellSize: layout.cellSize)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Lot, \(game.puzzle.size) by \(game.puzzle.size), with \(game.places.count) cars.")
                    .overlay { if game.isSolved { solvedCard(game) } }
            } else {
                ProgressView()
                    .controlSize(.large)
                    .tint(theme.text)
                    .accessibilityLabel("Making a puzzle")
            }
        }
        .frame(width: layout.boardWidth, height: layout.boardWidth)
        .padding(BoardLayout.border)
        .background(theme.board, in: .rect(cornerRadius: 14))
        .padding(-BoardLayout.border)
        // The car drives out over what's around the lot.
        .zIndex(1)
    }

    private func solvedCard(_ game: EscapeGame) -> some View {
        let fewest = game.puzzle.fewest
        var message = game.moves == fewest
            ? "\(game.moves) moves, the fewest possible."
            : "\(game.moves) moves. It can be done in \(fewest)."
        if game.hints > 0 { message += game.hints == 1 ? "\nYou used 1 hint." : "\nYou used \(game.hints) hints." }
        return ResultCard(title: "Escaped!", message: message, button: "Next Puzzle") { restart() }
            .multilineTextAlignment(.center)
    }

    // MARK: Actions

    /// The car follows the finger along its lane, as far as there's room.
    private func dragging(_ game: EscapeGame, cellSize: CGFloat) -> some Gesture {
        func distance(_ value: DragGesture.Value, of slider: Int) -> CGFloat {
            let way = game.puzzle.sliders[slider].isVertical ? value.translation.height : value.translation.width
            let room = game.room(for: slider), place = game.places[slider]
            return min(max(way, CGFloat(room.lowerBound - place) * cellSize), CGFloat(room.upperBound - place) * cellSize)
        }
        return DragGesture(minimumDistance: 3)
            .updating($isDragging) { _, state, _ in state = true }
            .onChanged { value in
                let row = Int(value.startLocation.y / max(1, cellSize)), col = Int(value.startLocation.x / max(1, cellSize))
                guard (0..<game.puzzle.size).contains(row), (0..<game.puzzle.size).contains(col),
                      let slider = game.slider(at: row * game.puzzle.size + col) else { return }
                drag = (slider, distance(value, of: slider))
            }
            .onEnded { value in
                guard let slider = drag?.slider else { return }
                let place = game.places[slider] + Int((distance(value, of: slider) / max(1, cellSize)).rounded())
                let isOut = slider == 0 && place == game.puzzle.goal
                Motion.animate(isOut ? .easeIn(duration: 0.35) : .easeOut(duration: 0.12)) {
                    store.slide(slider, to: place)
                    drag = nil
                }
            }
    }

    private func restart(samePuzzle: Bool = false) {
        Motion.animate(.easeInOut(duration: 0.2)) { store.restart(samePuzzle: samePuzzle) }
    }
}
