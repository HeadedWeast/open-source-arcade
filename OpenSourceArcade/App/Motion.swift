import SwiftUI

/// Animations that the player can turn down, so that they never hold up the game.
enum Motion {
    /// The same choice is used in every game.
    static let settingKey = "minimalAnimations"

    static var isMinimal: Bool { UserDefaults.standard.bool(forKey: settingKey) }

    /// Like `withAnimation`, but changes things at once if the player chose minimal animations.
    static func animate<Result>(_ animation: Animation = .default, _ body: () throws -> Result) rethrows -> Result {
        try withAnimation(isMinimal ? nil : animation, body)
    }
}

/// The setting, for the app's settings and every game's.
struct MotionSection: View {
    @AppStorage(Motion.settingKey) private var isMinimal = false

    var body: some View {
        Section {
            Toggle("Minimal Animations", isOn: $isMinimal)
        } footer: {
            Text("Moves happen at once, so you can play as fast as you can tap. This is the same in every game.")
        }
    }
}
