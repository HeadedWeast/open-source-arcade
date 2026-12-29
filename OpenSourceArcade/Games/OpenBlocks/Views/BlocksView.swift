import SwiftUI

struct BlocksView: View {
    private struct Drag: Equatable {
        var slot: Int
        var finger: DragLayout.Finger
    }

    private static let space = "game"

    @ObservedObject var store: BlocksStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    @AppStorage(DragLayout.speedKey) private var dragSpeed = DragLayout.defaultSpeed
    // Resets by itself if the system cancels the drag, so shapes never get stuck.
    @GestureState private var drag: Drag?
    @State private var boardOrigin = CGPoint.zero
    /// See `BoardView.landing`.
    @State private var landing = CGSize.zero
    @State private var confirmingRestart = false
    @State private var showingSettings = false

    var body: some View {
        GeometryReader { proxy in
            let screen = ScreenLayout(
                size: proxy.size, gridSize: store.game.board.size,
                pieceCount: store.game.tray.count, video: video
            )
            let layout = DragLayout(
                boardOrigin: boardOrigin, cellSize: screen.cellSize, boardSize: screen.boardWidth,
                trayIsAbove: video.isTall, speed: dragSpeed
            )

            // Only the score goes in the video area. See `ScreenLayout`.
            VStack(spacing: 0) {
                if video.isTall {
                    HStack(spacing: 0) {
                        if video == .tallRight { sideColumn(layout, screen) }
                        scores
                            .padding(.horizontal, 8)
                            .frame(width: screen.videoSize.width)
                            .padding(video == .tallLeft ? .leading : .trailing, ScreenLayout.tallVideoMargin)
                        if video == .tallLeft { sideColumn(layout, screen) }
                    }
                    .frame(height: screen.videoSize.height)
                } else {
                    scores
                        .frame(maxWidth: .infinity, minHeight: screen.videoSize.height, maxHeight: .infinity)
                }
                boardView(layout)
                    .padding(.top, ScreenLayout.boardTopGap)
                    .padding(.bottom, video.isTall ? ScreenLayout.boardTopGap : ScreenLayout.boardBottomGap)
                if !video.isTall {
                    tray(layout, screen)
                    controls
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .overlay(alignment: .topLeading) { draggedShape(layout) }
            .overlay { if store.game.isOver { gameOver(screen) } }
            .coordinateSpace(.named(Self.space))
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sensoryFeedback(.impact, trigger: store.moves)
        .sensoryFeedback(.success, trigger: store.clears)
        .confirmationDialog("Start a new game?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("New Game", role: .destructive, action: restart)
        }
        .sheet(isPresented: $showingSettings) {
            BlocksSettingsView(store: store)
                // Opens below a video at the top of the screen.
                .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                // Scrolls in place, so it only grows over the video if it's pulled up.
                .presentationContentInteraction(.scrolls)
        }
    }

    // MARK: Sections

    private var scores: some View {
        VStack(spacing: 4) {
            Text(store.game.score, format: .number)
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .accessibilityLabel("Score \(store.game.score)")
            Text("Best \(store.best)")
                .font(.headline)
                .foregroundStyle(theme.text.opacity(0.7))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }

    private var controls: some View {
        HStack(spacing: 0) {
            iconButton("house.fill", label: "All games", action: goHome)
            Spacer(minLength: 0)
            iconButton("gearshape.fill", label: "Settings") { showingSettings = true }
            Spacer(minLength: 0)
            iconButton("arrow.counterclockwise", label: "New game") { confirmingRestart = true }
        }
        .padding(.horizontal, video.isTall ? 8 : 18) // A vertical video leaves less room.
        .frame(height: ScreenLayout.controlsHeight)
    }

    /// Everything beside a vertical video.
    private func sideColumn(_ layout: DragLayout, _ screen: ScreenLayout) -> some View {
        VStack(spacing: 0) {
            tray(layout, screen)
                .frame(maxHeight: .infinity)
            controls
        }
    }

    private func iconButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3.bold())
                .frame(width: 44, height: 44)
                .background(theme.board, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func boardView(_ layout: DragLayout) -> some View {
        var preview: Set<Cell> = []
        var clearing: Set<Cell> = []
        var color = Color.clear
        if let drag, let shape = shape(in: drag.slot),
           let target = layout.targetCell(for: shape, finger: drag.finger),
           let cells = store.game.board.cells(for: shape, at: target) {
            preview = Set(cells)
            clearing = store.game.cellsCleared(byPlacing: shape, at: target)
            color = theme.block(shape.color)
        }
        return BoardView(
            board: store.fullBoard ?? store.game.board, cellSize: layout.cellSize,
            preview: preview, previewColor: color, clearing: clearing, landing: landing
        )
        .onGeometryChange(for: CGPoint.self) { $0.frame(in: .named(Self.space)).origin } action: {
            boardOrigin = $0
        }
    }

    /// The shapes on offer: in a row, or stacked beside a vertical video.
    private func tray(_ layout: DragLayout, _ screen: ScreenLayout) -> some View {
        let slots = store.game.tray.indices
        return VStack(spacing: 0) {
            ForEach(Array(stride(from: 0, to: slots.count, by: screen.trayColumns)), id: \.self) { first in
                HStack(spacing: 0) {
                    ForEach(slots.clamped(to: first..<first + screen.trayColumns), id: \.self) { slot in
                        traySlot(slot, layout, size: screen.traySlotSize)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func traySlot(_ slot: Int, _ layout: DragLayout, size: CGFloat) -> some View {
        ZStack {
            Color.clear
            if let shape = shape(in: slot) {
                ShapeView(shape: shape, cellSize: size / 5.5) // Up to five blocks long
                    .opacity(drag?.slot == slot ? 0 : store.game.board.hasRoom(for: shape) ? 1 : 0.3)
                    .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .identity))
            }
        }
        .frame(width: size, height: size)
        .contentShape(.rect)
        .gesture(dragGesture(slot: slot, layout: layout))
    }

    @ViewBuilder
    private func draggedShape(_ layout: DragLayout) -> some View {
        if let drag, let shape = shape(in: drag.slot) {
            let origin = layout.shapeOrigin(for: shape, finger: drag.finger)
            ShapeView(shape: shape, cellSize: layout.cellSize)
                .offset(x: origin.x, y: origin.y)
                .allowsHitTesting(false)
                .transition(.identity) // The board's own blocks take over at once.
        }
    }

    private func gameOver(_ screen: ScreenLayout) -> some View {
        VStack(spacing: 16) {
            Text("Game Over").font(.system(.largeTitle, design: .rounded).bold())
            Text("You scored \(store.game.score)").font(.title3)
            Button(action: restart) {
                Text("Play Again")
                    .font(.headline)
                    .foregroundStyle(theme.background)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(theme.text, in: .capsule)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, screen.videoSize.height)
        .background(theme.background.opacity(0.85).ignoresSafeArea())
        .transition(.opacity)
    }

    // MARK: Actions

    /// The shape in a tray slot. The next deal can have fewer slots, so a drag or
    /// a view that's animating away may ask for one that's gone.
    private func shape(in slot: Int) -> Shape? {
        store.game.tray.indices.contains(slot) ? store.game.tray[slot] : nil
    }

    private func dragGesture(slot: Int, layout: DragLayout) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .updating($drag) { value, drag, _ in
                // Ignore a second finger while another shape is being dragged.
                if drag == nil || drag?.slot == slot {
                    drag = Drag(slot: slot, finger: .init(start: value.startLocation, now: value.location))
                }
            }
            .onEnded { value in
                let finger = DragLayout.Finger(start: value.startLocation, now: value.location)
                guard let shape = shape(in: slot),
                      let target = layout.targetCell(for: shape, finger: finger) else { return }
                place(slot: slot, at: target, from: layout.shapeOrigin(for: shape, finger: finger), layout)
            }
    }

    /// Slides the shape from where it was let go into its cells, then clears full lines.
    private func place(slot: Int, at target: Cell, from origin: CGPoint, _ layout: DragLayout) {
        landing = CGSize(
            width: origin.x - layout.boardOrigin.x - CGFloat(target.col) * layout.cellSize,
            height: origin.y - layout.boardOrigin.y - CGFloat(target.row) * layout.cellSize
        )
        withAnimation(.easeOut(duration: 0.15)) { store.place(slot: slot, at: target) }

        guard store.fullBoard != nil else { return }
        let move = store.moves
        Task {
            try? await Task.sleep(for: .seconds(0.2))
            // The next shape may already be down, with its own lines to clear.
            guard store.moves == move else { return }
            withAnimation(.easeOut(duration: 0.3)) { store.clearFullLines() }
        }
    }

    private func restart() {
        withAnimation { store.restart() }
    }
}
