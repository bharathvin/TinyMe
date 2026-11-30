import XCTest
import CoreGraphics
@testable import RoutineCore

final class BubblePlacementTests: XCTestCase {
    let screen = CGRect(x: 0, y: 24, width: 1440, height: 850)
    func testOpeningDifferentBubblesNeverChangesCharacterAnchor() {
        let character = CGRect(x: 1100, y: 600, width: 210, height: 205)
        let anchor = character.origin
        let small = BubblePlacement.resolve(character: character, bubble: CGSize(width: 320, height: 108), screen: screen)
        let menu = BubblePlacement.resolve(character: character, bubble: CGSize(width: 320, height: 176), screen: screen)
        let reminder = BubblePlacement.resolve(character: character, bubble: CGSize(width: 320, height: 248), screen: screen)
        XCTAssertEqual(character.origin, anchor)
        for result in [small, menu, reminder] {
            XCTAssertEqual(result.side, .below)
            XCTAssertTrue(screen.contains(result.frame))
            XCTAssertFalse(result.frame.intersects(character))
        }
    }
    func testBottomEdgeUsesAboveAndTopEdgeUsesBelow() {
        let bottom = CGRect(x: 600, y: 30, width: 210, height: 205)
        let top = CGRect(x: 600, y: 665, width: 210, height: 205)
        let size = CGSize(width: 320, height: 248)
        let above = BubblePlacement.resolve(character: bottom, bubble: size, screen: screen)
        let below = BubblePlacement.resolve(character: top, bubble: size, screen: screen)
        XCTAssertEqual(above.side, .above); XCTAssertGreaterThan(above.frame.minY, bottom.maxY)
        XCTAssertEqual(below.side, .below); XCTAssertLessThan(below.frame.maxY, top.minY)
    }
    func testSideFallbackAndNegativeMonitorCoordinates() {
        let screen = CGRect(x: -1280, y: -200, width: 1280, height: 500)
        let character = CGRect(x: -1000, y: -100, width: 210, height: 205)
        let result = BubblePlacement.resolve(character: character, bubble: CGSize(width: 320, height: 248), screen: screen)
        XCTAssertEqual(result.side, .right)
        XCTAssertTrue(screen.contains(result.frame))
        XCTAssertFalse(character.intersects(result.frame))
    }
    func testHorizontalEdgesAndOversizedBubbleRemainOnScreen() {
        for x in [CGFloat(0), 1230] {
            let result = BubblePlacement.resolve(character: CGRect(x: x, y: 100, width: 210, height: 205), bubble: CGSize(width: 320, height: 176), screen: screen)
            XCTAssertTrue(screen.contains(result.frame))
        }
        let tiny = CGRect(x: 0, y: 0, width: 240, height: 200)
        let result = BubblePlacement.resolve(character: CGRect(x: 0, y: 0, width: 210, height: 190), bubble: CGSize(width: 320, height: 248), screen: tiny)
        XCTAssertEqual(result.frame, tiny)
    }
}
