import SwiftUI
import ForecastKit

/// One warning on the shared screen. Order on screen: Flood Tide, then Rising Tide, then Water Quality.
struct WarningItem: Identifiable, Equatable {
    enum Kind: Int { case surge, rising, water }
    let kind: Kind
    let text: String
    var id: Int { kind.rawValue }
    var name: String { kind == .surge ? Surge.name : kind == .water ? "Water Quality" : FloodWarning.subtitle }
}

/// The warning screen, as the web app (v=208): a gentle red screen over everything with the icons side by side at the top,
/// "Warning" extra bold, then the warning's name (one) or each name with its words (several), and one yellow OK; X closes it too.
struct FloodWarningView: View {
    @Environment(\.dismiss) private var dismiss
    let items: [WarningItem]
    var onClose: () -> Void = {}
    static let red = Color(red: 0xB9 / 255, green: 0x53 / 255, blue: 0x4A / 255)

    var body: some View {
        let list = items.sorted { $0.kind.rawValue < $1.kind.rawValue }, one = list.count == 1, size: CGFloat = one ? 104 : 84
        ZStack(alignment: .topTrailing) {
            Self.red.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 28) {
                        ForEach(list) { w in
                            Group { if w.kind == .surge { FloodTideIcon() } else if w.kind == .water { WaterQualityIcon() } else { RisingTideIcon() } }.frame(width: size, height: size)
                        }
                    }
                    .padding(.top, 84).accessibilityHidden(true)
                    VStack(spacing: 2) {
                        Text(one ? "\(FloodWarning.title):" : FloodWarning.title).font(.system(size: 44, weight: .black))   // "Warning: Flood Tide" (William, 28 Dec)
                        if one, let w = list.first { Text(w.name).font(.system(size: 44, weight: .semibold)) }
                    }
                    ForEach(list) { w in
                        VStack(spacing: 6) {
                            if !one { Text(w.name).font(.system(size: 25, weight: .semibold)) }
                            Text(w.text).font(.system(size: one ? 19 : 17))
                        }
                        .multilineTextAlignment(.center).frame(maxWidth: 420)
                    }
                    Button { close() } label: {
                        Text("OK").font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.navy)
                            .frame(maxWidth: 420, minHeight: 56)
                            .background(Theme.tideSchoolYellow, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.top, 12)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(.white)
        .closeBox(ink: .white) { close() }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private func close() { onClose(); dismiss() }
}

/// The web app's Flood Tide icon (app.js WARN.surge, 64×64): a sea wall, a wave curling over it, and spray. White, stroke 3.
struct FloodTideIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width, size.height) / 64
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * k, y: y * k) }
            var line = Path()
            func seg(_ a: (CGFloat, CGFloat), _ pts: (CGFloat, CGFloat)...) { line.move(to: p(a.0, a.1)); for q in pts { line.addLine(to: p(q.0, q.1)) } }
            seg((40, 61), (40, 38), (62, 38)); seg((40, 46), (62, 46)); seg((40, 54), (62, 54))   // the wall's bricks
            seg((51, 38), (51, 46)); seg((47, 46), (47, 54)); seg((56, 46), (56, 54)); seg((51, 54), (51, 61))
            line.move(to: p(2, 61)); line.addLine(to: p(2, 44))   // the wave curling over
            line.addCurve(to: p(29, 12), control1: p(2, 24), control2: p(14, 12))
            line.addCurve(to: p(46, 27), control1: p(40, 12), control2: p(47, 19))
            line.addCurve(to: p(35, 20), control1: p(45, 22), control2: p(40, 19))
            line.addCurve(to: p(27, 32), control1: p(29, 21), control2: p(26, 26))
            line.addCurve(to: p(40, 42), control1: p(28, 39), control2: p(33, 42))
            line.move(to: p(12, 61)); line.addLine(to: p(12, 46)); line.addCurve(to: p(16, 31), control1: p(12, 40), control2: p(13, 35))
            seg((22, 61), (22, 52))
            ctx.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 3 * k, lineCap: .round, lineJoin: .round))
            var drops = Path()   // spray: tip at (x, y), round bottom of radius r through (x ± dx, y + dy)
            for (x, y, dx, dy, r) in [(50, 14, 2.5, 4.5, 3), (58, 22, 2, 3.7, 2.5), (40, 3, 2, 3.7, 2.5)] as [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] {
                let h = (r * r - dx * dx).squareRoot(), cx = x, cy = y + dy + h, a0 = atan2(-h, dx), a1 = CGFloat.pi - a0
                drops.move(to: p(x, y)); drops.addLine(to: p(x + dx, y + dy))
                for i in 1...16 { let a = a0 + (a1 - a0) * CGFloat(i) / 16; drops.addLine(to: p(cx + r * cos(a), cy + r * sin(a))) }
                drops.closeSubpath()
            }
            ctx.fill(drops, with: .color(.white))
        }
    }
}

/// The web app's Rising Tide icon (app.js WARN.rising, a 64×64 drawing): a cliff, someone waving from a patch of sand,
/// and two lines of waves. White, stroke 3 in that box.
struct RisingTideIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width, size.height) / 64
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * k, y: y * k) }
            var fill = Path()
            fill.move(to: p(64, 3))   // cliff
            for (x, y) in [(55, 3), (51, 12), (53, 19), (47, 28), (49, 35), (45, 45), (64, 45)] as [(CGFloat, CGFloat)] { fill.addLine(to: p(x, y)) }
            fill.closeSubpath()
            fill.addEllipse(in: CGRect(x: (22 - 4.2) * k, y: (12 - 4.2) * k, width: 8.4 * k, height: 8.4 * k))   // head
            fill.move(to: p(9, 47))   // the patch of sand
            fill.addCurve(to: p(22, 40), control1: p(11, 41), control2: p(16, 40))
            fill.addCurve(to: p(35, 47), control1: p(28, 40), control2: p(33, 41))
            fill.closeSubpath()
            ctx.fill(fill, with: .color(.white))
            var line = Path()
            for (a, b) in [((22, 19), (22, 31)), ((22, 21), (14, 13)), ((22, 21), (30, 13)), ((22, 31), (17.5, 40)), ((22, 31), (26.5, 40))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] {
                line.move(to: p(a.0, a.1)); line.addLine(to: p(b.0, b.1))
            }
            for y in [51, 60] as [CGFloat] {   // waves: four half-waves of 14.5, up then down
                line.move(to: p(3, y))
                for i in 0..<4 {
                    let x0 = 3 + CGFloat(i) * 14.5, dy: CGFloat = i % 2 == 0 ? -4 : 4
                    line.addCurve(to: p(x0 + 14.5, y), control1: p(x0 + 4.8, y + dy), control2: p(x0 + 9.7, y + dy))
                }
            }
            ctx.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 3 * k, lineCap: .round, lineJoin: .round))
        }
    }
}
