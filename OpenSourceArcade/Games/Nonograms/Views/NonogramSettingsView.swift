import SwiftUI

struct NonogramSettingsView: View {
    @ObservedObject var store: NonogramStore
    @AppStorage(NonogramStore.crossesOffKey) private var crossesOff = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(NonogramPicture.sizes, id: \.self) { size in
                        NavigationLink("\(size)×\(size) Puzzles") {
                            // Closes the settings too, to show the puzzle.
                            NonogramList(store: store, page: .size(size)) { dismiss() }
                        }
                    }
                    NavigationLink("My Puzzles") {
                        NonogramList(store: store, page: .mine) { dismiss() }
                    }
                } header: {
                    Text("Skip to a Puzzle")
                } footer: {
                    Text("Play them in any order. The puzzle you're on is saved. In My Puzzles, draw your own and share them.")
                }

                ConfigsSection(settings: $store.config)

                Section {
                    Toggle("Cross Off Finished Lines", isOn: $crossesOff)
                } footer: {
                    Text("When the filled squares in a row or column match its numbers, the rest of it is crossed off for you. That doesn't always mean they're in the right place.")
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
    }
}
