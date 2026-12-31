import XCTest
@testable import ForecastKit

/// Our own address first, GitHub when it is down, wrong or out of date.
final class DataHostTests: XCTestCase {
    private struct Down: Error {}

    private func deal(madeHoursAgo h: Double) throws -> Data {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "deal", withExtension: "json", subdirectory: "Fixtures"))
        var j = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        j["generatedAt"] = ISO8601DateFormatter().string(from: Date().addingTimeInterval(-h * 3600))
        return try JSONSerialization.data(withJSONObject: j)
    }

    /// nil = that host can't be reached.
    private func hosts(own: (Data, Int)?, backup: (Data, Int)?) -> DataHost.Load {
        { r in
            guard let a = r.url?.host == "data.tidalcompass.com" ? own : backup else { throw Down() }
            return a
        }
    }
    private func age(_ own: (Data, Int)?, _ backup: (Data, Int)?) async throws -> Double {
        let f = try await ForecastClient(cacheFolder: nil, load: hosts(own: own, backup: backup)).fetch("deal")
        return (Date().timeIntervalSince(f.generatedAt) / 3600).rounded()
    }

    func testForecastPicksTheRightHost() async throws {
        let now = (try deal(madeHoursAgo: 1), 200), older = (try deal(madeHoursAgo: 9), 200), newer = (try deal(madeHoursAgo: 2), 200)
        let page = (Data("<html>".utf8), 200)
        var a = try await age(now, nil); XCTAssertEqual(a, 1)          // GitHub isn't needed
        a = try await age(nil, newer); XCTAssertEqual(a, 2)            // ours is down
        a = try await age((Data(), 503), newer); XCTAssertEqual(a, 2)
        a = try await age(page, newer); XCTAssertEqual(a, 2)           // a web page instead of a forecast
        a = try await age(older, newer); XCTAssertEqual(a, 2)          // ours stopped updating
        a = try await age(older, nil); XCTAssertEqual(a, 9)            // old is better than nothing
        a = try await age(newer, older); XCTAssertEqual(a, 2)
        do { _ = try await age(nil, nil); XCTFail("both down must throw") } catch is Down {}
    }

    func testFiles() async throws {
        let ok = (Data("[1]".utf8), 200), other = (Data("[2]".utf8), 200), missing = (Data(), 404)
        var r = try await DataHost.file("flood/1_1.json", load: hosts(own: ok, backup: nil)); XCTAssertEqual(r.0, ok.0)
        r = try await DataHost.file("flood/1_1.json", load: hosts(own: missing, backup: other)); XCTAssertEqual(r.0, other.0)
        r = try await DataHost.file("flood/1_1.json", load: hosts(own: missing, backup: missing)); XCTAssertEqual(r.1, 404)
        r = try await DataHost.file("water/scotland.json", fresh: { _ in false }, load: hosts(own: ok, backup: other)); XCTAssertEqual(r.0, other.0)
        r = try await DataHost.file("water/scotland.json", fresh: { _ in false }, load: hosts(own: ok, backup: missing)); XCTAssertEqual(r.0, ok.0)
        let ms = Int(Date().timeIntervalSince1970 * 1000)
        XCTAssertTrue(DataHost.freshScotland(Data("{\"updated\":\(ms)}".utf8)))
        XCTAssertFalse(DataHost.freshScotland(Data("{\"updated\":\(ms - 5 * 3_600_000)}".utf8)))
    }

    func testAddresses() {
        XCTAssertEqual(DataHost.ownRequest("v1/deal.json").url?.absoluteString, "https://data.tidalcompass.com/v1/deal.json")
        let raw = "https://raw.githubusercontent.com/tidalcompass/tidal-compass-deal/"
        XCTAssertEqual(DataHost.backupRequest("v1/deal.json").url?.absoluteString, raw + "forecast-data/v1/deal.json")
        XCTAssertEqual(DataHost.backupRequest("water/scotland.json").url?.absoluteString, raw + "water-live/scotland.json")
        XCTAssertEqual(DataHost.backupRequest("flood/surge.json").url?.absoluteString, "https://tidalcompass.github.io/tidal-compass-deal/flood/surge.json")
    }
}
