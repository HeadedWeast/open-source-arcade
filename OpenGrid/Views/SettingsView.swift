import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: GameStore
    @AppStorage(VideoSpace.settingKey) private var video = VideoSpace.wide
    @AppStorage(DragLayout.speedKey) private var dragSpeed = DragLayout.defaultSpeed
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            Form {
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
                    Text("Each size keeps its own game and best score.")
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
                } footer: {
                    Text("In a game you've started, this changes once you've placed the pieces you have.")
                }

                Section {
                    Picker("Which pieces you get", selection: $store.dealStyle) {
                        Text("Random").tag(DealStyle.random)
                        Text("Helpful").tag(DealStyle.helpful)
                        Text("Starts Easy").tag(DealStyle.startsEasy)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Which pieces you get")
                } footer: {
                    switch store.dealStyle {
                    case .random:
                        Text("Any piece can come up. There's always a way to place the whole set, unless you play with one at a time. Each style keeps its own game and best score.")
                    case .helpful:
                        Text("Mostly pieces that clear the most lines, or help fill them. Each style keeps its own game and best score.")
                    case .startsEasy:
                        Text("Helpful at first, then more and more random as you get closer to your best score. Each style keeps its own game and best score.")
                    }
                }

                Section {
                    Picker("Video", selection: $video) {
                        Text("Wide").tag(VideoSpace.wide)
                        Text("Vertical, left").tag(VideoSpace.tallLeft)
                        Text("Vertical, right").tag(VideoSpace.tallRight)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Room for a video")
                } footer: {
                    Text("Keeps the grid and pieces clear of a picture-in-picture video at the top of the screen.")
                }

                Section {
                    HStack(spacing: 12) {
                        Slider(value: $dragSpeed, in: 0...1, step: 0.05) {
                            Text("Drag speed")
                        }
                        Text(dragSpeed, format: .percent.precision(.fractionLength(0)))
                            .monospacedDigit()
                            .frame(minWidth: 52, alignment: .trailing)
                            .accessibilityHidden(true)
                    }
                } header: {
                    Text("Drag speed")
                } footer: {
                    Text("How far pieces pull ahead of your finger. At 0% they move exactly with it.")
                }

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
                    Text("These are dealt as often as any other piece, on every grid size. Changes start with your next set of pieces.")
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

                AboutSection()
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
    }
}
