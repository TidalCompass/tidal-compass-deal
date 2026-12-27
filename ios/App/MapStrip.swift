import SwiftUI
import ForecastKit

/// The beach map shown with every 3D forecast (William, 23 Dec 2026), drawn as in the web app's drawMap:
/// sea gradient, the fan of sea you're looking at, land and beaches in sand with a navy coastline, pier, landmarks,
/// you (navy dot), a small north compass, a 500m scale bar and the OpenStreetMap credit.
/// Still to port from the web app: the swell shadows, stream arrows and tide race drawn on the map.
struct MapStrip: View {
    let beach: String
    let facing: Double
    static let maps: [String: BeachMap] = {
        guard let url = Bundle.main.url(forResource: "Maps", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [:] }
        return (try? BeachMap.all(from: data)) ?? [:]
    }()

    var body: some View {
        if let m = Self.maps[beach] {
            Canvas { ctx, size in draw(m, ctx: &ctx, size: size) }
                .frame(height: 140)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.navy, lineWidth: 1))
                .accessibilityLabel("Map of the beach")
        } else {
            // Every forecast must have its map: show that it's missing rather than nothing.
            Text("Map coming soon").font(.footnote).frame(maxWidth: .infinity, minHeight: 60)
                .background(Theme.stream.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func draw(_ m: BeachMap, ctx: inout GraphicsContext, size: CGSize) {
        let s = size.width / m.w, hm = size.height / s, y0 = -hm * m.up, px = 1 / s
        // Map metres -> points: x from -w/2..w/2, y from y0..y0+hm.
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: (x + m.w / 2) * s, y: (y - y0) * s) }
        func path(_ d: String, close: Bool = true) -> Path {
            var out = Path()
            for ring in BeachMap.rings(d) where !ring.isEmpty {
                out.move(to: p(ring[0].x, ring[0].y))
                for q in ring.dropFirst() { out.addLine(to: p(q.x, q.y)) }
                if close { out.closeSubpath() }
            }
            return out
        }
        // Sea: deep blue offshore to pale aqua at the shore (the web app's calm WATER colours).
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
            Gradient(stops: [.init(color: Color(red: 0x2A / 255, green: 0x72 / 255, blue: 0xA8 / 255), location: 0),
                             .init(color: Color(red: 0x2E / 255, green: 0xA9 / 255, blue: 0xBC / 255), location: 0.6),
                             .init(color: Color(red: 0x86 / 255, green: 0xDA / 255, blue: 0xCF / 255), location: 1)]),
            startPoint: CGPoint(x: 0, y: 0), endPoint: p(0, 0)))
        // The fan of sea you're looking at (84° wide).
        let r = -y0 * 0.9, half = 42.0 * .pi / 180, ax = r * sin(half), ay = -r * cos(half)
        var fan = Path()
        fan.move(to: p(0, 0)); fan.addLine(to: p(-ax, ay))
        fan.addArc(center: p(0, 0), radius: r * s, startAngle: .radians(-.pi / 2 - half), endAngle: .radians(-.pi / 2 + half), clockwise: false)
        fan.closeSubpath()
        ctx.fill(fan, with: .color(.white.opacity(0.22)))
        ctx.stroke(fan, with: .color(.white), style: StrokeStyle(lineWidth: 1.6, dash: [4, 3]))
        // Land and beaches.
        ctx.fill(path(m.d), with: .color(Theme.sand), style: FillStyle(eoFill: true))
        ctx.stroke(path(m.d), with: .color(Theme.navy), style: StrokeStyle(lineWidth: 1, lineJoin: .round))
        ctx.fill(path(m.b), with: .color(Theme.sand), style: FillStyle(eoFill: true))
        if let pier = m.pier { ctx.stroke(path(pier, close: false), with: .color(Theme.navy), style: StrokeStyle(lineWidth: 3, lineJoin: .round)) }
        // Landmarks: a square for buildings, a dot otherwise; the name beside or below.
        for l in m.lm ?? [] {
            let c = p(l.x, l.y)
            if l.kind == "castle" || l.kind == "building" {
                ctx.fill(Path(CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10)), with: .color(Theme.navy))
            } else if l.kind != "pier" {
                let dot = Path(ellipseIn: CGRect(x: c.x - 3.5, y: c.y - 3.5, width: 7, height: 7))
                ctx.fill(dot, with: .color(Theme.navy)); ctx.stroke(dot, with: .color(.white), lineWidth: 1.2)
            }
            let label = ctx.resolve(Text(l.name).font(.system(size: 10, weight: .semibold)).foregroundColor(Theme.navy))
            let lw = label.measure(in: size).width
            // Names stay inside the frame: a name below its landmark slides in from the edge; one beside it that would run off
            // goes on the other side when it fits there.
            func beside(_ right: Bool) {
                let fits = right ? c.x + 8 + lw <= size.width - 4 : c.x - 8 - lw >= 4
                let other = right ? c.x - 8 - lw >= 4 : c.x + 8 + lw <= size.width - 4
                let r = fits || !other ? right : !right
                ctx.draw(label, at: CGPoint(x: c.x + (r ? 8 : -8), y: c.y), anchor: r ? .leading : .trailing)
            }
            if let side = l.side {
                beside(side == "r")
            } else if l.y > 0 && l.kind != "pier" {
                // Only for landmarks on the map: one outside the frame doesn't get a stray name at the edge.
                let x = (0...size.width).contains(c.x) ? min(max(c.x, lw / 2 + 4), size.width - lw / 2 - 4) : c.x
                ctx.draw(label, at: CGPoint(x: x, y: c.y + 12), anchor: .center)
            } else {
                beside(l.x < m.w / 2 - 90 * px)
            }
        }
        // You.
        let you = Path(ellipseIn: CGRect(x: p(0, 0).x - 6, y: p(0, 0).y - 6, width: 12, height: 12))
        ctx.fill(you, with: .color(Theme.navy)); ctx.stroke(you, with: .color(.white), lineWidth: 2)
        // North: the beach faces `facing`, which is straight up here.
        let cc = CGPoint(x: 36, y: 32), cr = 13.0, nr = -facing * .pi / 180, nx = sin(nr), ny = -cos(nr)
        let ring = Path(ellipseIn: CGRect(x: cc.x - cr, y: cc.y - cr, width: cr * 2, height: cr * 2))
        ctx.fill(ring, with: .color(.white.opacity(0.8))); ctx.stroke(ring, with: .color(Theme.navy), lineWidth: 1.2)
        var arrow = Path()
        arrow.move(to: CGPoint(x: cc.x + nx * cr * 0.8, y: cc.y + ny * cr * 0.8))
        arrow.addLine(to: CGPoint(x: cc.x - ny * cr * 0.32, y: cc.y + nx * cr * 0.32))
        arrow.addLine(to: CGPoint(x: cc.x + ny * cr * 0.32, y: cc.y - nx * cr * 0.32))
        arrow.closeSubpath()
        ctx.fill(arrow, with: .color(Theme.navy))
        ctx.draw(Text("N").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.navy),
                 at: CGPoint(x: cc.x + nx * cr * 1.75, y: cc.y + ny * cr * 1.75), anchor: .center)
        // 500m scale bar.
        let bar = 500 * s
        var sb = Path(); sb.move(to: CGPoint(x: cc.x + 26, y: cc.y + 4)); sb.addLine(to: CGPoint(x: cc.x + 26 + bar, y: cc.y + 4))
        ctx.stroke(sb, with: .color(.white), lineWidth: 2)
        ctx.draw(Text("500m").font(.system(size: 10)).foregroundColor(.white), at: CGPoint(x: cc.x + 26 + bar / 2, y: cc.y - 6), anchor: .center)
        ctx.draw(Text("© OpenStreetMap contributors").font(.system(size: 8.5)).foregroundColor(Theme.navy.opacity(0.75)),
                 at: CGPoint(x: 6, y: size.height - 6), anchor: .bottomLeading)
    }
}
