import SwiftUI

struct TrafficView: View {
    @ObservedObject var store: TrafficStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    @State private var showingSettings = false
    @State private var confirmingRestart = false
    @State private var showingWarning = false
    /// The vehicle that a hint points at.
    @State private var hint: Int?
    /// Whether a hint was asked for before there was one.
    @State private var isWaitingForHint = false

    var body: some View {
        game
            .confirmationDialog("Start a new puzzle?", isPresented: $confirmingRestart, titleVisibility: .visible) {
                Button("New Puzzle", role: .destructive) { restart() }
                Button("Start This One Over") { restart(samePuzzle: true) }
            }
            .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
                TrafficSettingsView(store: store)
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
            .vibration(.impact(weight: .light), trigger: store.game.state.sent.count) { old, new in new > old }
            .vibration(.error, trigger: store.bumps.values.reduce(0, +)) { old, new in new > old }
            .vibration(.success, trigger: store.game.isSolved) { _, isSolved in isSolved }
            .vibration(.warning, trigger: store.game.isStuck) { _, isStuck in isStuck }
            .task(id: store.turn) { await store.think() }
            .onChange(of: store.turn) {
                hint = nil
                isWaitingForHint = false
                showingWarning = false
            }
            .onChange(of: store.advice) {
                if isWaitingForHint, store.advice != .thinking { askForHint() }
            }
    }

    private var screen: some View {
        GeometryReader { proxy in
            // Only the score goes in the video area. See `BoardLayout`.
            let layout = BoardLayout(
                size: proxy.size, gridSize: store.gridSize, video: video, trayHeight: TrafficLayout.trayHeight
            )
            VStack(spacing: 0) {
                if video.isTall {
                    let sideWidth = proxy.size.width - layout.videoSize.width - ScreenLayout.tallVideoMargin
                    HStack(spacing: 0) {
                        if video == .tallRight { sideColumn(width: sideWidth) }
                        scores
                            .padding(.horizontal, 8)
                            .frame(width: layout.videoSize.width)
                            .padding(video == .tallLeft ? .leading : .trailing, ScreenLayout.tallVideoMargin)
                        if video == .tallLeft { sideColumn(width: sideWidth) }
                    }
                    .frame(height: layout.videoSize.height)
                } else {
                    scores
                        .frame(maxWidth: .infinity)
                        .frame(height: layout.videoSize.height)
                    TrafficTray(game: store.game, width: proxy.size.width - 2 * ScreenLayout.sideMargin, rows: 1)
                        .frame(height: TrafficLayout.trayHeight)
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
        ScoreView(score: store.game.peopleLeft, label: "People left", caption: "People left · \(store.solved) solved")
    }

    private var homeButton: some View { IconButton(icon: "house.fill", label: "All games", action: goHome) }

    private var undoButton: some View {
        IconButton(icon: "arrow.uturn.backward", label: "Undo") { undo(1) }
            .disabled(!store.game.canUndo)
            .opacity(store.game.canUndo ? 1 : 0.35)
    }

    /// Turns into a warning sign when the puzzle can't be solved.
    private var hintButton: some View {
        let isLost = store.advice.isLost
        let icon = isLost ? "exclamationmark.triangle.fill" : isWaitingForHint ? "ellipsis" : "lightbulb.fill"
        return IconButton(icon: icon, label: isLost ? "Can't be solved" : "Hint") { askForHint() }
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
    private func sideColumn(width: CGFloat) -> some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            TrafficTray(game: store.game, width: width - 8, rows: 4)
                .padding(.bottom, 8)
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
        .frame(width: width)
    }

    private func board(_ layout: BoardLayout) -> some View {
        let game = store.game
        return TrafficBoard(
            size: game.size, vehicles: game.vehicles, isInLot: game.isInLot, bumps: store.bumps,
            room: { game.room(ahead: $0).squares }, hint: hint, cellSize: layout.cellSize
        )
        .contentShape(.rect)
        .onTapGesture { point in
            let row = Int(point.y / max(1, layout.cellSize)), col = Int(point.x / max(1, layout.cellSize))
            guard (0..<game.size).contains(row), (0..<game.size).contains(col),
                  let vehicle = game.vehicle(at: row * game.size + col) else { return }
            store.send(vehicle)
        }
        .allowsHitTesting(!game.isSolved && !game.isStuck)
        .padding(BoardLayout.border)
        .background(theme.board, in: .rect(cornerRadius: 14))
        .padding(-BoardLayout.border)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lot, \(game.size) by \(game.size), with \(game.isInLot.filter { $0 }.count) vehicles.")
        .overlay {
            if game.isSolved {
                solvedCard
            } else if game.isStuck || showingWarning {
                stuckCard(isOver: game.isStuck)
            }
        }
        // Vehicles drive out over the stops.
        .zIndex(1)
    }

    private var solvedCard: some View {
        let message = switch store.game.hints {
        case 0: "Everyone's on their way, without a hint."
        case 1: "Everyone's on their way, with 1 hint."
        default: "Everyone's on their way, with \(store.game.hints) hints."
        }
        return ResultCard(title: "Solved!", message: message, button: "Next Puzzle") { restart() }
    }

    /// Shown when it's over, or when a hint was asked for and there isn't one.
    private func stuckCard(isOver: Bool) -> some View {
        let isLost = store.advice.isLost
        return VStack(spacing: 10) {
            Text(isOver ? "Traffic Jam" : isLost ? "Dead End" : "No Hint").font(.system(.title2, design: .rounded).bold())
            Text(isOver ? "Every stop is taken, and nobody can get on."
                : isLost ? "This can't be solved from here anymore."
                : "There are too many possibilities to check. There may still be a way.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
            if case .lost(let goBack?) = store.advice, goBack > 0 {
                cardButton(goBack == 1 ? "Go Back 1 Move" : "Go Back \(goBack) Moves", isMain: true) { undo(goBack) }
            }
            if isOver {
                cardButton("Start Over", isMain: false) { restart(samePuzzle: true) }
            } else {
                cardButton("Keep Playing", isMain: false) { Motion.animate { showingWarning = false } }
            }
        }
        .padding(20)
        .background(theme.background.opacity(0.95), in: .rect(cornerRadius: 24))
        .transition(Motion.isMinimal ? .identity : .scale(scale: 0.8).combined(with: .opacity))
    }

    private func cardButton(_ title: String, isMain: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(isMain ? theme.background : theme.text)
                .padding(.horizontal, 22)
                .padding(.vertical, isMain ? 12 : 8)
                .background(isMain ? theme.text : .clear, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }

    // MARK: Actions

    private func askForHint() {
        isWaitingForHint = false
        switch store.advice {
        case .thinking: isWaitingForHint = true
        // Asking again doesn't count as another hint.
        case .solvable: if hint == nil { Motion.animate { hint = store.hint() } }
        case .lost, .unknown: Motion.animate(.easeOut(duration: 0.2)) { showingWarning = true }
        }
    }

    private func undo(_ count: Int) {
        Motion.animate(.easeOut(duration: 0.2)) { store.undo(count) }
    }

    private func restart(samePuzzle: Bool = false) {
        Motion.animate(.easeInOut(duration: 0.2)) { store.restart(samePuzzle: samePuzzle) }
    }
}
