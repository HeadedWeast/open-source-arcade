import CoreGraphics

/// Works out where a dragged shape is drawn and which cell it would land on.
///
/// Shapes move farther than the finger and stop at the board's edges, so the far
/// corners are easy to reach.
struct DragLayout {
    /// How far the shape floats above the finger when it's dragged up, so the
    /// finger doesn't hide it.
    static let lift: CGFloat = 50
    /// How much farther than the finger the shape moves at full speed, as a share of
    /// the finger's movement. Shapes that are dragged down can go faster still.
    static let extraReach: CGFloat = 0.7
    static let speedKey = "blocks-dragSpeed"
    static let defaultSpeed = 0.5
    /// The least the finger moves per cell when a shape is dragged down, so it can
    /// still be aimed.
    static let finestAim: CGFloat = 13

    /// Where a finger picked up a shape and where it is now.
    struct Finger: Equatable {
        var start: CGPoint
        var now: CGPoint
    }

    var boardOrigin: CGPoint
    var cellSize: CGFloat
    /// The width and height of the board.
    var boardSize: CGFloat
    /// Whether shapes are dragged down onto the board, rather than up.
    var trayIsAbove = false
    /// The player's choice, from 0, where shapes move with the finger, to 1.
    var speed = defaultSpeed

    /// The top-left corner of the shape while it's being dragged.
    func shapeOrigin(for shape: Shape, finger: Finger) -> CGPoint {
        let width = CGFloat(shape.width) * cellSize
        let height = CGFloat(shape.height) * cellSize
        let reachX = 1 + Self.extraReach * speed
        var x = finger.start.x + (finger.now.x - finger.start.x) * reachX - width / 2
        let reachY = trayIsAbove ? reachDown(from: finger.start.y, height: height) : reachX
        var y = finger.start.y + (finger.now.y - finger.start.y) * reachY
        y -= trayIsAbove ? height / 2 : height + Self.lift

        // Stop at the edges, except on the tray's side, where letting go puts the
        // shape back.
        if trayIsAbove {
            y = min(y, boardOrigin.y + boardSize - height)
        } else {
            y = max(y, boardOrigin.y)
        }
        let row = ((y - boardOrigin.y) / cellSize).rounded()
        if row >= 0, y + height <= boardOrigin.y + boardSize + cellSize / 2 {
            x = min(max(x, boardOrigin.x), boardOrigin.x + boardSize - width)
        }
        return CGPoint(x: x, y: y)
    }

    /// Dragged down, a shape starts under the finger and pulls ahead. At full speed
    /// it's at the bottom of the board when the finger gets to the top, so the hand
    /// never covers the board. Shapes that start close to it take a little longer.
    private func reachDown(from start: CGFloat, height: CGFloat) -> CGFloat {
        let shapeTravel = boardOrigin.y + boardSize - height / 2 - start
        let fingerTravel = max(1, boardOrigin.y - start)
        let fastest = max(1 + Self.extraReach, min(shapeTravel / fingerTravel, cellSize / Self.finestAim))
        return 1 + (fastest - 1) * speed
    }

    /// The board cell nearest the shape's top-left corner. May be off the board.
    /// There's none until the finger has moved a little, so a tap doesn't place a shape.
    func targetCell(for shape: Shape, finger: Finger) -> Cell? {
        let moved = hypot(finger.now.x - finger.start.x, finger.now.y - finger.start.y)
        guard cellSize > 0, moved >= 15 else { return nil }
        let origin = shapeOrigin(for: shape, finger: finger)
        return Cell(
            row: Int(((origin.y - boardOrigin.y) / cellSize).rounded()),
            col: Int(((origin.x - boardOrigin.x) / cellSize).rounded())
        )
    }
}
