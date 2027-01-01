import SwiftUI

/// Every puzzle. Pictures only show once they're solved.
struct NonogramList: View {
    @ObservedObject var store: NonogramStore
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    private var sizes: [(size: Int, puzzles: [(number: Int, picture: NonogramPicture)])] {
        let all = NonogramPicture.all.enumerated().map { (number: $0 + 1, picture: $1) }
        return Dictionary(grouping: all, by: \.picture.size).sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        ForEach(sizes, id: \.size) { size, puzzles in
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("\(size)×\(size)")
                                        .font(.system(.title3, design: .rounded).bold())
                                        .accessibilityAddTraits(.isHeader)
                                    Spacer()
                                    Text("\(puzzles.filter { store.isSolved($0.picture) }.count) of \(puzzles.count) solved")
                                        .font(.subheadline)
                                        .foregroundStyle(theme.text.opacity(0.7))
                                }
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: 10)], spacing: 10) {
                                    ForEach(puzzles, id: \.number) { puzzle in
                                        tile(puzzle.number, puzzle.picture).id(puzzle.number)
                                    }
                                }
                            }
                        }
                    }
                    .padding(18)
                }
                .onAppear { scroll.scrollTo(store.number, anchor: .center) }
            }
            .background(theme.background)
            .foregroundStyle(theme.text)
            .navigationTitle("Puzzles")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func tile(_ number: Int, _ picture: NonogramPicture) -> some View {
        let isSolved = store.isSolved(picture)
        let isStarted = !isSolved && store.isStarted(picture)
        return Button {
            store.open(picture)
            dismiss()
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
                if number == store.number {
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
