import Foundation
import CoreGraphics

/// Place a separate bubble window around an anchored character; never move the character to fit a bubble.
public struct BubblePlacement {
    public enum Side: Equatable { case above, below, left, right }
    public let frame: CGRect
    public let side: Side
    public static func resolve(character: CGRect, bubble: CGSize, screen: CGRect, gap: CGFloat = 6) -> BubblePlacement {
        let width = min(bubble.width, screen.width), height = min(bubble.height, screen.height)
        func bounded(_ x: CGFloat, _ y: CGFloat) -> CGRect {
            CGRect(x: max(screen.minX, min(x, screen.maxX - width)),
                   y: max(screen.minY, min(y, screen.maxY - height)), width: width, height: height)
        }
        let x = character.midX - width / 2
        if character.maxY + gap + height <= screen.maxY {
            return BubblePlacement(frame: bounded(x, character.maxY + gap), side: .above)
        }
        if character.minY - gap - height >= screen.minY {
            return BubblePlacement(frame: bounded(x, character.minY - gap - height), side: .below)
        }
        if character.maxX + gap + width <= screen.maxX {
            return BubblePlacement(frame: bounded(character.maxX + gap, character.midY - height / 2), side: .right)
        }
        if character.minX - gap - width >= screen.minX {
            return BubblePlacement(frame: bounded(character.minX - gap - width, character.midY - height / 2), side: .left)
        }
        return BubblePlacement(frame: bounded(x, character.maxY + gap), side: .above)
    }
}
