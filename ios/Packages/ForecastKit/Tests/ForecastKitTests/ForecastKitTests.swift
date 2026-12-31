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

    /// The Weather pop-up reads the same as the web app's (FACT_READ.weather).
    func testWeatherReading() throws {
        var j = try JSONSerialization.jsonObject(with: deal().encoded()) as! [String: Any]
        var hs = j["hours"] as! [[String: Any]]
        for i in hs.indices {
            let wet = i >= 13
            hs[i].merge(["airC": 9.2, "feelsC": 6.6, "weatherCode": wet ? 51 : 3, "isDay": 1, "windKmh": 11 * 1.852, "gustKmh": 21 * 1.852, "windFromDeg": 225,
                         "rainMm": wet ? 0.1 : 0, "rainChance": 26, "cloudPct": 100, "humidityPct": 84, "visibilityKm": 23.1, "pressureMb": 1016, "uv": 0.4]) { $1 }
        }
        j["hours"] = hs
        let f = try Forecast.decode(JSONSerialization.data(withJSONObject: j))
        let at = f.hours[10].t, dry = Readings.fact("weather", f, now: at)
        XCTAssertEqual(dry[0], "**Cloudy** right now and **9°C**, but it feels like **7°C** in the wind.")
        XCTAssertTrue(dry.contains("@row Rain\tNone forecast (26% chance)"))
        XCTAssertTrue(dry.contains("@row Wind\t11kn, gusts 21kn, from the SW"))
        XCTAssertTrue(dry.contains { $0.hasPrefix("The forecast has light drizzle from around **\(Units.clock(f.hours[13].t, in: f.zone))**.") })
        XCTAssertTrue(dry.contains("@row UV index\t0.4, day's peak 0.4\tuv"))
        XCTAssertTrue(dry.contains("@row Air pressure\t1016mb\tpressure"))
        let rain = Readings.fact("weather", f, now: f.hours[14].t)
        XCTAssertTrue(rain.contains("@row Rain\t0.1mm in the hour"))
        // Files from before 30 Dec 2026 lack the new figures: no feels-like, no rain line, nothing made up.
        let old = try deal(), was = Readings.fact("weather", old, now: old.hours[10].t)
        XCTAssertFalse(was.contains { $0.contains("feels") || $0.hasPrefix("@row Rain") })
    }

    /// Visibility is read together with the light, and the day's highs and lows are in the Tide pop-up (William, 30 Dec 2026).
    func testLightAndTurns() throws {
        let iso = ISO8601DateFormatter(), f = try deal()
        func read(_ t: String, code: Int = 0) throws -> [String] {
            var j = try JSONSerialization.jsonObject(with: deal().encoded()) as! [String: Any]
            j["lat"] = 51.22; j["lon"] = 1.40
            j["hours"] = (j["hours"] as! [[String: Any]]).map { $0.merging(["airC": 9, "weatherCode": code, "isDay": 0, "visibilityKm": 23.1]) { $1 } }
            return Readings.fact("weather", try Forecast.decode(JSONSerialization.data(withJSONObject: j)), now: iso.date(from: t)!, atNow: true)
        }
        // Deal, 23 Dec 2026: sun 07:57 to 15:50, full moon next day, so the moon is up all night.
        XCTAssertTrue(try read("2026-12-23T12:00:00Z").contains { $0.hasPrefix("It's **daylight** right now, and the sun sets at **15:") })
        XCTAssertTrue(try read("2026-12-23T07:40:00Z").contains { $0.hasPrefix("It's **getting light** right now: the sun rises at **07:") })
        XCTAssertTrue(try read("2026-12-23T16:10:00Z").contains { $0.hasPrefix("The **light is fading** right now: the sun set at **15:") })
        let night = try read("2026-12-23T22:00:00Z")
        XCTAssertTrue(night.contains { $0.hasPrefix("It's **dark** right now: the sun set at **15:") && $0.hasSuffix("There's bright moonlight.") }, "\(night)")
        XCTAssertTrue(try read("2026-12-23T22:00:00Z", code: 3).contains { $0.hasSuffix("The moon is up, but cloud is likely to hide it.") })
        let i = night.firstIndex(of: "### Visibility and light")!
        XCTAssertEqual(night[i + 2], "@row Visibility\t23km\tvis")
        XCTAssertTrue(night[i + 3].hasPrefix("@row Sun\trises 07:"))
        XCTAssertTrue(night[i + 4].hasPrefix("@row Moon\t"))
        // The Tide pop-up's graph: the day's turns in clock order, at most two highs and two lows.
        let turns = f.dayTurns(on: f.hours[30].t)
        XCTAssertFalse(turns.isEmpty)
        XCTAssertEqual(turns.map(\.t), turns.map(\.t).sorted())
        XCTAssertLessThanOrEqual(turns.filter { $0.type == .high }.count, 2)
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
        let was = Access.paywallOn; defer { Access.paywallOn = was }
        Access.paywallOn = false
        XCTAssertTrue(Access.canView(now.addingTimeInterval(3 * 86400), now: now, subscribed: false))   // beta: barrier off
        Access.paywallOn = true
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
