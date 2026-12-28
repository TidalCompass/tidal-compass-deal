import XCTest
@testable import ForecastKit

/// Water quality matches the web app (expected values from running app.js wqMatch and wqRisk in node, 24 Dec 2026).
final class WaterQualityTests: XCTestCase {
    func ratings() throws -> WaterQuality.Ratings {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "ratings", withExtension: "json", subdirectory: "Fixtures"))
        return try JSONDecoder().decode(WaterQuality.Ratings.self, from: Data(contentsOf: url))
    }

    func testMatchesWebAppForEveryBeach() throws {
        let r = try ratings()
        XCTAssertEqual(r.sites.count, 780)
        let cases: [(String, String, Double, Double, String?, String?, String?, String?)] = [
            ("deal", "Deal", 51.22, 1.42, "Good", "Deal Castle", nil, "southern"),
            ("st-margarets-bay", "St Margaret's Bay", 51.1511, 1.3861, "Excellent", "St Margaret's Bay", nil, "southern"),
            ("dover", "Dover", 51.1135, 1.3043, nil, nil, "St Margaret's Bay", "southern"),
            ("folkestone", "Folkestone", 51.0763, 1.184, "Sufficient", "Folkestone", nil, "southern"),
            ("hythe", "Hythe", 51.0696, 1.1097, "Excellent", "Hythe", nil, "southern"),
            ("camber-sands", "Camber Sands", 50.9333, 0.7874, "Good", "Camber", nil, "southern"),
            ("winchelsea-beach", "Winchelsea Beach", 50.9131, 0.7292, "Good", "Winchelsea", nil, "southern"),
            ("hastings", "Hastings", 50.8539, 0.5862, "Good", "Hastings Pelham Beach", nil, "southern"),
            ("st-leonards-on-sea", "St Leonards-on-Sea", 50.8428, 0.5029, nil, nil, "Bexhill", "southern"),
            ("bexhill-on-sea", "Bexhill-on-Sea", 50.8365, 0.4716, "Good", "Bexhill", nil, "southern"),
            ("eastbourne", "Eastbourne", 50.7623, 0.288, "Excellent", "Eastbourne", nil, "southern"),
            ("seaford", "Seaford", 50.7692, 0.0985, "Excellent", "Seaford", nil, "southern"),
            ("brighton", "Brighton", 50.8189, -0.1413, "Excellent", "Brighton Central", nil, "southern"),
            ("calshot", "Calshot", 50.8143, -1.3091, "Excellent", "Calshot", nil, "southern"),
            ("portland", "Portland Bill", 50.5132, -2.4566, nil, nil, "Church Ope Cove", "wessex"),
            ("wembury", "Wembury", 50.3177, -4.085, "Good", "Wembury", nil, "southwest"),
            ("ilfracombe", "Ilfracombe", 51.2109, -4.1217, nil, nil, "Ilfracombe Hele", "southwest"),
            ("manorbier", "Manorbier", 51.6426, -4.8054, "Excellent", "Manorbier", nil, "welsh"),
            ("lytham-st-annes", "Lytham St Annes", 53.752, -3.04, "Sufficient", "St Annes", nil, "united"),
            ("dunnet-bay", "Dunnet Bay", 58.6048, -3.3568, "Excellent", "Dunnet", nil, "scottish"),
            ("lerwick", "Lerwick", 60.141, -1.1676, nil, nil, nil, "scottish"),
            ("bamburgh", "Bamburgh", 55.6104, -1.7068, "Excellent", "Bamburgh Castle", nil, "northumbrian"),
            ("south-shields", "South Shields", 54.9987, -1.4106, "Excellent", "South Shields", nil, "northumbrian"),
            ("margate", "Margate", 51.3926, 1.3979, "Good", "Walpole Bay, Margate", nil, "southern"),
            ("sandwich-bay", "Sandwich Bay", 51.2662, 1.3902, "Good", "Sandwich Bay", nil, "southern"),
            ("llanca", "Llançà", 42.3812, 3.1557, "Excellent", "Platja de Grifeu", nil, nil),
            ("wrightsville", "Wrightsville Beach", 34.2128, -77.7893, nil, nil, nil, nil)
        ]
        for (key, name, lat, lon, rating, at, near, co) in cases {
            let m = try XCTUnwrap(WaterQuality.match(key: key, name: name, lat: lat, lon: lon, ratings: r), key)
            XCTAssertEqual(m.own?.rating, rating, key)
            XCTAssertEqual(m.own?.at, at, key)
            XCTAssertEqual(m.near?.at, near, key)
            XCTAssertEqual(m.company, co, key)
        }
    }

    func testRiskLineMatchesWebApp() {
        let now = Date(timeIntervalSince1970: 1_798_113_600)   // Thu 24 Dec 2026, 12:00 UTC
        let tz = TimeZone(identifier: "Europe/London")!, H: TimeInterval = 3600
        let src = WaterQuality.Source(name: "Environment Agency", url: "", year: 2026)
        func m(_ r: String, _ yr: Int, _ at: String) -> WaterQuality.Match {
            .init(own: .init(at: at, rating: r, year: yr, km: 0.1, source: src), near: nil, company: "southern", us: false, usSource: nil, source: src)
        }
        func rel(_ l: [WaterQuality.Overflow]) -> WaterQuality.Live { .releases(at: now, list: l) }
        XCTAssertEqual(WaterQuality.risk(at: now, match: m("Poor", 2026, "Testbay"), live: nil, now: now, timeZone: tz),
                       "Water quality rated Poor in 2026 (Testbay): a higher risk of getting ill")
        XCTAssertEqual(WaterQuality.risk(at: now, match: m("Good", 2026, "X"), live: rel([.init(status: 1, start: now - 2 * H, end: nil, updated: now - 600, km: 1.234)]), now: now, timeZone: tz),
                       "Sewage being released about 1.2km away (storm overflow, reported 12:00): germs in the water can make you ill")
        XCTAssertEqual(WaterQuality.risk(at: now + 5 * H, match: m("Poor", 2025, "Y"), live: rel([.init(status: 1, start: now - 2 * H, end: nil, updated: now - 600, km: 0.3)]), now: now, timeZone: tz),
                       "Sewage was being released less than 500m away (storm overflow, reported Thu 24 Dec, 12:00): germs in the water can make you ill; the water here was also rated Poor in 2025 (Y)")
        XCTAssertEqual(WaterQuality.risk(at: now, match: m("Good", 2026, "X"), live: rel([.init(status: 0, start: now - 20 * H, end: now - 10 * H, updated: nil, km: 2.5),
                                                                                          .init(status: 0, start: now - 60 * H, end: now - 50 * H, updated: nil, km: 1)]), now: now, timeZone: tz),
                       "Sewage released about 2.5km away until Thu 24 Dec, 02:00 (storm overflow): germs in the water can make you ill")
        XCTAssertNil(WaterQuality.risk(at: now, match: m("Good", 2026, "X"), live: rel([.init(status: 1, start: now - 120 * H, end: nil, updated: now - 96 * H, km: 1)]), now: now, timeZone: tz))
        XCTAssertEqual(Forecast.element("Sewage released about 2.5km away"), ["clean"])
    }
}

/// Swell reads "official forecast height-largest" in feet, as on the web app's badge (William, 28 Dec 2026).
final class SwellSizeTests: XCTestCase {
    func testSwellRange() {
        XCTAssertEqual(Units.swellRange(maxM: 0.9, sigM: 0.5), "2-3ft")
        XCTAssertEqual(Units.swellRange(maxM: 4.5, sigM: 2.5), "8-15ft")
        XCTAssertEqual(Units.swellRange(maxM: 0.9, sigM: nil), "2-3ft")
        XCTAssertEqual(Units.swellRange(maxM: 0.2, sigM: 0.11), "<1ft")
    }
}

/// US beaches show feet, °F, miles and mph in the wind's brackets; wind itself stays in knots (24 Dec 2026).
final class ImperialUnitsTests: XCTestCase {
    func testImperial() {
        Units.imperial = true
        defer { Units.imperial = false }
        XCTAssertEqual(Units.metres(1.0), "3.3ft")
        XCTAssertEqual(Units.metres(3.5), "11ft")
        XCTAssertEqual(Units.celsius(12), "54°F")
        XCTAssertEqual(Units.kilometres(20), "12mi")
        XCTAssertEqual(Units.windDetail(fromKmh: 22), "12kn (14mph, Force 4)")
        XCTAssertEqual(Units.signedMetres(-0.5), "−1.6ft")
    }
}
