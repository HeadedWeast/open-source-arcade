import SwiftUI

struct ConnectSettingsView: View {
    @ObservedObject var store: ConnectStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                NewGameNote(exceptions: "Room for a video, animations, vibration and the theme")
                ConfigsSection(settings: $store.config)

                Section {
                    Picker("Grid size", selection: $store.gridSize) {
                        ForEach(ConnectGame.sizes, id: \.self) { size in
                            Text("\(size)×\(size)").tag(size)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Grid size")
                } footer: {
                    Text("Bigger grids have more pairs to join, and are harder.")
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
