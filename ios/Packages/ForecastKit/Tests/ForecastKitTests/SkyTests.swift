import XCTest
@testable import ForecastKit

/// Sun and moon times for Deal on Sun 27 Dec 2026, as the web app showed them (William's screenshot, 15:02).
final class SkyTests: XCTestCase {
    func hm(_ d: Date?) -> String {
        guard let d else { return "–" }
        let f = DateFormatter(); f.timeZone = TimeZone(identifier: "Europe/London"); f.dateFormat = "HH:mm"; return f.string(from: d)
    }
    func testDealMatchesWebApp() {
        let midnight = Date(timeIntervalSince1970: 1798329600)   // 2026-12-27 00:00 UTC (= London in winter)
        let s = Sky.sun(midnight.addingTimeInterval(12 * 3600), lat: 51.22, lon: 1.42)
        let m = Sky.moon(midnight, lat: 51.22, lon: 1.42)
        XCTAssertEqual(hm(s.rise), "07:59"); XCTAssertEqual(hm(s.set), "15:53")
        XCTAssertEqual(hm(m.set), "10:26"); XCTAssertEqual(hm(m.rise), "20:20")   // the web lists them in time order
        XCTAssertEqual(Sky.moonName(Sky.moonAge(midnight.addingTimeInterval(15 * 3600))), "Waning gibbous")
    }
}
