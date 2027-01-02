import SwiftUI

struct EscapeSettingsView: View {
    @ObservedObject var store: EscapeStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                NewGameNote(exceptions: "Room for a video, animations, vibration and the theme")
                ConfigsSection(settings: $store.config)

                Section {
                    Picker("Grid size", selection: Binding { store.gridSize } set: { store.change(size: $0) }) {
                        ForEach(EscapeGame.sizes, id: \.self) { Text("\($0)×\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Grid size")
                }

                Section {
                    Picker("Difficulty", selection: Binding { store.difficulty } set: { store.change(difficulty: $0) }) {
                        ForEach(EscapeDifficulty.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Difficulty")
                } footer: {
                    Text(needed)
                }

                VideoSection()
                MotionSection()
                VibrationSection()

                ThemeSection(game: .escape)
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

    private var needed: String {
        let moves = store.difficulty.moves(size: store.gridSize)
        return store.difficulty == .expert
            ? "These take \(moves.lowerBound) moves or more."
            : "These take \(moves.lowerBound) to \(moves.upperBound) moves, if you don't waste any."
    }
}
