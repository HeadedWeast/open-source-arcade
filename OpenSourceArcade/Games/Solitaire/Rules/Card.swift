/// One of 52 cards.
struct Card: RawRepresentable, Codable, Hashable {
    /// Aces first, then twos, up to kings.
    let rawValue: Int

    static let all = (0..<52).map(Card.init(rawValue:))

    enum Suit: Int, CaseIterable {
        case spades, hearts, clubs, diamonds
        var isRed: Bool { self == .hearts || self == .diamonds }
    }

    init(rawValue: Int) { self.rawValue = rawValue }

    init(rank: Int, _ suit: Suit) { rawValue = (rank - 1) * 4 + suit.rawValue }

    /// From 1 for an ace to 13 for a king.
    var rank: Int { rawValue / 4 + 1 }
    var suit: Suit { Suit(rawValue: rawValue % 4)! }
    var isRed: Bool { rawValue % 2 == 1 }

    var label: String { [1: "A", 11: "J", 12: "Q", 13: "K"][rank] ?? "\(rank)" }
}
