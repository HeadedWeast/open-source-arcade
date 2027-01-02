import SwiftUI

/// The theme in the settings of a game, which can have its own, or of the whole app.
struct ThemeSection: View {
    private let game: Game?
    @AppStorage(Theme.settingKey) private var sharedID = Theme.automaticID
    @AppStorage(DarkColors.settingKey) private var sharedColors = DarkColors.normal
    @AppStorage private var ownID: String
    @AppStorage private var ownColors: DarkColors
    /// Whether any game has its own theme. Only kept up to date in the app's settings.
    @State private var someAreDifferent = Theme.gamesWithTheirOwn

    init(game: Game? = nil) {
        self.game = game
        _ownID = AppStorage(wrappedValue: Theme.sharedID, Theme.settingKey(for: game))
        _ownColors = AppStorage(wrappedValue: DarkColors.normal, DarkColors.settingKey(for: game))
    }

    private var isShared: Bool { game == nil || ownID == Theme.sharedID }

    var body: some View {
        Section {
            if let game {
                Picker("Use this theme in", selection: isOwn) {
                    Text("All Games").tag(false)
                    Text("Only \(game.name)").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            ThemePicker(
                themeID: isShared ? $sharedID : $ownID, darkColors: isShared ? $sharedColors : $ownColors
            )
            // Scrolls to the theme that's picked when it switches between the two.
            .id(isShared)
            .listRowInsets(EdgeInsets())
            if game == nil ? someAreDifferent : !isShared {
                Button("Use This Theme in Every Game", action: useEverywhere)
            }
        } header: {
            Text("Theme")
        } footer: {
            if game == nil {
                if someAreDifferent { Text("Some games have their own theme, which you chose in their settings.") }
            } else {
                Text(isShared
                    ? "Changes the home screen and every game that doesn't have its own theme."
                    : "The home screen and the other games keep their theme.")
            }
        }
    }

    private var isOwn: Binding<Bool> {
        Binding { !isShared } set: { isOwn in
            // Starts out looking the same.
            if isOwn { ownColors = sharedColors }
            ownID = isOwn ? sharedID : Theme.sharedID
        }
    }

    private func useEverywhere() {
        if !isShared { (sharedID, sharedColors) = (ownID, ownColors) }
        Theme.shareWithEveryGame()
        someAreDifferent = false
    }
}

extension Theme {
    /// Saved in place of a theme's ID for games that use the shared one.
    static let sharedID = "shared"

    static func settingKey(for game: Game?) -> String { game.map { "\(settingKey)-\($0.rawValue)" } ?? "\(settingKey)-none" }

    static var gamesWithTheirOwn: Bool {
        Game.allCases.contains { game in
            UserDefaults.standard.string(forKey: settingKey(for: game)).map { $0 != sharedID } ?? false
        }
    }

    /// Takes away the themes of single games.
    static func shareWithEveryGame() {
        for game in Game.allCases { UserDefaults.standard.removeObject(forKey: settingKey(for: game)) }
    }
}

extension DarkColors {
    static func settingKey(for game: Game?) -> String { "\(settingKey)-\(game?.rawValue ?? "none")" }
}
