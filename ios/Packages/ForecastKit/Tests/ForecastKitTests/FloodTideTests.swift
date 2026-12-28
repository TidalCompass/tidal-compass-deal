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
        XCTAssertEqual(FloodWarning.subtitle, "Flood Tide")   // Rising Tide 24-26 Dec 2026
        XCTAssertEqual(FloodWarning.heading, "Warning: Flood Tide")
        XCTAssertEqual(FloodWarning.text, "The tide is rising. If you are on the beach there is a risk of getting cut off by the tide.")
        XCTAssertEqual(FloodWarning.text(at: "Portland Bill", highWater: "15:40"),
                       "The tide at Portland Bill is rising until high tide at about 15:40. If you are on the beach there is a risk of getting cut off by the tide.")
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

final class BeachMapTests: XCTestCase {
    func testPathRings() {
        let r = BeachMap.rings("M0 0L10 0L10 10ZM-5 -5L-1 -1Z")
        XCTAssertEqual(r.count, 2)
        XCTAssertEqual(r[0].count, 3)
        XCTAssertEqual(r[1][1].x, -1)
    }

    func testDecodesRealMaps() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "maps", withExtension: "json", subdirectory: "Fixtures"))
        let m = try BeachMap.all(from: Data(contentsOf: url))
        XCTAssertEqual(Set(m.keys), ["deal", "portland", "llanca", "wrightsville"])
        XCTAssertGreaterThan(BeachMap.rings(m["deal"]!.d).first?.count ?? 0, 20)
        XCTAssertEqual(m["deal"]?.lm?.first?.name, "Deal Pier")
    }

    func testDecodesExportedMaps() throws {
        let json = #"{"deal":{"w":5600,"up":0.66,"d":"M0 0L1 1Z","b":"M0 0L1 1Z","pier":"M0 0L1 1","lm":[[-210,-270,"Deal Pier","pier"],[0,121,"Lighthouse","building","l"]]}}"#
        let m = try BeachMap.all(from: Data(json.utf8))
        XCTAssertEqual(m["deal"]?.lm?.count, 2)
        XCTAssertEqual(m["deal"]?.lm?[1].side, "l")
        XCTAssertNil(m["deal"]?.lm?[0].side)
    }
}
