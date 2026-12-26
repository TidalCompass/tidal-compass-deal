import Foundation
import ForecastKit

/// The country switch (server/countries.json, published with the forecasts): beaches, coaches and brands in a country listed
/// as off are hidden. The US and Canada stay off until William confirms the insurance (24 Dec 2026); taking a code off the
/// list turns it on within hours, without an App Store release. The last list fetched is kept, so it works offline; before
/// the first fetch the app's own default (US and Canada off) applies.
enum Countries {
    private static let key = "tc-countries-off"
    static let defaultOff: Set<String> = ["USA", "US", "CA", "ES"]   // ES: Llançà, outside the first App Store version (26 Dec 2026)
    static var off: Set<String> { (UserDefaults.standard.array(forKey: key) as? [String]).map(Set.init) ?? defaultOff }

    /// "Deal, Kent, UK" -> "UK".
    static func code(_ label: String) -> String { label.components(separatedBy: ", ").last ?? "" }
    static func isOn(label: String) -> Bool { !off.contains(code(label)) }
    static func isOn(country: String?) -> Bool { country.map { !off.contains($0) } ?? true }

    static func refresh() async {
        guard let (d, r) = try? await URLSession.shared.data(from: ForecastClient.betaBaseURL.appendingPathComponent("countries.json")),
              (r as? HTTPURLResponse)?.statusCode == 200,
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let list = j["off"] as? [String] else { return }
        UserDefaults.standard.set(list, forKey: key)
    }
}
