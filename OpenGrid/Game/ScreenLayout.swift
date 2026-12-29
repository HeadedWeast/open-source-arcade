import CoreGraphics

/// The space to leave for a picture-in-picture video.
enum VideoSpace: String, CaseIterable {
    static let settingKey = "videoSpace"

    /// A widescreen video across the top.
    case wide
    /// A vertical video in a top corner, with the tray beside it.
    case tallLeft
    case tallRight

    var isTall: Bool { self != .wide }
}

/// Sizes the game so a picture-in-picture video at the top of the screen only
/// ever covers the score.
///
/// iOS doesn't tell an app when another app's video is floating over it, or what
/// shape it is, so the player picks the shape in Settings and the space is always
/// kept. The score fills it when there's no video.
struct ScreenLayout {
    static let sideMargin: CGFloat = 18
    static let boardBorder: CGFloat = 6
    static let boardTopGap: CGFloat = 14
    static let boardBottomGap: CGFloat = 16
    static let controlsHeight: CGFloat = 48
    /// The gap between a video and the edge of the screen.
    static let videoMargin: CGFloat = 8
    static let tallVideoMargin: CGFloat = 11
    /// How much of the screen's width a vertical video takes at its biggest.
    /// On an iPhone 16 Pro it measured 53%.
    static let tallVideoShare: CGFloat = 0.54

    let video: VideoSpace
    /// The space kept for the video, measured from the top of the safe area.
    let videoSize: CGSize
    let cellSize: CGFloat
    let boardWidth: CGFloat
    let traySlotSize: CGFloat
    /// How many tray slots sit side by side.
    let trayColumns: Int
    let totalHeight: CGFloat

    /// - Parameter size: the screen inside its safe area.
    init(
        size: CGSize, gridSize: Int,
        pieceCount: Int = DealOptions.defaultPieceCount, video: VideoSpace = .wide
    ) {
        self.video = video
        let maxBoard = size.width - 2 * Self.sideMargin
        let spacing = Self.boardTopGap + Self.boardBottomGap + Self.controlsHeight

        // Each cell is a whole number of points, so blocks line up sharply.
        func cell(fitting width: CGFloat) -> CGFloat {
            max(0, (width / CGFloat(gridSize)).rounded(.down))
        }

        if video.isTall {
            // The buttons go under the tray, leaving more height for the board.
            let spacing = 2 * Self.boardTopGap
            let minVideoHeight = size.width * Self.tallVideoShare * 16 / 9
            cellSize = cell(fitting: min(maxBoard, size.height - minVideoHeight - spacing))
            boardWidth = cellSize * CGFloat(gridSize)

            let height = max(0, size.height - spacing - boardWidth)
            let width = size.width * Self.tallVideoShare
            videoSize = CGSize(width: width, height: height)
            // The tray stacks its slots beside the video, in two columns if that
            // makes them bigger.
            let trayWidth = size.width - width - Self.tallVideoMargin - Self.sideMargin
            func slot(columns: Int) -> CGFloat {
                let rows = (pieceCount + columns - 1) / columns
                return max(0, min((height - Self.controlsHeight) / CGFloat(rows), trayWidth / CGFloat(columns)))
            }
            trayColumns = slot(columns: 2) > slot(columns: 1) ? 2 : 1
            traySlotSize = slot(columns: trayColumns)
            totalHeight = height + spacing + boardWidth
        } else {
            let width = size.width - 2 * Self.videoMargin
            videoSize = CGSize(width: width, height: max(0, width * 9 / 16))
            // The board is square, with the tray in a row below it. Slots are never
            // wider than a third of the board, or they'd take too much height.
            trayColumns = pieceCount
            let slots = CGFloat(max(3, pieceCount))
            let height = size.height - videoSize.height - spacing
            cellSize = cell(fitting: min(maxBoard, height * slots / (slots + 1)))
            boardWidth = cellSize * CGFloat(gridSize)
            traySlotSize = boardWidth / slots
            totalHeight = videoSize.height + spacing + boardWidth + traySlotSize
        }
    }
}
