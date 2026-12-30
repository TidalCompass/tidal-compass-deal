import SwiftUI
import CoreLocation

/// Coach Finder (web renderCoach): a list of independent coaches, clubs and schools for one activity, closest first, then a
/// profile with only public facts from the coach's own website. Wording is a LIST, never a recommendation (William, 20 Dec).
struct CoachFinderView: View {
    @Environment(ForecastStore.self) private var store
    @AppStorage("tc-coach-act") private var act = "swim"
    @State private var open: Coach?
    @State private var fromMe: CLLocationCoordinate2D?

    private var origin: CLLocationCoordinate2D {
        if let o = fromMe { return o }
        if let f = store.forecast, let la = f.lat, let lo = f.lon { return CLLocationCoordinate2D(latitude: la, longitude: lo) }
        return CLLocationCoordinate2D(latitude: 51.2236, longitude: 1.4040)   // Deal
    }
    private var placeName: String { fromMe != nil ? "you" : store.forecast?.name ?? "Deal" }
    private var list: [(Coach, Double)] {
        Listings.coaches.filter { $0.acts.contains(act) }.map { ($0, Listings.km($0, from: origin)) }.sorted { $0.1 < $1.1 }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if let c = open {
                    CoachProfile(coach: c, km: Listings.km(c, from: origin)) { open = nil }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Coach Finder").font(.largeTitle.bold()).padding(.horizontal).id("top")
                        Text("A list of independent coaches, clubs and schools, closest to \(placeName) first").padding(.horizontal)
                        ActChips(keys: Acts.coach, on: $act)
                        let l = list
                        if l.isEmpty { Text(Listings.coaches.isEmpty ? "Coaches are joining now. Check back soon." : "No \(Acts.name(act).lowercased()) coaches listed near here yet.").padding(.horizontal) }
                        ForEach(l, id: \.0.id) { c, km in
                            Button { open = c; proxy.scrollTo("top") } label: { CoachRow(coach: c, km: km, act: act) }
                        }
                        if fromMe == nil {
                            Button("Sort by distance from me") { NearestBeach.shared.position { fromMe = $0 } }
                                .font(.headline).padding()
                        }
                    }
                    .padding(.vertical)
                }
            }
        }
        .foregroundStyle(Theme.navy).background(Theme.tideSchoolYellow.ignoresSafeArea())
        .onAppear { Counts.count("Page", "Coach Finder") }
    }
}

private struct CoachRow: View {
    let coach: Coach
    let km: Double
    let act: String
    var body: some View {
        HStack(spacing: 12) {
            CoachThumb(coach: coach, act: act).frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 2) {
                Text(coach.name).bold()
                Text(coach.org).font(.subheadline)
                Text("\(coach.town) · \(Listings.kmText(km)) away").font(.footnote)
            }
            .multilineTextAlignment(.leading)
            Spacer()
            Text("Profile").font(.subheadline.bold()).padding(.horizontal, 10).padding(.vertical, 6)
                .overlay(Capsule().stroke(Theme.navy, lineWidth: 1.5))
        }
        .padding(10).background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
    }
}

/// The coach's own photo, else their activity over a little sea-and-sand tile (never a home address).
private struct CoachThumb: View {
    let coach: Coach
    let act: String
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.stream, Theme.swell.opacity(0.7)], startPoint: .top, endPoint: .bottom)
            VStack { Spacer(); Theme.sand.frame(height: 24) }
            Image(systemName: icon).font(.title2.bold()).foregroundStyle(Theme.stream)
                .frame(width: 36, height: 36).background(Theme.swell, in: Circle())
            if let src = coach.photo ?? coach.hero { WebPicture(url: src) }
        }
        .accessibilityLabel(coach.name)
    }
    private var icon: String {
        switch coach.acts.contains(act) ? act : coach.acts.first ?? "swim" {
        case "surf", "kite": return "figure.surfing"
        case "sup", "kayak": return "figure.rower"
        case "sail": return "sailboat"
        case "dive": return "figure.open.water.swim"
        default: return "figure.open.water.swim"
        }
    }
}

private struct CoachProfile: View {
    let coach: Coach
    let km: Double
    let back: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            BackStrip(page: "Coach Finder", action: back).id("top")
            HStack(spacing: 14) {
                CoachThumb(coach: coach, act: coach.acts.first ?? "swim").frame(width: 88, height: 88).clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text(coach.name).font(.title2.bold())
                    Text(coach.org)
                    Text("\(coach.town) · \(Listings.kmText(km)) away").font(.footnote)
                }
            }
            .padding(.horizontal)
            Group {
                if let h = coach.hero { WebPicture(url: h).frame(height: 200).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 14)) }
                if let p = coach.pics, !p.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack { ForEach(p, id: \.self) { WebPicture(url: $0).frame(width: 140, height: 100).clipShape(RoundedRectangle(cornerRadius: 10)) } }
                    }
                }
                if coach.hero != nil || coach.pics != nil { Text("Photos from \(coach.name)\u{2019}s own website.").font(.footnote) }
                if let b = coach.bio { Text("About").font(.headline); Text(b) }
                if let s = coach.said, !s.isEmpty {
                    Text("Reviews").font(.headline)
                    ForEach(Array(s.enumerated()), id: \.offset) { _, r in
                        VStack(alignment: .leading) { Text("\u{201C}\(r.text)\u{201D}"); if let n = r.name { Text(n).bold() } }
                    }
                }
                Text("Location").font(.headline)
                if let m = coach.map { AreaMapView(map: m, town: coach.town).aspectRatio(m.w / m.h, contentMode: .fit) }
                Text(coach.addr ?? "\(coach.town). The map shows the beach or town they teach at, not a home address.").font(.footnote)
                (Text("Activities: ").bold() + Text(coach.acts.map(Acts.name).joined(separator: ", ")))
                if let u = coach.url, let url = URL(string: u) {
                    Link(destination: url) {
                        Text("Website").bold().frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Theme.navy, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(.white)
                    }
                }
                Text("Tidal Compass lists coaches; it doesn't vouch for them, so check their qualifications and insurance.").font(.footnote)
            }
            .padding(.horizontal)
        }
        .padding(.bottom)
    }
}

/// Where they teach, north up, with the towns either side (made offline from OpenStreetMap land outlines; credited).
struct AreaMapView: View {
    let map: Coach.AreaMap
    let town: String
    var body: some View {
        Canvas { ctx, size in
            let s = size.width / map.w
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [Theme.stream, Theme.swell.opacity(0.6)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            var land = Path(), nums: [Double] = [], cmd: Character = "M"
            func flush() {
                guard nums.count >= 2 else { return }
                let p = CGPoint(x: nums[0] * s, y: nums[1] * s)
                if cmd == "M" { land.move(to: p) } else { land.addLine(to: p) }
                nums.removeAll()
            }
            var num = ""
            for ch in map.d + " " {
                if ch == "M" || ch == "L" || ch == "Z" {
                    if !num.isEmpty { nums.append(Double(num) ?? 0); num = "" }
                    flush(); if ch == "Z" { land.closeSubpath() }; cmd = ch
                } else if ch == " " || ch == "," {
                    if !num.isEmpty { nums.append(Double(num) ?? 0); num = "" }
                    if nums.count == 2 { flush(); cmd = "L" }
                } else if ch == "-" && !num.isEmpty {
                    nums.append(Double(num) ?? 0); num = "-"
                    if nums.count == 2 { flush(); cmd = "L" }
                } else { num.append(ch) }
            }
            ctx.fill(land, with: .color(Theme.sand), style: FillStyle(eoFill: true))
            ctx.stroke(land, with: .color(Theme.navy), lineWidth: 1)
            for t in map.towns {
                let p = CGPoint(x: t.x * s, y: t.y * s)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 2.6, y: p.y - 2.6, width: 5.2, height: 5.2)), with: .color(Theme.navy))
                ctx.draw(Text(t.name).font(.system(size: 10, weight: .semibold)).foregroundColor(Theme.navy), at: CGPoint(x: p.x, y: p.y + 10))
            }
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            ctx.draw(Image(systemName: "mappin.circle.fill"), at: CGPoint(x: c.x, y: c.y - 8))
            ctx.draw(Text(town).font(.system(size: 11, weight: .bold)).foregroundColor(Theme.navy), at: CGPoint(x: c.x, y: c.y - 24))
            ctx.draw(Text("N ↑ · \(Int(map.km))km across").font(.system(size: 8.5)).foregroundColor(Theme.navy), at: CGPoint(x: size.width - 8, y: size.height - 7), anchor: .trailing)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityLabel("Map of \(town) and the towns either side")
    }
}
