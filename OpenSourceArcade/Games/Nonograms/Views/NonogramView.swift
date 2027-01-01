import SwiftUI

struct NonogramView: View {
    @ObservedObject var store: NonogramStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    @AppStorage(NonogramStore.crossesOffKey) private var crossesOff = true
    /// Where the finger that's marking squares went down.
    @State private var touchStart: CGPoint?
    /// The square under the finger.
    @State private var touched: Int?
    @GestureState private var isTouching = false
    @State private var showingSettings = false
    @State private var showingList = false
    @State private var confirmingClear = false

    var body: some View {
        screen
            .background(theme.background.ignoresSafeArea())
            .foregroundStyle(theme.text)
            .vibration(.selection, trigger: store.game.marks) { old, new in
                // Not when another puzzle opens.
                touched != nil && old.count == new.count
            }
            .vibration(.success, trigger: store.wins)
            .onChange(of: isTouching) {
                // Something else, such as a call, can interrupt a drag.
                if !isTouching { letGo() }
            }
            .confirmationDialog("Clear this puzzle?", isPresented: $confirmingClear, titleVisibility: .visible) {
                Button("Clear Puzzle", role: .destructive) { change { store.clear() } }
            }
            .sheet(isPresented: $showingList) {
                NavigationStack {
                    NonogramList(store: store, page: store.isDrawing ? .mine : .size(store.game.size)) { showingList = false }
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showingList = false }
                            }
                        }
                }
                    .presentationDetents(detents)
            }
            .sheet(isPresented: $showingSettings) {
                NonogramSettingsView(store: store)
                    .presentationDetents(detents)
                    .presentationContentInteraction(.scrolls)
            }
    }

    /// Opens below a video at the top of the screen.
    private var detents: Set<PresentationDetent> { [.fraction(video.isTall ? 0.45 : 0.65), .large] }

    // MARK: Sections

    private var screen: some View {
        GeometryReader { proxy in
            // Only the score goes in the video area. See `NonogramLayout`.
            let layout = NonogramLayout(
                size: proxy.size, rowClues: store.game.rowClues, colClues: store.game.colClues, video: video
            )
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
                puzzle(layout)
                    .padding(.vertical, BoardLayout.gap)
                if !video.isTall {
                    tray
                        .frame(height: NonogramLayout.trayHeight)
                        .padding(.horizontal, 18)
                    controls
                        .padding(.horizontal, 18)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    private var scores: some View {
        ScoreView(
            score: store.number, label: store.isDrawing ? "My puzzle" : "Puzzle",
            caption: store.isDrawing
                ? "My puzzles · \(store.game.size)×\(store.game.size)"
                : "Puzzle · \(store.solvedCount) of \(NonogramPicture.all.count) solved"
        )
    }

    /// Chooses what a finger does or, once the puzzle is solved, names the picture.
    @ViewBuilder
    private var tray: some View {
        if store.game.isSolved {
            let layout = video.isTall ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 16))
            layout {
                VStack(alignment: video.isTall ? .center : .leading, spacing: 2) {
                    Text(store.game.picture.name)
                        .font(.system(.title3, design: .rounded).bold())
                    Text(hintMessage)
                        .font(.subheadline)
                        .foregroundStyle(theme.text.opacity(0.7))
                }
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(video.isTall ? .center : .leading)
                if !video.isTall { Spacer(minLength: 0) }
                Button {
                    if let next = store.next { change { store.open(next) } } else { showingList = true }
                } label: {
                    Text(store.next == nil ? "All Puzzles" : "Next Puzzle")
                        .font(.headline)
                        .lineLimit(1)
                        .foregroundStyle(theme.background)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(theme.text, in: .capsule)
                }
                .buttonStyle(.plain)
            }
            .transition(.opacity)
        } else {
            HStack(spacing: 4) {
                toolButton(.filled, icon: "square.fill", label: "Fill squares")
                toolButton(.crossed, icon: "xmark", label: "Cross off squares")
            }
            .padding(4)
            .background(theme.board, in: .capsule)
            .transition(.opacity)
        }
    }

    private var hintMessage: String {
        switch store.game.hints {
        case 0: "Solved without a hint"
        case 1: "Solved with 1 hint"
        default: "Solved with \(store.game.hints) hints"
        }
    }

    private func toolButton(_ tool: NonogramGame.Mark, icon: String, label: String) -> some View {
        let isChosen = store.tool == tool
        return Button { store.tool = tool } label: {
            Image(systemName: icon)
                .font(.title3.bold())
                .foregroundStyle(isChosen ? theme.background : theme.text.opacity(0.6))
                .frame(width: 66, height: 44)
                .background(isChosen ? theme.text : .clear, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var homeButton: some View { IconButton(icon: "house.fill", label: "All games", action: goHome) }

    private var undoButton: some View {
        IconButton(icon: "arrow.uturn.backward", label: "Undo", action: store.undo)
            .disabled(!store.game.canUndo)
            .opacity(store.game.canUndo ? 1 : 0.35)
    }

    private var hintButton: some View {
        IconButton(icon: "lightbulb.fill", label: "Hint") { change { store.hint() } }
            .disabled(store.game.isSolved)
            .opacity(store.game.isSolved ? 0.35 : 1)
    }

    private var listButton: some View {
        IconButton(icon: "square.grid.2x2.fill", label: "All puzzles") { showingList = true }
    }

    private var settingsButton: some View {
        IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
    }

    private var clearButton: some View {
        IconButton(icon: "arrow.counterclockwise", label: "Clear puzzle") { confirmingClear = true }
            .disabled(!store.game.isStarted)
            .opacity(store.game.isStarted ? 1 : 0.35)
    }

    private var controls: some View {
        HStack(spacing: 0) {
            homeButton
            Spacer(minLength: 0)
            undoButton
            Spacer(minLength: 0)
            hintButton
            Spacer(minLength: 0)
            clearButton
            Spacer(minLength: 0)
            listButton
            Spacer(minLength: 0)
            settingsButton
        }
        .frame(height: BoardLayout.controlsHeight)
    }

    /// The controls when they're beside a vertical video.
    private var sideColumn: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            tray
                .padding(.bottom, 8)
            HStack(spacing: 0) {
                undoButton
                Spacer(minLength: 0)
                hintButton
                Spacer(minLength: 0)
                clearButton
            }
            HStack(spacing: 0) {
                homeButton
                Spacer(minLength: 0)
                listButton
                Spacer(minLength: 0)
                settingsButton
            }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
    }

    // MARK: Board

    private func puzzle(_ layout: NonogramLayout) -> some View {
        let game = store.game
        let finished = game.finishedLines
        return VStack(alignment: .trailing, spacing: 0) {
            HStack(spacing: 0) {
                ForEach(0..<game.size, id: \.self) { col in
                    NonogramClues(
                        clues: game.colClues[col], isRow: false, isFinished: finished[game.size + col],
                        isTouched: touched.map { $0 % game.size == col } ?? false, cellSize: layout.cellSize
                    )
                    .frame(width: layout.cellSize)
                }
            }
            .frame(height: layout.clueHeight)
            .opacity(game.isSolved ? 0 : 1)
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    ForEach(0..<game.size, id: \.self) { row in
                        NonogramClues(
                            clues: game.rowClues[row], isRow: true, isFinished: finished[row],
                            isTouched: touched.map { $0 / game.size == row } ?? false, cellSize: layout.cellSize
                        )
                        .frame(height: layout.cellSize)
                    }
                }
                .frame(width: layout.clueWidth)
                .opacity(game.isSolved ? 0 : 1)
                board(layout, finished: finished)
            }
        }
        // The picture moves to the middle once the numbers are gone.
        .offset(x: game.isSolved ? -layout.clueWidth / 2 : 0)
    }

    private func board(_ layout: NonogramLayout, finished: [Bool]) -> some View {
        let game = store.game
        let lines = crossesOff ? zip(NonogramSolver.lines(size: game.size), finished).filter(\.1).flatMap(\.0) : []
        return NonogramBoard(
            size: game.size, marks: game.marks, crossedOff: Set(lines), isSolved: game.isSolved,
            color: theme.block(store.number), cellSize: layout.cellSize
        )
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($isTouching) { _, isTouching, _ in isTouching = true }
                .onChanged { touch in
                    if touchStart != touch.startLocation {
                        touchStart = touch.startLocation
                        let cell = cell(at: touch.startLocation, layout)
                        touched = cell
                        store.startStroke(at: cell)
                    }
                    let cell = cell(at: touch.location, layout)
                    if cell != touched {
                        touched = cell
                        withAnimation(nil) { store.moveStroke(to: cell) }
                    }
                }
                .onEnded { _ in letGo() }
        )
        .allowsHitTesting(!game.isSolved)
        .background {
            RoundedRectangle(cornerRadius: 8).fill(theme.board).padding(-3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(game.isSolved ? "Solved. The picture is \(game.picture.name)." : "Board, \(game.size) by \(game.size)")
    }

    /// The closest square, even if the finger is off the side of the board.
    private func cell(at point: CGPoint, _ layout: NonogramLayout) -> Int {
        let size = store.game.size
        func place(_ distance: CGFloat) -> Int { min(size - 1, max(0, Int(distance / max(1, layout.cellSize)))) }
        return place(point.y) * size + place(point.x)
    }

    private func letGo() {
        guard touchStart != nil else { return }
        touchStart = nil
        touched = nil
        store.endStroke()
    }

    private func change(_ body: () -> Void) {
        Motion.animate(.easeInOut(duration: 0.25), body)
    }
}
