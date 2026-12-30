import SwiftUI

struct SolitaireSettingsView: View {
    @ObservedObject var store: SolitaireStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                NewGameNote(exceptions: "Room for a video, animations, vibration and the theme")
                ConfigsSection(settings: $store.config)

                Section {
                    Picker("Cards per draw", selection: $store.drawCount) {
                        ForEach(SolitaireGame.drawCounts, id: \.self) { Text("Draw \($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } header: {
                    Text("Cards per draw")
                } footer: {
                    Text("Drawing 3 is harder, because you can only play the top one. Each has its own best time.")
                }

                Section {
                    Toggle("Always Winnable", isOn: $store.isWinnable)
                } footer: {
                    Text("Every deal has a way to win. When this is off, the cards are only shuffled, and some deals can't be won.")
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
