import SwiftUI

/// The games in the app. To add one, add a case here and show it in `ArcadeView`.
enum Game: CaseIterable {
    case blocks

    var name: String {
        switch self {
        case .blocks: "Open Blocks"
        }
    }

    var summary: String {
        switch self {
        case .blocks: "Fill rows and columns to clear them."
        }
    }
}

/// Shows the home screen, or the game that was picked there.
///
/// This isn't a `NavigationStack`, because its swipe back from the edge of the screen
/// would get in the way of dragging pieces.
struct ArcadeView: View {
    @ObservedObject var blocks: BlocksStore
    @State private var playing: Game?

    var body: some View {
        ZStack {
            switch playing {
            case nil:
                HomeView(play: show, bestScore: bestScore)
                    .transition(.opacity)
            case .blocks:
                BlocksView(store: blocks) { show(nil) }
                    .transition(.opacity)
            }
        }
    }

    private func show(_ game: Game?) {
        withAnimation(.easeInOut(duration: 0.2)) { playing = game }
    }

    /// `nil` until there's a score to show.
    private func bestScore(_ game: Game) -> String? {
        switch game {
        case .blocks:
            guard blocks.best > 0 else { return nil }
            return "Best \(blocks.best.formatted()) on \(blocks.gridSize)×\(blocks.gridSize)"
        }
    }
}
