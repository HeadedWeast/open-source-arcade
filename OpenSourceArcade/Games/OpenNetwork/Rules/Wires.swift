/// The sides of a tile that its cable reaches.
struct Wires: OptionSet, Codable, Hashable {
    let rawValue: Int

    static let up = Wires(rawValue: 1)
    static let right = Wires(rawValue: 2)
    static let down = Wires(rawValue: 4)
    static let left = Wires(rawValue: 8)
    static let sides = [up, right, down, left]

    var count: Int { rawValue.nonzeroBitCount }

    /// Turned clockwise by this many quarters.
    func turned(_ quarters: Int) -> Wires {
        let quarters = quarters % 4
        return Wires(rawValue: (rawValue << quarters | rawValue >> (4 - quarters)) & 15)
    }

    /// For a single side, the one facing it on the next tile.
    var opposite: Wires { turned(2) }
}
