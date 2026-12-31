import SwiftUI
import CoreLocation
import ForecastKit

/// The beach finder, laid out like the web app's "Find a beach" (app.js listBeaches): a search box for all beaches, the
/// beach on screen with its star, then Favourites, Closest beaches, Recent beaches and Country or region. Each beach is
/// "name, county, country code" (William, 23 Dec 2026), e.g. "Deal, Kent, UK". The list is App/Beaches.json.
struct BeachPicker: View {
    @Environment(\.dismiss) private var dismiss
    let current: String
    let pick: (String) -> Void
    @State private var query = ""
    @State private var path: [Page] = []
    @State private var favs = Favourites.all
    @State private var map: MapPlace?

    enum Page: Hashable { case favourites, closest, recent, countries, country(String), region(String, String) }

    var body: some View {
        NavigationStack(path: $path) {
            screen("Find a beach") {
                searchBox
                let q = Self.seek(query.trimmingCharacters(in: .whitespaces))
                if !q.isEmpty {
                    let shown = NearestBeach.list
                    // A beach in a country that is off appears only when its whole name is typed (William's Llançà).
                    let hidden = NearestBeach.all.filter { b in Self.seek(b.name) == q && !shown.contains { $0.key == b.key } }
                    let hits = shown.filter { Self.named($0, q) || Self.other($0, q) != nil } + hidden
                    ForEach(hits) { row($0, note: Self.named($0, q) ? nil : Self.other($0, q)) }   // found by another name: say which
                    if hits.isEmpty { note("That beach isn't in the beta yet. More beaches are coming once they're checked.") }
                } else {
                    if let here = NearestBeach.all.first(where: { $0.key == current }) { row(here) }
                    mapRow("Map of beaches", MapPlace())
                    menuRow(.favourites, "Favourites", favs.filter { k in NearestBeach.list.contains { $0.key == k } }.count.nonZero, "star")
                    menuRow(.closest, "Closest beaches", "", "mappin")
                    menuRow(.recent, "Recent beaches", "", "clock")
                    menuRow(.countries, "Country or region", "", "globe")
                }
            }
            .navigationDestination(for: Page.self) { page in destination(page) }
        }
        .fullScreenCover(item: $map, onDismiss: { favs = Favourites.all }) { place in
            BeachMapScreen(current: current, place: place) { key in map = nil; Recent.add(current); pick(key); dismiss() }
        }
        .tint(Theme.navy)
    }

    @ViewBuilder private func destination(_ page: Page) -> some View {
        switch page {
        case .favourites:
            let l = favs.compactMap { k in NearestBeach.list.first { $0.key == k } }
            screen("Favourites") {
                ForEach(l) { row($0) }
                note(l.isEmpty ? "No favourites yet. Tap the star beside any beach to add it here." : "Tap a star to take a beach off this list.")
            }
        case .recent:
            let l = Recent.all.filter { $0 != current }.compactMap { k in NearestBeach.list.first { $0.key == k } }.prefix(Recent.max)
            screen("Recent beaches") {
                ForEach(Array(l)) { row($0) }
                if l.isEmpty { note("No other beaches yet. The ones you look at will be listed here.") }
                else { Button("Clear recent beaches") { Recent.clear(); path = [] }.underline().frame(maxWidth: .infinity).padding(.vertical, 10) }
            }
        case .closest: ClosestList(row: { AnyView(row($0, note: $1)) }, screen: { v in AnyView(screen("Closest beaches") { v }) })
        case .countries:
            let all = NearestBeach.list.map { ($0, Self.whereIs($0)) }
            let has = (Self.countries + all.map(\.1.country)).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.filter { c in all.contains { $0.1.country == c } }
            screen("Country or region") { ForEach(has, id: \.self) { c in menuRow(.country(c), c, Self.count(all.filter { $0.1.country == c }.count), nil) } }
        case .country(let c):
            let l = NearestBeach.list.filter { Self.whereIs($0).country == c }
            let regions = l.map { Self.whereIs($0).region ?? "" }.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            screen(c) {
                mapRow("See them on the map", MapPlace(country: c))
                if regions.count < 2 { ForEach(l) { row($0) } }
                else { ForEach(regions, id: \.self) { r in menuRow(.region(c, r), r, Self.count(l.filter { Self.whereIs($0).region == r }.count), nil) } }
                note("Listed clockwise around the coast.")
            }
        case .region(let c, let r):
            screen(r) {
                mapRow("See them on the map", MapPlace(country: c, region: r))
                ForEach(NearestBeach.list.filter { let w = Self.whereIs($0); return w.country == c && w.region == r }) { row($0) }
                note("Listed clockwise around the coast.")
            }
        }
    }

    // MARK: pieces in the web's style

    private func screen<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) { content() }.padding(.horizontal, 20).padding(.bottom, 30)
        }
        .foregroundStyle(Theme.navy)
        .background(Theme.tideSchoolYellow.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.tideSchoolYellow, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 16, weight: .bold)) }
                    .foregroundStyle(Theme.navy).accessibilityLabel("Close")
            }
        }
    }

    private var searchBox: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.ink2)
            TextField("Search all beaches", text: $query).font(.system(size: 17)).autocorrectionDisabled().textInputAutocapitalization(.never)
                .submitLabel(.search)
            if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.ink2) }.accessibilityLabel("Clear") }
        }
        .padding(.horizontal, 14).frame(minHeight: 44)
        .background(Theme.boxFill, in: Capsule()).overlay(Capsule().stroke(Theme.boxLine, lineWidth: 1.5))
        .padding(.top, 8).padding(.bottom, 10)
    }

    private func row(_ b: BeachListing, note: String? = nil) -> some View {
        let on = favs.contains(b.key)
        return HStack(spacing: 0) {
            Button { if !Countries.isOn(label: b.label) { Countries.unlock(b.key) }; Recent.add(current); pick(b.key); dismiss() } label: {
                HStack(spacing: 12) {
                    Text(b.label).frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                    Text(note ?? (b.key == current ? "Selected" : "")).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                }
                .padding(.leading, 12).padding(.vertical, 8).frame(minHeight: 52).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button { Favourites.toggle(b.key); favs = Favourites.all } label: {
                Image(systemName: on ? "star.fill" : "star").font(.system(size: 20)).foregroundStyle(on ? Theme.fav : Theme.navy)
                    .frame(width: 48, height: 52)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(b.name): favourite").accessibilityAddTraits(on ? .isSelected : [])
        }
        .background(Color.white.opacity(0x99 / 255.0), in: RoundedRectangle(cornerRadius: 12))
    }

    private func menuRow(_ page: Page, _ label: String, _ note: String, _ icon: String?) -> some View {
        NavigationLink(value: page) {
            HStack(spacing: 12) {
                if let icon { Image(systemName: icon).font(.system(size: 20)).frame(width: 24) }
                Text(label).frame(maxWidth: .infinity, alignment: .leading)
                Text(note).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
            }
            .padding(.horizontal, 12).frame(minHeight: 52)
            .background(Color.white.opacity(0x99 / 255.0), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func mapRow(_ label: String, _ place: MapPlace) -> some View {
        Button { map = place } label: {
            HStack(spacing: 12) {
                Image(systemName: "map").font(.system(size: 20)).frame(width: 24)
                Text(label).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
            }
            .padding(.horizontal, 12).frame(minHeight: 52)
            .background(Color.white.opacity(0x99 / 255.0), in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func note(_ s: String) -> some View { Text(s).font(.system(size: 15)).foregroundStyle(Theme.ink2).padding(.top, 8) }

    // MARK: country and region from the label (web whereIs, NATIONS)

    static let countries = ["England", "Scotland", "Wales", "Northern Ireland", "Ireland", "Isle of Man", "Channel Islands", "Spain", "USA", "Canada"]
    static let nations: [String: [String]] = [
        "Scotland": ["South Ayrshire", "North Ayrshire", "Argyll and Bute", "Outer Hebrides", "Highland", "Caithness", "Shetland", "Orkney", "Moray", "Aberdeenshire", "Angus", "Dundee", "Fife", "Midlothian", "East Lothian", "Scottish Borders"],
        "Wales": ["Vale of Glamorgan", "Bridgend", "Neath Port Talbot", "West Glamorgan", "Swansea", "Carmarthenshire", "Pembrokeshire", "Ceredigion", "Gwynedd", "Anglesey", "Conwy", "Denbighshire"],
        "Northern Ireland": ["County Londonderry", "County Antrim", "County Down"]]
    static func whereIs(_ b: BeachListing) -> (country: String, region: String?) {
        let p = b.label.components(separatedBy: ", "), last = p.last ?? "", region = p.count > 2 ? p[p.count - 2] : nil
        if last == "UK" { return (nations.first { $0.value.contains(region ?? "") }?.key ?? "England", region) }
        if ["Jersey", "Guernsey", "Alderney", "Sark", "Herm"].contains(last) { return ("Channel Islands", last) }
        return (last == "ES" ? "Spain" : last, region)
    }
    static func plain(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased() }
    /// Searching (web seek): hyphens, full stops and either kind of apostrophe don't matter.
    static func seek(_ s: String) -> String {
        plain(s).filter { !"'\u{2018}\u{2019}.".contains($0) }.replacingOccurrences(of: "-", with: " ")
    }
    /// Other well-known names for a beach in the list, only for searching (web beaches/also.json, bundled with the web app).
    static let also: [String: [String]] = (try? Data(contentsOf: SceneWebView.webRoot.appendingPathComponent("beaches/also.json")))
        .flatMap { try? JSONDecoder().decode([String: [String]].self, from: $0) } ?? [:]
    static func named(_ b: BeachListing, _ q: String) -> Bool { seek("\(b.label) \(b.key) \(whereIs(b).country)").contains(q) }
    static func other(_ b: BeachListing, _ q: String) -> String? { also[b.key]?.first { seek($0).contains(q) } }
    static func count(_ n: Int) -> String { "\(n) " + (n == 1 ? "beach" : "beaches") }
}

private extension Int { var nonZero: String { self == 0 ? "" : "\(self)" } }

/// Recent beaches, kept on this phone only (web tc-recent): newest first.
enum Recent {
    static let key = "tc-recent", max = 10
    static var all: [String] { UserDefaults.standard.stringArray(forKey: key) ?? [] }
    static func add(_ k: String) { UserDefaults.standard.set(Array(([k] + all.filter { $0 != k }).prefix(max + 1)), forKey: key) }
    static func clear() { UserDefaults.standard.set([String](), forKey: key) }
}

/// The 10 beaches closest to the phone, in a straight line (web "Closest beaches"). The position stays on the phone.
private struct ClosestList: View {
    let row: (BeachListing, String) -> AnyView
    let screen: (AnyView) -> AnyView
    @State private var at: CLLocationCoordinate2D?
    @State private var failed = false

    var body: some View {
        screen(AnyView(Group {
            if let c = at {
                let near = NearestBeach.list.map { (Self.km($0, c), $0) }.sorted { $0.0 < $1.0 }.prefix(10)
                ForEach(Array(near), id: \.1.key) { d, b in row(b, Self.kmText(d)) }
                Text("Distances are in a straight line, so the journey may be longer. Your location stays on your phone.")
                    .font(.system(size: 15)).foregroundStyle(Theme.ink2).padding(.top, 8)
            } else if failed {
                Text("Your phone isn't sharing its location with this app. To turn it on, open Settings, Apps, 3D Forecast, Location, and choose While Using the App.")
                    .font(.system(size: 15)).foregroundStyle(Theme.ink2)
            } else {
                Text("Finding the beaches closest to you…").font(.system(size: 15)).foregroundStyle(Theme.ink2)
            }
        }))
        .task {
            NearestBeach.shared.position { at = $0 }
            try? await Task.sleep(for: .seconds(15))
            if at == nil { failed = true }
        }
    }
    static func km(_ b: BeachListing, _ c: CLLocationCoordinate2D) -> Double {
        let r = Double.pi / 180, dl = (b.lat - c.latitude) * r / 2, dn = (b.lon - c.longitude) * r / 2
        return 12742 * asin((sin(dl) * sin(dl) + cos(c.latitude * r) * cos(b.lat * r) * sin(dn) * sin(dn)).squareRoot())
    }
    static func kmText(_ d: Double) -> String {   // web kmText
        if Units.imperial { return d < 1.61 ? "under 1 mile" : d < 16.1 ? String(format: "%.1f miles", d / 1.609344) : "\(Int((d / 1.609344).rounded())) miles" }
        return d < 1 ? "under 1km" : d < 10 ? String(format: "%.1fkm", d) : "\(Int(d.rounded()))km"
    }
}
