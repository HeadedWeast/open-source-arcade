import CoreGraphics

/// Sizes the container so a picture-in-picture video at the top of the screen only ever
/// covers the score. `ScreenLayout` does the same for Open Blocks.
struct MergeLayout {
    static let controlsHeight: CGFloat = 64
    /// The thickness of the container's sides.
    static let border: CGFloat = 7
    private static let sideMargin: CGFloat = 14

    /// The space kept for the video. The controls go beside it if it's vertical.
    let videoSize: CGSize
    /// How big one of the container's units is.
    let scale: CGFloat
    let containerSize: CGSize

    /// - Parameter size: the screen inside its safe area.
    init(size: CGSize, world: MergeWorld, video: VideoSpace) {
        let around = Self.border * 2
        let width = video.isTall ? size.width * ScreenLayout.tallVideoShare : size.width
        let least = video.isTall ? width * 16 / 9 : width * 9 / 16
        let controls = video.isTall ? 0 : Self.controlsHeight
        let room = size.height - least - controls - around
        scale = max(0.1, min((size.width - Self.sideMargin * 2) / world.width, room / world.height))
        containerSize = CGSize(width: world.width * scale, height: world.height * scale)
        videoSize = CGSize(width: width, height: size.height - containerSize.height - controls - around)
    }
}
