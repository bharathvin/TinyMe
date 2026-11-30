import XCTest
@testable import RoutineCore

final class SpriteFrameTests: XCTestCase {
    func testSimplePNGAndAtlasCoordinates() {
        XCTAssertEqual(SpriteFrameAddress("idle.png")?.columns, 1)
        let address = SpriteFrameAddress("meal.png#2,1,3,2")
        XCTAssertEqual(address?.filename, "meal.png")
        XCTAssertEqual(address?.column, 2)
        XCTAssertEqual(address?.row, 1)
        XCTAssertEqual(address?.columns, 3)
        XCTAssertEqual(address?.rows, 2)
    }
    func testRejectsPathsAndInvalidGridCells() {
        for input in ["../photo.png", "/photo.png", "dir/photo.png", "dir\\photo.png", "idle.jpg", "idle.png#", "idle.png#3,0,3,2", "idle.png#-1,0,3,2", "idle.png#0,0,0,2", "idle.png#0,0,3,20", "idle.png#0,0,a,2", "idle.png#0,0,3,2#extra"] {
            XCTAssertNil(SpriteFrameAddress(input), input)
        }
    }
}
