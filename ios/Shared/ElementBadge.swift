import SwiftUI

// Shared by the app (scene fallback badges) and the widgets (medium widget scene).

/// Round badge with an arrowhead running smoothly out of the circle the way the element travels (Wind and Swell).
/// Same angle maths as the web app: seen from the beach, sea at the top, the direction towards you foreshortened by 0.75.
/// `travelling` is the compass direction it comes FROM (as the data gives it); in this view that bearing, turned by the
/// beach's facing, is the way the arrow points.
struct ElementBadge: View {
    let name: String
    let lines: [String]
    let fill: Color
    let rim: Color
    let ink: Color
    let travelling: Double?
    let facing: Double
    var radius: CGFloat = 44
    var fontSize: CGFloat = 15
    /// Dotted underline = tappable (app); off in widgets, where nothing opens a pop-up.
    var dotted = true
    /// How far the arrowhead reaches, in radii (web 1.75; shorter in the large widget's low scene).
    var reachFactor: CGFloat = 1.75
    var lineSpacing: CGFloat = 1
    /// Large widget: move the badge up or down so its arrowhead, not its centre, is balanced in the space (up to `maxShift`).
    var maxShift: CGFloat = 0

    var body: some View {
        let reach = radius * reachFactor
        ZStack {
            BadgeShape(radius: radius, reach: reach, angle: angle).fill(fill)
            BadgeShape(radius: radius, reach: reach, angle: angle).stroke(rim, style: StrokeStyle(lineWidth: radius > 30 ? 2.5 : 1.5, lineJoin: .round))
            // Then the circle over the point with its own rim, as the web app draws it, so it reads as a round badge with an
            // arrowhead rather than a teardrop.
            Circle().fill(fill).frame(width: radius * 2, height: radius * 2)
            Circle().stroke(rim, lineWidth: radius > 30 ? 2.5 : 1.5).frame(width: radius * 2, height: radius * 2)
            VStack(spacing: lineSpacing) {
                Text(name).bold().underline(dotted, pattern: .dot)
                ForEach(lines, id: \.self) { Text($0) }
            }
            .font(.system(size: fontSize))
            .lineLimit(1).minimumScaleFactor(0.75)   // longer figures ("25-35", "<12ft") shrink rather than cross the rim
            .frame(width: radius * 1.7)
            .foregroundStyle(ink)
        }
        .frame(width: reach * 2, height: reach * 2)
        .frame(width: radius * 2 + 12, height: radius * 2 + 12)   // the arrow may reach past the layout box
        .offset(y: shift)
        .accessibilityElement(children: .combine)
    }

    /// Arrow pointing up: move down; pointing down: move up (half the difference between the two reaches, capped).
    private var shift: CGFloat {
        guard maxShift > 0, let a = angle else { return 0 }
        let reach = radius * reachFactor, up = max(radius, -reach * CGFloat(sin(a))), down = max(radius, reach * CGFloat(sin(a)))
        return max(-maxShift, min(maxShift, (up - down) / 2))
    }

    private var angle: Double? {
        guard let d = travelling else { return nil }
        let r = (d - (facing - 90)) * .pi / 180
        return atan2(sin(r) * 0.75, cos(r))
    }
}

struct BadgeShape: Shape {
    let radius: CGFloat
    let reach: CGFloat
    let angle: Double?

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        guard let a = angle else {
            p.addEllipse(in: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2))
            return p
        }
        // Sides of the point are tangent to the circle.
        let a0 = acos(Double(radius / reach))
        let tip = CGPoint(x: c.x + reach * cos(a), y: c.y + reach * sin(a))
        p.move(to: tip)
        p.addLine(to: CGPoint(x: c.x + radius * cos(a + a0), y: c.y + radius * sin(a + a0)))
        p.addArc(center: c, radius: radius, startAngle: .radians(a + a0), endAngle: .radians(a - a0 + 2 * .pi), clockwise: false)
        p.closeSubpath()
        return p
    }
}
