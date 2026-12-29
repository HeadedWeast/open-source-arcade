import SwiftUI

@main
struct OpenSourceArcadeApp: App {
    @StateObject private var blocks = BlocksStore()
    @StateObject private var merge = MergeStore()

    init() {
        Task { await TipJar.shared.finishLateTips() }
    }

    var body: some Scene {
        WindowGroup {
            Themed {
                ArcadeView(blocks: blocks, merge: merge)
            }
        }
    }
}
