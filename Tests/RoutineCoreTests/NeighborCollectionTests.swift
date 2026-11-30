import XCTest
@testable import RoutineCore

final class NeighborCollectionTests: XCTestCase {
    func testSavedCatAndDogChoicesRemainCompatible() {
        XCTAssertEqual(BuiltinNeighbor.saved("cat"), .cat)
        XCTAssertEqual(BuiltinNeighbor.saved("dog"), .dog)
        XCTAssertEqual(BuiltinNeighbor.saved("bunny"), .bunny)
        XCTAssertEqual(BuiltinNeighbor.saved("unavailable"), .cat)
    }
    func testSearchFindsNamesAndKindsWithoutCaseOrWhitespaceSensitivity() {
        XCTAssertTrue(BuiltinNeighbor.bunny.matches("  CLOVER "))
        XCTAssertTrue(BuiltinNeighbor.fox.matches("fox"))
        XCTAssertTrue(BuiltinNeighbor.cat.matches(""))
        XCTAssertFalse(BuiltinNeighbor.dog.matches("fox"))
    }
    func testEveryNeighborHasAUniqueCompleteResourceFamily() {
        let neighbors = BuiltinNeighbor.allCases
        XCTAssertEqual(Set(neighbors.map(\.id)).count, neighbors.count)
        XCTAssertEqual(Set(neighbors.map(\.name)).count, neighbors.count)
        let resources = neighbors.flatMap { neighbor in BuiltinNeighbor.animationSuffixes.map { neighbor.resourcePrefix + $0 } }
        XCTAssertEqual(Set(resources).count, neighbors.count * 5)
    }
}
