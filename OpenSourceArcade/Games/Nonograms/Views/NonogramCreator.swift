import SwiftUI

/// Draws a new puzzle, or changes one the player drew earlier.
struct NonogramCreator: View {
    @ObservedObject var store: NonogramStore
    private let editing: NonogramDrawing?
    private let original: NonogramCanvas

    @State private var canvas: NonogramCanvas
    /// The squares that can't be worked out, as of when the finger last lifted.
    @State private var unclear: Set<Int>
    @State private var touchStart: CGPoint?
    @GestureState private var isTouching = false
    @State private var naming = false
    @State private var name: String
    @State private var confirmingDiscard = false
    @State private var cannotFix = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    init(store: NonogramStore, editing: NonogramDrawing? = nil) {
        self.store = store
        self.editing = editing
        let canvas = editing.map(NonogramCanvas.init) ?? NonogramCanvas(size: 10)
        original = canvas
        _canvas = State(initialValue: canvas)
        _unclear = State(initialValue: NonogramDrawing.unclear(size: canvas.size, cells: canvas.cells))
        _name = State(initialValue: editing?.name ?? "")
    }

    private var isChanged: Bool { canvas.cells != original.cells }
    private var isReady: Bool { !canvas.isBlank && unclear.isEmpty }

    var body: some View {
        GeometryReader { proxy in
            // Beside a vertical video, the sheet is too short to put everything in one column.
            let isShort = proxy.size.height < proxy.size.width
            let layout = isShort ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 12))
            let room = isShort
                ? min(proxy.size.height - 16, proxy.size.width - 166)
                : min(proxy.size.width - 36, proxy.size.height - 140)
            let cellSize = max(0, (room / CGFloat(canvas.size)).rounded(.down))
            layout {
                if !isShort { status.frame(height: 44) }
                board(cellSize)
                if isShort {
                    VStack(spacing: 10) {
                        status.frame(maxHeight: .infinity)
                        HStack(spacing: 10) { sizeMenu; undoButton }
                        HStack(spacing: 10) { clearButton; fixButton }
                    }
                    .frame(width: 118)
                } else {
                    HStack(spacing: 0) {
                        sizeMenu
                        Spacer(minLength: 0)
                        undoButton
                        Spacer(minLength: 0)
                        clearButton
                        Spacer(minLength: 0)
                        fixButton
                    }
                    .frame(maxWidth: 300)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: isShort ? .center : .top)
        }
        .background(theme.background)
        .foregroundStyle(theme.text)
        .navigationTitle(editing == nil ? "New Puzzle" : "Edit Puzzle")
        .toolbarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .interactiveDismissDisabled(isChanged)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    if isChanged { confirmingDiscard = true } else { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { naming = true }.disabled(canvas.isBlank)
            }
        }
        .onChange(of: isTouching) {
            // Something else, such as a call, can interrupt a drag.
            if !isTouching { letGo() }
        }
        .vibration(.selection, trigger: canvas.cells) { _, _ in touchStart != nil }
        .alert("Name This Puzzle", isPresented: $naming) {
            TextField("My Puzzle", text: $name)
            Button("Save", action: save)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(isReady
                ? "Other players see the name once they solve it."
                : "It can't be solved without guessing yet. You can save it and finish it later, but not play or share it.")
        }
        .alert("Discard your changes?", isPresented: $confirmingDiscard) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep Drawing", role: .cancel) {}
        }
        .alert("No Single Square Helps", isPresented: $cannotFix) {
        } message: {
            Text("Try changing the picture around the marked squares.")
        }
    }

    // MARK: Sections

    private var status: some View {
        Group {
            if canvas.isBlank {
                Text("Tap or drag to draw a picture.")
            } else if isReady {
                Label("Ready to play", systemImage: "checkmark.circle.fill").bold()
            } else {
                Text("^[\(unclear.count) marked square](inflect: true) can't be worked out without guessing.")
            }
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity)
    }

    private func board(_ cellSize: CGFloat) -> some View {
        let width = cellSize * CGFloat(canvas.size)
        return NonogramBoard(
            size: canvas.size, marks: canvas.cells.map { $0 ? .filled : nil }, color: theme.block(1), cellSize: cellSize
        )
        .overlay {
            if !canvas.isBlank {
                Path { path in
                    let dot = cellSize * 0.3
                    for cell in unclear where cell < canvas.size * canvas.size {
                        path.addEllipse(in: CGRect(
                            x: (CGFloat(cell % canvas.size) + 0.5) * cellSize - dot / 2,
                            y: (CGFloat(cell / canvas.size) + 0.5) * cellSize - dot / 2, width: dot, height: dot
                        ))
                    }
                }
                .fill(theme.text.opacity(0.75))
            }
        }
        .contentShape(.rect)
        // Above the sheet's own drag, which would move the sheet instead.
        .highPriorityGesture(
            DragGesture(minimumDistance: 0)
                .updating($isTouching) { _, isTouching, _ in isTouching = true }
                .onChanged { touch in
                    if touchStart != touch.startLocation {
                        touchStart = touch.startLocation
                        canvas.startStroke(at: cell(at: touch.startLocation, cellSize))
                    }
                    canvas.moveStroke(to: cell(at: touch.location, cellSize))
                }
                .onEnded { _ in letGo() }
        )
        .frame(width: width, height: width)
        .background {
            RoundedRectangle(cornerRadius: 8).fill(theme.board).padding(-3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Drawing, \(canvas.size) by \(canvas.size)")
    }

    private var sizeMenu: some View {
        Menu {
            Picker("Size", selection: Binding { canvas.size } set: { new in change { $0.resize(to: new) } }) {
                ForEach(NonogramDrawing.sizes, id: \.self) { Text("\($0)×\($0)").tag($0) }
            }
        } label: {
            Text("\(canvas.size)×\(canvas.size)")
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 4)
                .frame(width: 64, height: 44)
                .background(theme.board, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Size, \(canvas.size) by \(canvas.size)")
    }

    private var undoButton: some View {
        IconButton(icon: "arrow.uturn.backward", label: "Undo") { change { $0.undo() } }
            .disabled(!canvas.canUndo)
            .opacity(canvas.canUndo ? 1 : 0.35)
    }

    private var clearButton: some View {
        IconButton(icon: "trash.fill", label: "Clear drawing") { change { $0.clear() } }
            .disabled(canvas.isBlank)
            .opacity(canvas.isBlank ? 0.35 : 1)
    }

    /// Changes the square that helps the most.
    private var fixButton: some View {
        let isNeeded = !canvas.isBlank && !unclear.isEmpty
        return IconButton(icon: "wand.and.stars", label: "Fix one square") {
            if let cell = NonogramDrawing.fix(size: canvas.size, cells: canvas.cells) {
                change { $0.toggle(cell) }
            } else {
                cannotFix = true
            }
        }
        .disabled(!isNeeded)
        .opacity(isNeeded ? 1 : 0.35)
    }

    // MARK: Actions

    /// The closest square, even if the finger is off the side of the board.
    private func cell(at point: CGPoint, _ cellSize: CGFloat) -> Int {
        func place(_ distance: CGFloat) -> Int { min(canvas.size - 1, max(0, Int(distance / max(1, cellSize)))) }
        return place(point.y) * canvas.size + place(point.x)
    }

    private func letGo() {
        guard touchStart != nil else { return }
        touchStart = nil
        change { $0.endStroke() }
    }

    private func change(_ body: (inout NonogramCanvas) -> Void) {
        body(&canvas)
        unclear = NonogramDrawing.unclear(size: canvas.size, cells: canvas.cells)
    }

    private func save() {
        store.save(NonogramDrawing(id: editing?.id ?? UUID(), name: name, size: canvas.size, cells: canvas.cells))
        dismiss()
    }
}
