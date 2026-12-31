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
                    Picker("Pieces", selection: $store.pieces) {
                        ForEach(FitPieces.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Pieces")
                } footer: {
                    Text(store.pieces.summary)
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
        case .lines: "Lines"
        case .small: "Small"
        case .mixed: "Mixed"
        case .big: "Big"
        }
    }

    var summary: String {
        switch self {
        case .lines: "Every piece is a line of 3 squares."
        case .small: "Pieces have 2 or 3 squares."
        case .mixed: "Pieces have 2 to 4 squares."
        case .big: "Pieces have 4 or 5 squares."
        }
    }
}
