import SwiftUI

@main
struct OpenGridApp: App {
    @StateObject private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            ThemedGameView(store: store)
        }
    }
}
