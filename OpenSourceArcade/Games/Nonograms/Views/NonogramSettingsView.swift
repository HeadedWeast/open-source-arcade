import SwiftUI

struct NonogramSettingsView: View {
    @ObservedObject var store: NonogramStore
    @AppStorage(NonogramStore.crossesOffKey) private var crossesOff = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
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
