import SwiftUI

struct BlocksSettingsView: View {
    @ObservedObject var store: BlocksStore
    @AppStorage(DragLayout.speedKey) private var dragSpeed = DragLayout.defaultSpeed
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            Form {
                NewGameNote(exceptions: "Room for a video, animations, vibration, drag speed and the theme")
                ConfigsSection(settings: $store.config)

                Section {
                    Picker("Grid size", selection: $store.gridSize) {
                        ForEach(Board.sizes, id: \.self) { size in
                            Text("\(size)×\(size)").tag(size)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Grid size")
                } footer: {
                    Text("Each size has its own best score.")
                }

                Section {
                    Picker("Pieces at a time", selection: $store.pieceCount) {
                        ForEach(DealOptions.pieceCounts, id: \.self) { count in
                            Text("\(count)").tag(count)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Pieces at a time")
                }

                DealStyleSection(style: $store.dealStyle) { style in
                    switch style {
                    case .random: "Any piece can come up. There's always a way to place the whole set, unless you play with one at a time."
                    case .helpful: "Mostly pieces that work together to fill your gaps, clear several lines or empty the grid."
                    case .startsEasy: "Helpful at first, then more and more random as you get closer to your best score."
                    }
                }

                VideoSection()
                MotionSection()
                VibrationSection()

                SliderSection(
                    title: "Drag speed", value: $dragSpeed,
                    footer: "How far pieces pull ahead of your finger. At 0% they move exactly with it."
                )

                Section("Theme") {
                    ThemePicker()
                        .listRowInsets(EdgeInsets())
                }

                Section {
                    ForEach(store.options.custom) { piece in
                        NavigationLink {
                            PieceBuilder(store: store, editing: piece)
                        } label: {
                            ShapeView(shape: piece.shape, cellSize: 11)
                                .frame(minHeight: 44)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("Your piece, \(piece.shape.cells.count) blocks")
                        }
                    }
                    NavigationLink {
                        PieceBuilder(store: store)
                    } label: {
                        Label("Make a Piece", systemImage: "plus")
                    }
                } header: {
                    Text("Your pieces")
                } footer: {
                    Text("These are dealt as often as any other piece, on every grid size.")
                }

                Section {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))], spacing: 12) {
                        ForEach(ShapeFamily.recommended(forGridSize: store.gridSize), id: \.name) { family in
                            ShapeView(shape: family.shape, cellSize: 11)
                                .frame(width: 60, height: 40)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(family.name)
                        }
                    }
                    .padding(.vertical, 6)
                    .listRowBackground(theme.background)
                } header: {
                    Text("Recommended shapes")
                } footer: {
                    Text("These are the shapes you'll get on this grid, facing any direction.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .restartWarning(isShown: store.isRestarting, undo: store.undoChanges)
    }
}
