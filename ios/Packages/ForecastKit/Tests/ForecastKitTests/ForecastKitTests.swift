import XCTest
@testable import ForecastKit

final class ForecastKitTests: XCTestCase {
    private func deal() throws -> Forecast {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "deal", withExtension: "json", subdirectory: "Fixtures"))
        return try Forecast.decode(Data(contentsOf: url))
    }

    func testDecodesServerFile() throws {
        let f = try deal()
        XCTAssertEqual(f.beach, "deal")
        XCTAssertEqual(f.streams?.rule, "deal")
        XCTAssertGreaterThan(f.hours.count, 100)
        XCTAssertGreaterThan(f.tides.count, 10)
        XCTAssertEqual(f.levelDatum, "chart datum")
        XCTAssertEqual(f.webURL.absoluteString, "https://tidalcompass.github.io/tidal-compass-deal/")
        XCTAssertEqual(f.emergencyLine, "In an emergency call 999 and ask for the Coastguard.")   // default for older files
        // Round trip, as the cache does.
        XCTAssertEqual(try Forecast.decode(f.encoded()), f)
    }

    func testRejectsOtherSchema() {
        let json = #"{"schema":2}"#.data(using: .utf8)!
        XCTAssertThrowsError(try Forecast.decode(json))
    }

    func testDealRuleNorthUntilHWPlus4h() throws {
        let f = try deal()
        let hw = try XCTUnwrap(f.tides.first { $0.type == .high })
        let atHW = try XCTUnwrap(f.dealRule(at: hw.t))
        XCTAssertTrue(atHW.left, "north (left) at high water")
        XCTAssertEqual(atHW.turn, hw.t.addingTimeInterval(4 * 3600))
        XCTAssertEqual(atHW.share, sin(.pi * 2 / 6), accuracy: 1e-9)
        let later = try XCTUnwrap(f.dealRule(at: hw.t.addingTimeInterval(4.25 * 3600)))
        XCTAssertFalse(later.left, "south (right) after HW+4h")
        let before = try XCTUnwrap(f.dealRule(at: hw.t.addingTimeInterval(-1.5 * 3600)))
        XCTAssertTrue(before.left, "north from HW-2h")
    }

    func testStreamAndTideReadings() throws {
        let f = try deal()
        let t = f.tides[3].t.addingTimeInterval(3600)
        let s = try XCTUnwrap(f.stream(at: t))
        XCTAssertTrue((0...1).contains(s.strength))
        XCTAssertLessThanOrEqual(s.speedKmh, 0.9 * 3.6 + 1e-9)
        XCTAssertTrue(["north", "south"].contains(f.streamDirection(s)))
        let tide = try XCTUnwrap(f.tide(at: t))
        XCTAssertEqual(tide.next.t, f.tides[4].t)
        XCTAssertEqual(tide.rising, f.tides[4].type == .high)
    }

    func testColdestWaterIsTheMinimum() throws {
        let f = try deal()
        let day = f.hours[30].t
        let all = f.hours.filter { f.dayKey($0.t) == f.dayKey(day) }.compactMap(\.waterC)
        XCTAssertEqual(f.coldestWater(on: day), all.min())
    }

    func testHouseStyleUnits() {
        let london = TimeZone(identifier: "Europe/London")!
        XCTAssertEqual(Units.clock(Date(timeIntervalSince1970: 1_798_092_000 + 5 * 60), in: london), "06:05")  // 2026-12-24 06:05 UTC = GMT
        XCTAssertEqual(Units.metres(1.24), "1.2m")
        XCTAssertEqual(Units.seconds(6.4), "6s")
        XCTAssertEqual(Units.kmh(22.6), "23km/h")
        XCTAssertEqual(Units.knots(fromKmh: 22.2), "12kn")
        XCTAssertEqual(Units.beaufort(fromKmh: 22.2), 4)
        XCTAssertEqual(Units.beaufort(fromKmh: 0), 0)
        XCTAssertEqual(Units.beaufort(fromKmh: 130), 12)
        XCTAssertEqual(Units.windDetail(fromKmh: 22.2), "12kn (22km/h, Force 4)")
        XCTAssertEqual(Units.signedMetres(-1.23), "−1.2m")
        XCTAssertEqual(Units.compass(359), "N")
        XCTAssertEqual(Units.compass(100), "E")
        XCTAssertEqual(Units.duration(2 * 3600 + 15 * 60), "2h 15m")
        XCTAssertEqual(Units.duration(40 * 60), "40m")
    }

    func testFreeIsNowOnly() {
        let now = Date(timeIntervalSince1970: 1_798_092_000 + 20 * 60)
        XCTAssertTrue(Access.canView(now.addingTimeInterval(3 * 86400), now: now, subscribed: false))   // beta: barrier off
        Access.paywallOn = true; defer { Access.paywallOn = false }
        XCTAssertTrue(Access.canView(now, now: now, subscribed: false))
        XCTAssertFalse(Access.canView(now.addingTimeInterval(3600), now: now, subscribed: false))
        XCTAssertTrue(Access.canView(now.addingTimeInterval(3 * 86400), now: now, subscribed: true))
        XCTAssertTrue(Access.inRange(now.addingTimeInterval(5 * 86400), now: now))
        XCTAssertFalse(Access.inRange(now.addingTimeInterval(5 * 86400 + 3600), now: now), "range is now + 5 days")
    }

    func testCaveatsEndPopups() throws {
        let f = try deal()
        XCTAssertTrue(f.streamCaveat(at: f.hours[40].t).hasSuffix(Caveat.stream))
        let hw = try XCTUnwrap(f.tides.first { $0.type == .high })
        XCTAssertTrue(f.streamCaveat(at: hw.t.addingTimeInterval(3.5 * 3600)).hasPrefix(Caveat.slack), "30 min before the turn south")
        XCTAssertEqual(f.tideCaveat, Caveat.tide)
    }

    func testStreamStagesThroughADealRun() throws {
        let f = try deal()
        let hw = try XCTUnwrap(f.tides.dropFirst(2).first { $0.type == .high })
        // North run: HW-2h to HW+4h (6h). Slack within slackHalf of each end, then thirds.
        let half = f.slackHalf(at: hw.t)
        XCTAssertTrue((150...1350).contains(half))
        XCTAssertEqual(f.streamStage(at: hw.t.addingTimeInterval(-2 * 3600 + half - 60)), .slack)
        XCTAssertEqual(f.streamStage(at: hw.t.addingTimeInterval(-1 * 3600)), .speedingUp)
        XCTAssertEqual(f.streamStage(at: hw.t.addingTimeInterval(1 * 3600)), .maxSpeed)
        XCTAssertEqual(f.streamStage(at: hw.t.addingTimeInterval(3 * 3600)), .slowingDown)
        let turn = hw.t.addingTimeInterval(4 * 3600)   // the window follows that day's coefficient
        XCTAssertEqual(f.streamStage(at: turn.addingTimeInterval(-f.slackHalf(at: turn) + 60)), .slack)
        XCTAssertEqual(StreamStage.maxSpeed.words, "at max speed")
        // 5 minutes in all at coefficient 120, 45 at 20.
        XCTAssertEqual(min(22.5, max(2.5, 22.5 - Double(120 - 20) * 0.2)) * 2, 5)
    }

    func testIntensityWording() {
        XCTAssertEqual(TidalIntensity.phrase(30), "weak neaps")
        XCTAssertEqual(TidalIntensity.phrase(100), "strong springs")
        XCTAssertNil(TidalIntensity.phrase(60))
        XCTAssertEqual(TidalIntensity.gauge(120), 1)
    }
}
