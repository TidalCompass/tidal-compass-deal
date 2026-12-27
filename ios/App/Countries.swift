import Foundation
import ForecastKit

/// The country switch (server/countries.json, published with the forecasts): beaches, coaches and brands in a country listed
/// as off are hidden. The US and Canada stay off until William confirms the insurance (24 Dec 2026); taking a code off the
/// list turns it on within hours, without an App Store release. The last list fetched is kept, so it works offline; before
/// the first fetch the app's own default (US and Canada off) applies.
enum Countries {
    private static let key = "tc-countries-off"
    /// First version (William, 26 Dec 2026): England, Scotland and Wales only. Regions then switch on from the server, in his
    /// order: Ireland (with Northern Ireland, "NI"), the Channel Islands (with the Isle of Man), Canada, the USA. ES = Llançà.
    static let defaultOff: Set<String> = ["Ireland", "NI", "Jersey", "Guernsey", "Alderney", "Isle of Man", "CA", "USA", "US", "ES"]
    static var off: Set<String> { (UserDefaults.standard.array(forKey: key) as? [String]).map(Set.init) ?? defaultOff }

    /// "Deal, Kent, UK" -> "UK"; Northern Ireland's counties -> "NI", so it can be switched on with Ireland.
    static func code(_ label: String) -> String {
        let parts = label.components(separatedBy: ", ")
        if parts.last == "UK", parts.count > 2, northernIreland.contains(parts[parts.count - 2]) { return "NI" }
        return parts.last ?? ""
    }
    static let northernIreland: Set<String> = ["County Antrim", "County Down", "County Londonderry", "County Armagh", "County Fermanagh", "County Tyrone", "Antrim", "Down", "Londonderry", "Derry"]
    static func isOn(label: String) -> Bool { !off.contains(code(label)) }

    /// Beaches someone has opened on this phone although their country is off (William's own Llançà, 27 Dec 2026). A
    /// hidden beach only shows in Find a beach when its full name is typed; once picked it stays on this phone's lists.
    private static let unlockKey = "tc-unlocked-beaches"
    static var unlocked: Set<String> { Set(UserDefaults.standard.stringArray(forKey: unlockKey) ?? []) }
    static func unlock(_ beach: String) { UserDefaults.standard.set(Array(unlocked.union([beach])), forKey: unlockKey) }
    static func isOn(country: String?) -> Bool { country.map { !off.contains($0) } ?? true }

    static func refresh() async {
        guard let (d, r) = try? await URLSession.shared.data(from: ForecastClient.betaBaseURL.appendingPathComponent("countries.json")),
              (r as? HTTPURLResponse)?.statusCode == 200,
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let list = j["off"] as? [String] else { return }
        UserDefaults.standard.set(list, forKey: key)
    }
}
