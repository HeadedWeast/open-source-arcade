import SwiftUI

/// Where players pick a game.
struct HomeView: View {
    let play: (Game) -> Void
    let bestScore: (Game) -> String?
    @Environment(\.theme) private var theme
    @State private var showingSettings = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    Text("Open Source\nArcade")
                        .font(.system(.largeTitle, design: .rounded).bold())
                        .accessibilityLabel("Open Source Arcade")
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.title3.bold())
                            .frame(width: 44, height: 44)
                            .background(theme.board, in: .circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Settings")
                }
                .padding(.bottom, 8)

                ForEach(Game.allCases, id: \.self) { game in
                    Button { play(game) } label: { card(game) }
                        .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity)
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sheet(isPresented: $showingSettings) { AppSettingsView() }
    }

    private func card(_ game: Game) -> some View {
        HStack(spacing: 16) {
            picture(game)
                .frame(width: 84, height: 84)
                .background(theme.background, in: .rect(cornerRadius: 16))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(game.name)
                    .font(.system(.title2, design: .rounded).bold())
                Text(game.summary)
                    .font(.subheadline)
                    .foregroundStyle(theme.text.opacity(0.8))
                if let best = bestScore(game) {
                    Text(best)
                        .font(.subheadline.bold())
                        .padding(.top, 2)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(theme.board, in: .rect(cornerRadius: 24))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func picture(_ game: Game) -> some View {
        switch game {
        case .blocks: BlocksPicture(cellSize: 22)
        }
    }
}
