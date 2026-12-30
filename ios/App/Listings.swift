import SwiftUI
import CoreLocation

/// Coach Finder and Kit Store lists, bundled with the app (App/Coaches.json and App/Brands.json, written from the web app's
/// own lists by ios/tools/export_listings.js), so both apps show the same coaches and brands.
enum Acts {
    /// Web ACTS_ALL plus the two tab-only ones: Kitesurfing (Coach Finder and Kit Store) and Beach Life (Kit Store only).
    static let names: [(String, String)] = [("swim", "Swimming"), ("sup", "Paddleboarding"), ("kayak", "Kayaking"), ("sail", "Dinghy sailing"),
        ("dive", "Diving"), ("walk", "Walking"), ("fish", "Fishing"), ("surf", "Surfing"), ("kite", "Kitesurfing"), ("beach", "Beach Life")]
    static func name(_ k: String) -> String { names.first { $0.0 == k }?.1 ?? k }
    /// No Walking or Fishing coaches (William, 24 Dec 2026: "you don't typically get coaches for these").
    static let coach = names.map(\.0).filter { !["walk", "fish", "beach"].contains($0) }
    static let kit = names.map(\.0)
}

struct Coach: Decodable, Identifiable {
    struct Said: Decodable { let text: String; let name: String? }
    struct AreaMap: Decodable {
        let w, h, km: Double
        let d: String
        let towns: [(x: Double, y: Double, name: String)]
        enum K: String, CodingKey { case w, h, km, d, t }
        init(from dec: Decoder) throws {
            let c = try dec.container(keyedBy: K.self)
            w = try c.decode(Double.self, forKey: .w); h = try c.decode(Double.self, forKey: .h)
            km = try c.decode(Double.self, forKey: .km); d = try c.decode(String.self, forKey: .d)
            var list = try c.nestedUnkeyedContainer(forKey: .t), out: [(Double, Double, String)] = []
            while !list.isAtEnd {
                var one = try list.nestedUnkeyedContainer()
                out.append((try one.decode(Double.self), try one.decode(Double.self), try one.decode(String.self)))
            }
            towns = out.map { (x: $0.0, y: $0.1, name: $0.2) }
        }
    }
    let id: Int
    let name, org, town: String
    let acts: [String]
    let lat, lon: Double
    let url, photo, hero, bio, addr: String?
    let pics: [String]?
    let said: [Said]?
    let map: AreaMap?
    /// Label country code ("UK", "USA", "CA"); missing = UK and Ireland lists, always on.
    let country: String?
}

struct Brand: Decodable, Identifiable {
    struct Item: Decodable { let img: String; let name: String; let price: String?; let url: String? }
    struct Review: Decodable { let text: String; let name: String; let of: String; let url: String; let score: Double?; let count: Int? }
    var id: String { name }
    let name, what, url: String
    let acts: [String]
    let cats: [String: String]?
    let about, from, logo, hero, uk: String?
    let logoDark: Bool?
    let pics: [String]?
    let shop: [Item]?
    let price: Int?
    let review: Review?
    /// Where the brand is listed for ("UK", "USA", "CA"); missing = the UK and Ireland list.
    let market: String?
    /// The brand's affiliate link, when it has one: the Shop button then uses it and is marked "Ad" (promised to brands, 29 Dec 2026).
    let aff: String?
}

enum Listings {
    private static let allCoaches: [Coach] = load("Coaches")
    private static let allBrands: [Brand] = load("Brands").sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    /// Only coaches and brands in countries that are switched on (Countries).
    static var coaches: [Coach] { allCoaches.filter { Countries.isOn(country: $0.country) } }
    static var brands: [Brand] { allBrands.filter { Countries.isOn(country: $0.market) } }
    private static func load<T: Decodable>(_ name: String) -> [T] {
        guard let u = Bundle.main.url(forResource: name, withExtension: "json"), let d = try? Data(contentsOf: u) else { return [] }
        return (try? JSONDecoder().decode([T].self, from: d)) ?? []
    }

    static func km(_ c: Coach, from o: CLLocationCoordinate2D) -> Double {
        let r = Double.pi / 180, a = pow(sin((c.lat - o.latitude) * r / 2), 2) + cos(o.latitude * r) * cos(c.lat * r) * pow(sin((c.lon - o.longitude) * r / 2), 2)
        return 12742 * asin(sqrt(a))
    }
    static func kmText(_ km: Double) -> String { km < 1 ? "under 1km" : km < 10 ? String(format: "%.1fkm", km) : "\(Int(km.rounded()))km" }

    /// Categories inside each Kit Store tab, in the web app's order (KIT_CATS).
    static let kitCats: [String: [String]] = [
        "surf": ["Boards", "Wetsuits & clothing", "Accessories"], "swim": ["Goggles & swimwear", "Wetsuits", "Accessories"],
        "sup": ["Boards & paddles", "Wetsuits & clothing", "Accessories"], "kayak": ["Kayaks & paddles", "Wetsuits & clothing", "Accessories"],
        "sail": ["Boats & sails", "Wetsuits & clothing", "Accessories"], "dive": ["Dive kit", "Wetsuits & drysuits", "Accessories"],
        "walk": ["Boots & shoes", "Clothing", "Accessories"], "fish": ["Rods, tackle & kayaks", "Clothing & boots", "Accessories"],
        "kite": ["Kites & boards"], "beach": ["Cooking & eating", "Tents & sleeping", "Beach furniture", "Games", "Clothing", "Accessories"]]
}

/// Activity buttons along the top of Coach Finder and Kit Store (and the forecast's Risk Awareness).
struct ActChips: View {
    let keys: [String]
    @Binding var on: String
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(keys, id: \.self) { k in
                    Button { on = k } label: {
                        Text(Acts.name(k)).font(.subheadline.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 7)
                            .background(k == on ? Theme.navy : Color.white.opacity(0.55), in: Capsule())
                            .foregroundStyle(k == on ? Color.white : Theme.navy)
                    }
                    .accessibilityAddTraits(k == on ? .isSelected : [])
                }
            }
            .padding(.horizontal)
        }
    }
}

/// A picture from the coach's or brand's own website, loaded from there (nothing copied into the app). One that no longer
/// loads is left out.
struct WebPicture: View {
    let url: String
    var fill = true
    var body: some View {
        AsyncImage(url: URL(string: url)) { phase in
            if let img = phase.image { img.resizable().aspectRatio(contentMode: fill ? .fill : .fit) }
            else if case .failure = phase { EmptyView() }
            else { Color.white.opacity(0.3) }
        }
    }
}

/// The strip on top of a coach or brand profile, in place of the page's title (William, 24 Dec 2026).
struct BackStrip: View {
    let page: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label("Back to \(page)", systemImage: "arrow.left").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12).padding(.horizontal)
                .background(Theme.navy).foregroundStyle(.white)
        }
    }
}
