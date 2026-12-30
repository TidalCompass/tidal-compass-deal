import SwiftUI

/// Footer tabs (William, 23 Dec 2026): Kit Store bottom left, 3D Forecast in the centre, Coach Finder bottom right.
/// Drawn by hand as the web app's .tabbar (William, 30 Dec 2026: "we want the footer to be the navy blue, like in the web
/// app"): navy (--swell) bar, light blue line icons and labels, the others at 60%. The system tab bar on iOS 26 is see-through
/// glass and can't be made solid navy. SeaScan, when it's ready, goes right of centre.
struct RootView: View {
    /// On for the first public version, mid-January 2027 (William, 30 Dec 2026: "it's essential that the kit store and coach
    /// finder are both in the mobile app"). Coach Finder lists only coaches who said yes; see ios/tools/export_listings.js.
    static let showLaunchTabs = true

    @State private var tab = Tab.forecast
    enum Tab: CaseIterable { case kit, forecast, coach }

    var body: some View {
        VStack(spacing: 0) {
            TopBanner()   // Premium or sponsor line, for every user
            if Self.showLaunchTabs {
                ZStack {   // all three stay alive, so each keeps its place when you come back to it
                    KitStoreView().opacity(tab == .kit ? 1 : 0).allowsHitTesting(tab == .kit)
                        .accessibilityHidden(tab != .kit)
                    ContentView().opacity(tab == .forecast ? 1 : 0).allowsHitTesting(tab == .forecast)
                        .accessibilityHidden(tab != .forecast)
                    CoachFinderView().opacity(tab == .coach ? 1 : 0).allowsHitTesting(tab == .coach)
                        .accessibilityHidden(tab != .coach)
                }
                Footer(tab: $tab)
            } else {
                ContentView()
            }
        }
    }
}

private struct Footer: View {
    @Binding var tab: RootView.Tab
    var body: some View {
        HStack(spacing: 0) {
            item(.kit, "Kit Store", TabIcon.kit)
            item(.forecast, "3D Forecast", TabIcon.cube)
            item(.coach, "Coach Finder", TabIcon.coach)
        }
        .padding(.horizontal, 12).padding(.top, 5).padding(.bottom, 2)
        .background(Theme.swell.ignoresSafeArea(edges: .bottom).shadow(color: Theme.swell.opacity(0.25), radius: 5, y: -2))
    }

    private func item(_ t: RootView.Tab, _ name: String, _ icon: Path) -> some View {
        Button { tab = t } label: {
            VStack(spacing: 3) {
                icon.stroke(style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round))
                    .frame(width: 24, height: 24).scaleEffect(26 / 24)
                Text(name).font(.system(size: 12, weight: .semibold))
            }
            .frame(maxWidth: 160, minHeight: 48).frame(maxWidth: .infinity)
            .foregroundStyle(Theme.stream).opacity(tab == t ? 1 : 0.6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(tab == t ? .isSelected : [])
    }
}

/// The web app's footer icons (index.html .tabbar), on a 24-point grid.
enum TabIcon {
    static let kit = Path { p in
        p.move(to: .init(x: 5, y: 8)); p.addLine(to: .init(x: 19, y: 8)); p.addLine(to: .init(x: 17.8, y: 20.5))
        p.addLine(to: .init(x: 6.2, y: 20.5)); p.closeSubpath()
        p.move(to: .init(x: 9, y: 10)); p.addLine(to: .init(x: 9, y: 6.5))
        p.addArc(center: .init(x: 12, y: 6.5), radius: 3, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: .init(x: 15, y: 10))
    }
    static let cube = Path { p in
        p.move(to: .init(x: 12, y: 2.8)); p.addLine(to: .init(x: 20, y: 7.4)); p.addLine(to: .init(x: 20, y: 16.6))
        p.addLine(to: .init(x: 12, y: 21.2)); p.addLine(to: .init(x: 4, y: 16.6)); p.addLine(to: .init(x: 4, y: 7.4)); p.closeSubpath()
        p.move(to: .init(x: 4, y: 7.4)); p.addLine(to: .init(x: 12, y: 12)); p.addLine(to: .init(x: 20, y: 7.4))
        p.move(to: .init(x: 12, y: 12)); p.addLine(to: .init(x: 12, y: 21.2))
    }
    static let coach = Path { p in
        p.addEllipse(in: CGRect(x: 10 - 3.4, y: 7 - 3.4, width: 6.8, height: 6.8))
        p.move(to: .init(x: 3.5, y: 20))
        p.addCurve(to: .init(x: 10, y: 13.7), control1: .init(x: 4.1, y: 16), control2: .init(x: 6.7, y: 13.7))
        p.addCurve(to: .init(x: 13.6, y: 14.8), control1: .init(x: 11.4, y: 13.7), control2: .init(x: 12.6, y: 14.1))
        p.addEllipse(in: CGRect(x: 14, y: 13.5, width: 6, height: 6))
        p.move(to: .init(x: 19.2, y: 18.7)); p.addLine(to: .init(x: 21.5, y: 21))
    }
}
