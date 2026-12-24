import SwiftUI
import ForecastKit

/// "Warning Rising Tide" (called Flood Tide until 24 Dec 2026): a gentle red screen over everything, as the web app (v=202):
/// the Rising Tide icon, "Warning" extra bold, "Rising Tide" slightly thinner below, a short description, a yellow OK; X closes it too.
struct FloodWarningView: View {
    @Environment(\.dismiss) private var dismiss
    /// nil = where the phone is ("on this beach"); a name = a place picked in the app ("at Portland Bill").
    var place: String? = nil
    static let red = Color(red: 0xB9 / 255, green: 0x53 / 255, blue: 0x4A / 255)

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Self.red.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    RisingTideIcon().frame(width: 104, height: 104).padding(.top, 84).accessibilityHidden(true)
                    VStack(spacing: 2) {
                        Text(FloodWarning.title).font(.system(size: 44, weight: .black))
                        Text(FloodWarning.subtitle).font(.system(size: 44, weight: .semibold))
                    }
                    Text(FloodWarning.text(at: place)).font(.system(size: 19)).multilineTextAlignment(.center).frame(maxWidth: 420)
                    Button { dismiss() } label: {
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
        .closeBox(ink: .white) { dismiss() }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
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
