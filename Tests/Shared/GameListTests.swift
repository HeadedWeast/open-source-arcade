import Foundation
import Testing
@testable import GameRules

private let games = ["a", "b", "c", "d"]

/// The list as text, with groups in capitals.
private func text(_ list: GameList) -> String {
    list.rows.map { row in
        switch row {
        case .game(let game): game
        case .group(let group): group.name
        }
    }.joined(separator: " ")
}

/// a b X c Y d
private func grouped() -> GameList {
    var list = GameList(games: games)
    let x = list.addGroup("X"), y = list.addGroup("Y")
    list.move("c", to: x)
    list.move("d", to: y)
    return list
}

@Test func gamesCanBeReordered() {
    var list = GameList(games: games)
    list.move(from: [3], to: 0)
    #expect(text(list) == "d a b c")
    list.move(from: [0], to: 2)
    #expect(text(list) == "a d b c")
    list.move(from: [0], to: 1)
    #expect(text(list) == "a d b c")
}

@Test func movingAGameChangesItsGroup() {
    var list = grouped()
    #expect(text(list) == "a b X c Y d")
    list.move(from: [0], to: 4)
    #expect(text(list) == "b X c a Y d" && list.group(of: "a")?.name == "X")
    list.move("a", to: nil)
    #expect(text(list) == "b a X c Y d" && list.group(of: "a") == nil)
}

@Test func groupsMoveWithTheirGames() {
    var list = grouped()
    list.move(from: [4], to: 2)
    #expect(text(list) == "a b Y d X c")
    list.move(from: [2], to: 6)
    #expect(text(list) == "a b X c Y d")
    // It doesn't split the games before it, or its own.
    list.move(from: [4], to: 1)
    #expect(text(list) == "a b Y d X c")
    list.move(from: [2], to: 4)
    #expect(text(list) == "a b Y d X c")
}

@Test func emptyGroupsTakeTheGamesBelow() {
    var list = GameList(games: games)
    list.addGroup("X")
    list.move(from: [4], to: 2)
    #expect(text(list) == "a b X c d")
}

@Test func removingAGroupKeepsItsGames() {
    var list = grouped()
    list.remove(list.groups[0])
    #expect(text(list) == "a b c Y d")
    list.rename(list.groups[0], to: "  ")
    #expect(list.groups[0].name == "New Group")
}

@Test func homeShowsWhatIsNotHidden() {
    var list = grouped()
    list.setHidden("c", true)
    list.setHidden("a", true)
    #expect(list.sections.map(\.games) == [["b"], ["d"]])
    #expect(list.sections.map { $0.group?.name } == [nil, "Y"])
    games.forEach { list.setHidden($0, true) }
    #expect(list.sections.isEmpty)
    list.setHidden("c", false)
    #expect(list.sections.map { $0.group?.name } == ["X"])
}

@Test func savedListsCopeWithUpdates() {
    var list = grouped()
    list.setHidden("d", true)
    #expect(GameList(saved: list.saved, games: games) == list)
    // One game is new, and one is gone.
    let updated = GameList(saved: list.saved, games: ["a", "c", "d", "e"])
    #expect(text(updated) == "a e X c Y d" && updated.hidden == ["d"])
    #expect(text(GameList(saved: Data("junk".utf8), games: games)) == "a b c d")
    #expect(text(GameList(saved: nil, games: games)) == "a b c d")
}
