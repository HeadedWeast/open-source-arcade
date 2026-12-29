import SwiftUI

/// Shows its content in the theme chosen in Settings.
struct Themed<Content: View>: View {
    @ViewBuilder let content: Content
    @AppStorage(Theme.settingKey) private var themeID = Theme.automaticID
    @AppStorage(DarkColors.settingKey) private var darkColors = DarkColors.grey
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let fixed = Theme.fixed(id: themeID)
        content
            .environment(\.theme, (fixed ?? (colorScheme == .dark ? .dark : .light)).with(darkColors))
            // Matches the status bar and system controls to the theme.
            .background(WindowAppearance(isDark: fixed?.isDark))
    }
}
