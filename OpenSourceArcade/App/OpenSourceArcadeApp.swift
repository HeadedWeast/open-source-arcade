import SwiftUI

@main
struct OpenSourceArcadeApp: App {
    @StateObject private var blocks = BlocksStore()
    @StateObject private var merge = MergeStore()
    @StateObject private var tiles = TilesStore()
    @StateObject private var network = NetworkStore()
    @StateObject private var mines = MinesStore()
    @StateObject private var solitaire = SolitaireStore()
    @StateObject private var connect = ConnectStore()
    @StateObject private var fit = FitStore()
    @StateObject private var nonograms = NonogramStore()
    @StateObject private var traffic = TrafficStore()

    init() {
        Task { await TipJar.shared.finishLateTips() }
    }

    var body: some Scene {
        WindowGroup {
            Themed {
                ArcadeView(
                    blocks: blocks, merge: merge, tiles: tiles, network: network, mines: mines, solitaire: solitaire,
                    connect: connect, fit: fit, nonograms: nonograms, traffic: traffic
                )
            }
        }
    }
}
