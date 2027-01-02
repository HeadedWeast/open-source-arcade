import CoreGraphics

enum TrafficLayout {
    static let stopGap: CGFloat = 5
    static let stopHeight: CGFloat = 58
    /// How wide a person is.
    static let person: CGFloat = 20
    /// The space for the line and the stops, above the lot. Beside a vertical video, they go above
    /// the controls instead.
    static let trayHeight: CGFloat = 96

    /// How wide the space beside a vertical video is for the line and the stops.
    static func sideWidth(screen: CGFloat) -> CGFloat {
        screen * (1 - ScreenLayout.tallVideoShare) - ScreenLayout.tallVideoMargin - 8
    }

    /// Narrower if they wouldn't all fit.
    static func stopWidth(stops: Int, in width: CGFloat) -> CGFloat {
        min(30, (width - CGFloat(stops - 1) * stopGap) / CGFloat(stops))
    }
}
