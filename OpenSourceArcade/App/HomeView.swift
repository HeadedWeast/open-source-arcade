import SwiftUI

/// Where players pick a game.
struct HomeView: View {
    let play: (Game) -> Void
    let bestScore: (Game) -> String?
    @Environment(\.theme) private var theme
    @AppStorage(EditGamesView.settingKey) private var savedList: Data?
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(UpdateChecker.settingKey) private var checksForUpdates = true
    @StateObject private var updates = UpdateChecker()
    @State private var showingSettings = false
    @State private var editing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("OSA")
                        .font(.system(size: 52, weight: .heavy, design: .rounded))
                        .accessibilityLabel("OSA: Open Source Arcade")
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    IconButton(icon: "pencil", label: "Edit games") { editing = true }
                    IconButton(icon: "gearshape.fill", label: "Settings") { showingSettings = true }
                }
                .padding(.bottom, 8)

                if let version = updates.version {
                    UpdateNotice(version: version) { Motion.animate { updates.hide() } }
                }
                ForEach(list.sections) { section in
                    if let group = section.group {
                        Text(group.name)
                            .font(.system(.title3, design: .rounded).bold())
                            .padding(.top, 12)
                            .accessibilityAddTraits(.isHeader)
                    }
                    ForEach(section.games.compactMap(Game.init), id: \.self) { game in
                        Button { play(game) } label: { card(game) }
                            .buttonStyle(.plain)
                            .contextMenu { menu(game) }
                    }
                }
                if list.sections.isEmpty {
                    Text("All of your games are hidden. Tap the pencil to bring them back.")
                        .foregroundStyle(theme.text.opacity(0.8))
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity)
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .sheet(isPresented: $showingSettings) { AppSettingsView() }
        .sheet(isPresented: $editing) { EditGamesView() }
        .task(id: [scenePhase == .active, checksForUpdates]) {
            if scenePhase == .active { await updates.check() }
        }
    }

    private var list: GameList { GameList(saved: savedList, games: Game.allCases.map(\.rawValue)) }

    private func change(_ body: (inout GameList) -> Void) {
        var list = list
        body(&list)
        Motion.animate { savedList = list.saved }
    }

    /// Shown by holding a game.
    @ViewBuilder
    private func menu(_ game: Game) -> some View {
        GroupMenu(list: list, game: game) { group in change { $0.move(game.rawValue, to: group) } }
        Button("Hide", systemImage: "eye.slash") { change { $0.setHidden(game.rawValue, true) } }
        Button("Edit Games", systemImage: "pencil") { editing = true }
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
        case .merge: MergePicture()
        case .tiles: TilesPicture()
        case .network: NetworkPicture()
        case .mines: MinesPicture()
        case .solitaire: SolitairePicture()
        case .connect: ConnectPicture()
        case .fit: FitPicture()
        case .nonograms: NonogramPictureView()
        case .traffic: TrafficPicture()
        case .escape: EscapePicture()
        }
    }
}
