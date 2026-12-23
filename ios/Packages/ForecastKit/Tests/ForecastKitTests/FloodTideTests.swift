import XCTest
@testable import ForecastKit

final class FloodTideTests: XCTestCase {
    private func tile() throws -> FloodTile {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "flood-102_2", withExtension: "json", subdirectory: "Fixtures"))
        return try FloodTile(json: Data(contentsOf: url))
    }

    func testTileKeyMatchesWebApp() {
        XCTAssertEqual(FloodTile.key(lat: 51.165, lon: 1.4015), "102_2")
        XCTAssertEqual(FloodTile.key(lat: 50.5, lon: -2.45), "101_-5")
    }

    func testStMargaretsBayIsAPlace() throws {
        let t = try tile()
        XCTAssertTrue(FloodPlaces.contains(lat: 51.165, lon: 1.4015, in: [t]), "the web preview's test spot")
        XCTAssertFalse(FloodPlaces.contains(lat: 51.30, lon: 1.10, in: [t]), "inland Kent")
    }

    func testWatchSpotsNearestFirst() throws {
        let spots = FloodPlaces.watchSpots(in: [try tile()])
        XCTAssertGreaterThan(spots.count, 20)
        let near = FloodPlaces.nearest(19, of: spots, to: 51.165, 1.4015)
        XCTAssertEqual(near.count, 19)
        XCTAssertLessThan(near[0].metres, 1000)
        XCTAssertTrue(zip(near, near.dropFirst()).allSatisfy { $0.metres <= $1.metres })
    }

    func testWording() {
        XCTAssertEqual(FloodWarning.text, "The tide is rising. There is a risk that you can get cut off on this beach, with no way out. Stay safe: don't get cut off by the tide.")
        XCTAssertTrue(FloodWarning.text(at: "Portland Bill").contains("cut off at Portland Bill, with no way out"))
    }

    func testRisingMath() {
        XCTAssertTrue(FloodTideMath.rising(before: 1.0, now: 1.1, after: 1.2, fraction: 0))
        XCTAssertFalse(FloodTideMath.rising(before: 1.2, now: 1.1, after: 1.0, fraction: 0))
        // At low water (1.0 lowest): just before it still falling, just after rising.
        XCTAssertFalse(FloodTideMath.rising(before: 1.1, now: 1.0, after: 1.1, fraction: -0.2))
        XCTAssertTrue(FloodTideMath.rising(before: 1.1, now: 1.0, after: 1.1, fraction: 0.2))
        let start = Date(timeIntervalSince1970: 0)
        let low = FloodTideMath.firstLow([3, 2, 1.5, 1.4, 1.6, 2], start: start, step: 900)
        XCTAssertNotNil(low)
        XCTAssertEqual(low!.timeIntervalSince1970, 3 * 900 - 0.2 * 900, accuracy: 120)
    }
}
