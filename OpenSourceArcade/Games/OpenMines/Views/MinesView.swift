import SwiftUI

struct MinesView: View {
    @ObservedObject var store: MinesStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    /// Whether a tap places a flag, and holding opens a tile, instead of the other way around.
    @State private var isFlagging = false
    @State private var showingSettings = false
    @State private var confirmingRestart = false

    var body: some View {
        GeometryReader { proxy in
            // Only the time goes in the video area. See `BoardLayout`.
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
                    HStack(spacing: 0) {
                        homeButton
                        Spacer(minLength: 0)
                        flagButton
                        Spacer(minLength: 0)
                        settingsButton
                        Spacer(minLength: 0)
                        restartButton
                    }
                    .frame(height: BoardLayout.controlsHeight)
                    .padding(.horizontal, 18)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sensoryFeedback(.impact(weight: .light), trigger: store.game.opened)
        .sensoryFeedback(.impact(weight: .medium), trigger: store.game.flags)
        .sensoryFeedback(trigger: store.game.isOver) { _, isOver in
            isOver ? (store.game.isWon ? .success : .error) : nil
        }
        .task(id: isTiming) {
            while isTiming, (try? await Task.sleep(for: .seconds(1))) != nil { store.tick() }
        }
        .confirmationDialog("Start a new game?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("New Game", role: .destructive, action: restart)
        }
        .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
            MinesSettingsView(store: store)
                // Opens below a video at the top of the screen.
                .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                .presentationContentInteraction(.scrolls)
        }
    }

    /// The clock stops while the board can't be played.
    private var isTiming: Bool {
        store.game.hasStarted && !store.game.isOver && !showingSettings && !confirmingRestart && scenePhase == .active
    }

    // MARK: Sections

    private var scores: some View {
        let time = Self.time(store.game.seconds)
        return ScoreView(
            score: store.game.minesLeft, label: "Mines left",
            caption: "Mines · \(time)" + (store.best > 0 ? " · Best \(Self.time(store.best))" : "")
        )
    }

    /// Such as 1:05.
    static func time(_ seconds: Int) -> String {
        "\(seconds / 60):" + (seconds % 60 < 10 ? "0" : "") + "\(seconds % 60)"
    }

    private var homeButton: some View {
        IconButton(icon: "house.fill", label: "All games", action: goHome)
    }

    private var settingsButton: some View {
        IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
    }

    private var restartButton: some View {
        IconButton(icon: "arrow.counterclockwise", label: "New game") {
            if store.game.hasStarted, !store.game.isOver { confirmingRestart = true } else { restart() }
        }
    }

    /// Filled in while taps place flags.
    private var flagButton: some View {
        Button { isFlagging.toggle() } label: {
            Image(systemName: "flag.fill")
                .font(.title3.bold())
                .foregroundStyle(isFlagging ? theme.background : theme.text)
                .frame(width: 64, height: 44)
                .background(isFlagging ? theme.text : theme.board, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tap to flag")
        .accessibilityAddTraits(isFlagging ? .isSelected : [])
    }

    /// The controls when they're beside a vertical video.
    private var sideColumn: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            flagButton
            HStack(spacing: 0) {
                homeButton
                Spacer(minLength: 0)
                settingsButton
                Spacer(minLength: 0)
                restartButton
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
    }

    private func board(_ layout: BoardLayout) -> some View {
        let game = store.game
        return VStack(spacing: 0) {
            ForEach(0..<game.size, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<game.size, id: \.self) { col in
                        tile(row * game.size + col, size: layout.cellSize)
                    }
                }
            }
        }
        .id(store.games)
        .allowsHitTesting(!game.isOver)
        .padding(BoardLayout.border)
        .background(theme.board, in: .rect(cornerRadius: 14))
        .padding(-BoardLayout.border)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "Board, \(game.size) by \(game.size), with \(game.mineCount) mines. \(game.opened.count) tiles open, \(game.flags.count) flags."
        )
        .overlay {
            if game.isWon {
                let seconds = max(1, game.seconds)
                let isBest = seconds == store.best
                ResultCard(
                    title: "All Clear!", message: "\(Self.time(seconds))\(isBest ? ", your best time" : "")",
                    button: "Play Again", action: restart
                )
            } else if game.isLost {
                ResultCard(title: "Boom!", message: "That was a mine.", button: "Play Again", action: restart)
            }
        }
    }

    private func tile(_ tile: Int, size: CGFloat) -> some View {
        MineTileView(face: face(of: tile), size: size)
            .equatable()
            .contentShape(.rect)
            // Holding comes first, or letting go afterwards would count as a tap.
            .gesture(
                LongPressGesture(minimumDuration: 0.3)
                    .onEnded { _ in play(tile, flag: !isFlagging) }
                    .exclusively(before: TapGesture().onEnded { play(tile, flag: isFlagging) })
            )
    }

    private func play(_ tile: Int, flag: Bool) {
        Motion.animate(.easeOut(duration: 0.12)) {
            // Open tiles can't be flagged, so touching one always opens its neighbors.
            if flag, !store.game.opened.contains(tile) { store.toggleFlag(tile) } else { store.open(tile) }
        }
    }

    private func face(of tile: Int) -> MineTileView.Face {
        let game = store.game
        if game.opened.contains(tile) { return .number(game.number(at: tile)) }
        if game.hit.contains(tile) { return .hit }
        let isMine = game.mines.contains(tile)
        if game.flags.contains(tile) { return game.isLost && !isMine ? .wrongFlag : .flag }
        return game.isLost && isMine ? .mine : .hidden
    }

    private func restart() {
        Motion.animate(.easeInOut(duration: 0.2)) { store.restart() }
    }
}
