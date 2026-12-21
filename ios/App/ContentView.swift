import SwiftUI
import ForecastKit

/// Foundation screen: the 3D Forecast tab with real data in the house style, but no 3D scene yet.
/// The scene is ported next from the web app's "eye view": as if standing on the beach looking out to sea, with no person
/// (William, 21 Dec 2026): Streams strip at the top, Wind badge and Swell box in the middle, gulls and seal,
/// then a flat compass strip (N, NE, E, SE, S, SW, W, NW) above the Tide strip along the bottom.
struct ContentView: View {
    @Environment(ForecastStore.self) private var store
    @Environment(SubscriptionStore.self) private var subscription
    @Environment(\.scenePhase) private var phase
    @State private var shown = Date()
    @State private var paywall = false
    @State private var showSafety = !UserDefaults.standard.bool(forKey: "seenSafety")

    var body: some View {
        ScrollView {
            if let f = store.forecast {
                VStack(alignment: .leading, spacing: 14) {
                    header(f)
                    intensity(f)
                    timeRow(f)
                    elements(f)
                    Text("Conditions advice only. What's easy for one person is hard for another: experience and skill, risk tolerance, fitness and equipment all matter.")
                        .font(.footnote)
                    ForEach(f.credits, id: \.self) { Text($0).font(.caption2) }
                }
                .padding()
            } else if store.loading {
                ProgressView().padding(.top, 80)
            } else {
                Text(store.error ?? "No forecast yet.").padding(.top, 80)
            }
        }
        .foregroundStyle(Theme.navy)
        .background(Theme.tideSchoolYellow.ignoresSafeArea())
        .refreshable { await store.refresh() }
        .task { await store.refresh() }
        .onChange(of: phase) { _, p in if p == .active { shown = Date(); Task { await store.refresh() } } }
        .sheet(isPresented: $paywall) { PaywallView() }
        .alert("Before you go", isPresented: $showSafety) {
            Button("OK") { UserDefaults.standard.set(true, forKey: "seenSafety") }
        } message: {
            Text("Tidal Compass shows forecast conditions. It never tells you to go or not to go. Check conditions on the beach and decide for yourself.")
        }
    }

    // Header: place, air temperature, water temperature (the day's coldest), today's tide times.
    private func header(_ f: Forecast) -> some View {
        let h = f.conditions(at: shown)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(f.name).font(.title.bold())
                Spacer()
                if let c = h?.airC { Text(Units.celsius(c)).font(.title.bold()) }
            }
            if let w = f.coldestWater(on: shown) { fact("Water Temp", Units.celsius(w)) }
            if let p = h?.pressureMb { fact("Air Pressure", Units.millibars(p)) }
            let day = f.tides(on: shown)
            tideLine("High", day.filter { $0.type == .high }, f)
            tideLine("Low", day.filter { $0.type == .low }, f)
        }
    }

    private func tideLine(_ label: String, _ turns: [TideTurn], _ f: Forecast) -> some View {
        HStack(spacing: 4) {
            Text(label).bold()
            Text(turns.map { Units.clock($0.t, in: f.zone) + " (" + Units.metres($0.heightM) + ")" }.joined(separator: "  "))
        }
    }

    private func fact(_ name: String, _ value: String) -> some View {
        HStack(spacing: 4) { Text(name).bold(); Text(value) }
    }

    private func intensity(_ f: Forecast) -> some View {
        let c = f.coefficient(on: shown)
        return VStack(alignment: .leading, spacing: 4) {
            Text("Today's Tidal Intensity").bold() + Text(TidalIntensity.phrase(c).map { ": " + $0 } ?? "")
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.navy.opacity(0.15))
                    Capsule().fill(Theme.intensity).frame(width: g.size.width * TidalIntensity.gauge(c))
                }
            }
            .frame(height: 8)
        }
    }

    // ‹ time › and Now. The buttons always show; for non-subscribers they open the subscribe prompt.
    private func timeRow(_ f: Forecast) -> some View {
        HStack {
            Button { step(-1) } label: { Image(systemName: "chevron.left") }
            Text(Units.clock(shown, in: f.zone)).font(.title3.monospacedDigit().bold())
            Button { step(1) } label: { Image(systemName: "chevron.right") }
            Spacer()
            Button("Now") { shown = Date() }.bold()
        }
    }

    private func step(_ hours: Int) {
        let next = shown.addingTimeInterval(Double(hours) * 3600)
        guard next >= Date().addingTimeInterval(-3600) else { return }
        if Access.canView(next, subscribed: subscription.isSubscribed) { shown = next } else { paywall = true }
    }

    // The four elements in their own colours, laid out like the eye-view scene: Streams strip at the top,
    // Wind and Swell in the middle, the flat compass strip, then the Tide strip along the bottom.
    private func elements(_ f: Forecast) -> some View {
        let h = f.conditions(at: shown)
        return VStack(spacing: 10) {
            if let s = f.stream(at: shown) {
                box(Theme.stream, Theme.navy, "Streams",
                    "flowing \(f.streamDirection(s)) \(Units.kmh(s.speedKmh)) · slack in \(Units.duration(s.slackAt.timeIntervalSince(shown)))")
            }
            if let k = h?.windKmh, let d = h?.windFromDeg {
                box(Theme.wind, Theme.navy, "Wind", "\(Units.compass(d)) \(Units.kmh(k))" + (h?.gustKmh.map { ", gusts \(Units.kmh($0))" } ?? ""))
            }
            if let x = h?.waveMaxM {
                box(Theme.swell, .white, "Swell", "up to \(Units.metres(x))" + (h?.wavePeriodS.map { " · \(Units.seconds($0))" } ?? ""))
            }
            CompassStrip(facing: f.facesDeg)
            if let t = f.tide(at: shown) {
                box(Theme.tide, Theme.navy, "Tide",
                    "\(t.rising ? "rising" : "falling") · \(t.rising ? "High" : "Low") in \(Units.duration(t.next.t.timeIntervalSince(shown)))"
                    + (t.toGoM.map { " · sea will \(t.rising ? "rise" : "fall") \(Units.metres($0))" } ?? ""))
            }
        }
    }

    private func box(_ fill: Color, _ ink: Color, _ name: String, _ text: String) -> some View {
        (Text(name).bold() + Text(" " + text))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(fill, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.navy, lineWidth: 1))
            .foregroundStyle(ink)
    }
}

/// Flat compass strip: the bearings you see from the beach, from 90° to your left to 90° to your right
/// (looking out to sea, `facing` in the middle), with N, NE, E, SE, S, SW, W, NW and small ticks between.
struct CompassStrip: View {
    let facing: Double
    private let points = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

    var body: some View {
        GeometryReader { g in
            ForEach(0..<16, id: \.self) { i in
                let bearing = Double(i) * 22.5
                let off = (bearing - facing + 540).truncatingRemainder(dividingBy: 360) - 180   // -180...180, 0 = straight out
                if abs(off) <= 90 {
                    let x = g.size.width * (off + 90) / 180
                    if i % 2 == 0 {
                        Text(points[i / 2]).font(.caption.bold()).position(x: x, y: g.size.height / 2)
                    } else {
                        Rectangle().frame(width: 1, height: 6).position(x: x, y: g.size.height / 2)
                    }
                }
            }
        }
        .frame(height: 22)
        .foregroundStyle(Theme.navy)
        .accessibilityLabel("Looking out to sea towards \(Units.compass(facing))")
    }
}
