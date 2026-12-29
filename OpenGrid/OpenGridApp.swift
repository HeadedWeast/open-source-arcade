import SwiftUI

@main
struct OpenGridApp: App {
    @StateObject private var store = GameStore()

    init() {
        Task { await Donations.shared.finishLateDonations() }
    }

    var body: some Scene {
        WindowGroup {
            ThemedGameView(store: store)
        }
    }
}
