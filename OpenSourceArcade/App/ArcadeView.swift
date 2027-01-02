import SwiftUI

/// The games in the app. To add one, add a case here and show it in `ArcadeView`.
///
/// The case names are saved with the order of the games, so don't change them once released.
enum Game: String, CaseIterable {
    case blocks
    case merge
    case tiles
    case network
    case mines
    case solitaire
    case connect
    case fit
    case nonograms
    case traffic
    case escape

    var name: String {
        switch self {
        case .blocks: "Blocks"
        case .merge: "Merge"
        case .tiles: "2048"
        case .network: "Network"
        case .mines: "Mines"
        case .solitaire: "Solitaire"
        case .connect: "Connect"
        case .fit: "Fit"
        case .nonograms: "Nonograms"
        case .traffic: "Traffic"
        case .escape: "Escape"
        }
    }

    var summary: String {
        switch self {
        case .blocks: "Fill rows and columns to clear them."
        case .merge: "Drop pieces, and match them to make bigger ones."
        case .tiles: "Slide the tiles, and match numbers to double them."
        case .network: "Turn the cables to connect every computer."
        case .mines: "Use the numbers to find every mine."
        case .solitaire: "Sort the cards by suit, from ace to king."
        case .connect: "Join the dots, and fill the whole grid."
        case .fit: "Fill the shape with a single kind of piece."
        case .nonograms: "Use the numbers to uncover a hidden picture."
        case .traffic: "Clear the lot, and pick everyone up in order."
        case .escape: "Slide the cars aside, and get yours out."
        }
    }
}

/// Shows the home screen, or the game that was picked there.
///
/// This isn't a `NavigationStack`, because its swipe back from the edge of the screen
/// would get in the way of dragging pieces.
struct ArcadeView: View {
    @ObservedObject var blocks: BlocksStore
    /// Not observed here, because it changes with every frame.
    let merge: MergeStore
    @ObservedObject var tiles: TilesStore
    @ObservedObject var network: NetworkStore
    @ObservedObject var mines: MinesStore
    @ObservedObject var solitaire: SolitaireStore
    @ObservedObject var connect: ConnectStore
    @ObservedObject var fit: FitStore
    @ObservedObject var nonograms: NonogramStore
    @ObservedObject var traffic: TrafficStore
    @ObservedObject var escape: EscapeStore
    @State private var playing: Game?

    var body: some View {
        ZStack {
            switch playing {
            case nil:
                Themed { HomeView(play: show, bestScore: bestScore) }
                    .transition(.opacity)
            case .blocks:
                Themed(game: .blocks) { BlocksView(store: blocks) { show(nil) } }
                    .transition(.opacity)
            case .merge:
                Themed(game: .merge) { MergeView(store: merge) { show(nil) } }
                    .transition(.opacity)
            case .tiles:
                Themed(game: .tiles) { TilesView(store: tiles) { show(nil) } }
                    .transition(.opacity)
            case .network:
                Themed(game: .network) { NetworkView(store: network) { show(nil) } }
                    .transition(.opacity)
            case .mines:
                Themed(game: .mines) { MinesView(store: mines) { show(nil) } }
                    .transition(.opacity)
            case .solitaire:
                Themed(game: .solitaire) { SolitaireView(store: solitaire) { show(nil) } }
                    .transition(.opacity)
            case .connect:
                Themed(game: .connect) { ConnectView(store: connect) { show(nil) } }
                    .transition(.opacity)
            case .fit:
                Themed(game: .fit) { FitView(store: fit) { show(nil) } }
                    .transition(.opacity)
            case .nonograms:
                Themed(game: .nonograms) { NonogramView(store: nonograms) { show(nil) } }
                    .transition(.opacity)
            case .traffic:
                Themed(game: .traffic) { TrafficView(store: traffic) { show(nil) } }
                    .transition(.opacity)
            case .escape:
                Themed(game: .escape) { EscapeView(store: escape) { show(nil) } }
                    .transition(.opacity)
            }
        }
    }

    private func show(_ game: Game?) {
        Motion.animate(.easeInOut(duration: 0.2)) { playing = game }
    }

    /// `nil` until there's a score to show.
    private func bestScore(_ game: Game) -> String? {
        switch game {
        case .blocks:
            guard blocks.best > 0 else { return nil }
            return "Best \(blocks.best.formatted()) on \(blocks.gridSize)×\(blocks.gridSize)"
        case .merge:
            return merge.best > 0 ? "Best \(merge.best.formatted())" : nil
        case .tiles:
            guard tiles.best > 0 else { return nil }
            return "Best \(tiles.best.formatted()) on \(tiles.gridSize)×\(tiles.gridSize)"
        case .network:
            guard network.solved > 0 else { return nil }
            return "\(network.solved.formatted()) solved on \(network.gridSize)×\(network.gridSize)"
        case .mines:
            guard mines.best > 0 else { return nil }
            return "Best \(MinesView.time(mines.best)) on \(mines.gridSize)×\(mines.gridSize)"
        case .solitaire:
            guard solitaire.best > 0 else { return nil }
            return "Best \(MinesView.time(solitaire.best)), drawing \(solitaire.drawCount)"
        case .connect:
            guard connect.solved > 0 else { return nil }
            return "\(connect.solved.formatted()) solved on \(connect.gridSize)×\(connect.gridSize)"
        case .fit:
            guard fit.solved > 0 else { return nil }
            return "\(fit.solved.formatted()) solved on \(fit.gridSize)×\(fit.gridSize)"
        case .nonograms:
            guard nonograms.solvedCount > 0 else { return nil }
            return "\(nonograms.solvedCount) of \(NonogramPicture.all.count) solved"
        case .traffic:
            guard traffic.solved > 0 else { return nil }
            return "\(traffic.solved.formatted()) solved on \(traffic.gridSize)×\(traffic.gridSize)"
        case .escape:
            guard escape.solved > 0 else { return nil }
            return "\(escape.solved.formatted()) solved on \(escape.gridSize)×\(escape.gridSize), \(escape.difficulty.name)"
        }
    }
}
