import CoreText
import SwiftUI

/// Pictures of emoji that fill a circle exactly, whatever their shape.
@MainActor
enum EmojiPicture {
    private static var made: [String: CGImage] = [:]
    /// Pixels across, with room to spare around the emoji.
    private static let side = 320
    private static let fontSize: CGFloat = 200

    static func image(_ emoji: String) -> Image {
        if made[emoji] == nil { made[emoji] = picture(of: emoji) }
        guard let picture = made[emoji] else { return Image(systemName: "questionmark.circle") }
        return Image(decorative: picture, scale: 1)
    }

    private static func picture(of emoji: String) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        let font = CTFontCreateWithName("AppleColorEmoji" as CFString, fontSize, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(
            string: emoji, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]
        ))
        let bounds = CTLineGetImageBounds(line, context)
        context.textPosition = CGPoint(x: CGFloat(side) / 2 - bounds.midX, y: CGFloat(side) / 2 - bounds.midY)
        CTLineDraw(line, context)
        // Emoji have different amounts of empty space around them, so trim it off.
        guard let circle = circle(in: context) else { return nil }
        return context.makeImage()?.cropping(to: circle)
    }

    /// The square around the smallest circle, in the middle of the drawing, that holds all of it.
    private static func circle(in context: CGContext) -> CGRect? {
        guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        let drawn = (0..<side * side).filter { pixels[$0 * 4 + 3] > 60 }.map { (x: $0 % side, y: $0 / side) }
        guard let left = drawn.map(\.x).min(), let right = drawn.map(\.x).max(),
              let top = drawn.map(\.y).min(), let bottom = drawn.map(\.y).max() else { return nil }
        let (x, y) = (Double(left + right) / 2, Double(top + bottom) / 2)
        let radius = drawn.map { hypot(Double($0.x) - x, Double($0.y) - y) }.max() ?? 1
        return CGRect(x: x + 0.5 - radius, y: y + 0.5 - radius, width: radius * 2, height: radius * 2)
            .integral.intersection(CGRect(x: 0, y: 0, width: side, height: side))
    }
}
