import XCTest
@testable import RoutineCore

final class GiggleLoopTests: XCTestCase {
    func testOlderHappySheetLoopsExpressiveMiddleWithoutNeutralEndpoints() {
        let indices = (0..<12).map { GiggleLoop.index(count: 6, time: Double($0), frameRate: 1, usingHappyFallback: true, still: false) }
        XCTAssertEqual(indices, [1, 2, 3, 4, 3, 2, 1, 2, 3, 4, 3, 2])
    }
    func testDedicatedGiggleRepeatsAllFramesRatherThanHoldingTheLast() {
        let indices = (0..<14).map { GiggleLoop.index(count: 6, time: Double($0), frameRate: 1, usingHappyFallback: false, still: false) }
        XCTAssertEqual(indices, [0, 1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5, 0, 1])
    }
    func testReducedMotionUsesAnExpressiveStillAndSingleFramePacksAreSafe() {
        XCTAssertEqual(GiggleLoop.index(count: 6, time: 90, frameRate: 5, usingHappyFallback: true, still: true), 2)
        XCTAssertEqual(GiggleLoop.index(count: 1, time: 90, frameRate: 5, usingHappyFallback: true, still: false), 0)
        XCTAssertEqual(GiggleLoop.index(count: 0, time: 90, frameRate: 5, usingHappyFallback: true, still: false), 0)
    }
    func testNewPhotoPacksIncludeAnAnatomicallyCorrectLoopingGiggle() {
        XCTAssertTrue(CharacterAction.allCases.contains(.giggle))
        XCTAssertTrue(CharacterAction.giggle.direction.contains("ALL six frames"))
        XCTAssertTrue(CharacterAction.giggle.direction.contains("front paws"))
    }
}
