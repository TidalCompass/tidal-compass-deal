import Foundation

/// One beach in the app's list (App/Beaches.json, exported from app.js BEACHES by ios/tools/export_maps.py), in clockwise order.
public struct BeachListing: Codable, Sendable, Equatable, Identifiable {
    public let key: String
    public let name: String
    /// Search label, "name, county, country code" (William, 23 Dec 2026), e.g. "Deal, Kent, UK".
    public let label: String
    public let lat: Double
    public let lon: Double
    public var id: String { key }
}

public enum Beaches {
    public static func decode(_ data: Data) throws -> [BeachListing] { try JSONDecoder().decode([BeachListing].self, from: data) }

    /// The beach nearest a position, by straight-line distance, as the web app's NEAR (v=226). Worked out on the phone only:
    /// the position is never sent anywhere.
    public static func nearest(to lat: Double, _ lon: Double, in list: [BeachListing]) -> BeachListing? {
        let k = cos(lat * .pi / 180)
        func km(_ b: BeachListing) -> Double { hypot((b.lat - lat) * 111.2, (b.lon - lon) * 111.2 * k) }
        return list.min { km($0) < km($1) }
    }
}
