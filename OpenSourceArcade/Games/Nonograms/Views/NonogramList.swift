import SwiftUI

/// Every puzzle, one size at a time, and the player's own. Pictures only show once they're solved.
struct NonogramList: View {
    enum Page: Hashable {
        case size(Int)
        case mine
    }

    @ObservedObject var store: NonogramStore
    @State private var page: Page
    /// Runs once a puzzle is chosen.
    private let close: () -> Void
    @Environment(\.theme) private var theme

    init(store: NonogramStore, page: Page, close: @escaping () -> Void) {
        self.store = store
        _page = State(initialValue: page)
        self.close = close
    }

    private func puzzles(_ size: Int) -> [(number: Int, picture: NonogramPicture)] {
        NonogramPicture.all.enumerated().map { (number: $0 + 1, picture: $1) }.filter { $0.picture.size == size }
    }

    var body: some View {
        VStack(spacing: 12) {
            Picker("Size", selection: $page) {
                ForEach(NonogramPicture.sizes, id: \.self) { Text("\($0)×\($0)").tag(Page.size($0)) }
                Text("Mine").tag(Page.mine)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 18)
            .padding(.top, 8)
            switch page {
            case .size(let size): grid(size)
            case .mine: NonogramDrawings(store: store, close: close)
            }
        }
        .background(theme.background)
        .foregroundStyle(theme.text)
        .navigationTitle("Puzzles")
        .toolbarTitleDisplayMode(.inline)
    }

    private func grid(_ size: Int) -> some View {
        let puzzles = puzzles(size)
        return ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(puzzles.filter { store.isSolved($0.picture) }.count) of \(puzzles.count) solved")
                        .font(.subheadline)
                        .foregroundStyle(theme.text.opacity(0.7))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: 10)], spacing: 10) {
                        ForEach(puzzles, id: \.number) { puzzle in
                            tile(puzzle.number, puzzle.picture).id(puzzle.number)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
            // Each size starts at the top, or at the puzzle that's open.
            .id(size)
            .task(id: size) {
                guard size == store.game.size, !store.isDrawing else { return }
                // Scrolling does nothing until the list is laid out.
                try? await Task.sleep(for: .milliseconds(50))
                scroll.scrollTo(store.number, anchor: .center)
            }
        }
    }

    private func tile(_ number: Int, _ picture: NonogramPicture) -> some View {
        let isSolved = store.isSolved(picture)
        let isStarted = !isSolved && store.isStarted(picture)
        return Button {
            store.open(picture)
            close()
        } label: {
            // Square, whatever is on it.
            Color.clear.aspectRatio(1, contentMode: .fit).overlay {
                if isSolved {
                    NonogramThumbnail(picture: picture)
                        .fill(theme.block(number))
                        .padding(9)
                } else {
                    VStack(spacing: 2) {
                        Text("\(number)")
                            .font(.system(.title3, design: .rounded).bold())
                        if isStarted {
                            Image(systemName: "pencil").font(.caption.bold())
                        }
                    }
                }
            }
            .background(theme.board, in: .rect(cornerRadius: 12))
            .overlay {
                if picture.id == store.game.picture.id {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(theme.text, lineWidth: 2)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSolved ? "Puzzle \(number), \(picture.name), solved" : "Puzzle \(number)\(isStarted ? ", started" : "")")
    }
}

/// A finished picture, drawn small.
struct NonogramThumbnail: SwiftUI.Shape {
    let picture: NonogramPicture

    func path(in rect: CGRect) -> Path {
        let cell = min(rect.width, rect.height) / CGFloat(picture.size)
        return Path { path in
            for (index, isFilled) in picture.cells.enumerated() where isFilled {
                path.addRect(CGRect(
                    x: rect.minX + CGFloat(index % picture.size) * cell, y: rect.minY + CGFloat(index / picture.size) * cell,
                    // Overlaps a little, so no lines show between squares.
                    width: cell + 0.3, height: cell + 0.3
                ))
            }
        }
    }
}
