import CoreGraphics

/// Fits the table on the screen, below the room kept for a video.
struct SolitaireLayout {
    static let gap: CGFloat = 5
    /// Between the foundations and the columns.
    static let rowGap: CGFloat = 12

    /// The controls go beside the video if it's vertical, and below the table otherwise.
    let videoSize: CGSize
    let tableSize: CGSize
    let cardSize: CGSize
    private let left: CGFloat

    /// - Parameter size: the screen inside its safe area.
    init(size: CGSize, video: VideoSpace) {
        let width = video.isTall ? size.width * ScreenLayout.tallVideoShare : size.width
        videoSize = CGSize(width: width, height: (video.isTall ? width * 16 / 9 : width * 9 / 16).rounded(.up))
        let controls = video.isTall ? 0 : BoardLayout.controlsHeight
        tableSize = CGSize(
            width: size.width, height: max(0, size.height - videoSize.height - controls - 2 * BoardLayout.gap)
        )
        // Leaves room for the columns to grow.
        let widest = (size.width - 2 * ScreenLayout.sideMargin - 6 * Self.gap) / 7
        let cardWidth = max(1, min(widest, tableSize.height / 4.2 / 1.4).rounded(.down))
        cardSize = CGSize(width: cardWidth, height: (cardWidth * 1.4).rounded())
        left = (size.width - 7 * cardWidth - 6 * Self.gap) / 2
    }

    private func x(_ place: Int) -> CGFloat { left + CGFloat(place) * (cardSize.width + Self.gap) }

    /// Where a pile is when it's empty.
    func slot(_ pile: Pile) -> CGRect {
        let corner = switch pile {
        case .foundation(let suit): CGPoint(x: x(suit), y: 0)
        case .waste: CGPoint(x: x(5), y: 0)
        case .stock: CGPoint(x: x(6), y: 0)
        case .column(let column): CGPoint(x: x(column), y: cardSize.height + Self.rowGap)
        }
        return CGRect(origin: corner, size: cardSize)
    }

    /// Where cards can be dropped to go on a pile. Anywhere along a column will do.
    func dropArea(_ pile: Pile) -> CGRect {
        var area = slot(pile)
        if case .column = pile { area.size.height = max(area.height, tableSize.height - area.minY) }
        return area
    }

    /// Around the top cards of a pile, or its slot if there are none.
    func area(ofTop count: Int, of pile: Pile, in table: SolitaireTable) -> CGRect {
        let corners = corners(of: pile, in: table).suffix(count)
        guard let first = corners.first, let last = corners.last else { return slot(pile) }
        return CGRect(origin: first, size: cardSize).union(CGRect(origin: last, size: cardSize))
    }

    /// How far in front of the others a card is.
    /// - Parameters:
    ///   - index: its place in its pile.
    ///   - raised: the cards that moved last, which pass over the others.
    static func depth(of card: Card, index: Int, isFaceUp: Bool, raised: [Card]) -> Int {
        guard let place = raised.firstIndex(of: card) else { return index }
        // Dealing reverses the cards, so they're stacked as they are in the pile they went to.
        // Going back to the stock, they keep the order they had, until they're face down.
        return 1000 + (isFaceUp ? index : place)
    }

    /// Where each card of a pile is, from the bottom one to the top one.
    func corners(of pile: Pile, in table: SolitaireTable) -> [CGPoint] {
        let slot = slot(pile)
        switch pile {
        case .stock, .foundation:
            return table.cards(in: pile).map { _ in slot.origin }
        case .waste:
            // When cards are drawn three at a time, the last three show.
            let count = table.waste.count
            return table.waste.indices.map { index in
                let covered = min(count - 1 - index, table.drawCount == 1 ? 0 : 2)
                return CGPoint(x: slot.minX - CGFloat(covered) * cardSize.width * 0.42, y: slot.minY)
            }
        case .column(let column):
            let count = table.columns[column].count
            let steps = (0..<max(0, count - 1)).map { cardSize.height * ($0 < table.hidden[column] ? 0.15 : 0.32) }
            // Long columns are squeezed to fit.
            let room = tableSize.height - slot.maxY
            let squeeze = min(1, room / max(1, steps.reduce(0, +)))
            var y = slot.minY
            return (0..<count).map { index in
                defer { if index < steps.count { y += steps[index] * squeeze } }
                return CGPoint(x: slot.minX, y: y)
            }
        }
    }
}
