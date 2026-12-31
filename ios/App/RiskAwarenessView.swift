import SwiftUI
import ForecastKit

// The Sea State Overview above the 3D scene, and Risk Awareness under the map (web app v=199, same rules and words via ForecastKit).
// The app never recommends doing or not doing something (William's rule): it lists warnings, and nothing flagged
// never reads as "safe".

/// Two or three short everyday sentences on what the sea is doing at the time shown (web v=201): no box, no numbers.
struct SeaOverviewCard: View {
    let forecast: Forecast
    let shown: Date
    let weather: () -> Void

    var body: some View {
        let o = forecast.seaOverview(at: shown), text = o?.text ?? "No forecast for this time yet."
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Sea State Overview").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink2).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                WeatherButton(f: forecast, now: shown, open: weather)
            }
            VStack(alignment: .leading, spacing: 6) {
                if let h = o?.headline { Text(h).font(.system(size: 25, weight: .heavy)).tracking(-0.4).fixedSize(horizontal: false, vertical: true) }
                if !text.isEmpty { Text(text).font(.system(size: 17)).lineSpacing(4).fixedSize(horizontal: false, vertical: true) }
                if let d = o?.danger { (Text(d.title).bold() + Text(" " + d.text)).font(.system(size: 17)).lineSpacing(4).fixedSize(horizontal: false, vertical: true).padding(.top, 2) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Activity tabs, the warnings for the time shown (darker yellow triangle, navy "!"), the i lines, and the optimum window.
struct RiskAwarenessCard: View {
    let forecast: Forecast
    let shown: Date
    @AppStorage("tc-act") private var act = Activity.swim.rawValue

    private var activity: Activity {
        let all = forecast.activities
        return Activity(rawValue: act).flatMap { all.contains($0) ? $0 : nil } ?? all[0]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Risk Awareness").font(.headline)
            // The chosen activity is scrolled into view, so it never sits off the edge looking unselected (beta check, 27 Dec 2026).
            ScrollViewReader { sv in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(forecast.activities) { a in
                        Button(a.name) { act = a.rawValue }
                            .id(a.rawValue)
                            .font(.subheadline.bold())
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(a == activity ? Theme.navy : .white.opacity(0.5), in: Capsule())
                            .foregroundStyle(a == activity ? .white : Theme.navy)
                            .accessibilityAddTraits(a == activity ? .isSelected : [])
                    }
                }
                .padding(.trailing, 24)   // the last one can scroll clear of the fade
            }
            .onAppear { sv.scrollTo(activity.rawValue, anchor: .center) }
            .onChange(of: activity) { _, a in withAnimation { sv.scrollTo(a.rawValue, anchor: .center) } }
            }
            // Right edge fades out, so a row that ends neatly on a small iPhone still shows there's more to swipe (27 Dec 2026).
            .mask(LinearGradient(stops: [.init(color: .black, location: 0.9), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
            content
            if let note = forecast.actsNote { Text(note).font(.footnote) }
            Text("We never recommend doing something or not doing it. Conditions that are easy for one person can be challenging for someone else, depending on your **experience and skill**, **risk tolerance**, **fitness** and the **quality of your equipment**. Always look at the sea yourself.")
                .font(.footnote)
            Text("Draft warnings for the beta.").font(.caption2).italic()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder private var content: some View {
        let a = activity, name = a.name.lowercased(), at = Units.clock(shown, in: forecast.zone)
        if a == .surf {
            Text(forecast.surfLine)   // no beach has surf reports yet
        } else if let c = forecast.riskCard(a, at: shown, water: WaterStore.shared.risk(at: shown, forecast)) {
            let n = c.warnings.count
            (Text(n == 0 ? "No warnings" : "\(n) warning\(n > 1 ? "s" : "")").bold() + Text(" for \(name) at \(at)"))
            VStack(alignment: .leading, spacing: 6) {
                ForEach(c.warnings, id: \.text) { w in row(Image(systemName: "exclamationmark.triangle.fill"), Theme.warning, w.text) }
                ForEach(c.info, id: \.self) { t in row(Image(systemName: "info.circle.fill"), Theme.info, t) }
            }
            let o = forecast.optimumLine(a, on: shown)
            Text(markdown("**\(o.title)** \(o.text)"))
        } else {
            Text("No forecast for this time yet.")
        }
    }

    private func row(_ icon: Image, _ colour: Color, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            icon.symbolRenderingMode(.palette).foregroundStyle(Theme.navy, colour).accessibilityHidden(true)
            Text(text)
        }
    }
}

private func markdown(_ s: String) -> AttributedString { (try? AttributedString(markdown: s)) ?? AttributedString(s) }
