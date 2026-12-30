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

/// The sea level with a dot for the time shown: midnight to midnight in the app (web drawCurve; William, 30 Dec 2026), or from
/// 6 hours ago to 18 hours ahead in the large widget.
struct TideCurve: View {
    let f: Forecast
    let now: Date
    var day = false
    var body: some View {
        let from = day ? f.midnight(now) : now.addingTimeInterval(-6 * 3600)
        let length = day ? f.midnight(from.addingTimeInterval(30 * 3600)).timeIntervalSince(from) : 24 * 3600
        Canvas { ctx, size in
            let w = size.width, h = size.height, n = day ? 24 : 48
            let pts: [(Double, Double)] = (0...n).compactMap { i in
                level(from.addingTimeInterval(Double(i) / Double(n) * length)).map { (Double(i) / Double(n) * w, $0) }
            }
            guard pts.count >= (day ? 5 : 8) else {
                ctx.stroke(Path { p in p.move(to: CGPoint(x: 0, y: h / 2)); p.addLine(to: CGPoint(x: w, y: h / 2)) }, with: .color(Theme.accent), lineWidth: 2.5); return
            }
            let vs = pts.map(\.1), lo = vs.min()!, span = max(0.3, vs.max()! - lo)
            let y = { (v: Double) in 5 + (1 - (v - lo) / span) * (h - 10) }   // 5pt clear top and bottom so the dot is never cut
            var p = Path()
            let c = pts.map { CGPoint(x: $0.0, y: y($0.1)) }
            p.move(to: c[0])
            for i in 1..<c.count {
                guard day else { p.addLine(to: c[i]); continue }
                let a = c[max(0, i - 2)], b = c[i - 1], d = c[min(c.count - 1, i + 1)]   // a smooth line through the hourly levels
                p.addCurve(to: c[i], control1: CGPoint(x: b.x + (c[i].x - a.x) / 6, y: b.y + (c[i].y - a.y) / 6),
                           control2: CGPoint(x: c[i].x - (d.x - b.x) / 6, y: c[i].y - (d.y - b.y) / 6))
            }
            ctx.stroke(p, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            guard let here = level(now) else { return }
            let dot = CGPoint(x: now.timeIntervalSince(from) / length * w, y: y(here))
            ctx.fill(Path(ellipseIn: CGRect(x: dot.x - 4.5, y: dot.y - 4.5, width: 9, height: 9)), with: .color(Theme.navy))
        }
        .accessibilityLabel(day ? "Tide through the day" : "Tide from 6 hours ago to 18 hours ahead")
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
