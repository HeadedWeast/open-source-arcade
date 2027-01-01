import SwiftUI
import UniformTypeIdentifiers

/// The puzzles that the player drew or got from others.
struct NonogramDrawings: View {
    @ObservedObject var store: NonogramStore
    /// Runs once a puzzle is chosen.
    let close: () -> Void
    @State private var importing = false
    @State private var imported: NonogramDrawing?
    @State private var problem: String?
    @State private var deleting: NonogramDrawing?
    @State private var editing: NonogramDrawing?
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                NavigationLink {
                    NonogramCreator(store: store)
                } label: {
                    action("Draw a Puzzle", icon: "plus")
                }
                Button { importing = true } label: { action("Import a Puzzle", icon: "square.and.arrow.down") }
                ForEach(store.drawings) { row($0) }
                Text("Share a puzzle as a file. To import one, save its file to the Files app first. Its picture stays hidden until you solve it.")
                    .font(.footnote)
                    .foregroundStyle(theme.text.opacity(0.7))
                    .padding(.top, 4)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
        .navigationDestination(isPresented: Binding { editing != nil } set: { if !$0 { editing = nil } }) {
            if let editing { NonogramCreator(store: store, editing: editing) }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json], onCompletion: read)
        .alert(
            "Puzzle Added", isPresented: Binding { imported != nil } set: { if !$0 { imported = nil } }, presenting: imported
        ) { drawing in
            Button("Play It") { play(drawing) }
            Button("Not Now", role: .cancel) {}
        } message: { Text("It's \($0.size)×\($0.size), and it's in your list.") }
        .alert(
            "Couldn't Import", isPresented: Binding { problem != nil } set: { if !$0 { problem = nil } }, presenting: problem
        ) { _ in
        } message: { Text($0) }
        .alert(
            "Delete this puzzle?", isPresented: Binding { deleting != nil } set: { if !$0 { deleting = nil } },
            presenting: deleting
        ) { drawing in
            Button("Delete", role: .destructive) { store.delete(drawing) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in Text("This can't be undone.") }
    }

    private func action(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(theme.board, in: .rect(cornerRadius: 12))
            .contentShape(.rect)
    }

    private func row(_ drawing: NonogramDrawing) -> some View {
        let isReady = store.isReady(drawing)
        let isSolved = store.isSolved(drawing.picture)
        let isHidden = drawing.isImported && !isSolved
        let name = isHidden ? "Mystery Puzzle" : drawing.name
        let state = !isReady ? "Unfinished" : isSolved ? "Solved" : store.isStarted(drawing.picture) ? "Started" : nil
        return HStack(spacing: 4) {
            if isReady {
                Button { play(drawing) } label: { summary(drawing, name: name, state: state, isHidden: isHidden) }
                ShareLink(item: NonogramFile(drawing), preview: SharePreview(drawing.title)) {
                    Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44).contentShape(.rect)
                }
                .accessibilityLabel("Share \(name)")
            } else {
                // All there is to do with it is to finish it.
                Button { editing = drawing } label: { summary(drawing, name: name, state: state, isHidden: isHidden) }
            }
            Menu {
                // Changing someone else's would give the picture away.
                if !isHidden {
                    Button("Edit", systemImage: "pencil") { editing = drawing }
                }
                Button("Delete", systemImage: "trash", role: .destructive) { deleting = drawing }
            } label: {
                Image(systemName: "ellipsis").frame(width: 44, height: 44).contentShape(.rect)
            }
            .accessibilityLabel("More for \(name)")
        }
        .padding(.trailing, 6)
        .background(theme.board, in: .rect(cornerRadius: 12))
        .overlay {
            if drawing.picture.id == store.game.picture.id {
                RoundedRectangle(cornerRadius: 12).strokeBorder(theme.text, lineWidth: 2)
            }
        }
    }

    private func summary(_ drawing: NonogramDrawing, name: String, state: String?, isHidden: Bool) -> some View {
        HStack(spacing: 12) {
            Group {
                if isHidden {
                    Image(systemName: "questionmark").font(.title2.bold())
                } else {
                    NonogramThumbnail(picture: drawing.picture).fill(theme.block(store.number(of: drawing)))
                }
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.headline).lineLimit(1)
                Text(["\(drawing.size)×\(drawing.size)", state].compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(theme.text.opacity(0.7))
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .contentShape(.rect)
    }

    // MARK: Actions

    private func play(_ drawing: NonogramDrawing) {
        store.open(drawing.picture)
        close()
    }

    private func read(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let isAllowed = url.startAccessingSecurityScopedResource()
        defer { if isAllowed { url.stopAccessingSecurityScopedResource() } }
        do {
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            // Never reads much more than a puzzle could need, however big the file is.
            let data = try file.read(upToCount: NonogramDrawing.biggestFile + 1) ?? Data()
            imported = store.add(try NonogramDrawing(file: data))
        } catch NonogramFileError.unclear {
            problem = "That puzzle can't be solved without guessing."
        } catch {
            problem = "That file isn't a nonogram from OSA."
        }
    }
}

/// A puzzle as a file, for the share sheet.
private struct NonogramFile: Transferable {
    let data: Data
    let name: String

    init(_ drawing: NonogramDrawing) {
        data = drawing.file
        name = drawing.fileName
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName { $0.name }
    }
}
