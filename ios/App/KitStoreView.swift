import SwiftUI

/// Kit Store (web renderKit): pick an activity, then one card per brand A to Z under two or three category headings, then
/// a profile with the facts and a Shop button that goes to the brand's own website (its affiliate link when it has one,
/// then marked "Ad"; nothing sold in the app: Apple guideline 3.1.3(e)). Profile opens and Shop taps are counted as totals only (web PR 40).
struct KitStoreView: View {
    @AppStorage("tc-kit-act") private var act = "swim"
    @State private var open: (Brand, Int)?

    private var list: [Brand] { Listings.brands.filter { $0.acts.contains(act) } }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if let (b, colour) = open {
                    BrandProfile(brand: b, colour: colour, act: act) { open = nil }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Kit Store").font(.largeTitle.bold()).padding(.horizontal).id("top")
                        Text("A list of brands selling \(act == "beach" ? "Beach Life" : Acts.name(act).lowercased()) kit").padding(.horizontal)
                        ActChips(keys: Acts.kit, on: $act)
                        let l = list, cats = (Listings.kitCats[act] ?? []).filter { c in l.contains { $0.cats?[act] == c } }
                        if l.isEmpty { Text("No brands listed yet.").padding(.horizontal) }
                        if cats.isEmpty {
                            rows(l, proxy)
                        } else {
                            ForEach(cats, id: \.self) { c in
                                Text(c).font(.title3.bold()).padding(.horizontal).padding(.top, 6)
                                rows(l.filter { $0.cats?[act] == c }, proxy)
                            }
                        }
                        if act == "beach" { Text("Some beaches don't allow barbecues, fires or overnight camping, so check the local rules first.").padding(.horizontal) }
                    }
                    .padding(.vertical)
                }
            }
        }
        .foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .onAppear { Counts.count("Page", "Kit Store") }
    }

    private func rows(_ l: [Brand], _ proxy: ScrollViewProxy) -> some View {
        ForEach(Array(l.enumerated()), id: \.element.id) { i, b in
            Button {
                open = (b, i % 4); proxy.scrollTo("top")
                Counts.kitTap(brand: b.name, what: "Profile", tab: Acts.name(act))
            } label: {
                HStack(spacing: 12) {
                    if let logo = b.logo {
                        WebPicture(url: logo, fill: false).frame(width: 56, height: 40).padding(4)
                            .background(b.logoDark == true ? Theme.navy : .white, in: RoundedRectangle(cornerRadius: 8))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(b.name).font(.headline).foregroundStyle(KitColour.ink(i % 4))
                        Text(b.what).font(.subheadline)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer()
                    Text("Profile").font(.subheadline.bold()).padding(.horizontal, 10).padding(.vertical, 6)
                        .overlay(Capsule().stroke(Theme.navy, lineWidth: 1.5))
                }
                .padding(10).background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
            }
            .accessibilityLabel("Profile: \(b.name)")
        }
    }
}

/// The "Ad" mark beside an affiliate link (we earn a little if someone buys).
struct AdLabel: View {
    var body: some View {
        Text("Ad").font(.caption.bold()).padding(.horizontal, 6).padding(.vertical, 2)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(.white, lineWidth: 1))
    }
}

/// Each brand's name is written in one of our own colours, in turn (William, 24 Dec 2026).
enum KitColour {
    static func ink(_ i: Int) -> Color { [Theme.navy, Theme.swell, Theme.info, Theme.intensity][i % 4] }
}

private struct BrandProfile: View {
    @Environment(\.openURL) private var openURL
    let brand: Brand
    let colour: Int
    let act: String
    let back: () -> Void
    private static let priceWords = ["Budget", "Mid-range", "High-end", "Premium"]
    private func host(_ u: String) -> String { (URL(string: u)?.host ?? u).replacingOccurrences(of: "www.", with: "") }
    private func shop(_ u: String) {
        Counts.kitTap(brand: brand.name, what: "Shop", tab: Acts.name(act))
        if let url = URL(string: u) { openURL(url) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            BackStrip(page: "Kit Store", action: back).id("top")
            ZStack(alignment: .bottomLeading) {
                if let h = brand.hero { WebPicture(url: h).frame(height: 220).frame(maxWidth: .infinity).clipped() }
                else { LinearGradient(colors: [Theme.stream, Theme.swell], startPoint: .top, endPoint: .bottom).frame(height: 160) }
                if let logo = brand.logo {
                    WebPicture(url: logo, fill: false).frame(width: 90, height: 44).padding(6)
                        .background(brand.logoDark == true ? Theme.navy : .white, in: RoundedRectangle(cornerRadius: 8)).padding(10)
                }
            }
            VStack(alignment: .leading, spacing: 12) {
                Text(brand.name).font(.title.bold()).foregroundStyle(KitColour.ink(colour))
                Text(brand.what)
                if let f = brand.from { Text("From \(f.range(of: #"^(UK|US|USA|Netherlands|Czech Republic)\b"#, options: .regularExpression) != nil ? "the " + f : f)").font(.subheadline) }
                if let p = brand.price, (1...4).contains(p) {
                    (Text(String(repeating: "£", count: p)).bold() + Text(String(repeating: "£", count: 4 - p)).foregroundColor(Theme.navy.opacity(0.3)) + Text(" \(Self.priceWords[p - 1])"))
                        .accessibilityLabel("Price: \(Self.priceWords[p - 1]), \(p) out of 4")
                }
                Button { shop(brand.aff ?? brand.url) } label: {
                    HStack(spacing: 8) {
                        Label("Shop at \(host(brand.url))", systemImage: "arrow.up.right").bold()
                        if brand.aff != nil { AdLabel() }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                }
                .accessibilityLabel(brand.aff != nil ? "Ad. Shop at \(host(brand.url))" : "Shop at \(host(brand.url))")
                if let a = brand.about { Text("About \(brand.name)").font(.headline); Text(a) }
                if let p = brand.pics, !p.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack { ForEach(p, id: \.self) { WebPicture(url: $0).frame(width: 160, height: 110).clipShape(RoundedRectangle(cornerRadius: 10)) } }
                    }
                }
                if let items = brand.shop, !items.isEmpty {
                    Text("From their shop").font(.headline)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top) {
                            ForEach(items, id: \.name) { k in
                                Button { shop(k.url ?? brand.url) } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        WebPicture(url: k.img, fill: false).frame(width: 130, height: 130).background(.white, in: RoundedRectangle(cornerRadius: 10))
                                        Text(k.name).font(.footnote.bold()).lineLimit(2).multilineTextAlignment(.leading)
                                        if let pr = k.price { Text(pr).font(.footnote) }
                                    }
                                    .frame(width: 130)
                                }
                            }
                        }
                    }
                }
                if let u = brand.uk { Text("Buying in the UK and Ireland").font(.headline); Text(u) }
                if let r = brand.review {
                    Text("Reviews").font(.headline)
                    if let s = r.score, let n = r.count { Text("\(String(format: "%.1f", s)) out of 5 from \(n) reviews of the \(r.of)").font(.subheadline) }
                    Text("\u{201C}\(r.text)\u{201D}").italic()
                    Text("\(r.name), on the \(r.of)").font(.footnote)
                    if let url = URL(string: r.url) { Link("Read the reviews at \(host(r.url))", destination: url).bold() }
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom)
    }
}
