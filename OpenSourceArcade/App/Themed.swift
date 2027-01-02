import SwiftUI

/// Shows its content in the theme for a game, or in the shared one if that's `nil` or the game
/// doesn't have its own.
struct Themed<Content: View>: View {
    private let content: Content
    @AppStorage(Theme.settingKey) private var sharedID = Theme.automaticID
    @AppStorage(DarkColors.settingKey) private var sharedColors = DarkColors.normal
    @AppStorage private var ownID: String
    @AppStorage private var ownColors: DarkColors
    @Environment(\.colorScheme) private var colorScheme

    init(game: Game? = nil, @ViewBuilder content: () -> Content) {
        self.content = content()
        _ownID = AppStorage(wrappedValue: Theme.sharedID, Theme.settingKey(for: game))
        _ownColors = AppStorage(wrappedValue: DarkColors.normal, DarkColors.settingKey(for: game))
    }

    var body: some View {
        let isShared = ownID == Theme.sharedID
        let fixed = Theme.fixed(id: isShared ? sharedID : ownID)
        content
            .environment(\.theme, (fixed ?? (colorScheme == .dark ? .dark : .light)).with(isShared ? sharedColors : ownColors))
            // Matches the status bar and system controls to the theme.
            .background(WindowAppearance(isDark: fixed?.isDark))
    }
}
