import SwiftUI

@main
struct OpenGridApp: App {
    @StateObject private var store = GameStore()

    init() {
        Task { await TipJar.shared.finishLateTips() }
    }

    var body: some Scene {
        WindowGroup {
            ThemedGameView(store: store)
        }
    }
}
