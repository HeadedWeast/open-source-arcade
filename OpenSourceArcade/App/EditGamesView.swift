import SwiftUI

/// Where players put the games in order, hide them, and sort them into groups.
struct EditGamesView: View {
    static let settingKey = "gameList"

    /// What the name being typed is for.
    private enum Naming: Equatable {
        case new
        case group(GameList.Group)
    }

    @AppStorage(settingKey) private var saved: Data?
    @Environment(\.dismiss) private var dismiss
    @State private var naming: Naming?
    @State private var name = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(list.rows) { row in
                        switch row {
                        case .game(let id): if let game = Game(rawValue: id) { gameRow(game) }
                        case .group(let group): groupRow(group)
                        }
                    }
                    .onMove { source, target in change { $0.move(from: source, to: target) } }
                } footer: {
                    Text("Drag the handles to change the order. Games belong to the group above them, and a group takes its games along. Tap the eye to hide a game. It keeps its scores.")
                }
                Section {
                    Button("New Group", systemImage: "folder.badge.plus") {
                        name = ""
                        naming = .new
                    }
                    Button("Reset to Default", systemImage: "arrow.counterclockwise") { saved = nil }
                        .disabled(saved == nil)
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Edit Games")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert(
                naming == .new ? "New Group" : "Rename Group",
                isPresented: Binding { naming != nil } set: { if !$0 { naming = nil } }, presenting: naming
            ) { naming in
                TextField("Name", text: $name)
                Button("Save") {
                    change { list in
                        switch naming {
                        case .new: list.addGroup(name)
                        case .group(let group): list.rename(group, to: name)
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var list: GameList { GameList(saved: saved, games: Game.allCases.map(\.rawValue)) }

    private func change(_ body: (inout GameList) -> Void) {
        var list = list
        body(&list)
        Motion.animate { saved = list.saved }
    }

    private func gameRow(_ game: Game) -> some View {
        let isHidden = list.hidden.contains(game.rawValue)
        return HStack {
            Text(game.name)
                .foregroundStyle(isHidden ? .secondary : .primary)
            Spacer()
            if !list.groups.isEmpty {
                Menu {
                    GroupMenu(list: list, game: game) { group in change { $0.move(game.rawValue, to: group) } }
                } label: {
                    icon("folder")
                }
                .accessibilityLabel("Group for \(game.name)")
            }
            Button { change { $0.setHidden(game.rawValue, !isHidden) } } label: {
                icon(isHidden ? "eye.slash" : "eye")
            }
            .accessibilityLabel(isHidden ? "Show \(game.name)" : "Hide \(game.name)")
        }
        .buttonStyle(.borderless)
        .padding(.leading, list.group(of: game.rawValue) == nil ? 0 : 16)
    }

    private func groupRow(_ group: GameList.Group) -> some View {
        HStack {
            Text(group.name)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                name = group.name
                naming = .group(group)
            } label: {
                icon("pencil")
            }
            .accessibilityLabel("Rename \(group.name)")
            Button { change { $0.remove(group) } } label: { icon("trash") }
                .accessibilityLabel("Delete \(group.name), and keep its games")
        }
        .buttonStyle(.borderless)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .frame(width: 40, height: 32)
            .contentShape(.rect)
    }
}

/// Picks the group that a game is in.
struct GroupMenu: View {
    let list: GameList
    let game: Game
    let move: (GameList.Group?) -> Void

    var body: some View {
        if !list.groups.isEmpty {
            Picker("Group", systemImage: "folder", selection: Binding { list.group(of: game.rawValue) } set: { move($0) }) {
                Text("No Group").tag(GameList.Group?.none)
                ForEach(list.groups) { Text($0.name).tag(GameList.Group?.some($0)) }
            }
            .pickerStyle(.menu)
        }
    }
}
