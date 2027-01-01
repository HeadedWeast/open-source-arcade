import CoreGraphics

/// Sizes the board and its numbers so that a picture-in-picture video only ever covers the
/// score. It's like `BoardLayout`, with room for the numbers.
struct NonogramLayout {
    /// The space for the fill and cross buttons, between the board and the controls. Beside a
    /// vertical video, they go above the controls instead.
    static let trayHeight: CGFloat = 60
    private static let sideMargin: CGFloat = 10

    /// The space kept for the video. The controls go beside it if it's vertical.
    let videoSize: CGSize
    let cellSize: CGFloat
    let boardWidth: CGFloat
    /// The space for the numbers, to the left of the board and above it.
    let clueWidth: CGFloat
    let clueHeight: CGFloat

    /// How wide and tall a number is, as a share of a cell.
    static func clueWidth(_ clue: Int) -> CGFloat { clue < 10 ? 0.6 : 0.95 }
    static let clueHeight: CGFloat = 0.74
    /// Between the numbers and the board, as a share of a cell.
    static let clueGap: CGFloat = 0.25

    /// - Parameter size: the screen inside its safe area.
    init(size: CGSize, rowClues: [[Int]], colClues: [[Int]], video: VideoSpace) {
        let width = video.isTall ? size.width * ScreenLayout.tallVideoShare : size.width
        let least = video.isTall ? width * 16 / 9 : width * 9 / 16
        let around = 2 * BoardLayout.gap + (video.isTall ? 0 : BoardLayout.controlsHeight + Self.trayHeight)
        let left = Self.clueGap + (rowClues.map { $0.reduce(0) { $0 + Self.clueWidth($1) } }.max() ?? 0)
        let top = Self.clueGap + CGFloat(colClues.map(\.count).max() ?? 0) * Self.clueHeight
        let count = CGFloat(rowClues.count)
        let room = min((size.width - 2 * Self.sideMargin) / (count + left), (size.height - least - around) / (count + top))
        cellSize = max(0, room.rounded(.down))
        boardWidth = cellSize * count
        clueWidth = cellSize * left
        clueHeight = cellSize * top
        videoSize = CGSize(width: width, height: max(0, size.height - boardWidth - clueHeight - around))
    }
}
