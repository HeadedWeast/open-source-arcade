import Foundation

/// The order of the games on the home screen, with the groups and hidden games.
///
/// It's one flat list, where a group's name comes before its games. That's how it looks when
/// it's edited, so moving a row is all it takes to change a game's group. Games before the
/// first group aren't in one.
struct GameList: Codable, Equatable {
    static let longestName = 30

    struct Group: Codable, Hashable, Identifiable {
        let id: UUID
        var name: String
    }

    enum Row: Codable, Hashable, Identifiable {
        case game(String)
        case group(Group)

        var id: String {
            switch self {
            case .game(let game): game
            case .group(let group): group.id.uuidString
            }
        }
    }

    struct Section: Equatable, Identifiable {
        /// `nil` for games that aren't in a group.
        let group: Group?
        var games: [String]

        var id: String { group?.id.uuidString ?? "" }
    }

    private(set) var rows: [Row]
    private(set) var hidden: Set<String> = []

    init(games: [String]) {
        rows = games.map(Row.game)
    }

    /// Reads a saved list. Games that are new since then come after the ones without a group.
    init(saved: Data?, games: [String]) {
        self.init(games: games)
        guard let saved, let old = try? JSONDecoder().decode(GameList.self, from: saved) else { return }
        var seen: Set<String> = []
        rows = old.rows.filter { row in
            guard seen.insert(row.id).inserted else { return false }
            if case .game(let game) = row { return games.contains(game) }
            return true
        }
        let firstGroup = rows.firstIndex { if case .group = $0 { true } else { false } } ?? rows.count
        rows.insert(contentsOf: games.filter { !seen.contains($0) }.map(Row.game), at: firstGroup)
        hidden = old.hidden.intersection(games)
    }

    var saved: Data? { try? JSONEncoder().encode(self) }

    // MARK: Looking

    var groups: [Group] { rows.compactMap { if case .group(let group) = $0 { group } else { nil } } }

    /// Every group with its games, including hidden ones.
    private var allSections: [Section] {
        rows.reduce(into: [Section(group: nil, games: [])]) { sections, row in
            switch row {
            case .game(let game): sections[sections.count - 1].games.append(game)
            case .group(let group): sections.append(Section(group: group, games: []))
            }
        }
    }

    /// What the home screen shows. Groups with nothing to show are left out.
    var sections: [Section] {
        allSections.compactMap { section in
            let games = section.games.filter { !hidden.contains($0) }
            return games.isEmpty ? nil : Section(group: section.group, games: games)
        }
    }

    /// The group a game is in, if any.
    func group(of game: String) -> Group? { allSections.first { $0.games.contains(game) }?.group }

    // MARK: Changing

    /// Moves a row the way a list reports it. A group takes its games along. If it doesn't have
    /// any, it gets the ones below where it's dropped.
    mutating func move(from source: IndexSet, to target: Int) {
        guard let row = source.first, rows.indices.contains(row), (0...rows.count).contains(target) else { return }
        var range = row..<row + 1
        if case .group = rows[row] {
            while range.upperBound < rows.count, case .game = rows[range.upperBound] {
                range = row..<range.upperBound + 1
            }
        }
        guard target < range.lowerBound || target > range.upperBound else { return }
        var target = target
        if range.count > 1 {
            // Lands between groups, so that it doesn't split one.
            while target < rows.count, case .game = rows[target] { target += 1 }
            guard target < range.lowerBound || target > range.upperBound else { return }
        }
        let moving = Array(rows[range])
        rows.removeSubrange(range)
        rows.insert(contentsOf: moving, at: target > range.lowerBound ? target - moving.count : target)
    }

    /// Moves a game to the end of a group, or of the games without one.
    mutating func move(_ game: String, to group: Group?) {
        guard self.group(of: game) != group, let from = rows.firstIndex(of: .game(game)) else { return }
        rows.remove(at: from)
        let start = group.flatMap { group in rows.firstIndex(of: .group(group)).map { $0 + 1 } } ?? 0
        var end = start
        while end < rows.count, case .game = rows[end] { end += 1 }
        rows.insert(.game(game), at: end)
    }

    /// Adds an empty group at the end.
    @discardableResult
    mutating func addGroup(_ name: String) -> Group {
        let group = Group(id: UUID(), name: Self.tidy(name))
        rows.append(.group(group))
        return group
    }

    mutating func rename(_ group: Group, to name: String) {
        guard let row = rows.firstIndex(of: .group(group)) else { return }
        rows[row] = .group(Group(id: group.id, name: Self.tidy(name)))
    }

    /// Takes away a group. Its games go to the end of the games without one.
    mutating func remove(_ group: Group) {
        for game in allSections.first(where: { $0.group == group })?.games ?? [] { move(game, to: nil) }
        rows.removeAll { $0 == .group(group) }
    }

    mutating func setHidden(_ game: String, _ isHidden: Bool) {
        if isHidden { hidden.insert(game) } else { hidden.remove(game) }
    }

    private static func tidy(_ name: String) -> String {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "New Group" : String(name.prefix(longestName))
    }
}
