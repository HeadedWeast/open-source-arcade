import CoreGraphics

/// Sizes a square board so a picture-in-picture video at the top of the screen only ever covers
/// the score. `ScreenLayout` does the same for Blocks, which has a tray too.
struct BoardLayout {
    static let controlsHeight: CGFloat = 64
    /// The thickness of the board's edge.
    static let border: CGFloat = 6
    /// Above and below the board.
    static let gap: CGFloat = 14

    /// The space kept for the video. The controls go beside it if it's vertical.
    let videoSize: CGSize
    let cellSize: CGFloat
    let boardWidth: CGFloat

    /// - Parameters:
    ///   - size: the screen inside its safe area.
    ///   - trayHeight: space for something else above the controls, unless they're beside the video.
    init(size: CGSize, gridSize: Int, video: VideoSpace, trayHeight: CGFloat = 0) {
        let width = video.isTall ? size.width * ScreenLayout.tallVideoShare : size.width
        let least = video.isTall ? width * 16 / 9 : width * 9 / 16
        let controls = video.isTall ? 0 : Self.controlsHeight + trayHeight
        let around = 2 * Self.gap + controls
        let room = min(size.width - 2 * ScreenLayout.sideMargin, size.height - least - around)
        // Each cell is a whole number of points, so tiles line up sharply.
        cellSize = max(0, (room / CGFloat(gridSize)).rounded(.down))
        boardWidth = cellSize * CGFloat(gridSize)
        videoSize = CGSize(width: width, height: max(0, size.height - boardWidth - around))
    }
}
