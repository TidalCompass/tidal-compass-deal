import SwiftUI
import ForecastKit

// Parts of the forecast screen's top that the large widget shows too (William, 27 Dec 2026: the widget must look exactly
// like his original one), so the app and the widget draw them the same way.

/// The weather now as a solid navy icon (web ICON / weather()).
struct WeatherIcon: View {
    let h: HourlyConditions?
    var body: some View {
        let (name, word) = Self.symbol(h)
        Image(systemName: name).font(.system(size: 28)).foregroundStyle(Theme.navy).symbolRenderingMode(.monochrome)
            .frame(width: 34, height: 32).accessibilityLabel(word)
    }
    static func symbol(_ h: HourlyConditions?) -> (String, String) {
        guard let c = h?.weatherCode else { return ("cloud.fill", "Weather") }
        let night = h?.isDay == 0
        if c <= 1 { return night ? ("moon.fill", "Clear") : ("sun.max.fill", "Sunny") }
        if c == 2 { return night ? ("cloud.fill", "Part cloud") : ("cloud.sun.fill", "Part cloud") }
        if c == 3 { return ("cloud.fill", "Cloudy") }
        if c < 50 { return ("cloud.fog.fill", "Fog") }
        if c < 70 { return ("cloud.rain.fill", c < 60 ? "Drizzle" : "Rain") }
        if c < 80 || c == 85 || c == 86 { return ("cloud.snow.fill", "Snow") }
        return c < 90 ? ("cloud.rain.fill", "Showers") : ("cloud.bolt.fill", "Storm")
    }
}

/// The sea level from 6 hours ago to 18 hours ahead, with a dot for now a quarter of the way along (web drawCurve).
struct TideCurve: View {
    let f: Forecast
    let now: Date
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height, n = 48
            let pts: [(Double, Double)] = (0...n).compactMap { i in
                level(now.addingTimeInterval((Double(i) / Double(n) * 24 - 6) * 3600)).map { (Double(i) / Double(n) * w, $0) }
            }
            guard pts.count >= 8, let here = level(now) else {
                ctx.stroke(Path { p in p.move(to: CGPoint(x: 0, y: h / 2)); p.addLine(to: CGPoint(x: w, y: h / 2)) }, with: .color(Theme.accent), lineWidth: 2.5); return
            }
            let vs = pts.map(\.1), lo = vs.min()!, span = max(0.3, vs.max()! - lo)
            let y = { (v: Double) in 5 + (1 - (v - lo) / span) * (h - 10) }   // 5pt clear top and bottom so the dot is never cut
            var p = Path()
            for (i, q) in pts.enumerated() { let pt = CGPoint(x: q.0, y: y(q.1)); i == 0 ? p.move(to: pt) : p.addLine(to: pt) }
            ctx.stroke(p, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            let c = CGPoint(x: w / 4, y: y(here))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 4.5, y: c.y - 4.5, width: 9, height: 9)), with: .color(Theme.navy))
        }
        .accessibilityLabel("Tide from 6 hours ago to 18 hours ahead")
    }
    /// Straight between the hourly levels (web levelAt).
    private func level(_ t: Date) -> Double? {
        let L = f.hours.filter { $0.levelM != nil }
        guard let i = L.firstIndex(where: { $0.t >= t }), i >= 1 else { return nil }
        let a = L[i - 1], b = L[i], span = b.t.timeIntervalSince(a.t)
        return a.levelM! + (b.levelM! - a.levelM!) * (span > 0 ? t.timeIntervalSince(a.t) / span : 0)
    }
}


/// Tidal Intensity bar colours: #E8A397 towards #A9443B as the tides get stronger (web .gauge).
enum IntensityColours {
    static let from = Color(red: 0xE8 / 255, green: 0xA3 / 255, blue: 0x97 / 255)
    static func mix(_ t: Double) -> Color {
        Color(red: (0xE8 + (0xA9 - 0xE8) * t) / 255, green: (0xA3 + (0x44 - 0xA3) * t) / 255, blue: (0x97 + (0x3B - 0x97) * t) / 255)
    }
}
