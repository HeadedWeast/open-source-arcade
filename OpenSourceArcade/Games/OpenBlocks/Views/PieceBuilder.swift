import SwiftUI

/// Draws a new piece, or changes one the player made earlier.
struct PieceBuilder: View {
    @ObservedObject var store: BlocksStore
    private let editing: CustomPiece?

    @State private var cells: Set<Cell>
    @State private var color: Int
    @State private var anyDirection: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    private let cellSize: CGFloat = 48

    init(store: BlocksStore, editing: CustomPiece? = nil) {
        self.store = store
        self.editing = editing
        // Show an existing piece in the middle of the grid.
        let shape = editing?.shape
        let top = (CustomPiece.maxLength - (shape?.height ?? 0)) / 2
        let left = (CustomPiece.maxLength - (shape?.width ?? 0)) / 2
        _cells = State(initialValue: Set((shape?.cells ?? []).map {
            Cell(row: $0.row + top, col: $0.col + left)
        }))
        _color = State(initialValue: shape?.color ?? 0)
        _anyDirection = State(initialValue: editing?.anyDirection ?? true)
    }

    var body: some View {
        Form {
            Section {
                drawingGrid
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowBackground(theme.board)
            } footer: {
                Text("Tap squares to add or remove blocks.")
            }

            Section("Color") {
                HStack(spacing: 0) {
                    ForEach(theme.blocks.indices, id: \.self, content: colorButton)
                }
            }

            Section {
                Toggle("Any direction", isOn: $anyDirection)
            } footer: {
                Text(anyDirection
                    ? "You'll get this piece turned and flipped too."
                    : "You'll only get this piece the way you drew it.")
            }

            if let editing {
                Section {
                    Button("Delete Piece", role: .destructive) {
                        store.deletePiece(id: editing.id)
                        dismiss()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(editing == nil ? "New Piece" : "Edit Piece")
        .toolbarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save).disabled(cells.isEmpty)
            }
        }
    }

    private var drawingGrid: some View {
        VStack(spacing: 0) {
            ForEach(0..<CustomPiece.maxLength, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<CustomPiece.maxLength, id: \.self) { col in
                        cellButton(Cell(row: row, col: col))
                    }
                }
            }
        }
    }

    private func cellButton(_ cell: Cell) -> some View {
        let isFilled = cells.contains(cell)
        return Button {
            cells.formSymmetricDifference([cell])
        } label: {
            ZStack {
                CellShape(color: theme.emptyCell, size: cellSize)
                if isFilled { BlockView(color: theme.block(color), size: cellSize) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Row \(cell.row + 1), column \(cell.col + 1)")
        .accessibilityValue(isFilled ? "Block" : "Empty")
    }

    private func colorButton(_ index: Int) -> some View {
        Button { color = index } label: {
            BlockView(color: theme.block(index), size: 30)
                .padding(4)
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(.primary, lineWidth: color == index ? 2.5 : 0)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Color \(index + 1)")
        .accessibilityAddTraits(color == index ? .isSelected : [])
    }

    private func save() {
        guard let piece = CustomPiece(
            id: editing?.id ?? UUID(), cells: cells, color: color, anyDirection: anyDirection
        ) else { return }
        store.savePiece(piece)
        dismiss()
    }
}
