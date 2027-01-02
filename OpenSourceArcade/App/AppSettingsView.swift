import SwiftUI

/// Settings for the whole app. Each game has its own as well.
struct AppSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Theme") {
                    ThemePicker()
                        .listRowInsets(EdgeInsets())
                }
                MotionSection()
                VibrationSection()
                UpdateSection()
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
