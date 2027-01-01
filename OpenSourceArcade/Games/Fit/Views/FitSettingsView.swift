import SwiftUI

struct FitSettingsView: View {
    @ObservedObject var store: FitStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                NewGameNote(exceptions: "Room for a video, animations, vibration and the theme")
                ConfigsSection(settings: $store.config)

                Section {
                    Picker("Grid size", selection: $store.gridSize) {
                        ForEach(FitGame.sizes, id: \.self) { size in
                            Text("\(size)×\(size)").tag(size)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Grid size")
                } footer: {
                    Text("Bigger grids have more pieces to place, and are harder.")
                }

                Section {
                    Picker("Biggest piece", selection: $store.pieces) {
                        ForEach(FitPieces.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Biggest piece")
                } footer: {
                    Text("Each puzzle is made from one piece, and the next puzzle uses a different one. Pieces with more squares are harder.")
                }

                VideoSection()
                MotionSection()
                VibrationSection()

                Section("Theme") {
                    ThemePicker()
                        .listRowInsets(EdgeInsets())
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

private extension FitPieces {
    var name: String {
        switch self {
        case .three: "3 squares"
        case .four: "4 squares"
        case .five: "5 squares"
        }
    }
}
