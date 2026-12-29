import SwiftUI

struct SolitaireView: View {
    @ObservedObject var store: SolitaireStore
    /// Goes back to the home screen.
    let goHome: () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    /// The cards under the player's finger, and how far they've been dragged.
    @State private var dragged: Set<Card> = []
    @State private var distance = CGSize.zero
    @GestureState private var isTouching = false
    /// The cards that moved last, from the bottom one to the top one. They pass over the others.
    @State private var raised: [Card] = []
    @State private var isFinishing = false
    @State private var hint: SolitaireMove?
    /// Whether to show a hint as soon as there is one.
    @State private var isWaitingForHint = false
    @State private var showingWarning = false
    @State private var showingSettings = false
    @State private var confirmingRestart = false

    /// Any less than this is a tap.
    private static let shortestDrag: CGFloat = 8
    private static let move = Animation.spring(duration: 0.25, bounce: 0.1)

    var body: some View {
        GeometryReader { proxy in
            // Only the moves and time go in the video area.
            let layout = SolitaireLayout(size: proxy.size, video: video)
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
                table(layout)
                    .padding(.vertical, BoardLayout.gap)
                    // Dragged cards pass over the controls.
                    .zIndex(1)
                if !video.isTall {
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
                    .padding(.horizontal, 18)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sensoryFeedback(.impact(weight: .light), trigger: store.game.moves.count)
        .sensoryFeedback(trigger: store.game.isWon) { _, isWon in isWon ? .success : nil }
        .task(id: isTiming) {
            while isTiming, (try? await Task.sleep(for: .seconds(1))) != nil { store.tick() }
        }
        .task(id: isFinishing) { await finish() }
        .task(id: isFinishing ? -1 : store.turn) { if !isFinishing { await store.think() } }
        .onChange(of: store.turn) {
            hint = nil
            isWaitingForHint = false
        }
        .onChange(of: store.advice) { old, new in
            Motion.animate(.easeOut(duration: 0.2)) {
                if isWaitingForHint, new != .thinking { showHint() }
                if case .stuck = new {
                    // Only once, if they choose to keep playing.
                    if new.isLost, !old.isLost { showingWarning = true }
                } else {
                    showingWarning = false
                }
            }
        }
        .sensoryFeedback(trigger: store.advice.isLost) { _, isLost in isLost ? .warning : nil }
        .onChange(of: isTouching) {
            // Something else, such as a call, can interrupt a drag.
            if !isTouching, !dragged.isEmpty { Motion.animate(Self.move) { letGo() } }
        }
        .confirmationDialog("Start a new game?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("New Game", role: .destructive) { restart() }
            Button("Restart This Deal") { restart(sameDeal: true) }
        }
        .sheet(isPresented: $showingSettings, onDismiss: store.settingsClosed) {
            SolitaireSettingsView(store: store)
                // Opens below a video at the top of the screen.
                .presentationDetents([.fraction(video.isTall ? 0.45 : 0.65), .large])
                .presentationContentInteraction(.scrolls)
        }
    }

    /// The clock starts with the first move, and stops while the game can't be played.
    private var isTiming: Bool {
        store.game.hasStarted && !store.game.isWon && !showingSettings && !confirmingRestart && scenePhase == .active
    }

    // MARK: Sections

    private var scores: some View {
        let time = MinesView.time(store.game.seconds)
        return ScoreView(
            score: store.game.moves.count, label: "Moves",
            caption: "Moves · \(time)" + (store.best > 0 ? " · Best \(MinesView.time(store.best))" : "")
        )
    }

    private var homeButton: some View {
        IconButton(icon: "house.fill", label: "All games", action: goHome)
    }

    private var undoButton: some View {
        IconButton(icon: "arrow.uturn.backward", label: "Undo", action: undo)
            .opacity(canUndo ? 1 : 0.35)
            .disabled(!canUndo)
    }

    /// Turns into a warning sign when the game can't be won.
    private var hintButton: some View {
        let isLost = store.advice.isLost
        let icon = isLost ? "exclamationmark.triangle.fill" : isWaitingForHint ? "ellipsis" : "lightbulb.fill"
        return IconButton(icon: icon, label: isLost ? "Can't be won" : "Hint") {
            Motion.animate(.easeOut(duration: 0.2)) { showHint() }
        }
        .disabled(store.game.isWon || isFinishing)
        .opacity(store.game.isWon ? 0.35 : 1)
    }

    private var canUndo: Bool { store.game.canUndo && !isFinishing }

    private var settingsButton: some View {
        IconButton(icon: "gearshape.fill", label: "Settings") {
            isFinishing = false
            showingSettings = true
        }
    }

    private var restartButton: some View {
        IconButton(icon: "arrow.counterclockwise", label: "New game") {
            isFinishing = false
            if store.game.hasStarted, !store.game.isWon { confirmingRestart = true } else { restart() }
        }
    }

    /// The controls when they're beside a vertical video.
    private var sideColumn: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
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

    // MARK: Table

    private struct Placed: Identifiable {
        let card: Card
        let pile: Pile
        /// Its place in the pile, counted from the bottom.
        let index: Int
        let corner: CGPoint
        let isFaceUp: Bool
        /// How many cards move with it, or 0 if it can't be moved.
        let count: Int
        var id: Card { card }
    }

    private static let piles: [Pile] =
        [.stock, .waste] + (0..<4).map(Pile.foundation) + (0..<7).map(Pile.column)

    private func placedCards(_ layout: SolitaireLayout) -> [Placed] {
        let table = store.game.table
        let placed = Self.piles.flatMap { pile in
            let cards = table.cards(in: pile)
            return zip(cards.indices, zip(cards, layout.corners(of: pile, in: table))).map { index, item in
                let isFaceUp: Bool
                var count = index == cards.count - 1 ? 1 : 0
                switch pile {
                case .stock: (isFaceUp, count) = (false, 0)
                case .waste, .foundation: isFaceUp = true
                case .column(let column):
                    isFaceUp = index >= table.hidden[column]
                    count = isFaceUp ? cards.count - index : 0
                }
                return Placed(
                    card: item.0, pile: pile, index: index, corner: item.1, isFaceUp: isFaceUp, count: count
                )
            }
        }
        // Always in the same order, so each view stays with its card.
        return placed.sorted { $0.card.rawValue < $1.card.rawValue }
    }

    private func table(_ layout: SolitaireLayout) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Self.piles, id: \.self) { pile in
                slot(pile, layout)
            }
            ForEach(placedCards(layout)) { placed in
                card(placed, layout)
            }
            stockButton(layout)
            if let hint { marks(for: hint, layout) }
        }
        .frame(width: layout.tableSize.width, height: layout.tableSize.height, alignment: .topLeading)
        .allowsHitTesting(!store.game.isWon && !isFinishing)
        .overlay(alignment: .bottom) {
            if store.game.table.canFinishItself, !isFinishing {
                finishButton
            } else if showingWarning, case .stuck(let isCertain, let goBack) = store.advice {
                warning(isCertain: isCertain, goBack: goBack)
            }
        }
        .overlay {
            if store.game.isWon {
                let seconds = max(1, store.game.seconds)
                ResultCard(
                    title: "You Won!",
                    message: "\(MinesView.time(seconds))\(seconds == store.best ? ", your best time" : "")",
                    button: "Play Again"
                ) { restart() }
            }
        }
    }

    private func slot(_ pile: Pile, _ layout: SolitaireLayout) -> some View {
        let place = layout.slot(pile)
        return RoundedRectangle(cornerRadius: place.width * 0.13, style: .continuous)
            .fill(theme.board)
            .overlay {
                switch pile {
                case .foundation(let suit):
                    Image(systemName: Card.Suit(rawValue: suit)!.symbol + ".fill").font(.system(size: place.width * 0.45))
                case .stock where !store.game.table.waste.isEmpty:
                    Image(systemName: "arrow.clockwise").font(.system(size: place.width * 0.4, weight: .bold))
                default: EmptyView()
                }
            }
            .foregroundStyle(theme.text.opacity(0.35))
            .frame(width: place.width, height: place.height)
            .offset(x: place.minX, y: place.minY)
            .accessibilityHidden(true)
    }

    private func card(_ placed: Placed, _ layout: SolitaireLayout) -> some View {
        let isDragged = dragged.contains(placed.card)
        return CardView(card: placed.card, isFaceUp: placed.isFaceUp, width: layout.cardSize.width)
            .equatable()
            .contentShape(.rect)
            .gesture(drag(placed, layout), including: placed.count > 0 ? .all : .none)
            .accessibilityElement()
            .accessibilityLabel(placed.card.name)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { tap(placed) }
            .accessibilityHidden(placed.count == 0)
            .offset(x: placed.corner.x, y: placed.corner.y)
            .offset(isDragged ? distance : .zero)
            .zIndex(isDragged ? Double(2000 + placed.index) : raised.firstIndex(of: placed.card).map { Double(1000 + $0) } ?? Double(placed.index))
    }

    /// Covers the stock, so that it can be tapped when it's empty too.
    private func stockButton(_ layout: SolitaireLayout) -> some View {
        let place = layout.slot(.stock)
        return Button { play(.draw) } label: {
            Color.clear.contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(store.game.table.stock.isEmpty ? "Turn the cards over" : "Draw")
        .frame(width: place.width, height: place.height)
        .offset(x: place.minX, y: place.minY)
        .zIndex(1500)
    }

    private var finishButton: some View {
        Button { isFinishing = true } label: {
            Text("Finish")
                .font(.headline)
                .foregroundStyle(theme.background)
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
                .background(theme.text, in: .capsule)
        }
        .buttonStyle(.plain)
        .transition(.opacity)
    }

    /// A line around the cards to move, and a dashed one around where they go.
    private func marks(for hint: SolitaireMove, _ layout: SolitaireLayout) -> some View {
        let table = store.game.table
        let from = layout.area(ofTop: hint.count, of: hint.from, in: table)
        let card = table.cards(in: hint.from).suffix(hint.count).first
        return ZStack(alignment: .topLeading) {
            mark(from, StrokeStyle(lineWidth: 3))
            if hint != .draw {
                mark(layout.area(ofTop: 1, of: hint.to, in: table), StrokeStyle(lineWidth: 3, dash: [6, 4]))
            }
        }
        .allowsHitTesting(false)
        .zIndex(1600)
        .transition(.opacity)
        .accessibilityElement()
        .accessibilityLabel(hint == .draw ? "Hint: draw" : "Hint: move the \(card?.name ?? "card")")
    }

    private func mark(_ area: CGRect, _ style: StrokeStyle) -> some View {
        let isGrey = theme.block(1) == Theme.dark.block(1)
        return RoundedRectangle(cornerRadius: 9, style: .continuous)
            .stroke(isGrey ? theme.text : theme.isDark ? theme.block(0).lighter : theme.block(4), style: style)
            .frame(width: area.width + 3, height: area.height + 3)
            .offset(x: area.minX - 1.5, y: area.minY - 1.5)
    }

    private func warning(isCertain: Bool, goBack: Int?) -> some View {
        VStack(spacing: 10) {
            Text(!isCertain ? "No way to win was found from here, but there may be one."
                : goBack == nil ? "This deal can't be won." : "This deal can't be won from here.")
                .font(.headline)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                if let goBack {
                    warningButton(goBack == 1 ? "Go Back 1 Move" : "Go Back \(goBack) Moves", isMain: true) {
                        raised = []
                        Motion.animate(Self.move) { store.undo(goBack) }
                    }
                } else if isCertain {
                    warningButton("New Game", isMain: true) { restart() }
                }
                warningButton("Keep Playing", isMain: false) {
                    Motion.animate(.easeOut(duration: 0.2)) { showingWarning = false }
                }
            }
        }
        .padding(16)
        .background(theme.board, in: .rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(theme.text.opacity(0.25), lineWidth: 1) }
        .padding(.horizontal, 16)
        .transition(.opacity)
    }

    private func warningButton(_ title: String, isMain: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(isMain ? theme.background : theme.text)
                .padding(.horizontal, 16)
                .frame(height: 44)
                .background(isMain ? theme.text : theme.emptyCell, in: .capsule)
        }
        .buttonStyle(.plain)
    }

    // MARK: Playing

    private func showHint() {
        isWaitingForHint = false
        switch store.advice {
        case .thinking: isWaitingForHint = true
        case .winnable(let moves): hint = moves.first
        case .stuck: showingWarning = true
        }
    }

    private func drag(_ placed: Placed, _ layout: SolitaireLayout) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($isTouching) { _, isTouching, _ in isTouching = true }
            .onChanged { value in
                if dragged.isEmpty {
                    guard hypot(value.translation.width, value.translation.height) >= Self.shortestDrag else { return }
                    dragged = Set(store.game.table.cards(in: placed.pile).suffix(placed.count))
                }
                // A second finger can't take over.
                if dragged.contains(placed.card) { distance = value.translation }
            }
            .onEnded { value in
                if dragged.isEmpty {
                    if hypot(value.translation.width, value.translation.height) < Self.shortestDrag { tap(placed) }
                } else if dragged.contains(placed.card) {
                    let place = CGRect(origin: placed.corner, size: layout.cardSize)
                        .offsetBy(dx: value.translation.width, dy: value.translation.height)
                    drop(placed, at: place, layout)
                }
            }
    }

    private func tap(_ placed: Placed) {
        if let move = store.game.table.bestMove(from: placed.pile, count: placed.count) { play(move) }
    }

    /// Goes to the pile that the cards cover most of, out of those that can take them.
    private func drop(_ placed: Placed, at place: CGRect, _ layout: SolitaireLayout) {
        func covered(_ pile: Pile) -> CGFloat {
            let shared = layout.dropArea(pile).intersection(place)
            return shared.isNull ? 0 : shared.width * shared.height
        }
        let move = Self.piles
            .map { SolitaireMove(from: placed.pile, to: $0, count: placed.count) }
            .filter { covered($0.to) > 0 && store.game.table.allows($0) }
            .max { covered($0.to) < covered($1.to) }
        raised = store.game.table.cards(in: placed.pile).suffix(placed.count)
        Motion.animate(Self.move) {
            if let move { store.make(move) }
            letGo()
        }
    }

    private func letGo() {
        raised = raised.isEmpty || !dragged.isSuperset(of: raised) ? dragged.sorted { $0.rank > $1.rank } : raised
        dragged = []
        distance = .zero
    }

    private func play(_ move: SolitaireMove) {
        let table = store.game.table
        // Turned over as one pile, the waste keeps its order until it's face down.
        raised = move == .draw && table.stock.isEmpty ? table.waste
            : table.cards(in: move.from).suffix(move == .draw ? table.drawCount : move.count)
        Motion.animate(Self.move) { store.make(move) }
    }

    private func undo() {
        guard let last = store.game.moves.last else { return }
        raised = store.game.table.cards(in: last.to).suffix(last == .draw ? store.drawCount : last.count)
        Motion.animate(Self.move) { store.undo() }
    }

    /// Plays the rest of the cards, one after another.
    private func finish() async {
        guard isFinishing else { return }
        while !Task.isCancelled, let move = store.game.table.finishingMove {
            play(move)
            if !Motion.isMinimal { try? await Task.sleep(for: .milliseconds(70)) }
        }
        isFinishing = false
    }

    private func restart(sameDeal: Bool = false) {
        isFinishing = false
        raised = []
        Motion.animate(.easeInOut(duration: 0.3)) { store.restart(sameDeal: sameDeal) }
    }
}
