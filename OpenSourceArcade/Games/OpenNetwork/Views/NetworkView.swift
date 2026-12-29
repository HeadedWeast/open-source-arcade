import SwiftUI

struct NetworkView: View {
    @ObservedObject var store: NetworkStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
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
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sensoryFeedback(.impact(weight: .light), trigger: store.game.turns)
        .sensoryFeedback(.impact(weight: .medium), trigger: store.game.locked)
        .sensoryFeedback(.success, trigger: store.solved) { $1 == $0 + 1 }
        .confirmationDialog("Start a new puzzle?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("New Puzzle", role: .destructive, action: restart)
        }
        .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
            NetworkSettingsView(store: store)
                // Opens below a video at the top of the screen.
                .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                .presentationContentInteraction(.scrolls)
        }
    }

    // MARK: Sections

    private var scores: some View {
        ScoreView(score: store.game.moves, label: "Moves", caption: "Moves · \(store.solved) solved")
    }

    private var controls: some View {
        HStack(spacing: 0) {
            IconButton(icon: "house.fill", label: "All games", action: goHome)
            Spacer(minLength: 0)
            IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
            Spacer(minLength: 0)
            IconButton(icon: "arrow.counterclockwise", label: "New puzzle") { confirmingRestart = true }
        }
        .frame(height: BoardLayout.controlsHeight)
    }

    /// The controls when they're beside a vertical video.
    private var sideColumn: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            controls
                .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity)
    }

    private func board(_ layout: BoardLayout) -> some View {
        let game = store.game
        let connected = game.connected
        let isSolved = game.isSolved
        let computers = (0..<game.size * game.size).filter(game.isComputer)
        return ZStack {
            grid(layout) { tile in
                CellShape(color: game.locked.contains(tile) ? theme.board : theme.emptyCell, size: layout.cellSize)
            }
            grid(layout) { tile in
                NetworkTileView(
                    wires: game.answer[tile], turns: game.turns[tile],
                    device: tile == game.server ? .server : game.isComputer(tile) ? .computer : .none,
                    isConnected: connected.contains(tile), size: layout.cellSize
                )
                .equatable()
                .overlay(alignment: .topTrailing) {
                    if game.locked.contains(tile), !isSolved {
                        Image(systemName: "lock.fill")
                            .font(.system(size: max(8, layout.cellSize * 0.2)))
                            .padding(layout.cellSize * 0.09)
                    }
                }
                .contentShape(.rect)
                // Holding comes first, or letting go afterwards would count as a tap.
                .gesture(
                    LongPressGesture(minimumDuration: 0.35)
                        .onEnded { _ in store.toggleLock(tile) }
                        .exclusively(before: TapGesture().onEnded {
                            withAnimation(.easeOut(duration: 0.15)) { store.turn(tile) }
                        })
                )
            }
            // A new puzzle's tiles shouldn't turn into place from the last one's.
            .id(store.games)
            .allowsHitTesting(!isSolved)
        }
        .padding(BoardLayout.border)
        .background(theme.board, in: .rect(cornerRadius: 14))
        .padding(-BoardLayout.border)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "Board, \(game.size) by \(game.size). \(computers.filter(connected.contains).count) of \(computers.count) computers connected."
        )
        .overlay {
            if isSolved { solvedCard }
        }
    }

    private func grid(_ layout: BoardLayout, @ViewBuilder tile: @escaping (Int) -> some View) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<store.gridSize, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<store.gridSize, id: \.self) { col in
                        tile(row * store.gridSize + col)
                    }
                }
            }
        }
    }

    /// Small enough that the finished network can be seen around it.
    private var solvedCard: some View {
        let (moves, fewest) = (store.game.moves, store.game.fewestMoves)
        return VStack(spacing: 10) {
            Text("Connected!").font(.system(.title2, design: .rounded).bold())
            Text(moves <= fewest ? "\(moves) moves, a perfect score" : "\(moves) moves. The fewest is \(fewest).")
                .font(.subheadline)
            Button(action: restart) {
                Text("Next Puzzle")
                    .font(.headline)
                    .foregroundStyle(theme.background)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(theme.text, in: .capsule)
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(theme.background.opacity(0.95), in: .rect(cornerRadius: 24))
        .transition(.scale(scale: 0.8).combined(with: .opacity).animation(.easeOut(duration: 0.25).delay(0.6)))
    }

    private func restart() {
        withAnimation(.easeInOut(duration: 0.2)) { store.restart() }
    }
}
