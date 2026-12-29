import SwiftUI

/// Shows the game in the theme chosen in Settings.
struct ThemedGameView: View {
    let store: GameStore
    @AppStorage(Theme.settingKey) private var themeID = Theme.automaticID
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let fixed = Theme.fixed(id: themeID)
        GameView(store: store)
            .environment(\.theme, fixed ?? (colorScheme == .dark ? .dark : .light))
            // Matches the status bar and system controls to the theme.
            .background(WindowAppearance(isDark: fixed?.isDark))
    }
}
