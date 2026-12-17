import XCTest
@testable import RoutineCore

final class HighFiveTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 8000)

    func testHandAndPawMeetOnEitherSideAtEverySize() {
        for dog in [false, true] {
            for owner in [170.0, 1270.0] {
                let game = FetchGame(ownerX: owner, petX: 400, bounds: 88...1352, floor: 18)
                let home = game.homeX(ownerX: owner)
                for scale in [0.65, 1, 1.4] {
                    for handX in [-48.0, 48] {
                        let five = HighFive(started: start, ownerX: owner, homeX: home,
                                            scale: scale, dog: dog, hand: CGPoint(x: handX, y: 54))
                        let pose = five.pose(at: start.addingTimeInterval(HighFive.contact))
                        let palm = owner + (five.flipOwner ? -handX : handX) * scale
                        let paw = pose.petX + (dog ? 45.0 : -45.0) * (five.flipPet ? -1 : 1)
                        XCTAssertEqual(palm, paw, accuracy: 0.1)
                        XCTAssertEqual((82.5 + 54 + pose.lift) * scale, (dog ? 61 : 46) + pose.petY, accuracy: 0.1)
                        XCTAssertEqual(pose.ownerFrame, 2)
                        XCTAssertEqual(pose.petFrame, 4)
                        XCTAssertTrue(game.bounds.contains(pose.petX))
                    }
                }
            }
        }
    }

    func testSingleHopLandsAtHomeAndOnlySparklesAfterTouch() {
        let five = HighFive(started: start, ownerX: 500, homeX: 625, scale: 1, dog: true)
        var lastHeight = 0.0
        var peaks = 0
        for i in 0...150 {
            let age = Double(i) / 100
            let pose = five.pose(at: start.addingTimeInterval(age))
            XCTAssertTrue((0...5).contains(pose.petFrame))
            XCTAssertTrue((0...5).contains(pose.ownerFrame))
            XCTAssertTrue((five.contactX...625).contains(pose.petX))
            XCTAssertGreaterThanOrEqual(pose.petY, 0)
            if age < HighFive.contact || age >= 0.79 { XCTAssertEqual(pose.sparkle, 0) }
            if age > 0.47 && age < 0.76 { XCTAssertGreaterThan(pose.sparkle, 0) }
            if age <= HighFive.contact { XCTAssertGreaterThanOrEqual(pose.petY, lastHeight) }
            else { XCTAssertLessThanOrEqual(pose.petY, lastHeight) }
            if abs(pose.petY - five.petLift) < 0.001 { peaks += 1 }
            lastHeight = pose.petY
        }
        XCTAssertEqual(peaks, 1)
        let end = five.pose(at: start.addingTimeInterval(HighFive.duration))
        XCTAssertEqual(end.petY, 0)
        XCTAssertEqual(end.petX, 625)
        XCTAssertEqual(end.lift, 0)
        XCTAssertEqual(end.sparkle, 0)
    }
}
