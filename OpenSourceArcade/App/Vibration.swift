import SwiftUI

/// Vibration that the player can turn off.
enum Vibration {
    /// The same choice is used in every game.
    static let settingKey = "vibration"

    static var isOn: Bool { UserDefaults.standard.object(forKey: settingKey) as? Bool ?? true }
}

/// The setting, for the app's settings and every game's.
struct VibrationSection: View {
    @AppStorage(Vibration.settingKey) private var isOn = true

    var body: some View {
        Section {
            Toggle("Vibration", isOn: $isOn)
        } footer: {
            Text("Feel your moves as you make them. This is the same in every game.")
        }
    }
}

/// Like `sensoryFeedback`, but only if the player has vibration on. Use these in its place.
extension View {
    func vibration<T: Equatable>(_ feedback: SensoryFeedback, trigger: T) -> some View {
        vibration(trigger: trigger) { _, _ in feedback }
    }

    func vibration<T: Equatable>(
        _ feedback: SensoryFeedback, trigger: T, condition: @escaping (_ old: T, _ new: T) -> Bool
    ) -> some View {
        vibration(trigger: trigger) { condition($0, $1) ? feedback : nil }
    }

    func vibration<T: Equatable>(
        trigger: T, _ feedback: @escaping (_ old: T, _ new: T) -> SensoryFeedback?
    ) -> some View {
        sensoryFeedback(trigger: trigger) { Vibration.isOn ? feedback($0, $1) : nil }
    }
}
