import SwiftUI

/// One card, drawn in the theme's colors.
struct CardView: View, Equatable {
    let card: Card
    let isFaceUp: Bool
    let width: CGFloat
    @Environment(\.theme) private var theme

    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.card == b.card && a.isFaceUp == b.isFaceUp && a.width == b.width
    }

    private var outline: RoundedRectangle { RoundedRectangle(cornerRadius: width * 0.13, style: .continuous) }
    /// Dark's greys can't show red, so red suits are dimmer and hollow.
    private var isGrey: Bool { theme.block(1) == Theme.dark.block(1) }

    private var color: Color {
        if !card.isRed { return theme.text }
        if isGrey { return theme.text.opacity(0.65) }
        return theme.isDark ? theme.block(2).lighter : theme.block(2)
    }

    var body: some View {
        ZStack {
            if isFaceUp { front } else { back }
        }
        .frame(width: width, height: (width * 1.4).rounded())
        .overlay { outline.strokeBorder(theme.text.opacity(theme.isDark ? 0.22 : 0.3), lineWidth: 1) }
    }

    private var front: some View {
        outline
            .fill(theme.isDark ? theme.emptyCell : .white)
            // The rank and suit stay in view when other cards cover the rest.
            .overlay(alignment: .top) {
                HStack(spacing: 0) {
                    Text(card.label)
                        .font(.system(size: width * 0.4, weight: .bold, design: .rounded))
                        .kerning(card.rank == 10 ? -width * 0.03 : 0)
                    Spacer(minLength: 0)
                    suit(size: width * 0.29)
                }
                .lineLimit(1)
                .padding(.horizontal, width * 0.09)
                .frame(height: width * 0.44)
            }
            .overlay(alignment: .bottom) {
                suit(size: width * 0.52).padding(.bottom, width * 0.16)
            }
            .foregroundStyle(color)
    }

    private var back: some View {
        outline
            .fill(theme.block(5))
            .overlay {
                RoundedRectangle(cornerRadius: width * 0.07, style: .continuous)
                    .strokeBorder(.white.opacity(theme.isDark ? 0.2 : 0.45), lineWidth: 1.5)
                    .padding(width * 0.1)
            }
    }

    private func suit(size: CGFloat) -> some View {
        Image(systemName: card.suit.symbol + (isGrey && card.isRed ? "" : ".fill"))
            .font(.system(size: size))
    }
}

extension Card.Suit {
    var symbol: String {
        switch self {
        case .spades: "suit.spade"
        case .hearts: "suit.heart"
        case .clubs: "suit.club"
        case .diamonds: "suit.diamond"
        }
    }

    var name: String {
        switch self {
        case .spades: "Spades"
        case .hearts: "Hearts"
        case .clubs: "Clubs"
        case .diamonds: "Diamonds"
        }
    }
}

extension Card {
    /// Such as "Queen of Hearts".
    var name: String {
        "\([1: "Ace", 11: "Jack", 12: "Queen", 13: "King"][rank] ?? "\(rank)") of \(suit.name)"
    }
}

/// A few cards, for the home screen.
struct SolitairePicture: View {
    var body: some View {
        ZStack {
            CardView(card: Card(rank: 13, .spades), isFaceUp: true, width: 32)
                .rotationEffect(.degrees(-14)).offset(x: -20, y: 4)
            CardView(card: Card(rank: 12, .hearts), isFaceUp: true, width: 32)
            CardView(card: Card(rank: 1, .clubs), isFaceUp: true, width: 32)
                .rotationEffect(.degrees(14)).offset(x: 20, y: 4)
        }
    }
}
