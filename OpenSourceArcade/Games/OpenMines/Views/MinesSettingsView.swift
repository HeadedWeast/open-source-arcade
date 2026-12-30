import SwiftUI

struct MinesSettingsView: View {
    @ObservedObject var store: MinesStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                NewGameNote(exceptions: "Room for a video, animations, vibration and the theme")
                ConfigsSection(settings: $store.config)

                Section {
                    Picker("Grid size", selection: $store.gridSize) {
                        ForEach(MinesGame.sizes, id: \.self) { size in
                            Text("\(size)×\(size)").tag(size)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Grid size")
                } footer: {
                    Text("Tiles are smaller on bigger grids.")
                }

                Section {
                    Picker("Mines", selection: $store.amount) {
                        ForEach(MineAmount.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Mines")
                } footer: {
                    Text("\(store.game.mineCount) mines on this grid.")
                }

                Section {
                    Toggle("No Guessing", isOn: $store.noGuessing)
                } footer: {
                    Text("Every board can be finished by logic. When this is off, you may have to take a chance.")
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

private extension MineAmount {
    var name: String {
        switch self {
        case .few: "Few"
        case .normal: "Normal"
        case .many: "Many"
        case .extreme: "Extreme"
        }
    }
}
