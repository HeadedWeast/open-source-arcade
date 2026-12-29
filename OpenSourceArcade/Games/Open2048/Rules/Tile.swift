struct Tile: Codable, Equatable, Identifiable {
    var id: Int
    /// A tile shows 2 to the power of its level: 1 is a 2, 2 is a 4, and 11 is 2048.
    var level: Int
    var row: Int
    var col: Int

    var value: Int { Self.value(ofLevel: level) }

    static func value(ofLevel level: Int) -> Int { 1 << min(max(level, 0), 62) }

    /// Short enough to read on a small tile, such as 131K for 131,072.
    static func label(forLevel level: Int, isSmall: Bool = false) -> String {
        let value = value(ofLevel: level)
        for (size, letter) in [(1 << 30, "B"), (1 << 20, "M")] where value >= size {
            return "\(value / size)\(letter)"
        }
        return value >= (isSmall ? 10_000 : 100_000) ? "\(value / 1000)K" : "\(value)"
    }
}

enum Direction: CaseIterable {
    case up, down, left, right
}
