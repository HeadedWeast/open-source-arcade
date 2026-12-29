import SwiftUI

@main
struct OpenSourceArcadeApp: App {
    @StateObject private var blocks = BlocksStore()

    init() {
        Task { await TipJar.shared.finishLateTips() }
    }

    var body: some Scene {
        WindowGroup {
            Themed {
                ArcadeView(blocks: blocks)
            }
        }
    }
}
